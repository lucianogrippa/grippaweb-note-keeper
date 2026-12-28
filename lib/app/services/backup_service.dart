import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:intl/intl.dart';
import 'package:note_keeper/app/domain/global_containts.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/security_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class BackupEntry {
  BackupEntry({
    required this.createdAt,
    required this.path,
    required this.automatic,
    required this.archiveName,
  });

  final DateTime createdAt;
  final String path;
  final bool automatic;
  final String archiveName;
}

/// The password does not match the account stored in the backup.
class InvalidBackupPasswordException implements Exception {
  const InvalidBackupPasswordException();
}

/// Backup and restore cannot run at the same time.
class BackupInProgressException implements Exception {
  const BackupInProgressException();
}

/// The device already has an account, which must not be replaced.
class AccountAlreadyExistsException implements Exception {
  const AccountAlreadyExistsException();
}

abstract class IBackupService {
  Future<void> initialize();

  /// Copies the database, which stays usable afterwards. The user password is
  /// required to restore the backup.
  Future<BackupEntry> createBackup({bool automatic = false});
  Future<List<BackupEntry>> listBackups();

  /// Replaces the current database, account included. [password] is the one of
  /// the account stored in the backup.
  Future<void> restoreBackup(BackupEntry backup, {required String password});
  Future<void> deleteBackup(BackupEntry backup);

  /// Deletes every backup in the current folder.
  Future<void> deleteAllBackups();

  /// Runs [operation] while no backup or restore can start. Throws
  /// [BackupInProgressException] if one is already running.
  Future<T> runExclusive<T>(Future<T> Function() operation);

  /// Writes the content of a backup in [directory], outside the history.
  Future<void> writeSnapshot(String directory);

  /// Installs the snapshot in [directory] on a device without an account.
  /// [password] is the one of the account in the snapshot.
  Future<void> installSnapshot(String directory, {required String password});

  /// Whether backups can be written in [location]: the system can deny access
  /// even to a folder chosen by the user.
  Future<bool> isLocationWritable(String location);
  Future<void> cleanupExpiredBackups();
  Future<void> dispose();
}

class BackupService implements IBackupService {
  BackupService({
    required this._storageService,
    required this._databaseService,
    required this._settingsService,
    required this._accountRepository,
    required this._openDatabase,
  });

  static const _masterPasswordFile = 'master-password.enc';
  static const _legacyMasterPasswordFile = 'master-password.txt';
  static const _manifestFile = 'manifest.json';

  /// Values stored in the manifest, never shown to the user: do not translate
  static const _automaticMode = 'Automatico';
  static const _manualMode = 'Manuale';

  final IStorageService _storageService;
  final IDatabaseService _databaseService;
  final ISettingsService _settingsService;
  final IAccountRepository _accountRepository;

  /// Opens every repository again after the boxes have been closed
  final Future<void> Function() _openDatabase;
  Timer? _timer;
  bool _running = false;

  Future<String> get _rootPath async {
    final configuredLocation = _settingsService
        .getSettings()
        .backupLocation
        .trim();
    if (configuredLocation.isNotEmpty) {
      return path.join(configuredLocation, 'note-keeper-backups');
    }
    final directory = await getApplicationDocumentsDirectory();
    return path.join(directory.path, appNoteKeeperFolderName, 'backups');
  }

  @override
  Future<void> initialize() async {
    try {
      await cleanupExpiredBackups();
    } catch (error) {
      // The folder may be unavailable: the application must start anyway
      debugPrint('Backup cleanup failed: $error');
    }
    await _tryAutomaticBackup();
    _timer ??= Timer.periodic(
      const Duration(hours: 1),
      (_) => _tryAutomaticBackup(),
    );
  }

  Future<void> _tryAutomaticBackup() async {
    try {
      await _runAutomaticBackupIfDue();
    } catch (error) {
      debugPrint('Automatic backup failed: $error');
    }
  }

