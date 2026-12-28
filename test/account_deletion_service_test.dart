// Every derivation of a key is slow on purpose
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:note_keeper/app/domain/registration_data.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/services/account_deletion_service.dart';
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
const _email = 'mario@example.com';
const _password = 'Password1!';

/// The password check has its own tests: here it only has to be respected.
class _Accounts implements IAccountService {
  @override
  Future<bool> verifyCurrentPassword(String password) async =>
      password == _password;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The system refuses to delete the key.
class _BrokenStorage extends StorageService {
  @override
  Future<void> reset() async {
    await removeMasterPassword();
    throw PlatformException(code: 'locked');
  }
}

Future<void> _register() => locator<IRegistrationService>().registerAccount(
  RegistrationData.empty()
    ..name = 'Mario'
    ..lastname = 'Rossi'
    ..email = _email
    ..password = _password
    ..passwordConfirmed = true
    ..masterPassword = 'Master123!'
    ..masterPasswordConfirmed = true,
);

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory root;

  Future<void> startApplication() async {
    await DatabaseService.init();
    configureLocators();
    await locator.allReady();
    await locator<ISettingsService>().load();
  }

  Future<void> restartApplication() async {
    await Hive.close();
    await locator.reset();
    await startApplication();
  }

  AccountDeletionService createService({IStorageService? storage}) =>
      AccountDeletionService(
        accountService: _Accounts(),
        backupService: locator<IBackupService>(),
        databaseService: locator<IDatabaseService>(),
        storageService: storage ?? locator<IStorageService>(),
        openDatabase: openRepositories,
      );

  /// Folders next to the database, which contain other copies of it.
  List<String> databases() => [
    for (final entity in Directory(
      DatabaseService.databasePath,
    ).parent.listSync())
      if (path
          .basename(entity.path)
          .startsWith(path.basename(DatabaseService.databasePath)))
        entity.path,
  ];

  Future<void> expectFirstLaunch() async {
    final storage = locator<IStorageService>();
    expect(await storage.isMasterPasswordExists(), isFalse);
    expect(await storage.loadStoredAuthToken(), isEmpty);
    expect(await locator<IDatabaseService>().hasStoredAccount(), isFalse);
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
  }

  Future<void> expectAccount() async => expect(
    await locator<IAccountRepository>().isAccountExists(_email),
    isTrue,
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('note_keeper_deletion_test');
    messenger.setMockMethodCallHandler(
      _pathProviderChannel,
      (_) async => path.join(root.path, 'device'),
    );
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'settings_backup_location': root.path,
    });
    await startApplication();
    await _register();
  });

  tearDown(() async {
    await Hive.close();
    await locator.reset();
    messenger.setMockMethodCallHandler(_pathProviderChannel, null);
    await root.delete(recursive: true);
  });

  test('the account is deleted, backups stay and can be restored', () async {
    final backups = locator<IBackupService>();
    final backup = await backups.createBackup();
    final salt = await locator<IStorageService>().loadSaltKey();

    await createService().deleteAccount(
      password: _password,
      deleteCopies: false,
    );
    await expectFirstLaunch();
    expect(await locator<IStorageService>().loadSaltKey(), isNot(salt));
    expect(databases(), isEmpty);
    expect(await backups.listBackups(), hasLength(1));

    await restartApplication();
    await expectFirstLaunch();
    await _register();
    await locator<IBackupService>().restoreBackup(backup, password: _password);
    await expectAccount();
  });

  test('backups and old databases are deleted on request', () async {
    final backups = locator<IBackupService>();
    await backups.createBackup();
    final other = File(path.join(root.path, 'note-keeper-backups', 'mine.txt'));
    await other.writeAsString('not a backup');
    final old = Directory(
      '${DatabaseService.databasePath}.old_20260101_000000',
    );
    await old.create();

    await createService().deleteAccount(
      password: _password,
      deleteCopies: true,
    );
    await expectFirstLaunch();
    expect(await backups.listBackups(), isEmpty);
    expect(await old.exists(), isFalse);
    // Only backups are deleted
    expect(await other.exists(), isTrue);
  });

  test('a wrong password or a running backup changes nothing', () async {
    final service = createService();
    await expectLater(
      service.deleteAccount(password: 'Wrong123!', deleteCopies: true),
      throwsA(isA<InvalidAccountPasswordException>()),
    );
    await locator<IBackupService>().runExclusive(
      () => expectLater(
        service.deleteAccount(password: _password, deleteCopies: true),
        throwsA(isA<BackupInProgressException>()),
      ),
    );
    await expectAccount();
  });

  test('a failure brings everything back', () async {
    final key = await locator<IStorageService>().loadMasterPassword();
    final broken = _BrokenStorage();
    await broken.build();
    await expectLater(
      createService(
        storage: broken,
      ).deleteAccount(password: _password, deleteCopies: false),
      throwsA(isA<PlatformException>()),
    );
    await expectAccount();
    expect(await locator<IStorageService>().loadMasterPassword(), key);

    await restartApplication();
    await expectAccount();
  });

  test('an interrupted deletion is completed at startup', () async {
    await Hive.close();
    await locator<IDatabaseService>().beginDeletion();
    await locator.reset();
    await startApplication();

    expect(databases(), [DatabaseService.databasePath]);
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
    expect(await locator<IAccountRepository>().totalAccounts(), 0);
    await _register();
    await expectAccount();
  });
}
