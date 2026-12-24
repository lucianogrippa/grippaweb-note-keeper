import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/settings.dart';
import 'package:note_keeper/app/domain/user_account.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auto_lock_service_test.dart' show FakeAutoLock;

const _email = 'mario@example.com';
const _password = 'Password1!';

/// Real token handling, without the slow Argon2 derivation.
class FastStorage extends StorageService {
  @override
  String deriveSignKeyFromPassword(String password) => 'hash:$password';
}

class SingleAccount implements IAccountRepository {
  @override
  Future<Account> findByUsername(String username) async => username == _email
      ? Account(
          DateTime.now(),
          DateTime.now(),
          id: 'user',
          name: 'Mario',
          lastname: 'Rossi',
          email: _email,
        )
      : Account.empty();

  @override
  Future<String> loadDerivedPassword(String username) async =>
      'hash:$_password';

  @override
  Future<int> totalAccounts() async => 1;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SettingsService settings;
  late FastStorage storage;
  late AccountService service;
  late FakeAutoLock autoLock;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    settings = SettingsService();
    await settings.load();
    locator.registerSingleton<ISettingsService>(settings);
    autoLock = FakeAutoLock();
    locator.registerSingleton<IAutoLockService>(autoLock);
    storage = FastStorage();
    await storage.build();
    service = AccountService(
      storageService: storage,
      accountRepository: SingleAccount(),
    );
  });

  tearDown(() async => locator.reset());

  Future<void> setSessionHours(int hours) => settings.saveSettings(
    Settings.defaults().copyWith(maxDurationSessionInHH: hours),
  );

  /// Checks that a new session expires after [hours].
  Future<void> expectSessionLasts(int hours) async {
    final before = DateTime.now().add(Duration(hours: hours));
    final account = await service.login(_email, _password);
    final after = DateTime.now().add(Duration(hours: hours));
    expect(account.expireDate.isBefore(before), isFalse);
    expect(account.expireDate.isAfter(after), isFalse);
  }

  test('a session lasts 30 days by default', () async {
    await expectSessionLasts(30 * 24);
  });

  test('a session lasts as long as the settings require', () async {
    await setSessionHours(8);
    await expectSessionLasts(8);
  });

  test('a wrong password does not create a session', () async {
    final account = await service.login(_email, 'Wrong123!');
    expect(account.email, isEmpty);
    expect(await storage.loadStoredAuthToken(), isEmpty);
  });

  test('a session with a duration survives a restart', () async {
    await service.login(_email, _password);
    await service.endSessionIfTemporary();
    final state = await service.checkSessionFromStoredToken();
    expect(state.account.id, 'user');
  });

  test('a session ends if the application was closed for too long', () async {
    await service.login(_email, _password);
    autoLock.expired = true;
    await service.endSessionIfTemporary();
    expect(await storage.loadStoredAuthToken(), isEmpty);
  });

  test('a session without a duration ends at the next start', () async {
    await setSessionHours(0);
    await service.login(_email, _password);
    expect(await service.verifyToken(), isTrue);

    await service.endSessionIfTemporary();
    expect(await storage.loadStoredAuthToken(), isEmpty);
    expect(await service.verifyToken(), isFalse);
  });

  test(
    'a token that is not signed with the password hash is rejected',
    () async {
      await storage.storeAuthToken(
        _email,
        'Mario',
        'auth',
        DateTime.now().add(const Duration(days: 1)),
        'hash:Wrong123!',
      );
      final state = await service.checkSessionFromStoredToken();
      expect(state.status, AuthStatus.unauthenticated);
    },
  );

  test('a token with a changed expiry date is rejected', () async {
    await service.login(_email, _password);
    final token = await storage.loadStoredAuthToken();
    expect((await service.fromToken(token)).email, _email);

    final parts = token.split('.');
    final payload =
        json.decode(
              utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
            )
            as Map<String, dynamic>;
    payload['exp'] = (payload['exp'] as int) + 1000;
    parts[1] = base64Url
        .encode(utf8.encode(json.encode(payload)))
        .replaceAll('=', '');
    expect((await service.fromToken(parts.join('.'))).email, isEmpty);
    expect((await service.fromToken('not a token')).email, isEmpty);
  });

  test('an expired token is rejected', () async {
    await storage.storeAuthToken(
      _email,
      'Mario',
      'auth',
      DateTime.now().subtract(const Duration(seconds: 1)),
      'hash:$_password',
    );
    expect(await service.verifyToken(), isFalse);
  });
}
