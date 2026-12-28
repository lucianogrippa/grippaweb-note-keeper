import 'package:hive_ce/hive.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';

/// The password is not the one of the current account.
class InvalidAccountPasswordException implements Exception {
  const InvalidAccountPasswordException();
}

/// Deletes the account from this device and returns to the first launch.
abstract class IAccountDeletionService {
  /// Deletes profile, notes, database key, salt and session. The settings of
  /// the application stay.
  ///
  /// With [deleteCopies] also the backups in the current folder and the old
  /// databases set aside. They go first: if it fails, the account stays.
  Future<void> deleteAccount({
    required String password,
    required bool deleteCopies,
  });
}

class AccountDeletionService implements IAccountDeletionService {
  AccountDeletionService({
    required this._accountService,
    required this._backupService,
    required this._databaseService,
    required this._storageService,
    required this._openDatabase,
  });

  final IAccountService _accountService;
  final IBackupService _backupService;
  final IDatabaseService _databaseService;
  final IStorageService _storageService;
  final Future<void> Function() _openDatabase;

  @override
  Future<void> deleteAccount({
    required String password,
    required bool deleteCopies,
  }) => _backupService.runExclusive(() async {
    if (!await _accountService.verifyCurrentPassword(password)) {
      throw const InvalidAccountPasswordException();
    }
    if (deleteCopies) {
      await _backupService.deleteAllBackups();
      await _databaseService.deleteSetAsideDatabases();
    }
    await _deleteDatabase();
  });

  /// Deletes the database and its key together, or neither of them.
  Future<void> _deleteDatabase() async {
    final masterPassword = await _storageService.loadMasterPassword();
    final salt = await _storageService.loadSaltKey();
    try {
      await Hive.close();
      await _databaseService.beginDeletion();
      await _storageService.reset();
    } catch (_) {
      await _databaseService.undoDeletion();
      await _storageService.restoreSaltKey(salt);
      await _storageService.restoreMasterPassword(masterPassword);
      await _openDatabase();
      rethrow;
    }
    await _databaseService.confirmDeletion();
  }
}
