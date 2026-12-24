import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/registration_data.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const _storageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

/// Secure storage of the system. When [locked] every request fails; when the
/// key is [lost] this lasts until everything is deleted.
class SystemStorage {
  final values = <String, String>{};
  bool locked = false;
  bool lost = false;

  Future<Object?> answer(MethodCall call) async {
    final arguments = call.arguments as Map;
    if (lost && call.method == 'deleteAll') {
      values.clear();
      lost = false;
    }
    if (locked || lost) throw PlatformException(code: 'Exception encountered');
    final key = arguments['key'];
    switch (call.method) {
      case 'read':
        return values[key];
      case 'write':
        values[key as String] = arguments['value'] as String;
      case 'delete':
        values.remove(key);
      case 'deleteAll':
        values.clear();
    }
    return null;
  }
}

RegistrationData _account({String email = 'mario@example.com'}) =>
    RegistrationData.empty()
      ..name = 'Mario'
      ..lastname = 'Rossi'
      ..email = email
      ..password = 'Password1!'
      ..passwordConfirmed = true
      ..masterPassword = 'Master123!'
      ..masterPasswordConfirmed = true;

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late SystemStorage system;
  late Directory root;

  Future<void> start() async {
    await DatabaseService.init();
    configureLocators();
    await locator.allReady();
    await locator<ISettingsService>().load();
  }

  Future<void> restart() async {
    await Hive.close();
    await locator.reset();
    await start();
  }

  Future<void> addSecret(String title, String content) =>
      locator<INoteRepository>().createNote(
        Notes()
          ..id = ''
          ..groupsId = 'group'
          ..title = title
          ..content = content
          ..isEncrypted = true,
      );

  Future<Set<String?>> readSecrets() async {
    final notes = locator<INoteRepository>();
    return {
      for (final note in await notes.getAll('group'))
        await notes.revealContent(note.id),
    };
  }

  Future<bool> canLogin() async {
    final account = await locator<IAccountService>().login(
      'mario@example.com',
      'Password1!',
    );
    return account.email.isNotEmpty;
  }

  Iterable<String> folders() => Directory(
    DatabaseService.databasePath,
  ).parent.listSync().map((entry) => path.basename(entry.path));

  setUp(() async {
    system = SystemStorage();
    root = await Directory.systemTemp.createTemp('note_keeper_recovery_test');
    messenger
      ..setMockMethodCallHandler(_pathProviderChannel, (_) async => root.path)
      ..setMockMethodCallHandler(_storageChannel, system.answer);
    SharedPreferences.setMockInitialValues({});
    await start();
  });

  tearDown(() async {
    await Hive.close();
    await locator.reset();
    messenger
      ..setMockMethodCallHandler(_pathProviderChannel, null)
      ..setMockMethodCallHandler(_storageChannel, null);
    await root.delete(recursive: true);
  });

  Future<void> register() async {
    await locator<IRegistrationService>().registerAccount(_account());
    await addSecret('Pin', '1234');
  }

  test('is not needed at first launch or in normal use', () async {
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
    await register();
    await restart();
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
    expect(await readSecrets(), {'1234'});
  });

  test('a lost key is calculated again from the master password', () async {
    await register();
    system.lost = true;
    await restart();

    final recovery = locator<IRecoveryService>();
    expect(await recovery.isNeeded(), isTrue);
    expect(await recovery.canRecover(), isTrue);
    expect(await recovery.retry(), isFalse);
    expect(await recovery.recover('Wrong123!'), isFalse);
    expect(await recovery.isNeeded(), isTrue);

    expect(await recovery.recover('Master123!'), isTrue);
    expect(await recovery.isNeeded(), isFalse);
    expect(await readSecrets(), {'1234'});
    expect(await canLogin(), isTrue);

    await restart();
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
    expect(await readSecrets(), {'1234'});
  });

  test('an emptied storage does not look like a first launch', () async {
    await register();
    system.values.clear();
    await restart();
    final recovery = locator<IRecoveryService>();
    expect(await recovery.isNeeded(), isTrue);
    expect(await recovery.recover('Master123!'), isTrue);
    expect(await readSecrets(), {'1234'});
    expect(await canLogin(), isTrue);
  });

  test('a locked storage is read again without changing anything', () async {
    await register();
    final stored = {...system.values};
    system.locked = true;
    await restart();

    final recovery = locator<IRecoveryService>();
    expect(await recovery.isNeeded(), isTrue);
    expect(await recovery.retry(), isFalse);
    await expectLater(
      locator<IRegistrationService>().registerAccount(_account()),
      throwsStateError,
    );

    system.locked = false;
    expect(await recovery.retry(), isTrue);
    expect(await recovery.isNeeded(), isFalse);
    expect(await readSecrets(), {'1234'});
    expect(system.values, stored);
  });

  test('a database of an earlier version gets the copy of the salt', () async {
    await register();
    final file = File(path.join(DatabaseService.databasePath, 'salt.txt'));
    await file.delete();
    await restart();
    expect(
      await file.readAsString(),
      await locator<IStorageService>().loadSaltKey(),
    );
  });

  test('starting over keeps the previous database', () async {
    await register();
    system.lost = true;
    await restart();
    final recovery = locator<IRecoveryService>();
    await recovery.startOver();
    expect(await recovery.isNeeded(), isFalse);
    final kept = folders().singleWhere((name) => name.contains('.old_'));

    expect(
      await locator<IRegistrationService>().registerAccount(
        _account(email: 'new@example.com'),
      ),
      isTrue,
    );
    expect(await readSecrets(), isEmpty);
    final folder = path.join(
      Directory(DatabaseService.databasePath).parent.path,
      kept,
    );
    expect(File(path.join(folder, 'notes.hive')).lengthSync(), isPositive);
    expect(File(path.join(folder, 'salt.txt')).existsSync(), isTrue);
  });

  group('restore', () {
    late BackupEntry backup;

    // The backup contains one note, the current database two
    setUp(() async {
      await register();
      backup = await locator<IBackupService>().createBackup();
      await addSecret('Code', '5678');
    });

    test('replaces the database and leaves no temporary folders', () async {
      await locator<IBackupService>().restoreBackup(
        backup,
        password: 'Password1!',
      );
      expect(await readSecrets(), {'1234'});
      expect(
        folders().where(
          (name) => name.endsWith('.previous') || name.endsWith('.restoring'),
        ),
        isEmpty,
      );
    });

    test('a damaged backup does not touch the current data', () async {
      final stored = {...system.values};
      for (final damage in [
        (File file) => file.writeAsString('damaged content of the profile'),
        (File file) => file.delete(),
      ]) {
        await damage(File(path.join(backup.path, 'user_profile.hive')));
        await expectLater(
          locator<IBackupService>().restoreBackup(
            backup,
            password: 'Password1!',
          ),
          throwsStateError,
        );
        expect(await readSecrets(), {'1234', '5678'});
        expect(system.values, stored);
      }
    });

    test('is undone if the key cannot be saved', () async {
      system.locked = false;
      final stored = {...system.values};
      var failures = 1;
      messenger.setMockMethodCallHandler(_storageChannel, (call) async {
        if (call.method == 'write' && failures-- > 0) {
          throw PlatformException(code: 'write');
        }
        return system.answer(call);
      });
      await expectLater(
        locator<IBackupService>().restoreBackup(backup, password: 'Password1!'),
        throwsA(isA<PlatformException>()),
      );
      expect(await readSecrets(), {'1234', '5678'});
      expect(system.values, stored);
    });

    test('interrupted before the swap ends is undone at startup', () async {
      await Hive.close();
      final database = Directory(DatabaseService.databasePath);
      await database.rename('${database.path}.previous');
      await restart();
      expect(await locator<IRecoveryService>().isNeeded(), isFalse);
      expect(await readSecrets(), {'1234', '5678'});
      expect(folders().where((name) => name.endsWith('.previous')), isEmpty);
    });

    test('interrupted after the swap is completed at startup', () async {
      await Hive.close();
      final previous = Directory('${DatabaseService.databasePath}.previous');
      await previous.create();
      await File(path.join(previous.path, 'notes.hive')).writeAsString('old');
      await restart();
      expect(await readSecrets(), {'1234', '5678'});
      expect(await previous.exists(), isFalse);
    });
  });
}
