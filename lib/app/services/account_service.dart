import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/user_account.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';

abstract class IAccountService {
  /// Login with username and password
  /// You have do it just first time in order to
  Future<Account> login(String username, String password);

  /// Ends the previous session when the settings require a login at every start,
  /// or when the application was unused for longer than the automatic lock.
  /// To be called once, at application startup.
  Future<void> endSessionIfTemporary();

  /// Logout from session and remove stored temporary token from cache
  Future<AuthState> logout();

  Future<Account> fromToken(String? storedToken);

  Future<AuthState> checkSession(Account account);

  Future<AuthState> checkSessionFromStoredToken();

  Future<bool> verifyCurrentPassword(String password);

  /// Check if account is created in database, At least one account should be created in database,
  /// otherwise user should create account first
  Future<bool> isAccountExists();

  factory IAccountService.init({
    required IStorageService storageService,
    required IAccountRepository accountRepository,
  }) => AccountService(
    storageService: storageService,
    accountRepository: accountRepository,
  );
}

class AccountService implements IAccountService {
  /// Duration of a session that also ends when the application is closed
  static const _temporarySessionInHH = 24;
  final IStorageService _storageService;
  final IAccountRepository _accountRepository;

  AccountService({
    required this._storageService,
    required this._accountRepository,
  });

  /// Check if user is authenticated in session
  @override
  Future<AuthState> checkSession(Account account) async {
    return await verifyToken() && await isAccountExists()
        ? Future.syncValue(AuthState.authenticated(account))
        : Future.syncValue(AuthState.unauthenticated());
  }

  @override
  Future<Account> login(String username, String password) async {
    ISettingsService settings = locator<ISettingsService>();

    Account account = await _accountRepository.findByUsername(username);

    if (account.email.isNotEmpty) {
      String incomingDerivedKey = await _accountRepository.loadDerivedPassword(
        account.email,
      );

      String derivedKey = _storageService.deriveSignKeyFromPassword(password);

      if (derivedKey != incomingDerivedKey) {
        return Future.syncValue(Account.empty());
      }

      var maxDuration = settings.getSettings().maxDurationSessionInHH;
      var maxDurationValue = _temporarySessionInHH;
      if (maxDuration > 0) {
        maxDurationValue = maxDuration;
      }

      DateTime expireDate = DateTime.now().add(
        Duration(hours: maxDurationValue),
      );

      account.expireDate = expireDate;
      account.login = DateTime.now();

      await _storageService.storeAuthToken(
        username,
        account.name,
        "auth",
        expireDate,
        derivedKey,
      );

      return Future.syncValue(
        Account.fromUser(user: account, expiredDate: expireDate),
      );
    }

    return Future.syncValue(Account.empty());
  }

  @override
  Future<void> endSessionIfTemporary() async {
    final settings = locator<ISettingsService>().getSettings();
    if (settings.maxDurationSessionInHH == 0 ||
        await locator<IAutoLockService>().expiredWhileClosed()) {
      await logout();
    }
  }

  @override
  Future<AuthState> logout() async {
    await _storageService.removeAuthToken();
    return AuthState.unauthenticated();
  }

  Future<bool> verifyToken() async {
    final storedToken = await _storageService.loadStoredAuthToken();
    return (await fromToken(storedToken)).email.isNotEmpty;
  }

  /// Returns an empty account if the token is expired, not authentic, or its
  /// account does not exist.
  @override
  Future<Account> fromToken(String? storedToken) async {
    if (storedToken == null || storedToken.isEmpty) return Account.empty();

    final payload = JWT.tryDecode(storedToken)?.payload;
    if (payload is! Map) return Account.empty();
    final username = payload['sub'];
    final exp = payload['exp'];
    if (username is! String || exp is! int) return Account.empty();

    final expireDate = DateTime.fromMillisecondsSinceEpoch(exp);
    if (DateTime.now().isAfter(expireDate)) return Account.empty();

    final account = await _accountRepository.findByUsername(username);
    if (account.email.isEmpty) return Account.empty();

    final signKey = await _accountRepository.loadDerivedPassword(account.email);
    if (!_storageService.isAuthTokenAuthentic(storedToken, signKey)) {
      return Account.empty();
    }

    return Account.fromUser(user: account, expiredDate: expireDate)
      ..login = DateTime.now();
  }

  @override
  Future<bool> isAccountExists() async {
    var totalAccounts = await _accountRepository.totalAccounts();

    return totalAccounts > 0;
  }

  @override
  Future<AuthState> checkSessionFromStoredToken() async {
    final storedToken = await _storageService.loadStoredAuthToken();
    final account = await fromToken(storedToken);
    return account.email.isEmpty
        ? AuthState.unauthenticated()
        : AuthState.authenticated(account);
  }

  @override
  Future<bool> verifyCurrentPassword(String password) async {
    if (password.isEmpty) return false;
    final storedToken = await _storageService.loadStoredAuthToken();
    final account = await fromToken(storedToken);
    if (account.email.isEmpty) return false;
    final incomingDerivedKey = await _accountRepository.loadDerivedPassword(
      account.email,
    );
    final derivedKey = _storageService.deriveSignKeyFromPassword(password);
    return derivedKey == incomingDerivedKey;
  }
}
