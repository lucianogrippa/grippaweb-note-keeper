// Every transfer derives two keys with Argon2, slow on purpose
@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:note_keeper/app/services/transfer_service.dart';

import 'notes_repository_test.dart' show NoteTestDatabase;

class MemoryBox<T> implements Box<T> {
  final entries = <String, T>{};

  @override
  Iterable<T> get values => entries.values;

  @override
  T? get(dynamic key, {T? defaultValue}) => entries[key] ?? defaultValue;

  @override
  Future<void> putAll(Map<dynamic, T> values) async =>
      entries.addAll(values.cast<String, T>());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DeviceStorage implements IStorageService {
  DeviceStorage(this.masterPassword);

  String masterPassword;

  @override
  Future<String> loadMasterPassword() async => masterPassword;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An installation with its own account, database key and data.
class Device {
  Device(this.userId) : storage = DeviceStorage('key of $userId') {
    final database = NoteTestDatabase();
    notesRepository = NoteRepository(
      databaseService: database,
      storageService: storage,
    )..db = notes;
    service = TransferService(
      categoryRepository: NoteCategoryRepository(databaseService: database)
        ..db = categories,
      groupRepository: NoteGroupRepository(databaseService: database)
        ..db = groups,
      noteRepository: notesRepository,
    );
  }

  final String userId;
  final DeviceStorage storage;
  final categories = MemoryBox<NoteCategory>();
  final groups = MemoryBox<NoteGroups>();
  final notes = MemoryBox<Notes>();
  late final NoteRepository notesRepository;
  late final TransferService service;

  void addCategory(String id, String name, {DateTime? updatedAt}) =>
      categories.entries[id] = NoteCategory()
        ..id = id
        ..userId = userId
        ..name = name
        ..description = 'Description of $name'
        ..createdAt = created
        ..updatedAt = updatedAt ?? created;

  void addGroup(String id, String categoryId, String name) =>
      groups.entries[id] = NoteGroups()
        ..id = id
        ..categoriesId = categoryId
        ..name = name
        ..createdAt = created
        ..updatedAt = created;

  Future<void> addNote(
    String id,
    String groupId,
    String title,
    String content, {
    bool encrypted = false,
    DateTime? updatedAt,
  }) => notesRepository.saveAll([
    Notes()
      ..id = id
      ..groupsId = groupId
      ..title = title
      ..description = 'Description of $title'
      ..content = content
      ..isEncrypted = encrypted
      ..createdAt = created
      ..updatedAt = updatedAt ?? created,
  ]);
}

final created = DateTime(2026, 1, 1, 10, 30, 15, 123, 456);
final later = DateTime(2026, 7, 1);

void main() {
  late Directory directory;
  late Device phone;
  late Device computer;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('transfer-test-');
    phone = Device('phone-user');
    computer = Device('computer-user');
    phone
      ..addCategory('c1', 'Banks')
      ..addGroup('g1', 'c1', 'Unicredit');
    await phone.addNote('n1', 'g1', 'PIN', 'secret-pin', encrypted: true);
    await phone.addNote('n2', 'g1', 'Address', 'Main street');
  });

  tearDown(() => directory.delete(recursive: true));

  Future<ImportPlan> prepare(
    Device source,
    Device target, {
    Set<String>? selected,
  }) async {
    var items = await source.service.loadItems(source.userId);
    if (selected != null) {
      items = items.map((item) => item.select(selected)).nonNulls.toList();
    }
    final export = await source.service.exportItems(
      items,
      directory: directory.path,
    );
    final file = File(export.path);
    final bytes = await file.readAsBytes();
    await file.delete();
    return target.service.prepareImport(
      bytes,
      code: export.code,
      userId: target.userId,
    );
  }

  Future<ImportPlan> transfer(
    Device source,
    Device target, {
    Set<String>? selected,
  }) async {
    final plan = await prepare(source, target, selected: selected);
    await target.service.applyImport(plan);
    return plan;
  }

  ImportItem noteItem(ImportPlan plan) =>
      plan.items.singleWhere((item) => item.type == TransferItemType.note);

  test('a category moves to a device with another account and key', () async {
    final plan = await transfer(phone, computer);

    expect(plan.withAction(ImportAction.add), hasLength(4));
    final category = computer.categories.entries['c1']!;
    expect(category.userId, 'computer-user');
    expect(category.description, 'Description of Banks');
    expect(computer.groups.entries['g1']!.categoriesId, 'c1');
    final secret = computer.notes.entries['n1']!;
    expect(secret.isEncrypted, isTrue);
    expect(secret.content, isNot('secret-pin'));
    expect(secret.content, isNot(phone.notes.entries['n1']!.content));
    expect(secret.description, 'Description of PIN');
    expect(secret.updatedAt, created);
    expect(await computer.notesRepository.revealContent('n1'), 'secret-pin');
    expect(computer.notes.entries['n2']!.content, 'Main street');

    final again = await prepare(phone, computer);
    expect(again.hasChanges, isFalse);
    expect(again.withAction(ImportAction.unchanged), hasLength(4));
  });

