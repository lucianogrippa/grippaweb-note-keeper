import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/security_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';

/// Android needs a screen lock to protect the key.
class ScreenLockRequiredException implements Exception {
  const ScreenLockRequiredException();
}

/// Gives access again to a database whose key cannot be read, for example
/// after the screen lock of an Android device has been removed.
abstract class IRecoveryService {
  /// Whether there is a database, or there could be one, without its key. The
  /// registration must not start, as it would replace the database.
  Future<bool> isNeeded();

  /// Whether the user must first set a screen lock on the device.
  Future<bool> needsScreenLock();

  /// Whether the key can be calculated again from the master password.
  Future<bool> canRecover();

  /// Reads the secure storage again: the user may have cancelled the request
  /// of the system, or the keyring was locked. Returns whether it succeeded.
  Future<bool> retry();

  /// Returns false if [masterPassword] does not open the database.
  Future<bool> recover(String masterPassword);

  /// Keeps the database in another folder and returns to the first launch.
  Future<void> startOver();
}

class RecoveryService implements IRecoveryService {
  RecoveryService({
    required this._storageService,
    required this._databaseService,
    required this._accountService,
    required this._openDatabase,
  });

  final IStorageService _storageService;
  final IDatabaseService _databaseService;
  final IAccountService _accountService;
  final Future<void> Function() _openDatabase;

  @override
  Future<bool> isNeeded() async {
    if (!_storageService.isAvailable) return true;
    return !await _storageService.isMasterPasswordExists() &&
        await _databaseService.hasStoredAccount();
  }

  @override
  Future<bool> needsScreenLock() async =>
      !_storageService.isAvailable && !await _storageService.hasScreenLock();

  @override
  Future<bool> canRecover() async =>
      await _databaseService.hasStoredAccount() &&
      await _databaseService.loadSalt() != null;

  @override
  Future<bool> retry() async {
    await _storageService.build();
    if (!_storageService.isAvailable) {
      // With a database, only the master password can replace the key
      if (await _databaseService.hasStoredAccount() ||
          await needsScreenLock()) {
        return false;
      }
      // First launch: a key created before the screen lock is of no use
      await _storageService.reset();
    }
    await _databaseService.prepare();
    if (await isNeeded()) return false;
    if (await _storageService.isMasterPasswordExists()) {
      await _openDatabase();
      await _accountService.endSessionIfTemporary();
    }
    return true;
  }

  @override
  Future<bool> recover(String masterPassword) async {
    final salt = await _databaseService.loadSalt();
    if (salt == null) throw StateError('Salt not found');
    if (await needsScreenLock()) throw const ScreenLockRequiredException();
    final key = SecurityService.initV13FixedSalt(
      salt,
    ).deriveKey(SecurityService.sha256Hex(masterPassword));
    if (!await _databaseService.opensWith(key)) return false;

    await _storageService.reset();
    await _storageService.restoreSaltKey(salt);
    await _storageService.restoreMasterPassword(key);
    await _openDatabase();
    return true;
  }

  @override
  Future<void> startOver() async {
    if (await needsScreenLock()) throw const ScreenLockRequiredException();
    // First, so that a failure leaves the database where it is
    await _storageService.reset();
    await _databaseService.setAsideDatabase();
  }
}
