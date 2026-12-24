import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Never expires, unless a test asks for it.
class FakeAutoLock implements IAutoLockService {
  bool expired = false;
  int activities = 0;

  @override
  bool get isExpired => expired;

  @override
  void recordActivity() {
    activities++;
    expired = false;
  }

  @override
  Future<void> save() async {}

  @override
  Future<bool> expiredWhileClosed() async => expired;
}

void main() {
  late SettingsService settings;
  late DateTime now;

  AutoLockService create() =>
      AutoLockService(settingsService: settings, now: () => now);

  Future<void> setMinutes(int minutes) => settings.saveSettings(
    settings.getSettings().copyWith(autoLockMinutes: minutes),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsService();
    await settings.load();
    now = DateTime(2026, 1, 1, 12);
  });

  test('expires after 5 minutes by default', () {
    final lock = create();
    expect(lock.isExpired, isFalse);
    lock.recordActivity();
    now = now.add(const Duration(minutes: 4, seconds: 59));
    expect(lock.isExpired, isFalse);
    now = now.add(const Duration(seconds: 1));
    expect(lock.isExpired, isTrue);
    lock.recordActivity();
    expect(lock.isExpired, isFalse);
  });

  test('follows the settings, which are kept', () async {
    final lock = create()..recordActivity();
    await setMinutes(1);
    now = now.add(const Duration(minutes: 1));
    expect(lock.isExpired, isTrue);

    await setMinutes(0);
    now = now.add(const Duration(days: 1));
    expect(lock.isExpired, isFalse);
    expect(await lock.expiredWhileClosed(), isFalse);
    expect((await SettingsService().load()).autoLockMinutes, 0);
  });

  test('closing the application does not avoid the lock', () async {
    expect(await create().expiredWhileClosed(), isTrue);

    final previous = create()..recordActivity();
    await previous.save();
    now = now.add(const Duration(minutes: 4));
    expect(await create().expiredWhileClosed(), isFalse);
    now = now.add(const Duration(minutes: 1));
    expect(await create().expiredWhileClosed(), isTrue);
  });

  test('moving the clock back locks, a small correction does not', () async {
    final lock = create()..recordActivity();
    await lock.save();
    now = now.subtract(const Duration(seconds: 30));
    expect(lock.isExpired, isFalse);
    now = now.subtract(const Duration(hours: 1));
    expect(lock.isExpired, isTrue);
    expect(await create().expiredWhileClosed(), isTrue);
  });
}
