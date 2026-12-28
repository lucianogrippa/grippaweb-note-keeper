import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:hive_ce_flutter/adapters.dart';
import 'package:intl/intl.dart';
import 'package:note_keeper/app/domain/global_containts.dart';
import 'package:note_keeper/app/domain/user_profile.dart';
import 'package:note_keeper/app/services/security_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:path/path.dart' as path show basename, join;
import 'package:path_provider/path_provider.dart';

abstract class IDatabaseService {
  Future<bool> isDbExistsInSystem();

  Future<Box<T>> open<T>({
    String? table,
    required TypeAdapter<T> adapter,
    String? password,
  });

  Future<void> deleteDatabase();

  String hashPassword(String password);

  /// Completes or undoes an interrupted restore and keeps the copy of the salt
  /// up to date. To be called before opening the boxes.
  Future<void> prepare();

  /// Whether the folder contains the profile of a user, readable or not.
  Future<bool> hasStoredAccount();

  /// Copy of the salt kept next to the database. It is not a secret: with the
  /// master password it gives the key again if the secure storage is lost.
  Future<String?> loadSalt();

  Future<void> saveSalt(String salt, {String? directory});

  /// Whether [key] opens the profile in [directory], by default the current
  /// database. The boxes must be closed.
  Future<bool> opensWith(String key, {String? directory});

  /// Moves the database to another folder, without deleting it.
  Future<void> setAsideDatabase();

  /// Puts [directory] in place of the database, which is kept until
  /// [confirmReplacement] or [undoReplacement]. The boxes must be closed.
  Future<void> replaceWith(String directory);

  Future<void> confirmReplacement();

  Future<void> undoReplacement();

  /// Moves [directory] to the place of a database without an account, which is
  /// deleted. One that contains a profile is set aside instead. The boxes must
  /// be closed.
  Future<void> installFrom(String directory);

  /// Takes the database out of use, until [confirmDeletion] or [undoDeletion].
  /// The boxes must be closed. After an interruption, [prepare] deletes it.
  Future<void> beginDeletion();

  Future<void> confirmDeletion();

  Future<void> undoDeletion();

  /// Deletes the databases kept by [setAsideDatabase].
  Future<void> deleteSetAsideDatabases();
}

class DatabaseService extends IDatabaseService {
  static String _dbPath = "";

  final IStorageService _storageService;

  DatabaseService({required this._storageService});

  static String get databasePath => _dbPath;

  static String? get $appNoteKeeperFolderName => appNoteKeeperFolderName;

  @override
  Future<void> deleteDatabase() async {
    if (await isDbExistsInSystem()) {
      try {
        await Hive.close();
      } on Exception catch (e) {
        debugPrint("Error closing database: $e");
      }
      await Directory(_dbPath).delete(recursive: true);
    }
  }

  @override
  Future<bool> isDbExistsInSystem() async {
    if (_dbPath.isEmpty) {
      return false;
    }

    return await Directory(_dbPath).exists();
  }

  @override
  Future<Box<T>> open<T>({
    String? table,
    required TypeAdapter<T> adapter,
    String? password,
  }) async {
    try {
      if (password == null || password.isEmpty) {
        password = await _storageService.loadMasterPassword();
      }

      // The user chooses the master password during registration: never
      // generate one here, or the boxes would be bound to an unknown key.
      if (password.isEmpty) {
        throw StateError("Master password not configured");
      }

      final rawKey = _generateEncryptionKey(password);

      final cipher = HiveAesCipher(rawKey);

      table = table ?? T.toString();

      if (!Hive.isAdapterRegistered(adapter.typeId)) {
        Hive.registerAdapter(adapter);
      }

      return await Hive.openBox<T>(table, encryptionCipher: cipher);
    } on Exception catch (e) {
      debugPrint("Error opening database: $e");
      throw ArgumentError("Failed to open database: $e");
    }
  }

  static const _saltFile = 'salt.txt';
  static const _profileTable = 'user_profile';

  static Directory get _deleting => Directory('$_dbPath.deleting');

  static Directory get _previous => Directory('$_dbPath.previous');

  @override
  Future<void> prepare() async {
    // Also without the key, which may have been deleted already
    await confirmDeletion();
    if (!_storageService.isAvailable) return;
    final key = await _storageService.loadMasterPassword();
    if (key.isEmpty) return;
    if (await _previous.exists()) await _finishReplacement(key);
    if (await hasStoredAccount()) {
      final salt = await _storageService.loadSaltKey();
      if (salt.isNotEmpty && salt != await loadSalt()) await saveSalt(salt);
    }
  }

