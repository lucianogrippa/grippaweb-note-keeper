import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:note_keeper/app/domain/storage_state.dart';
import 'package:note_keeper/app/services/security_service.dart';

abstract class IStorageService {
  // ignore: unused_field
  late SecurityService _securityService;

  FutureOr<StorageState> build();

  /// False if the system did not give access to the secure storage: nothing
  /// is known about its content, which must not be considered empty.
  bool get isAvailable;

  /// Android protects the secure storage with the screen lock: without one,
  /// it can refuse to create the key. Always true on the other platforms.
  Future<bool> hasScreenLock();

  /// Deletes everything, including a key of the system that no longer works.
  Future<void> reset();

  Future<String> loadSaltKey();

  Future<String> loadStoredAuthToken();

  Future<String> loadMasterPassword();

  Future<bool> isMasterPasswordExists();

  Future<void> storeMasterPassword(String password);

  Future<void> storeAuthToken(
    String username,
    String name,
    String scope,
    DateTime expirationTime,
    String signKey,
  );

  /// Whether [token] was created by [storeAuthToken] with the same [signKey]
  /// and has not been changed since
  bool isAuthTokenAuthentic(String token, String signKey);

  String deriveSignKeyFromPassword(String password);

  Future<void> removeAuthToken();

  String deriveSignKeyFromHashedPassword(String hashedPassword);

  Future<void> removeMasterPassword();

  Future<void> restoreMasterPassword(String password);

  /// Replaces the salt, so that the password hashes in a restored database match
  Future<void> restoreSaltKey(String salt);

  StorageState state();
}

class StorageService implements IStorageService {
  @override
  late SecurityService _securityService;

  static const _androidOptions = AndroidOptions.biometric(
    biometricPromptTitle: 'Secure Note keeper',
    requireBiometricsPerOperation: false,
    // The default can delete the key of the database after an error, or crash
    // the application when Android has invalidated its own key
    resetOnError: false,
  );

  final _storage = const FlutterSecureStorage(
    webOptions: WebOptions(dbName: 'note_keeper_storage_db'),
    aOptions: _androidOptions,
    lOptions: LinuxOptions.defaultOptions,
    // The data protection keychain would need a provisioning profile
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  static const _recoveryChannel = MethodChannel(
    'com.grippaweb.note_keeper/storage',
  );

  bool _available = false;

  @override
  bool get isAvailable => _available;

  StorageState _state = StorageState();

  @override
  StorageState state() => _state;

  /// Does not ask the user again if the storage was not available at startup.
  Future<String?> _read(String key) async =>
      _available ? await _storage.read(key: key) : null;

  @override
  Future<bool> hasScreenLock() async =>
      !Platform.isAndroid ||
      (await _recoveryChannel.invokeMethod<bool>('hasScreenLock') ?? true);

  @override
  Future<void> reset() async {
    if (!_available && Platform.isAndroid) {
      // While the storage works this would leave the library with an old key
      await _recoveryChannel.invokeMethod<void>('reset');
    } else {
      await _storage.deleteAll();
    }
    await build();
    if (!_available) throw StateError('Secure storage not available');
  }

  @override
  Future<String> loadSaltKey() async {
    return await _read(_saltKey) ?? '';
  }

  @override
  Future<bool> isMasterPasswordExists() async {
    final masterPassword = await _read(_masterPwdKey);
    return masterPassword != null && masterPassword.isNotEmpty;
  }

  static const String _authTokenKey =
      '0aab846a443ddcfe7655696b97d3d5bfc0fb3e98';

  static const String _saltKey = 'bb803d641700e7650059573004929cd1d2dd4e7a';

  static const String _masterPwdKey =
      'c3f0e1b8d5a4e7f9b2c1d3a4e5f6b7c8d9e0f1a2';

  @override
  /// Build Storage Service with its dependencies and initial state
  FutureOr<StorageState> build() async {
    /// read salt value from secure storage
    final String saltValue;
    try {
      saltValue = await _storage.read(key: _saltKey) ?? '';
      _available = true;
    } on PlatformException catch (error) {
      debugPrint('Secure storage not available: ${error.code}');
      _available = false;
      _securityService = SecurityService.initV13Salt();
      return _state = StorageState()
        ..hasAuthToken = false
        ..storedToken = '';
    }

    // if salt value is empty, generate a new salt and store it in secure storage,
    // otherwise use the existing salt value
    _securityService = saltValue.isEmpty
        ? SecurityService.initV13Salt()
        : SecurityService.initV13FixedSalt(saltValue);

    if (saltValue.isEmpty) {
      // store the generated salt value in secure storage
      await _storage.write(key: _saltKey, value: _securityService.currentSalt);
    }

    // load auth token
    final authToken = await loadStoredAuthToken();

    _state = StorageState()..hasAuthToken = authToken.isNotEmpty;

    return _state;
  }

  /// Load Stored Auth Token from secure storage
  @override
  Future<String> loadStoredAuthToken() async {
    _state.storedToken = await _read(_authTokenKey) ?? '';
    _state.hasAuthToken = _state.storedToken!.isNotEmpty;
    return _state.storedToken!;
  }

  @override
  String deriveSignKeyFromPassword(String password) {
    var hexPassword = SecurityService.sha256Hex(password);

    var derivedKey = _securityService.deriveKey(hexPassword);
    return derivedKey;
  }

  /// Store Auth Token in secure storage
  @override
  Future<void> storeAuthToken(
    String username,
    String name,
    String scope,
    DateTime expirationTime,
    String signKey,
  ) async {
    final jwt = JWT({
      'sub': username,
      'name': name,
      'scope': scope,
      'exp': expirationTime.millisecondsSinceEpoch,
    });

    final token = jwt.sign(
      _tokenSecret(username, expirationTime.millisecondsSinceEpoch, signKey),
    );

    await _storage.write(key: _authTokenKey, value: token);
  }

  static SecretKey _tokenSecret(Object? username, Object? exp, String signKey) =>
      SecretKey('$username|$exp|$signKey');

  @override
  bool isAuthTokenAuthentic(String token, String signKey) {
    final payload = JWT.tryDecode(token)?.payload;
    if (payload is! Map || signKey.isEmpty) return false;
    final verified = JWT.tryVerify(
      token,
      _tokenSecret(payload['sub'], payload['exp'], signKey),
      // 'exp' is in milliseconds, while the library expects seconds
      checkExpiresIn: false,
    );
    return verified != null;
  }

  @override
  Future<String> loadMasterPassword() async {
    return await _read(_masterPwdKey) ?? '';
  }

  @override
  Future<void> storeMasterPassword(String password) async {
    var hexPassword = SecurityService.sha256Hex(password);

    var derivedKey = _securityService.deriveKey(hexPassword);

    await _storage.write(key: _masterPwdKey, value: derivedKey);
  }

  @override
  Future<void> removeAuthToken() async {
    await _storage.delete(key: _authTokenKey);
  }

  @override
  String deriveSignKeyFromHashedPassword(String hashedPassword) {
    var derivedKey = _securityService.deriveKey(hashedPassword);

    return derivedKey;
  }

  @override
  Future<void> removeMasterPassword() {
    return _storage.delete(key: _masterPwdKey);
  }

  @override
  Future<void> restoreMasterPassword(String password) async {
    await _storage.write(key: _masterPwdKey, value: password);
  }

  @override
  Future<void> restoreSaltKey(String salt) async {
    await _storage.write(key: _saltKey, value: salt);
    _securityService = SecurityService.initV13FixedSalt(salt);
  }
}
