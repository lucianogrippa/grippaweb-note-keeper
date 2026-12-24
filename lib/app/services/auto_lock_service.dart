import 'package:flutter/foundation.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class IAutoLockService {
  /// Whether the application has been unused for longer than the settings allow.
  bool get isExpired;

  void recordActivity();

  /// Stores the time of the last activity, for the next start.
  Future<void> save();

  /// Like [isExpired], but for the previous run of the application: closing it
  /// must not avoid the lock.
  Future<bool> expiredWhileClosed();
}

class AutoLockService implements IAutoLockService {
  AutoLockService({
    required this._settingsService,
    @visibleForTesting this._now = DateTime.now,
  });

  static const _lastActivityKey = 'auto_lock_last_activity';

  /// Small corrections of the system clock are not suspicious
  static const _clockTolerance = Duration(minutes: 1);

  final ISettingsService _settingsService;
  final DateTime Function() _now;
  DateTime? _lastActivity;
  DateTime? _savedActivity;

  @override
  bool get isExpired {
    final last = _lastActivity;
    return last != null && _isTooOld(last);
  }

  @override
  void recordActivity() => _lastActivity = _now();

  @override
  Future<void> save() async {
    final last = _lastActivity;
    if (last == null || last == _savedActivity) return;
    _savedActivity = last;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_lastActivityKey, last.millisecondsSinceEpoch);
  }

  @override
  Future<bool> expiredWhileClosed() async {
    if (_settingsService.getSettings().autoLockMinutes == 0) return false;
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getInt(_lastActivityKey);
    return saved == null ||
        _isTooOld(DateTime.fromMillisecondsSinceEpoch(saved));
  }

  bool _isTooOld(DateTime last) {
    final minutes = _settingsService.getSettings().autoLockMinutes;
    if (minutes == 0) return false;
    final elapsed = _now().difference(last);
    // Moving the clock back must not keep the application open
    return elapsed >= Duration(minutes: minutes) || elapsed < -_clockTolerance;
  }
}