  /// The application was closed during a restore: keeps the database that
  /// matches the stored key.
  Future<void> _finishReplacement(String key) async {
    if (await opensWith(key)) {
      await confirmReplacement();
    } else if (await opensWith(key, directory: _previous.path)) {
      await undoReplacement();
    } else {
      return;
    }
    final salt = await loadSalt();
    if (salt != null) await _storageService.restoreSaltKey(salt);
  }

  @override
  Future<bool> hasStoredAccount() async {
    final profile = File(path.join(_dbPath, '$_profileTable.hive'));
    return await profile.exists() && await profile.length() > 0;
  }

  @override
  Future<String?> loadSalt() async {
    final file = File(path.join(_dbPath, _saltFile));
    if (!await file.exists()) return null;
    final salt = (await file.readAsString()).trim();
    return salt.isEmpty ? null : salt;
  }

  @override
  Future<void> saveSalt(String salt, {String? directory}) => File(
    path.join(directory ?? _dbPath, _saltFile),
  ).writeAsString(salt, flush: true);

  @override
  Future<bool> opensWith(String key, {String? directory}) async {
    final folder = directory ?? _dbPath;
    // Opening a missing box would create it
    if (!await File(path.join(folder, '$_profileTable.hive')).exists()) {
      return false;
    }
    final adapter = UserProfileAdapter();
    if (!Hive.isAdapterRegistered(adapter.typeId)) {
      Hive.registerAdapter(adapter);
    }
    try {
      final box = await Hive.openBox<UserProfile>(
        _profileTable,
        path: folder,
        encryptionCipher: HiveAesCipher(_generateEncryptionKey(key)),
        // Only a check: the file must not be changed
        crashRecovery: false,
      );
      final hasAccount = box.isNotEmpty;
      await box.close();
      return hasAccount;
      // Hive reports a wrong key with an error
      // ignore: avoid_catching_errors
    } on HiveError {
      return false;
    }
  }

  @override
  Future<void> setAsideDatabase() async {
    await Hive.close();
    final database = Directory(_dbPath);
    if (await database.exists()) {
      final time = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      await database.rename('$_dbPath.old_$time');
    }
    await database.create(recursive: true);
  }

  @override
  Future<void> replaceWith(String directory) async {
    await Directory(_dbPath).rename(_previous.path);
    await Directory(directory).rename(_dbPath);
  }

  @override
  Future<void> confirmReplacement() async {
    if (await _previous.exists()) await _previous.delete(recursive: true);
  }

  @override
  Future<void> undoReplacement() async {
    if (!await _previous.exists()) return;
    final database = Directory(_dbPath);
    if (await database.exists()) await database.delete(recursive: true);
    await _previous.rename(_dbPath);
  }

  @override
  Future<void> installFrom(String directory) async {
    if (await hasStoredAccount()) await setAsideDatabase();
    await deleteDatabase();
    await Directory(directory).rename(_dbPath);
  }

  @override
  Future<void> beginDeletion() async {
    await confirmDeletion();
    await Directory(_dbPath).rename(_deleting.path);
  }

  @override
  Future<void> confirmDeletion() async {
    if (await _deleting.exists()) await _deleting.delete(recursive: true);
  }

  @override
  Future<void> undoDeletion() async {
    if (await _deleting.exists()) await _deleting.rename(_dbPath);
  }

  @override
  Future<void> deleteSetAsideDatabases() async {
    final prefix = '${path.basename(_dbPath)}.old_';
    await for (final entity in Directory(_dbPath).parent.list()) {
      if (entity is Directory &&
          path.basename(entity.path).startsWith(prefix)) {
        await entity.delete(recursive: true);
      }
    }
  }

  Future<String> getDatabasesPath() async {
    // get data folder path
    final directory = await getApplicationDocumentsDirectory();
    final fileDbPath = path.join(directory.path, "data");
    return fileDbPath;
  }

  static Future<void> init() async {
    var userDataPath = await getApplicationDocumentsDirectory();

    var basePath = path.join(
      userDataPath.path,
      $appNoteKeeperFolderName,
      ".${SecurityService.sha256Hex("note_keeper_db")}",
    );

    // create folders if not exist
    await Directory(basePath).create(recursive: true);

    await Hive.initFlutter(basePath);

    _dbPath = path.join(basePath);
  }

  List<int> _generateEncryptionKey(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.bytes;
  }

  @override
  String hashPassword(String password) {
    if (password.isEmpty) {
      throw ArgumentError("Password cannot be empty");
    }

    var derivedPassword = _storageService.deriveSignKeyFromPassword(password);
    return derivedPassword;
  }
}
