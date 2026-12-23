import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/registration_data.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/app/services/security_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const _email = 'mario@example.com';
const _password = 'Password1!';

Future<void> _register({
  String email = _email,
  String password = _password,
  String masterPassword = 'Master123!',
}) => locator<IRegistrationService>().registerAccount(
  RegistrationData.empty()
    ..name = 'Mario'
    ..lastname = 'Rossi'
    ..email = email
    ..password = password
    ..passwordConfirmed = true
    ..masterPassword = masterPassword
    ..masterPasswordConfirmed = true,
);

Future<Notes?> _addSecret() => locator<INoteRepository>().createNote(
  Notes()
    ..id = ''
    ..groupsId = 'group'
    ..title = 'Pin'
    ..content = '1234'
    ..isEncrypted = true,
);

Future<String?> _readSecret() async {
  final notes = locator<INoteRepository>();
  return notes.revealContent((await notes.getAll('group')).single.id);
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory root;
  late String device;

  Future<void> startApplication() async {
    await DatabaseService.init();
    configureLocators();
    await locator.allReady();
    await locator<ISettingsService>().load();
    await locator<IBackupService>().initialize();
  }

  Future<void> stopApplication() async {
    await locator<IBackupService>().dispose();
    await Hive.close();
    await locator.reset();
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('note_keeper_backup_test');
    device = path.join(root.path, 'device_a');
    messenger.setMockMethodCallHandler(
      _pathProviderChannel,
      (_) async => device,
    );
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'settings_backup_location': root.path,
      'settings_automatic_backup': true,
    });
    await startApplication();
  });

  tearDown(() async {
    await stopApplication();
    messenger.setMockMethodCallHandler(_pathProviderChannel, null);
    await root.delete(recursive: true);
  });

  test(
    'automatic backup runs after a restart and keeps the database open',
    () async {
      expect(await locator<IBackupService>().listBackups(), isEmpty);
      await _register();
      await _addSecret();

      await stopApplication();
      await startApplication();

      final backups = await locator<IBackupService>().listBackups();
      expect(backups.single.automatic, isTrue);
      expect(await locator<IAccountRepository>().totalAccounts(), 1);
      expect(await _readSecret(), '1234');

      // Not due again before 24 hours
      await stopApplication();
      await startApplication();
      expect(await locator<IBackupService>().listBackups(), hasLength(1));
    },
  );

  test('a backup can be restored on another device', () async {
    await _register();
    await _addSecret();
    final backup = await locator<IBackupService>().createBackup();
    expect(await _readSecret(), '1234');

    await stopApplication();
    device = path.join(root.path, 'device_b');
    FlutterSecureStorage.setMockInitialValues({});
    await startApplication();
    await _register(
      email: 'other@example.com',
      password: 'Different1!',
      masterPassword: 'Another123!',
    );

    final service = locator<IBackupService>();
    await expectLater(
      service.restoreBackup(backup, password: 'Different1!'),
      throwsA(isA<InvalidBackupPasswordException>()),
    );
    final accounts = locator<IAccountRepository>();
    expect(await accounts.isAccountExists('other@example.com'), isTrue);

    await service.restoreBackup(backup, password: _password);
    expect(await accounts.isAccountExists(_email), isTrue);
    expect(await _readSecret(), '1234');

    // The restored key and salt are also used after a restart
    await stopApplication();
    await startApplication();
    expect(await _readSecret(), '1234');
    final account = await locator<IAccountService>().login(_email, _password);
    expect(account.email, _email);
  });

  test('expired backups are kept only when retention is disabled', () async {
    final old = Directory(
      path.join(root.path, 'note-keeper-backups', 'backup_old'),
    );
    await old.create(recursive: true);
    await File(path.join(old.path, 'manifest.json')).writeAsString(
      json.encode({'createdAt': DateTime(2020).toIso8601String()}),
    );
    final settings = locator<ISettingsService>();
    final service = locator<IBackupService>();

    await settings.saveSettings(
      settings.getSettings().copyWith(maxBackupDays: 0),
    );
    await service.cleanupExpiredBackups();
    expect(await old.exists(), isTrue);

    await settings.saveSettings(
      settings.getSettings().copyWith(maxBackupDays: 30),
    );
    await service.cleanupExpiredBackups();
    expect(await old.exists(), isFalse);
  });

  test('an unavailable backup folder does not stop the application', () async {
    // A file in place of the folder makes every access fail
    final blocked = File(path.join(root.path, 'blocked'));
    await blocked.writeAsString('');
    final settings = locator<ISettingsService>();
    await settings.saveSettings(
      settings.getSettings().copyWith(backupLocation: blocked.path),
    );
    await _register();
    final service = locator<IBackupService>();

    expect(await service.isLocationWritable(blocked.path), isFalse);
    await service.initialize();
    expect(await locator<IAccountRepository>().totalAccounts(), 1);

    final before = await root.list().length;
    expect(await service.isLocationWritable(root.path), isTrue);
    expect(await root.list().length, before);
  });

  test('backups created before the salt was included still work', () async {
    await _register();
    await _addSecret();
    final service = locator<IBackupService>();
    final backup = await service.createBackup();

    final storage = locator<IStorageService>();
    await File(path.join(backup.path, 'master-password.enc')).writeAsString(
      SecurityService.encryptNoteContent(
        await storage.loadMasterPassword(),
        SecurityService.sha256Hex(_password),
      ),
    );
    await File(path.join(backup.path, 'manifest.json')).writeAsString(
      json.encode({'createdAt': backup.createdAt.toIso8601String()}),
    );

    await expectLater(
      service.restoreBackup(backup, password: 'Wrong123!'),
      throwsA(isA<InvalidBackupPasswordException>()),
    );
    await service.restoreBackup(backup, password: _password);
    expect(await _readSecret(), '1234');
  });
}
