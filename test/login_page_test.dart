import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/user_account.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/l10n/l10n.dart';

import 'groups_page_test.dart' show FakeAccountService;
import 'theme_test.dart' show ThemeStorage;

class LoginAccount extends FakeAccountService {
  @override
  Future<AuthState> checkSessionFromStoredToken() async =>
      AuthState.unauthenticated();

  @override
  Future<Account> login(String username, String password) async =>
      password == 'Password1!'
      ? Account.fromUser(
          user: User(id: 'user', name: 'Mario', lastname: '', email: username),
        )
      : Account.empty();
}

void main() {
  testWidgets('login validates the form and reports wrong credentials', (
    tester,
  ) async {
    locator.registerSingleton<IStorageService>(ThemeStorage());
    locator.registerSingleton<IAccountService>(LoginAccount());
    locator.registerSingleton(LoadingNotifier());
    locator.registerSingleton(AuthNotifier());
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
        GoRoute(path: '/home', builder: (_, _) => const Text('Home')),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await locator.reset();
    });
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('it'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    final email = find.byKey(const Key('usernameField'));
    final password = find.byKey(const Key('passwordField'));
    final button = find.widgetWithText(ElevatedButton, 'Accedi');

    await tester.enterText(email, 'mario');
    await tester.pumpAndSettle();
    expect(find.text('Inserisci un indirizzo email valido'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);

    Future<void> login(String value) async {
      await tester.enterText(email, 'mario@example.com');
      await tester.enterText(password, value);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }

    await login('Wrong123!');
    expect(find.text('Email o password non validi'), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);

    await login('Password1!');
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
