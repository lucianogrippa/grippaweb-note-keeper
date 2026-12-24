import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/domain/registration_data.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/features/registration/registration_page.dart';
import 'package:note_keeper/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';

import 'groups_page_test.dart' show FakeAccountService;
import 'auto_lock_service_test.dart' show FakeAutoLock;
import 'recovery_page_test.dart' show FakeRecovery;

class FakeRegistration implements IRegistrationService {
  RegistrationData? registered;

  @override
  Future<bool> registerAccount(RegistrationData data) async {
    registered = data;
    return true;
  }
}

class FirstLaunchStorage implements IStorageService {
  FirstLaunchStorage(this.registration);

  final FakeRegistration registration;

  @override
  Future<String> loadStoredAuthToken() async => '';

  @override
  Future<bool> isMasterPasswordExists() async =>
      registration.registered != null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class RegisteredAccount extends FakeAccountService {
  @override
  Future<bool> isAccountExists() async => true;
}

void main() {
  late FakeRegistration registration;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    registration = FakeRegistration();
    locator.registerSingleton<IRegistrationService>(registration);
    locator.registerSingleton<IRecoveryService>(FakeRecovery());
    locator.registerSingleton<IAutoLockService>(FakeAutoLock());
    locator.registerSingleton<IStorageService>(
      FirstLaunchStorage(registration),
    );
    locator.registerSingleton<IAccountService>(RegisteredAccount());
    locator.registerSingleton(LoadingNotifier());
    locator.registerSingleton(AuthNotifier());
    locator.registerSingleton(
      ThemeController(await SharedPreferences.getInstance()),
    );
    locator.registerSingleton(
      LocaleController(await SharedPreferences.getInstance()),
    );
  });

  tearDown(() async => locator.reset());

  Future<void> enter(WidgetTester tester, String hint, String value) async {
    final field = find.widgetWithText(TextFormField, hint);
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  bool canRegister(WidgetTester tester) =>
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Register'),
          )
          .onPressed !=
      null;

  testWidgets('first launch asks for the master password', (tester) async {
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byType(RegistrationPage), findsOneWidget);

    await enter(tester, 'Enter your first name', '<b>Mario</b>');
    expect(find.text('The characters < > { } are not allowed'), findsOneWidget);
    await enter(tester, 'Enter your first name', 'Mario');
    await enter(tester, 'Enter your last name', 'Rossi');
    await enter(tester, 'Enter your email', 'mario@example.com');
    await enter(tester, 'Enter your password', 'Password1!');
    await enter(tester, 'Confirm your password', 'Password1!');
    expect(canRegister(tester), isFalse);

    await enter(tester, 'Create your master password', 'weak');
    expect(find.textContaining('does not meet the criteria'), findsOneWidget);

    await enter(tester, 'Create your master password', 'Password1!');
    expect(
      find.text('The master password must differ from your password'),
      findsOneWidget,
    );

    await enter(tester, 'Create your master password', 'Master123!');
    await enter(tester, 'Confirm your master password', 'Master123?');
    expect(find.text('Master passwords do not match'), findsOneWidget);
    expect(canRegister(tester), isFalse);

    await enter(tester, 'Confirm your master password', 'Master123!');
    expect(canRegister(tester), isTrue);

    final button = find.widgetWithText(ElevatedButton, 'Register');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(registration.registered!.masterPassword, 'Master123!');
    expect(registration.registered!.masterPasswordConfirmed, isTrue);
    expect(registration.registered!.password, 'Password1!');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
