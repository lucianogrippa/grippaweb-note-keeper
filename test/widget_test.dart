import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'router_test.dart' show SignedOutAccount;
import 'theme_test.dart' show ThemeStorage;
import 'recovery_page_test.dart' show FakeRecovery;
import 'auto_lock_service_test.dart' show FakeAutoLock;

void main() {
  for (final (device, saved, title) in [
    ([const Locale('it', 'IT')], null, 'Accedi al tuo account'),
    ([const Locale('en', 'US')], null, 'Login into account'),
    (
      [const Locale('fr', 'FR'), const Locale('it', 'IT')],
      null,
      'Login into account',
    ),
    ([const Locale('en', 'US')], 'it', 'Accedi al tuo account'),
  ]) {
    testWidgets('starts with device $device and saved language $saved', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'language_code': ?saved});
      final preferences = await SharedPreferences.getInstance();
      locator.registerSingleton<IRecoveryService>(FakeRecovery());
      locator.registerSingleton<IAutoLockService>(FakeAutoLock());
      locator.registerSingleton<IStorageService>(ThemeStorage());
      locator.registerSingleton<IAccountService>(SignedOutAccount());
      locator.registerSingleton(LoadingNotifier());
      locator.registerSingleton(AuthNotifier());
      locator.registerSingleton(ThemeController(preferences));
      locator.registerSingleton(LocaleController(preferences));
      tester.platformDispatcher.localesTestValue = device;
      addTearDown(() async {
        tester.platformDispatcher.clearLocalesTestValue();
        await locator.reset();
      });

      await tester.pumpWidget(const MainApp());
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