  test('only the selected items are exported', () async {
    phone
      ..addGroup('g2', 'c1', 'Empty')
      ..addCategory('c2', 'Work');
    await transfer(phone, computer, selected: {'n2'});
    expect(computer.categories.entries.keys, ['c1']);
    expect(computer.groups.entries.keys, ['g1']);
    expect(computer.notes.entries.keys, ['n2']);

    await transfer(phone, computer, selected: {'g2', 'c2'});
    expect(computer.categories.entries.keys, ['c1', 'c2']);
    expect(computer.groups.entries.keys, ['g1', 'g2']);
    expect(computer.notes.entries.keys, ['n2']);
  });

  test('the file hides names and contents, and needs its code', () async {
    final export = await phone.service.exportItems(
      await phone.service.loadItems(phone.userId),
      directory: directory.path,
    );
    final bytes = await File(export.path).readAsBytes();
    final text = utf8.decode(bytes);
    for (final value in ['Banks', 'PIN', 'secret-pin', export.code]) {
      expect(text, isNot(contains(value)));
    }

    Future<ImportPlan> open(Uint8List file, String code) => computer.service
        .prepareImport(file, code: code, userId: computer.userId);

    await expectLater(
      open(bytes, TransferEnvelope.generateCode()),
      throwsA(isA<InvalidTransferCodeException>()),
    );
    final typed = export.code.toLowerCase().replaceAll('-', ' ');
    expect((await open(bytes, typed)).items, hasLength(4));

    final envelope = json.decode(text) as Map<String, dynamic>;
    Uint8List changed(Map<String, dynamic> values) =>
        utf8.encode(json.encode({...envelope, ...values}));
    await expectLater(
      open(changed({'version': 2}), export.code),
      throwsA(isA<UnsupportedTransferVersionException>()),
    );
    for (final invalid in [
      changed({'format': 'other'}),
      changed({'salt': null}),
      utf8.encode('not json'),
      utf8.encode('[]'),
      utf8.encode('1'),
      Uint8List.fromList([0xff, 0xfe]),
    ]) {
      await expectLater(
        open(invalid, export.code),
        throwsA(isA<InvalidTransferFileException>()),
      );
    }
    expect(computer.categories.entries, isEmpty);
  });

  test('the most recent version of a note wins', () async {
    await transfer(phone, computer);

    await phone.addNote('n1', 'g1', 'PIN', 'new', updatedAt: later);
    var plan = await transfer(phone, computer, selected: {'n1'});
    expect(noteItem(plan).action, ImportAction.replace);
    expect(await computer.notesRepository.revealContent('n1'), 'new');

    await computer.addNote(
      'n1',
      'g1',
      'PIN',
      'newest',
      updatedAt: later.add(const Duration(days: 1)),
    );
    plan = await transfer(phone, computer, selected: {'n1'});
    expect(noteItem(plan).action, ImportAction.keepLocal);
    expect(await computer.notesRepository.revealContent('n1'), 'newest');
  });

  test('same names are merged without losing notes', () async {
    computer
      ..addCategory('c9', 'Banks')
      ..addGroup('g9', 'c9', 'Unicredit');
    await computer.addNote('n9', 'g9', 'PIN', 'other');

    final plan = await transfer(phone, computer);
    expect(plan.withAction(ImportAction.merge), hasLength(2));
    expect(computer.categories.entries.keys, ['c9']);
    expect(computer.groups.entries.keys, ['g9']);
    expect(computer.notes.entries['n9']!.content, 'other');
    expect(computer.notes.entries['n1']!.groupsId, 'g9');
    expect(computer.notes.entries['n1']!.title, 'PIN (2)');
    expect((await prepare(phone, computer)).hasChanges, isFalse);

    // Renaming the merged items must not create the original ones again
    computer.categories.entries['c9']!.name = 'Finance';
    computer.groups.entries['g9']!.name = 'My bank';
    expect((await prepare(phone, computer)).hasChanges, isFalse);

    await phone.addNote('n1', 'g1', 'PIN', 'new', updatedAt: later);
    await transfer(phone, computer, selected: {'n1'});
    expect(computer.notes.entries['n1']!.content, 'new');
    expect(computer.notes.entries['n1']!.title, 'PIN (2)');
    expect(computer.categories.entries, hasLength(1));
  });

  test('a renamed category never takes the name of another one', () async {
    await transfer(phone, computer);
    computer.addCategory('c9', 'Finance');
    phone.addCategory('c1', 'Finance', updatedAt: later);

    await transfer(phone, computer);
    expect(computer.categories.entries['c1']!.name, 'Banks');
    expect(computer.categories.entries['c9']!.name, 'Finance');
    expect(
      computer.categories.entries['c1']!.description,
      'Description of Finance',
    );
  });

  test('a note that cannot be decrypted stops the export', () async {
    phone.storage.masterPassword = 'another key';
    await expectLater(
      prepare(phone, computer),
      throwsA(
        isA<UnreadableNoteException>().having(
          (error) => error.title,
          'title',
          'PIN',
        ),
      ),
    );
    expect(directory.listSync(), isEmpty);
  });
}
