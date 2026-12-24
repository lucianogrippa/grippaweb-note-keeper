import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:note_keeper/l10n/l10n.dart';

import 'group_repositories_test.dart' show FakeBox, FakeDatabase;
import 'note_search_test.dart' show SearchAuth, SearchGroups;
import 'update_dialog_test.dart' show FakeUpdates;

void main() {
  testWidgets('categories are validated, added and edited', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final createdAt = DateTime(2026, 1, 1);
    final box = FakeBox<NoteCategory>();
    for (final (id, name) in [('a', 'Banks'), ('b', 'Work')]) {
      box.entries[id] = NoteCategory()
        ..id = id
        ..userId = 'user'
        ..name = name
        ..description = 'Description'
        ..createdAt = createdAt
        ..updatedAt = createdAt;
    }
    final categories = NoteCategoryRepository(databaseService: FakeDatabase())
      ..db = box;
    final theme = ThemeController(await SharedPreferences.getInstance());
    locator.registerSingleton<AuthNotifier>(SearchAuth());
    locator.registerSingleton<IUpdateService>(FakeUpdates());
    locator.registerSingleton(LoadingNotifier());
    locator.registerSingleton<INoteGroupRepository>(SearchGroups());
    locator.registerSingleton(NoteCategoryNotifier(categories));
    addTearDown(() async {
      await locator.reset();
      theme.dispose();
    });

    await tester.pumpWidget(
      ThemeControllerScope(
        controller: theme,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    Future<void> saveName(String name) async {
      await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Edit category').first);
    await tester.pumpAndSettle();
    await saveName('');
    expect(find.text('Category name cannot be empty'), findsOneWidget);
    await saveName('Work');
    expect(box.entries['a']!.name, 'Banks');
    expect(find.byType(AlertDialog), findsOneWidget);

    await saveName('Finance');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Finance'), findsOneWidget);
    final saved = box.entries['a']!;
    expect(saved.name, 'Finance');
    expect(saved.userId, 'user');
    expect(saved.createdAt, createdAt);
    expect(saved.updatedAt.isAfter(createdAt), isTrue);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await saveName('x' * 151);
    expect(
      find.text('Category name cannot exceed 150 characters'),
      findsOneWidget,
    );
    await saveName('Travel');
    expect(find.text('Category description cannot be empty'), findsOneWidget);
    expect(box.entries, hasLength(2));
    await tester.enterText(
      find.widgetWithText(TextField, 'Description'),
      'Trips',
    );
    await saveName('Travel');
    expect(find.byType(AlertDialog), findsNothing);
    expect(box.entries.values.last.name, 'Travel');
    expect(box.entries.values.last.userId, 'user');
    expect(tester.takeException(), isNull);
  });
}
