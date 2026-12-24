import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/recovery/recovery_page.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// By default the key is available and the recovery is not needed.
class FakeRecovery implements IRecoveryService {
  bool needed = false;
  bool recoverable = true;
  bool available = false;
  Exception? error;
  int startedOver = 0;
  bool screenLockMissing = false;

  @override
  Future<bool> needsScreenLock() async => screenLockMissing;

  @override
  Future<bool> isNeeded() async => needed;

  @override
  Future<bool> canRecover() async => recoverable;

  @override
  Future<bool> retry() async => available;

  @override
  Future<bool> recover(String masterPassword) async =>
      error == null ? masterPassword == 'Master123!' : throw error!;

  @override
  Future<void> startOver() async => startedOver++;
}

void main() {
  late FakeRecovery recovery;

  Future<void> open(WidgetTester tester, {String language = 'en'}) async {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IRecoveryService>(recovery);
    final theme = ThemeController(await SharedPreferences.getInstance());
    final router = GoRouter(
      initialLocation: '/recovery',
      routes: [
        GoRoute(path: '/recovery', builder: (_, _) => const RecoveryPage()),
        GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
      ],
    );
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(theme.dispose);
    addTearDown(router.dispose);
    addTearDown(locator.reset);
    await tester.pumpWidget(
      ThemeControllerScope(
        controller: theme,
        child: MaterialApp.router(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  setUp(() => recovery = FakeRecovery());

  testWidgets('trying again opens the application', (tester) async {
    await open(tester);
    await press(tester, 'Try again');
    expect(find.text('The key is still not available'), findsOneWidget);
    recovery.available = true;
    await press(tester, 'Try again');
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('the master password unlocks the notes', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'Wrong123!');
    await press(tester, 'Unlock');
    expect(find.textContaining('does not open'), findsOneWidget);

    recovery.error = Exception();
    await press(tester, 'Unlock');
    expect(find.textContaining('Could not complete'), findsOneWidget);

    recovery.error = null;
    await tester.enterText(find.byType(TextField), 'Master123! ');
    await press(tester, 'Unlock');
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('starting over needs a confirmation', (tester) async {
    recovery.recoverable = false;
    await open(tester);
    expect(find.byType(TextField), findsNothing);
    await press(tester, 'Start over');
    await press(tester, 'Cancel');
    expect(recovery.startedOver, 0);
    await press(tester, 'Start over');
    await press(tester, 'Confirm');
    expect(recovery.startedOver, 1);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('a missing screen lock is explained first', (tester) async {
    recovery.screenLockMissing = true;
    await open(tester);
    expect(find.text('Screen lock required'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Start over'), findsNothing);

    // The lock is there now, but the old key is lost
    recovery.screenLockMissing = false;
    await press(tester, 'Try again');
    expect(find.text('Your notes are locked'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('fits a phone in Italian', (tester) async {
    await open(tester, language: 'it');
    expect(find.text('Le tue note sono bloccate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
