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
import 'package:path/path.dart' as path;

/// A note cannot be decrypted, so it cannot be exported.
class UnreadableNoteException implements Exception {
  const UnreadableNoteException(this.title);

  final String title;
}

/// Sends categories, groups and notes to another device with an encrypted file.
abstract class ITransferService {
  /// Everything the user can export. Encrypted contents are masked.
  Future<List<TransferCategory>> loadItems(String userId);

  /// Writes [items] in a new file inside [directory].
  Future<TransferExport> exportItems(
    List<TransferCategory> items, {
    required String directory,
  });

  /// Opens the file and compares it with the local data, without saving.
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
  Future<TransferExport> exportItems(
    List<TransferCategory> items, {
    required String directory,
  }) async {
    final now = DateTime.now();
    final package = TransferPackage(
      exportedAt: now,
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
    final code = TransferCodec.generateCode();
    final content = await _encode(package, code);

    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(now);
    final file = File(
      path.join(directory, 'note-keeper_$timestamp.$fileExtension'),
    );
    await file.writeAsString(content, flush: true);
    return TransferExport(path: file.path, code: code);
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
