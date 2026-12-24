import 'package:flutter/foundation.dart';
import 'package:note_keeper/app/domain/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class ISettingsService {
  Future<Settings> load();
  Settings getSettings();
  Future<void> saveSettings(Settings settings);
}

class SettingsService extends ChangeNotifier implements ISettingsService {
  static const _sessionDurationKey = 'settings_max_duration_session_hours';
  static const _backupDaysKey = 'settings_max_backup_days';
  static const _automaticBackupKey = 'settings_automatic_backup';
  static const _autoLockKey = 'settings_auto_lock_minutes';
  static const _backupLocationKey = 'settings_backup_location';

  Settings _settings = Settings.defaults();
  SharedPreferences? _preferences;

  @override
  Settings getSettings() {
    return _settings;
  }

  @override
  Future<Settings> load() async {
    _preferences ??= await SharedPreferences.getInstance();
    _settings = Settings(
      _preferences!.getInt(_sessionDurationKey) ?? Settings.defaultSessionInHH,
      _preferences!.getInt(_backupDaysKey) ?? Settings.defaultBackupDays,
      _preferences!.getBool(_automaticBackupKey) ?? false,
      _preferences!.getString(_backupLocationKey) ?? '',
      _preferences!.getInt(_autoLockKey) ?? Settings.defaultAutoLockMinutes,
    );
    notifyListeners();
    return _settings;
  }

  @override
  Future<void> saveSettings(Settings settings) async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setInt(
      _sessionDurationKey,
      settings.maxDurationSessionInHH,
    );
    await _preferences!.setInt(_backupDaysKey, settings.maxBackupDays);
    await _preferences!.setInt(_autoLockKey, settings.autoLockMinutes);
    await _preferences!.setBool(
      _automaticBackupKey,
      settings.automaticBackupEnabled,
    );
    await _preferences!.setString(_backupLocationKey, settings.backupLocation);
    _settings = settings;
    notifyListeners();
  }
}