  @override
  Future<bool> isLocationWritable(String location) async {
    try {
      final probe = await Directory(location).createTemp('.note-keeper-');
      try {
        await File(path.join(probe.path, 'probe')).writeAsString('');
      } finally {
        await probe.delete(recursive: true);
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _runAutomaticBackupIfDue() async {
    final settings = _settingsService.getSettings();
    if (!settings.automaticBackupEnabled || _running) return;
    // Nothing to back up before the registration
    if (!await _storageService.isMasterPasswordExists()) return;

    final prefs = await _loadPreferences();
    final last = prefs['lastAutomaticBackup'];
    final now = DateTime.now();
    if (last is String) {
      final lastDate = DateTime.tryParse(last);
      if (lastDate != null &&
          now.difference(lastDate) < const Duration(hours: 24)) {
        return;
      }
    }

    await createBackup(automatic: true);
    prefs['lastAutomaticBackup'] = now.toIso8601String();
    await _savePreferences(prefs);
  }

  Future<Map<String, dynamic>> _loadPreferences() async {
    final file = await _metadataFile;
    if (!await file.exists()) return {};
    try {
      return json.decode(await file.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _savePreferences(Map<String, dynamic> value) async {
    final file = await _metadataFile;
    await file.parent.create(recursive: true);
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(value));
  }

  Future<File> get _metadataFile async {
    final root = await _rootPath;
    return File(path.join(root, 'metadata.json'));
  }

  /// Backup and restore both close the boxes, so they must never overlap.
  @override
  Future<T> runExclusive<T>(Future<T> Function() operation) async {
    if (_running) throw const BackupInProgressException();
    _running = true;
    try {
      return await operation();
    } finally {
      _running = false;
    }
  }

  /// Runs [operation] on the closed database files, then opens them again.
  Future<void> _withClosedDatabase(Future<void> Function() operation) async {
    try {
      await Hive.close();
      await operation();
    } finally {
      await _openDatabase();
    }
  }

  @override
  Future<BackupEntry> createBackup({bool automatic = false}) =>
      runExclusive(() => _createBackup(automatic));

  Future<BackupEntry> _createBackup(bool automatic) async {
    final root = await _rootPath;
    final now = DateTime.now();
    final backupFolderName =
        'backup_${DateFormat('yyyyMMdd_HHmmss').format(now)}';
    final backupDirectory = Directory(path.join(root, backupFolderName));
    if (await backupDirectory.exists()) {
      throw StateError('Backup already exists');
    }
    await backupDirectory.create(recursive: true);

    try {
      await _writeSnapshot(backupDirectory, now, automatic: automatic);
    } catch (_) {
      // Do not list an incomplete backup in the history
      await backupDirectory.delete(recursive: true);
      rethrow;
    }

    await cleanupExpiredBackups();

    return BackupEntry(
      createdAt: now,
      path: backupDirectory.path,
      automatic: automatic,
      archiveName: backupFolderName,
    );
  }

  @override
  Future<void> writeSnapshot(String directory) => runExclusive(
    () =>
        _writeSnapshot(Directory(directory), DateTime.now(), automatic: false),
  );

  Future<void> _writeSnapshot(
    Directory directory,
    DateTime createdAt, {
    required bool automatic,
  }) async {
    final passwordHash = await _accountRepository.loadAccountPasswordHash();
    if (passwordHash.isEmpty) throw StateError('Account not found');
    final masterPassword = await _storageService.loadMasterPassword();
    final salt = await _storageService.loadSaltKey();

    await _withClosedDatabase(
      () => _copyDirectory(Directory(DatabaseService.databasePath), directory),
    );
    await File(path.join(directory.path, _masterPasswordFile)).writeAsString(
      SecurityService.encryptNoteContent(masterPassword, passwordHash),
    );
    await File(path.join(directory.path, _manifestFile)).writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'createdAt': createdAt.toIso8601String(),
        'database': 'hive',
        'mode': automatic ? _automaticMode : _manualMode,
        // Not a secret: needed to derive the same hash on another device
        'salt': salt,
      }),
    );
  }

  @override
  Future<List<BackupEntry>> listBackups() async {
    final root = await _rootPath;
    final directory = Directory(root);
    if (!await directory.exists()) return [];

    final entries = <BackupEntry>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! Directory) continue;
      if (!path.basename(entity.path).startsWith('backup_')) continue;

      final marker = File(path.join(entity.path, _manifestFile));
      DateTime? createdAt;
      var automatic = false;
      if (await marker.exists()) {
        try {
          final manifest = json.decode(await marker.readAsString());
          createdAt = DateTime.tryParse(manifest['createdAt'] as String);
          automatic = manifest['mode'] == _automaticMode;
        } catch (_) {}
      }
      createdAt ??= await entity.stat().then((stat) => stat.modified);
      final effectiveCreatedAt = createdAt;
      if (effectiveCreatedAt == null) continue;

      entries.add(
        BackupEntry(
          createdAt: effectiveCreatedAt,
          path: entity.path,
          automatic: automatic,
          archiveName: path.basename(entity.path),
        ),
      );
    }

    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  @override
  Future<void> restoreBackup(BackupEntry backup, {required String password}) =>
      runExclusive(() => _restoreBackup(backup, password));

  Future<void> _restoreBackup(BackupEntry backup, String password) async {
    final backupDirectory = Directory(backup.path);
    if (!await backupDirectory.exists()) {
      throw StateError('Backup not found');
    }

    final salt = await _loadBackupSalt(backup.path);
    final masterPassword = await _loadBackupMasterPassword(
      backup.path,
      password,
      salt,
    );

    await _withStagedCopy(
      backupDirectory,
      salt ?? await _storageService.loadSaltKey(),
      (staging) => _withClosedDatabase(
        () => _replaceDatabase(staging, masterPassword, salt),
      ),
    );
  }

  @override
  Future<void> installSnapshot(String directory, {required String password}) =>
      runExclusive(() => _installSnapshot(directory, password));

  Future<void> _installSnapshot(String directory, String password) async {
    // Its content is unknown: there could already be an account
    if (!_storageService.isAvailable) {
      throw StateError('Secure storage not available');
    }
    // Without a master password the boxes are closed and cannot be queried
    if (await _storageService.isMasterPasswordExists() &&
        await _accountRepository.totalAccounts() > 0) {
      throw const AccountAlreadyExistsException();
    }

    final salt = await _loadBackupSalt(directory);
    if (salt == null) throw StateError('Snapshot without salt');
    final masterPassword = await _loadBackupMasterPassword(
      directory,
      password,
      salt,
    );
    await _withStagedCopy(
      Directory(directory),
      salt,
      (staging) => _installDatabase(staging, masterPassword, salt),
    );
  }

  /// Saves the key and the database, or returns to the first launch.
  Future<void> _installDatabase(
    String directory,
    String masterPassword,
    String salt,
  ) async {
    final previousMasterPassword = await _storageService.loadMasterPassword();
    final previousSalt = await _storageService.loadSaltKey();
    var installed = false;
    await Hive.close();
    try {
      if (!await _databaseService.opensWith(
        masterPassword,
        directory: directory,
      )) {
        throw StateError('Snapshot damaged');
      }
      // The key comes first: after an interruption there is a key without an
      // account, so the registration is shown again and nothing is locked
      await _storageService.restoreSaltKey(salt);
      await _storageService.restoreMasterPassword(masterPassword);
      await _databaseService.installFrom(directory);
      installed = true;
      await _openDatabase();
    } catch (_) {
      if (installed) await _databaseService.deleteDatabase();
      await _storageService.restoreSaltKey(previousSalt);
      if (previousMasterPassword.isEmpty) {
        await _storageService.removeMasterPassword();
      } else {
        await _storageService.restoreMasterPassword(previousMasterPassword);
        await _openDatabase();
      }
      rethrow;
    }
  }

  /// Runs [operation] on a copy of [source] without the files of the backup.
  /// Everything that can fail easily, such as the copy, happens before the
  /// current database is touched.
  Future<void> _withStagedCopy(
    Directory source,
    String salt,
    Future<void> Function(String staging) operation,
  ) async {
    final staging = Directory('${DatabaseService.databasePath}.restoring');
    if (await staging.exists()) await staging.delete(recursive: true);
    try {
      await _copyDirectory(source, staging);
      for (final name in [
        _masterPasswordFile,
        _legacyMasterPasswordFile,
        _manifestFile,
      ]) {
        final file = File(path.join(staging.path, name));
        if (await file.exists()) await file.delete();
      }
      await _databaseService.saveSalt(salt, directory: staging.path);
      await operation(staging.path);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// Replaces the database and its key together, or neither of them.
  Future<void> _replaceDatabase(
    String directory,
    String masterPassword,
    String? salt,
  ) async {
    if (!await _databaseService.opensWith(
      masterPassword,
      directory: directory,
    )) {
      throw StateError('Backup damaged');
    }
    final previousMasterPassword = await _storageService.loadMasterPassword();
    final previousSalt = await _storageService.loadSaltKey();
    try {
      await _databaseService.replaceWith(directory);
      if (salt != null) await _storageService.restoreSaltKey(salt);
      // Last: after an interruption it tells which database to keep
      await _storageService.restoreMasterPassword(masterPassword);
    } catch (_) {
      await _databaseService.undoReplacement();
      await _storageService.restoreSaltKey(previousSalt);
      await _storageService.restoreMasterPassword(previousMasterPassword);
      rethrow;
    }
    await _databaseService.confirmReplacement();
  }

  /// Returns null for backups created before the salt was included.
  Future<String?> _loadBackupSalt(String directory) async {
    final manifestFile = File(path.join(directory, _manifestFile));
    if (!await manifestFile.exists()) return null;
    final manifest = json.decode(await manifestFile.readAsString());
    final salt = manifest is Map ? manifest['salt'] : null;
    return salt is String && salt.isNotEmpty ? salt : null;
  }

  Future<String> _loadBackupMasterPassword(
    String directory,
    String password,
    String? salt,
  ) async {
    final hashedPassword = SecurityService.sha256Hex(password);

    final encryptedFile = File(path.join(directory, _masterPasswordFile));
    if (await encryptedFile.exists()) {
      final secret = salt == null
          ? hashedPassword
          : SecurityService.initV13FixedSalt(salt).deriveKey(hashedPassword);
      final masterPassword = SecurityService.decryptNoteContent(
        await encryptedFile.readAsString(),
        secret,
      );
      if (masterPassword == null) {
        throw const InvalidBackupPasswordException();
      }
      return masterPassword;
    }

    final legacyFile = File(path.join(directory, _legacyMasterPasswordFile));
    if (await legacyFile.exists()) {
      // Plain text: nothing to decrypt, so check the current account instead
      if (_storageService.deriveSignKeyFromPassword(password) !=
          await _accountRepository.loadAccountPasswordHash()) {
        throw const InvalidBackupPasswordException();
      }
      return legacyFile.readAsString();
    }

    throw StateError('Backup master password not found');
  }

  @override
  Future<void> deleteBackup(BackupEntry backup) async {
    final directory = Directory(backup.path);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  @override
  Future<void> deleteAllBackups() async {
    for (final backup in await listBackups()) {
      await deleteBackup(backup);
    }
  }

  @override
  Future<void> cleanupExpiredBackups() async {
    final settings = _settingsService.getSettings();
    if (settings.maxBackupDays == 0) return;
    final backups = await listBackups();
    final cutoff = DateTime.now().subtract(
      Duration(days: settings.maxBackupDays),
    );
    for (final backup in backups) {
      if (backup.createdAt.isBefore(cutoff)) {
        await Directory(backup.path).delete(recursive: true);
      }
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(followLinks: false)) {
      final newPath = path.join(destination.path, path.basename(entity.path));
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(newPath));
      } else if (entity is File) {
        await entity.copy(newPath);
      }
    }
  }
}
