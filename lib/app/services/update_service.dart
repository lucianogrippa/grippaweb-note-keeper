import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:note_keeper/app/domain/app_update.dart';
import 'package:note_keeper/app/services/update_platform.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The page of the releases does not answer, or the download was interrupted.
class UpdateUnreachableException implements Exception {
  const UpdateUnreachableException();
}

/// The downloaded package is not the published one.
class DamagedUpdateException implements Exception {
  const DamagedUpdateException();
}

/// The data could not be backed up, so nothing was installed.
class UpdateBackupException implements Exception {
  const UpdateBackupException();
}

enum UpdateStep { downloading, backingUp, installing }

/// Finds the new versions published on GitHub and installs them.
abstract class IUpdateService {
  /// Whether new versions are looked for automatically
  bool get checkEnabled;

  Future<void> setCheckEnabled(bool enabled);

  Future<AppVersion> installedVersion();

  /// Returns the update to offer now, at most once a day, or null. Without a
  /// connection it returns null.
  Future<AppUpdate?> checkIfDue();

  /// Looks for an update now, even if the automatic check is turned off.
  Future<AppUpdate?> check();

  /// Offers the update again after a day.
  Future<void> postpone();

  /// Downloads and checks the package, backs up the data, then installs.
  Future<void> install(
    AppUpdate update, {
    required void Function(UpdateStep step, double? progress) onProgress,
  });

  Future<bool> openPage(AppUpdate update);
}

class UpdateService implements IUpdateService {
  UpdateService({
    required this._preferences,
    required this._platform,
    required this._createBackup,
    Uri? latestRelease,
    Uri? repository,
    this.timeout = const Duration(seconds: 20),
    Future<AppVersion> Function()? readInstalledVersion,
    Future<Directory> Function()? findTemporaryDirectory,
    DateTime Function()? now,
  }) : _latestRelease =
           latestRelease ??
           Uri.parse(
             'https://api.github.com/repos/$_repositoryName/releases/latest',
           ),
       _repository =
           repository ?? Uri.parse('https://github.com/$_repositoryName'),
       _readInstalledVersion = readInstalledVersion ?? _bundledVersion,
       _findTemporaryDirectory =
           findTemporaryDirectory ?? getTemporaryDirectory,
       _now = now ?? DateTime.now;

  static const _repositoryName = 'lucianogrippa/grippaweb-note-keeper';
  static const _checkEnabledKey = 'update_check_enabled';
  static const _lastCheckKey = 'update_last_check';
  static const _packageName = 'note-keeper-update.apk';
  static const _checkInterval = Duration(hours: 24);

  /// After a failed check, so that GitHub is not called at every page change
  static const _retryInterval = Duration(hours: 1);
  static const _maxAnswerSize = 1024 * 1024;
  static const _maxPackageSize = 500 * 1024 * 1024;

  final SharedPreferences _preferences;
  final IUpdatePlatform _platform;
  final Future<void> Function() _createBackup;
  final Uri _latestRelease;
  final Uri _repository;
  final Duration timeout;
  final Future<AppVersion> Function() _readInstalledVersion;
  final Future<Directory> Function() _findTemporaryDirectory;
  final DateTime Function() _now;

  /// Found but not answered by the user yet
  AppUpdate? _pending;
  DateTime? _lastAttempt;

