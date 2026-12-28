import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/notifiers/note_groups_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_deletion_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/features/account_deletion/delete_account_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

import 'note_search_test.dart' show SearchAuth, SearchCategories, SearchGroups;

class FakeDeletion implements IAccountDeletionService {
  Object? error;
  bool? deletedCopies;

  @override
  Future<void> deleteAccount({
    required String password,
    required bool deleteCopies,
  }) async {
    if (password != 'Password1!') throw const InvalidAccountPasswordException();
    if (error != null) throw error!;
    deletedCopies = deleteCopies;
  }
}

class LogoutAuth extends SearchAuth {
  bool loggedOut = false;

  @override
  Future<void> logout() async => loggedOut = true;
}

void main() {
  late FakeDeletion deletion;
  late LogoutAuth auth;
  late NoteCategoryNotifier categories;

  setUp(() async {
    deletion = FakeDeletion();
    auth = LogoutAuth();
    final repository = SearchCategories();
    categories = NoteCategoryNotifier(repository)
      ..categoryList = repository.categories.toSet();
    locator.registerSingleton<IAccountDeletionService>(deletion);
    locator.registerSingleton<AuthNotifier>(auth);
    locator.registerSingleton(categories);
    locator.registerSingleton(NoteGroupsNotifier(repository, SearchGroups()));
  });

  tearDown(() async => locator.reset());

  Future<void> openDialog(
    WidgetTester tester, {
    String button = 'Delete account',
    Locale locale = const Locale('en'),
    Size size = const Size(800, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: DeleteAccountCard()),
          ),
        ),
        GoRoute(
          path: '/registration',
          builder: (_, _) => const Scaffold(body: Text('Registration')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, button));
    await tester.pumpAndSettle();
  }

  final confirm = find.widgetWithText(FilledButton, 'Delete account');
  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(confirm).onPressed != null;
  String shownCode(WidgetTester tester) =>
      tester.widget<SelectableText>(find.byType(SelectableText)).data!;

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextField, label), text);
    await tester.pumpAndSettle();
  }

  testWidgets('needs both the code and the password', (tester) async {
    await openDialog(tester);
    expect(enabled(tester), isFalse);
    await type(tester, 'Current password', 'Password1!');
    expect(enabled(tester), isFalse);
    await type(tester, 'Confirmation code', 'WRONG');
    expect(enabled(tester), isFalse);
    await type(
      tester,
      'Confirmation code',
      shownCode(tester).toLowerCase().replaceAll('-', ' '),
    );
    expect(enabled(tester), isTrue);
    await type(tester, 'Current password', '');
    expect(enabled(tester), isFalse);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(deletion.deletedCopies, isNull);
    expect(auth.loggedOut, isFalse);
    expect(categories.categoryList, isNotEmpty);
  });

  testWidgets('deletes the account and opens the registration', (tester) async {
    await openDialog(tester);
    await type(tester, 'Confirmation code', shownCode(tester));
    await type(tester, 'Current password', 'Password1!');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    // The backups are kept unless requested
    expect(deletion.deletedCopies, isFalse);
    expect(auth.loggedOut, isTrue);
    expect(categories.categoryList, isEmpty);
    expect(find.text('Registration'), findsOneWidget);
  });

  testWidgets('errors are explained and can be corrected', (tester) async {
    await openDialog(tester);
    await tester.tap(find.byType(Checkbox));
    await type(tester, 'Confirmation code', shownCode(tester));
    await type(tester, 'Current password', 'Wrong123!');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Invalid password'), findsOneWidget);

    await type(tester, 'Current password', 'Password1!');
    for (final (error, message) in [
      (const BackupInProgressException(), 'operation is in progress'),
      (const FileSystemException('Denied'), 'folder is not accessible'),
      (StateError('unexpected'), 'was not deleted. Try again'),
    ]) {
      deletion.error = error;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
    }
    deletion.error = null;
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(deletion.deletedCopies, isTrue);
    expect(find.text('Registration'), findsOneWidget);
  });

  testWidgets('fits a phone screen in Italian', (tester) async {
    await openDialog(
      tester,
      button: 'Elimina account',
      locale: const Locale('it'),
      size: const Size(360, 700),
    );
    expect(find.text('Codice di conferma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
