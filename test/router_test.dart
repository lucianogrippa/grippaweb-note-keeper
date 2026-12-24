import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/features/settings/settings_page.dart';
import 'package:note_keeper/features/transfer/transfer_page.dart';
import 'package:note_keeper/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';

import 'groups_page_test.dart' show FakeAccountService;
import 'theme_test.dart' show ThemeStorage;
import 'recovery_page_test.dart' show FakeRecovery;
import 'auto_lock_service_test.dart' show FakeAutoLock;

class SignedOutAccount extends FakeAccountService {
  @override
  Future<bool> isAccountExists() async => true;

  @override
  Future<AuthState> checkSessionFromStoredToken() async =>
      AuthState.unauthenticated();
}

void main() {
  testWidgets('settings and transfer require a valid session', (tester) async {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IRecoveryService>(FakeRecovery());
    locator.registerSingleton<IAutoLockService>(FakeAutoLock());
    locator.registerSingleton<IStorageService>(ThemeStorage());
    locator.registerSingleton<IAccountService>(SignedOutAccount());
    locator.registerSingleton(LoadingNotifier());
    locator.registerSingleton(AuthNotifier());
    locator.registerSingleton(
      ThemeController(await SharedPreferences.getInstance()),
    );
    locator.registerSingleton(
      LocaleController(await SharedPreferences.getInstance()),
    );
    addTearDown(() async => locator.reset());

    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    (app.routerConfig! as GoRouter).go('/settings');
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);

    (app.routerConfig! as GoRouter).go('/transfer');
    await tester.pumpAndSettle();

    expect(find.byType(TransferPage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