  /// pubspec.yaml is bundled, so that the version is written only there.
  static Future<AppVersion> _bundledVersion() async {
    final pubspec = await rootBundle.loadString('pubspec.yaml');
    final text = RegExp(
      r'^version: *([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    return AppVersion.tryParse(text)!;
  }

  @override
  bool get checkEnabled => _preferences.getBool(_checkEnabledKey) ?? true;

  @override
  Future<void> setCheckEnabled(bool enabled) async {
    if (!await _preferences.setBool(_checkEnabledKey, enabled)) {
      throw StateError('Failed to save the update preference.');
    }
  }

  @override
  Future<AppVersion> installedVersion() => _readInstalledVersion();

  @override
  Future<AppUpdate?> checkIfDue() async {
    if (!checkEnabled) return null;
    if (_pending != null) return _pending;
    final saved = DateTime.tryParse(
      _preferences.getString(_lastCheckKey) ?? '',
    );
    if (_isRecent(saved, _checkInterval) ||
        _isRecent(_lastAttempt, _retryInterval)) {
      return null;
    }
    _lastAttempt = _now();
    try {
      // Left behind when the system closed the application to update it
      await _deletePackage();
      final update = await check();
      if (update == null) await postpone();
      return _pending = update;
    } catch (error) {
      // Being offline is normal: the check is repeated later
      debugPrint('Update check failed: $error');
      return null;
    }
  }

  /// A date in the future means that the clock was changed: it is ignored.
  bool _isRecent(DateTime? date, Duration interval) {
    if (date == null) return false;
    final elapsed = _now().difference(date);
    return !elapsed.isNegative && elapsed < interval;
  }

  @override
  Future<void> postpone() async {
    _pending = null;
    await _preferences.setString(_lastCheckKey, _now().toIso8601String());
  }

  @override
  Future<AppUpdate?> check() async {
    final answer = BytesBuilder(copy: false);
    await _get(_latestRelease, (chunk) {
      answer.add(chunk);
      if (answer.length > _maxAnswerSize) {
        throw const UpdateUnreachableException();
      }
    });
    try {
      final release = json.decode(utf8.decode(answer.takeBytes()));
      final update = _parseRelease(release as Map<String, dynamic>);
      final installed = await installedVersion();
      return update != null && update.version > installed ? update : null;
    } on FormatException {
      throw const UpdateUnreachableException();
    } on TypeError {
      throw const UpdateUnreachableException();
    }
  }

  AppUpdate? _parseRelease(Map<String, dynamic> release) {
    final version = AppVersion.tryParse(release['tag_name'] as String);
    if (version == null) return null;
    return AppUpdate(
      version: version,
      notes: (release['body'] as String? ?? '').trim(),
      page: Uri.parse('$_repository/releases/tag/v$version'),
      package: _findPackage(version, release['assets'] as List),
    );
  }

  UpdatePackage? _findPackage(AppVersion version, List assets) {
    final suffix = _platform.packageSuffix;
    if (suffix == null) return null;
    final name = 'note-keeper-v$version-$suffix';
    final asset = assets
        .cast<Map<String, dynamic>>()
        .where((asset) => asset['name'] == name)
        .firstOrNull;
    final digest = RegExp(
      r'^sha256:([0-9a-f]{64})$',
    ).firstMatch(asset?['digest'] as String? ?? '')?.group(1);
    final size = asset?['size'] as int? ?? 0;
    // Without a digest the download could not be checked
    if (digest == null || size <= 0 || size > _maxPackageSize) return null;
    return UpdatePackage(
      // Not taken from the answer: only this repository is trusted
      uri: Uri.parse('$_repository/releases/download/v$version/$name'),
      size: size,
      sha256: digest,
    );
  }

  @override
  Future<void> install(
    AppUpdate update, {
    required void Function(UpdateStep step, double? progress) onProgress,
  }) async {
    final package = update.package!;
    final file = await _packageFile();
    try {
      onProgress(UpdateStep.downloading, 0);
      await _download(
        package,
        file,
        (progress) => onProgress(UpdateStep.downloading, progress),
      );
      onProgress(UpdateStep.backingUp, null);
      try {
        await _createBackup();
      } catch (error) {
        debugPrint('Backup before the update failed: $error');
        throw const UpdateBackupException();
      }
      onProgress(UpdateStep.installing, null);
      await _platform.install(file);
    } finally {
      await _deletePackage();
    }
  }

  Future<void> _download(
    UpdatePackage package,
    File file,
    void Function(double progress) onProgress,
  ) async {
    final output = await file.open(mode: FileMode.write);
    var received = 0;
    try {
      await _get(package.uri, (chunk) async {
        received += chunk.length;
        if (received > package.size) throw const DamagedUpdateException();
        await output.writeFrom(chunk);
        onProgress(received / package.size);
      });
    } finally {
      await output.close();
    }
    final digest = await sha256.bind(file.openRead()).first;
    if (received != package.size || '$digest' != package.sha256) {
      throw const DamagedUpdateException();
    }
  }

  Future<void> _get(
    Uri uri,
    FutureOr<void> Function(List<int> chunk) onChunk,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = timeout
      // Required by GitHub. Says nothing about the user or the device
      ..userAgent = 'note-keeper';
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw const UpdateUnreachableException();
      }
      await for (final chunk in response.timeout(timeout)) {
        await onChunk(chunk);
      }
    } on FileSystemException {
      // Not a connection problem, such as a full disk
      rethrow;
    } on IOException {
      throw const UpdateUnreachableException();
    } on TimeoutException {
      throw const UpdateUnreachableException();
    } finally {
      client.close(force: true);
    }
  }

  Future<File> _packageFile() async =>
      File(path.join((await _findTemporaryDirectory()).path, _packageName));

  Future<void> _deletePackage() async {
    try {
      final file = await _packageFile();
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (error) {
      debugPrint('Update package not deleted: $error');
    }
  }

  @override
  Future<bool> openPage(AppUpdate update) => _platform.openPage(update.page);
}
