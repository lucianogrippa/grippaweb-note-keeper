// Creates the screenshots of the documentation site, with invented data:
//   flutter test tool/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/notifiers/note_groups_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/theme/app_theme.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/home/groups_page.dart';
import 'package:note_keeper/features/home/home_page.dart';
import 'package:note_keeper/features/home/notes_page.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/features/registration/registration_page.dart';
import 'package:note_keeper/features/settings/settings_page.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/groups_page_test.dart' show FakeAccountService;
import '../test/note_search_test.dart'
    show SearchAuth, SearchCategories, SearchGroups;
import '../test/notes_repository_test.dart'
    show NoteTestDatabase, NoteTestStorage, NotesBox;
import '../test/settings_page_test.dart' show FakeBackups;

const _outputFolder = 'site/images';
const _phone = Size(390, 780);
const _desktop = Size(1200, 760);

final _date = DateTime(2026, 12, 20);

Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in family['fonts'] as List) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _registerSampleData() async {
  final categories = SearchCategories();
  categories.categories
    ..clear()
    ..addAll([
      for (final (index, (name, description)) in const [
        ('Banche e finanze', 'Conti correnti, carte e mutuo'),
        ('Abbonamenti', 'TV, musica e riviste'),
        ('Casa', 'Utenze, contratti e garanzie'),
        ('Lavoro', 'Accessi e contatti utili'),
        ('Viaggi', 'Prenotazioni e programmi fedeltà'),
      ].indexed)
        NoteCategory()
          ..id = '$index'
          ..userId = 'user'
          ..name = name
          ..description = description
          ..createdAt = _date
          ..updatedAt = _date,
    ]);

  final groups = SearchGroups();
  for (final name in ['Banca Esempio', 'Carta prepagata', 'Mutuo']) {
    await groups.createGroup(
      NoteGroups()
        ..id = ''
        ..categoriesId = '0'
        ..name = name,
    );
  }
  for (final group in groups.groups.values) {
    group.updatedAt = _date;
  }

  final box = NotesBox();
  final notes = NoteRepository(
    databaseService: NoteTestDatabase(),
    storageService: NoteTestStorage(),
  )..db = box;
  for (final (title, description, content, encrypted) in const [
    ('PIN carta', 'Carta di debito', '00000', true),
    ('Filiale', '', 'Via Roma 1\nLun-Ven 8:30-13:30', false),
    ('Mobile token', 'App della banca', 'codice', true),
    ('Assistenza', 'Numero verde', '800 000 000', false),
  ]) {
    await notes.createNote(
      Notes()
        ..id = ''
        ..groupsId = '0'
        ..title = title
        ..description = description
        ..content = content
        ..isEncrypted = encrypted,
    );
  }
  for (final note in box.entries.values) {
    note.updatedAt = _date;
  }

  final settings = SettingsService();
  await settings.load();
  locator.registerSingleton<ISettingsService>(settings);
  locator.registerSingleton<IBackupService>(FakeBackups());
  locator.registerSingleton<INoteCategoryRepository>(categories);
  locator.registerSingleton<INoteGroupRepository>(groups);
  locator.registerSingleton<INoteRepository>(notes);
  locator.registerSingleton<IAccountService>(FakeAccountService());
  locator.registerSingleton<AuthNotifier>(SearchAuth());
  locator.registerSingleton(LoadingNotifier());
  locator.registerSingleton(NoteCategoryNotifier(categories));
  locator.registerSingleton(NoteGroupsNotifier(categories, groups));
  locator.registerSingleton(
    LocaleController(await SharedPreferences.getInstance()),
  );
}

GoRouter _createRouter(String location) => GoRouter(
  initialLocation: location,
  routes: [
    GoRoute(path: '/home', builder: (_, _) => const HomePage()),
    GoRoute(
      path: '/groups/:id',
      builder: (_, state) =>
          GroupsPage(categoryId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/notes/:id',
      builder: (_, state) => NotesPage(groupId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/registration', builder: (_, _) => const RegistrationPage()),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
  ],
);

void main() {
  setUp(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    await _registerSampleData();
  });

  tearDown(() async => locator.reset());

  for (final (name, location, size, brightness) in const [
    ('home', '/home', _desktop, Brightness.light),
    ('groups-phone', '/groups/0', _phone, Brightness.light),
    ('notes', '/notes/0', _desktop, Brightness.light),
    ('notes-phone', '/notes/0', _phone, Brightness.light),
    ('notes-phone-dark', '/notes/0', _phone, Brightness.dark),
    ('registration', '/registration', Size(700, 1060), Brightness.light),
    ('settings', '/settings', Size(1200, 1000), Brightness.light),
  ]) {
    testWidgets('screenshot $name', (tester) async {
      debugDisableShadows = false;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final themeController = ThemeController(
        await SharedPreferences.getInstance(),
      );
      final router = _createRouter(location);
      addTearDown(themeController.dispose);
      addTearDown(router.dispose);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: ThemeControllerScope(
            controller: themeController,
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              locale: const Locale('it'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.create(brightness),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('$_outputFolder/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
      });
      // The test framework requires the default value at the end of each test
      debugDisableShadows = true;
    });
  }
}
