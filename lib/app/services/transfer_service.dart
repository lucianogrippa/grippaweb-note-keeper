import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/import_planner.dart';
import 'package:note_keeper/app/services/transfer_codec.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:path/path.dart' as path;

/// A note cannot be decrypted, so it cannot be exported.
class UnreadableNoteException implements Exception {
  const UnreadableNoteException(this.title);

  final String title;
}

/// Exports categories, groups and notes for another device, and imports them.
abstract class ITransferService {
  /// Everything the user can export. Encrypted contents are masked.
  Future<List<TransferCategory>> loadItems(String userId);

  /// Encrypts [items] with a new code.
  Future<EncryptedTransfer> encryptItems(List<TransferCategory> items);

  /// Writes [items] in a new encrypted file inside [directory].
  Future<TransferExport> exportItems(
    List<TransferCategory> items, {
    required String directory,
  });

  /// Opens the encrypted content and compares it with the local data, without saving.
  Future<ImportPlan> prepareImport(
    Uint8List file, {
    required String code,
    required String userId,
  });

  /// Saves the changes. If it fails halfway, the import can be repeated.
  Future<void> applyImport(ImportPlan plan);
}

class TransferService implements ITransferService {
  TransferService({
    required this._categoryRepository,
    required this._groupRepository,
    required this._noteRepository,
  });

  static const fileExtension = 'nktransfer';

  final INoteCategoryRepository _categoryRepository;
  final INoteGroupRepository _groupRepository;
  final INoteRepository _noteRepository;

  @override
  Future<List<TransferCategory>> loadItems(String userId) async => [
    for (final category in await _categoryRepository.findByUserId(userId))
      TransferCategory(
        category: category,
        groups: [
          for (final group in await _groupRepository.getAllGroups(category.id))
            TransferGroup(
              group: group,
              notes: (await _noteRepository.getAll(group.id)).toList(),
            ),
        ],
      ),
  ];

  @override
  Future<EncryptedTransfer> encryptItems(List<TransferCategory> items) async {
    final package = TransferPackage(
      exportedAt: DateTime.now(),
      categories: [
        for (final item in items)
          TransferCategory(
            category: item.category,
            groups: [
              for (final group in item.groups)
                TransferGroup(
                  group: group.group,
                  notes: [
                    for (final note in group.notes) await _readable(note),
                  ],
                ),
            ],
          ),
      ],
    );
    final code = TransferEnvelope.generateCode();
    return EncryptedTransfer(
      content: await _encode(package, code),
      code: code,
    );
  }

  @override
  Future<TransferExport> exportItems(
    List<TransferCategory> items, {
    required String directory,
  }) async {
    final transfer = await encryptItems(items);
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(
      path.join(directory, 'note-keeper_$timestamp.$fileExtension'),
    );
    await file.writeAsString(transfer.content, flush: true);
    return TransferExport(path: file.path, code: transfer.code);
  }

  Future<Notes> _readable(Notes note) async {
    final content = await _noteRepository.revealContent(note.id);
    if (content == null) throw UnreadableNoteException(note.title);
    return Notes()
      ..id = note.id
      ..groupsId = note.groupsId
      ..title = note.title
      ..description = note.description
      ..content = content
      ..isEncrypted = note.isEncrypted
      ..createdAt = note.createdAt
      ..updatedAt = note.updatedAt;
  }

  @override
  Future<ImportPlan> prepareImport(
    Uint8List file, {
    required String code,
    required String userId,
  }) async {
    final package = await _decode(file, code);
    return ImportPlanner(
      userId: userId,
      local: await loadItems(userId),
    ).plan(package);
  }

  @override
  Future<void> applyImport(ImportPlan plan) async {
    // Parents first: an interrupted import never leaves orphans
    await _categoryRepository.saveAll(plan.categories);
    await _groupRepository.saveAll(plan.groups);
    await _noteRepository.saveAll(plan.notes);
  }

  // Static, so that the isolate does not receive the repositories

  static Future<String> _encode(TransferPackage package, String code) =>
      Isolate.run(() => TransferCodec.encode(package, code));

  static Future<TransferPackage> _decode(Uint8List file, String code) =>
      Isolate.run(() => TransferCodec.decode(file, code));
}
