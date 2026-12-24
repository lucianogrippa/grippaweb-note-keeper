import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/notifiers/note_groups_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/home/home_page.dart';
import 'package:note_keeper/features/lock/lock_page.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auto_lock_service_test.dart' show FakeAutoLock;
import 'note_search_test.dart' show SearchCategories, SearchGroups;
import 'notes_repository_test.dart'
    show NoteTestDatabase, NoteTestStorage, NotesBox;
import 'recovery_page_test.dart' show FakeRecovery;
import 'theme_test.dart' show ThemeAccount, ThemeStorage;
import 'update_dialog_test.dart' show FakeUpdates;

class LockAccount extends ThemeAccount {
  bool signedIn = true;
  bool failing = false;

  @override
  Future<bool> verifyCurrentPassword(String password) async {
    if (failing) throw StateError('Box closed');
    return signedIn && password == 'Password1!';
  }

  @override
  Future<AuthState> checkSessionFromStoredToken() async => signedIn
      ? await super.checkSessionFromStoredToken()
      : AuthState.unauthenticated();

  @override
  Future<AuthState> logout() async {
    signedIn = false;
    return AuthState.unauthenticated();
  }
}

void main() {
  late FakeAutoLock autoLock;
  late LockAccount account;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    final preferences = await SharedPreferences.getInstance();
    final categories = SearchCategories();
    for (final category in categories.categories) {
      category
        ..description = 'Description'
        ..createdAt = DateTime(2026)
        ..updatedAt = DateTime(2026);
    }
    locator.registerSingleton<IAutoLockService>(autoLock);
    locator.registerSingleton<IAccountService>(account);
    locator.registerSingleton<IUpdateService>(FakeUpdates());
    locator.registerSingleton<IRecoveryService>(FakeRecovery());
    locator.registerSingleton<IStorageService>(ThemeStorage());
    locator.registerSingleton(LoadingNotifier());
    locator.registerSingleton(AuthNotifier());
    locator.registerSingleton(NoteCategoryNotifier(categories));
    final groups = SearchGroups();
    locator.registerSingleton(NoteGroupsNotifier(categories, groups));
    locator.registerSingleton<INoteGroupRepository>(groups);
    locator.registerSingleton<INoteRepository>(
      NoteRepository(
        databaseService: NoteTestDatabase(),
        storageService: NoteTestStorage(),
      )..db = NotesBox(),
    );
    locator.registerSingleton(ThemeController(preferences));
    locator.registerSingleton(LocaleController(preferences));
    addTearDown(locator.reset);
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
  }

  /// Lets the periodic check run.
  Future<void> expire(WidgetTester tester) async {
    autoLock.expired = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> unlock(WidgetTester tester, String password) async {
    final field = find.descendant(
      of: find.byType(LockPage),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, password);
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
  }

  setUp(() {
    autoLock = FakeAutoLock();
    account = LockAccount();
  });

  testWidgets('hides the pages and keeps unsaved texts', (tester) async {
    await start(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Unsaved');
    await tester.pumpAndSettle();

    await expire(tester);
    expect(find.text('App locked'), findsOneWidget);
    expect(find.text('Unsaved'), findsNothing);
    expect(find.text('Work'), findsNothing);

    await unlock(tester, 'Wrong1!');
    expect(find.text('Invalid password'), findsOneWidget);
    expect(find.text('Unsaved'), findsNothing);

    await unlock(tester, 'Password1!');
    expect(find.byType(LockPage), findsNothing);
    expect(find.text('Unsaved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the first touch after a suspension locks', (tester) async {
    await start(tester);
    autoLock.expired = true;
    await tester.tapAt(const Offset(5, 300));
    await tester.pumpAndSettle();
    expect(find.byType(LockPage), findsOneWidget);
  });

  testWidgets('returning to the application locks', (tester) async {
    await start(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    autoLock.expired = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(LockPage), findsOneWidget);
  });

  testWidgets('touches, keys and typed texts are activity', (tester) async {
    await start(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    var before = autoLock.activities;
    await tester.sendKeyEvent(LogicalKeyboardKey.shift);
    expect(autoLock.activities, greaterThan(before));

    // The on-screen keyboard changes the text without any key event
    await tester.showKeyboard(find.byType(TextField).first);
    await tester.pump(const Duration(seconds: 5));
    before = autoLock.activities;
    await tester.pump(const Duration(seconds: 5));
    expect(autoLock.activities, before);
    tester.testTextInput.enterText('Typed');
    await tester.pump(const Duration(seconds: 5));
    expect(autoLock.activities, before + 1);
  });

  testWidgets('the back button does not reach the pages behind', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await start(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await expire(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, contains('SystemNavigator.pop'));

    await unlock(tester, 'Password1!');
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('an error does not unlock', (tester) async {
    await start(tester);
    await expire(tester);
    account.failing = true;
    await unlock(tester, 'Password1!');
    expect(find.byType(LockPage), findsOneWidget);
    expect(
      find.text('Could not complete the operation. Try again.'),
      findsOneWidget,
    );
  });

  for (final logout in [true, false]) {
    testWidgets('opens the login page, logout: $logout', (tester) async {
      await start(tester);
      await expire(tester);
      if (logout) {
        await tester.tap(find.text('Logout'));
      } else {
        // The session has expired in the meantime
        account.signedIn = false;
        await tester.enterText(find.byType(TextField), 'Password1!');
        await tester.tap(find.text('Unlock'));
      }
      // The notes must not appear, not even during the transition
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(find.text('Work'), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(LockPage), findsNothing);
      expect(find.byType(HomePage), findsNothing);

      // Pages without a session are never locked
      await expire(tester);
      expect(find.byType(LockPage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
