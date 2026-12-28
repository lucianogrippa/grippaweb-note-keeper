// Every derivation of a key is slow on purpose
@Timeout(Duration(minutes: 2))
library;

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
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const _email = 'mario@example.com';
const _password = 'Password1!';
const _masterPassword = 'Master123!';

Future<bool> _register({String email = _email}) =>
    locator<IRegistrationService>().registerAccount(
      RegistrationData.empty()
        ..name = 'Mario'
        ..lastname = 'Rossi'
        ..email = email
        ..password = _password
        ..passwordConfirmed = true
        ..masterPassword = _masterPassword
        ..masterPasswordConfirmed = true,
    );

Future<String?> _readSecret() async {
  final notes = locator<INoteRepository>();
  return notes.revealContent((await notes.getAll('group')).single.id);
}

/// A content with the right format but with [files] chosen by the test.
Uint8List _package(Map<String, List<int>> files, String code) => utf8.encode(
  const TransferEnvelope(format: 'note-keeper-account', version: 1).seal(
    json.encode({
      'files': files.map((name, data) => MapEntry(name, base64.encode(data))),
    }),
    code,
  ),
);

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory root;
  late String device;

  /// Copy of an account with an encrypted note, created once
  late ({Uint8List content, String code}) copy;

  Future<void> startApplication() async {
    await DatabaseService.init();
    configureLocators();
    await locator.allReady();
    await locator<ISettingsService>().load();
  }

  Future<void> stopApplication() async {
    await Hive.close();
    await locator.reset();
  }

  Future<void> changeDevice() async {
    await stopApplication();
    device = path.join(root.path, 'device_b');
    FlutterSecureStorage.setMockInitialValues({});
    await startApplication();
  }

  /// Creates the account on the current device, and copies it.
  Future<({Uint8List content, String code})> copyAccount() async {
    await _register();
    await locator<INoteRepository>().createNote(
      Notes()
        ..id = ''
        ..groupsId = 'group'
        ..title = 'Pin'
        ..content = '1234'
        ..isEncrypted = true,
    );
    final result = await locator<IAccountCopyService>().encryptAccount();
    return (content: utf8.encode(result.content), code: result.code);
  }

  /// The device is as at the first launch, and the registration works.
  Future<void> expectFirstLaunch() async {
    expect(await locator<IStorageService>().isMasterPasswordExists(), isFalse);
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);
    expect(await _register(email: 'new@example.com'), isTrue);
  }

  /// Starts from a new device, without an account.
  Future<void> prepareDevice() async {
    root = await Directory.systemTemp.createTemp('note_keeper_copy_test');
    device = path.join(root.path, 'device');
    messenger.setMockMethodCallHandler(
      _pathProviderChannel,
      (_) async => device,
    );
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await startApplication();
  }

  Future<void> removeDevice() async {
    await stopApplication();
    messenger.setMockMethodCallHandler(_pathProviderChannel, null);
    await root.delete(recursive: true);
  }

  setUpAll(() async {
    await prepareDevice();
    copy = await copyAccount();
    // The first device continues to work and has no new backup
    expect(await _readSecret(), '1234');
    expect(await locator<IBackupService>().listBackups(), isEmpty);
    await removeDevice();
  });

  setUp(prepareDevice);

  tearDown(removeDevice);

  test('the account works on another device, also after a restart', () async {
    await locator<IAccountCopyService>().installAccount(
      copy.content,
      code: copy.code.toLowerCase(),
      password: _password,
    );
    expect(await _readSecret(), '1234');
    // The session is not copied
    expect(await locator<IStorageService>().loadStoredAuthToken(), isEmpty);

    await stopApplication();
    await startApplication();
    expect(await _readSecret(), '1234');
    final account = await locator<IAccountService>().login(_email, _password);
    expect(account.email, _email);
  });

  test('the same master password recovers the copied account', () async {
    await locator<IAccountCopyService>().installAccount(
      copy.content,
      code: copy.code,
      password: _password,
    );
    await locator<IStorageService>().removeMasterPassword();
    await stopApplication();
    await startApplication();
    expect(await locator<IRecoveryService>().isNeeded(), isTrue);
    expect(await locator<IRecoveryService>().recover(_masterPassword), isTrue);
    expect(await _readSecret(), '1234');
  });

  test('the file contains neither texts nor keys', () async {
    await _register();
    final result = await locator<IAccountCopyService>().exportAccount(
      directory: root.path,
    );
    expect(result.path, endsWith('.nkaccount'));
    final text = await File(result.path).readAsString();
    for (final secret in [
      result.code,
      _email,
      await locator<IStorageService>().loadMasterPassword(),
    ]) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('a wrong code or password leaves the device as it was', () async {
    final service = locator<IAccountCopyService>();
    await expectLater(
      service.installAccount(
        copy.content,
        code: TransferEnvelope.generateCode(),
        password: _password,
      ),
      throwsA(isA<InvalidTransferCodeException>()),
    );
    await expectLater(
      service.installAccount(
        copy.content,
        code: copy.code,
        password: 'Wrong123!',
      ),
      throwsA(isA<InvalidBackupPasswordException>()),
    );
    await expectFirstLaunch();
  });

  test('an existing account is never replaced', () async {
    await _register(email: 'other@example.com');
    await expectLater(
      locator<IAccountCopyService>().installAccount(
        copy.content,
        code: copy.code,
        password: _password,
      ),
      throwsA(isA<AccountAlreadyExistsException>()),
    );
    final accounts = locator<IAccountRepository>();
    expect(await accounts.isAccountExists('other@example.com'), isTrue);
    expect(await accounts.totalAccounts(), 1);
  });

  test('a damaged database is refused', () async {
    await _register();
    final snapshot = await Directory(path.join(root.path, 'snapshot')).create();
    await locator<IBackupService>().writeSnapshot(snapshot.path);
    final files = {
      for (final name in ['manifest.json', 'master-password.enc'])
        name: await File(path.join(snapshot.path, name)).readAsBytes(),
      'user_profile.hive': List.filled(200, 7),
    };
    await changeDevice();
    await expectLater(
      locator<IAccountCopyService>().installAccount(
        _package(files, 'CODE'),
        code: 'CODE',
        password: _password,
      ),
      throwsA(anything),
    );
    await expectFirstLaunch();
  });

  test('a failure while saving is undone', () async {
    final backups = BackupService(
      storageService: locator<IStorageService>(),
      databaseService: locator<IDatabaseService>(),
      settingsService: locator<ISettingsService>(),
      accountRepository: locator<IAccountRepository>(),
      openDatabase: () async => throw const FileSystemException('Full'),
    );
    await expectLater(
      AccountCopyService(
        backupService: backups,
      ).installAccount(copy.content, code: copy.code, password: _password),
      throwsA(isA<FileSystemException>()),
    );
    await expectFirstLaunch();
  });

  test('a copy interrupted after saving the key can be repeated', () async {
    await locator<IStorageService>().restoreMasterPassword('interrupted');
    await stopApplication();
    await startApplication();
    expect(await locator<IRecoveryService>().isNeeded(), isFalse);

    await locator<IAccountCopyService>().installAccount(
      copy.content,
      code: copy.code,
      password: _password,
    );
    expect(await _readSecret(), '1234');
  });
}
