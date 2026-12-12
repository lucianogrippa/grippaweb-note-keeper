import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:hive_ce/hive.dart';
import 'package:intl/intl.dart';
import 'package:note_keeper/app/domain/global_containts.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/security_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class BackupEntry {
  BackupEntry({
    required this.name,
    required this.createdAt,
    required this.path,
    required this.mode,
    required this.archiveName,
  });

  final String name;
  final DateTime createdAt;
  final String path;
  final String mode;
  final String archiveName;
}

abstract class IBackupService {
  Future<void> initialize();
  Future<BackupEntry> createBackup({String? password, bool automatic = false});
  Future<List<BackupEntry>> listBackups();
  Future<void> restoreBackup(BackupEntry backup, {required String password});
  Future<void> deleteBackup(BackupEntry backup);
  Future<void> cleanupExpiredBackups();
  Future<void> dispose();
}

class BackupService implements IBackupService {
  BackupService({
    required this._storageService,
    required this._settingsService,
  });

  final IStorageService _storageService;
  final ISettingsService _settingsService;
  Timer? _timer;
  String? _sessionBackupSecret;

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
    await cleanupExpiredBackups();
    _timer ??= Timer.periodic(const Duration(hours: 1), (_) async {
      try {
        await _runAutomaticBackupIfDue();
      } catch (_) {}
    });
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _runAutomaticBackupIfDue() async {
    final settings = _settingsService.getSettings();
    if (!settings.automaticBackupEnabled) return;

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

  @override
  Future<BackupEntry> createBackup({
    String? password,
    bool automatic = false,
  }) async {
    final backupSecret = _resolveBackupSecret(
      password: password,
      automatic: automatic,
    );
    final root = await _rootPath;
    await Directory(root).create(recursive: true);

    final now = DateTime.now();
    final backupFolderName =
        'backup_${DateFormat('yyyyMMdd_HHmmss').format(now)}';
    final backupPath = path.join(root, backupFolderName);
    await Directory(backupPath).create(recursive: true);

    await Hive.close();
    final databasePath = DatabaseService.databasePath;
    await _copyDirectory(Directory(databasePath), Directory(backupPath));

    final masterPassword = await _storageService.loadMasterPassword();
    final encryptedMasterPassword = SecurityService.encryptNoteContent(
      masterPassword,
      backupSecret,
    );
    await File(
      path.join(backupPath, 'master-password.enc'),
    ).writeAsString(encryptedMasterPassword);
    await File(path.join(backupPath, 'manifest.json')).writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'createdAt': now.toIso8601String(),
        'database': 'hive',
        'mode': automatic ? 'Automatico' : 'Manuale',
      }),
    );

    await cleanupExpiredBackups();

    return BackupEntry(
      name: 'Backup ${DateFormat('dd/MM/yyyy HH:mm').format(now)}',
      createdAt: now,
      path: backupPath,
      mode: automatic ? 'Automatico' : 'Manuale',
      archiveName: backupFolderName,
    );
  }

  String _resolveBackupSecret({String? password, required bool automatic}) {
    if (password != null && password.isNotEmpty) {
      _sessionBackupSecret = SecurityService.sha256Hex(password);
      return _sessionBackupSecret!;
    }

    if (automatic && _sessionBackupSecret != null) {
      return _sessionBackupSecret!;
    }

    throw StateError(
      'Backup secret unavailable. Esegui un backup manuale con password prima del backup automatico.',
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

      final marker = File(path.join(entity.path, 'manifest.json'));
      DateTime? createdAt;
      var mode = 'Manuale';
      if (await marker.exists()) {
        try {
          final manifest = json.decode(await marker.readAsString());
          createdAt = DateTime.tryParse(manifest['createdAt'] as String);
          mode = (manifest['mode'] as String?) ?? 'Manuale';
        } catch (_) {}
      }
      createdAt ??= await entity.stat().then((stat) => stat.modified);
      final effectiveCreatedAt = createdAt;
      if (effectiveCreatedAt == null) continue;

      entries.add(
        BackupEntry(
          name:
              'Backup ${DateFormat('dd/MM/yyyy HH:mm').format(effectiveCreatedAt)}',
          createdAt: effectiveCreatedAt,
          path: entity.path,
          mode: mode,
          archiveName: path.basename(entity.path),
        ),
      );
    }

    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  @override
  Future<void> restoreBackup(
    BackupEntry backup, {
    required String password,
  }) async {
    final backupDirectory = Directory(backup.path);
    if (!await backupDirectory.exists()) {
      throw StateError('Backup not found');
    }

    final encryptedMasterPasswordFile = File(
      path.join(backup.path, 'master-password.enc'),
    );
    final legacyMasterPasswordFile = File(
      path.join(backup.path, 'master-password.txt'),
    );

    String? masterPassword;
    if (await encryptedMasterPasswordFile.exists()) {
      final encrypted = await encryptedMasterPasswordFile.readAsString();
      masterPassword = SecurityService.decryptNoteContent(
        encrypted,
        SecurityService.sha256Hex(password),
      );
      if (masterPassword == null) {
        throw StateError('Password non valida per decriptare il backup');
      }
    } else if (await legacyMasterPasswordFile.exists()) {
      masterPassword = await legacyMasterPasswordFile.readAsString();
    } else {
      throw StateError('Backup master password not found');
    }

    await Hive.close();
    final databasePath = DatabaseService.databasePath;
    final databaseDirectory = Directory(databasePath);
    if (await databaseDirectory.exists()) {
      await databaseDirectory.delete(recursive: true);
    }

    await _copyDirectory(backupDirectory, databaseDirectory);
    final copiedEncryptedMasterPasswordFile = File(
      path.join(databaseDirectory.path, 'master-password.enc'),
    );
    if (await copiedEncryptedMasterPasswordFile.exists()) {
      await copiedEncryptedMasterPasswordFile.delete();
    }
    final copiedLegacyMasterPasswordFile = File(
      path.join(databaseDirectory.path, 'master-password.txt'),
    );
    if (await copiedLegacyMasterPasswordFile.exists()) {
      await copiedLegacyMasterPasswordFile.delete();
    }
    final copiedManifest = File(
      path.join(databaseDirectory.path, 'manifest.json'),
    );
    if (await copiedManifest.exists()) {
      await copiedManifest.delete();
    }

    await _storageService.restoreMasterPassword(masterPassword);
  }

  @override
  Future<void> deleteBackup(BackupEntry backup) async {
    final directory = Directory(backup.path);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  @override
  Future<void> cleanupExpiredBackups() async {
    final settings = _settingsService.getSettings();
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
