import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/features/settings/settings_page.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'groups_page_test.dart' show FakeAccountService;
import 'update_dialog_test.dart' show FakeUpdates;

class FakeBackups implements IBackupService {
  final entries = [
    BackupEntry(
      createdAt: DateTime(2026, 2, 3, 14, 5),
      path: '',
      automatic: true,
      archiveName: 'backup_1',
    ),
  ];
  int created = 0;
  Exception? restoreError;
  bool available = true;

  @override
  Future<List<BackupEntry>> listBackups() async =>
      available ? entries : throw const FileSystemException('Denied');

  @override
  Future<bool> isLocationWritable(String location) async =>
      location == '/writable';

  @override
  Future<BackupEntry> createBackup({bool automatic = false}) async {
    created++;
    return entries.first;
  }

  @override
  Future<void> restoreBackup(
    BackupEntry backup, {
    required String password,
  }) async => throw restoreError!;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFileSelector extends FileSelectorPlatform {
  String? selected;

  @override
  Future<String?> getDirectoryPathWithOptions(
    FileDialogOptions options,
  ) async => selected;

  @override
  Future<String?> getDirectoryPath({
    String? initialDirectory,
    String? confirmButtonText,
  }) async => selected;
}

class PasswordAccount extends FakeAccountService {
  @override
  Future<bool> verifyCurrentPassword(String password) async =>
      password == 'Password1!';
}

void main() {
  late SettingsService settings;
  late LocaleController locale;
  late FakeBackups backups;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsService();
    await settings.load();
    locale = LocaleController(await SharedPreferences.getInstance());
    backups = FakeBackups();
    locator.registerSingleton<ISettingsService>(settings);
    locator.registerSingleton<IBackupService>(backups);
    locator.registerSingleton<IUpdateService>(FakeUpdates());
    locator.registerSingleton<IAccountService>(PasswordAccount());
    locator.registerSingleton(locale);
  });

  tearDown(() async => locator.reset());

  Future<void> openSettings(
    WidgetTester tester, {
    Size size = const Size(1200, 1700),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: locale,
        builder: (context, _) => MaterialApp(
          locale: locale.locale,
          localeResolutionCallback: LocaleController.resolve,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(
    WidgetTester tester,
    String current,
    String next, {
    int index = 0,
  }) async {
    await tester.tap(find.text(current).at(index));
    await tester.pumpAndSettle();
    await tester.tap(find.text(next).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the language changes immediately and is saved', (tester) async {
    await openSettings(tester);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Date: Feb 3, 2026 14:05'), findsOneWidget);
    expect(find.text('Automatic'), findsOneWidget);

    await choose(tester, 'Device language', 'Italiano');
    expect(find.text('Impostazioni'), findsOneWidget);
    expect(find.text('Data: 3 feb 2026 14:05'), findsOneWidget);
    expect(find.text('Automatico'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(LocaleController(preferences).locale, const Locale('it'));

    await choose(tester, 'Italiano', 'Lingua del dispositivo');
    expect(find.text('Settings'), findsOneWidget);
    expect(LocaleController(preferences).locale, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session duration and backup retention are saved', (
    tester,
  ) async {
    await openSettings(tester);
    await choose(tester, '30 days', 'Never deleted', index: 1);
    await choose(tester, '30 days', 'Login at every start');
    await choose(tester, '5 minutes', '15 minutes');
    await tester.tap(find.byType(Switch).first);
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();

    expect(find.text('Settings saved'), findsOneWidget);
    final saved = await SettingsService().load();
    expect(saved.maxDurationSessionInHH, 0);
    expect(saved.maxBackupDays, 0);
    expect(saved.autoLockMinutes, 15);
    expect(saved.automaticBackupEnabled, isTrue);
  });

  testWidgets('an unavailable backup folder is reported', (tester) async {
    backups.available = false;
    await openSettings(tester);
    expect(
      find.text('The backup folder is not accessible. Choose another one.'),
      findsOneWidget,
    );
    expect(find.text('No backups available'), findsOneWidget);
  });

  testWidgets('only a writable backup folder can be chosen', (tester) async {
    final original = FileSelectorPlatform.instance;
    final selector = FakeFileSelector();
    FileSelectorPlatform.instance = selector;
    addTearDown(() => FileSelectorPlatform.instance = original);
    await openSettings(tester);

    selector.selected = '/denied';
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('/denied'), findsNothing);
    expect(find.textContaining('not accessible'), findsOneWidget);

    selector.selected = '/writable';
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('/writable'), findsOneWidget);
    expect(find.textContaining('not accessible'), findsNothing);
  });

  testWidgets('a backup requires the current password', (tester) async {
    await openSettings(tester);
    Future<void> createBackup(String password) async {
      await tester.tap(find.text('Create backup'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), password);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
    }

    await createBackup('Wrong123!');
    expect(find.text('Invalid password'), findsWidgets);
    expect(backups.created, 0);

    await createBackup('Password1!');
    expect(backups.created, 1);
  });

  for (final (error, message) in [
    (const InvalidBackupPasswordException(), 'Password non valida'),
    (
      const BackupInProgressException(),
      "È già in corso un'operazione di backup",
    ),
    (const FormatException(), 'Impossibile ripristinare il backup'),
  ]) {
    testWidgets('restore reports ${error.runtimeType}', (tester) async {
      await locale.setLocale(const Locale('it'));
      backups.restoreError = error;
      await openSettings(tester);
      await tester.tap(find.text('Ripristina'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 feb 2026 14:05'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'Password1!');
      await tester.tap(find.text('Conferma'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  for (final languageCode in ['en', 'it']) {
    testWidgets('settings fit a phone in $languageCode', (tester) async {
      await locale.setLocale(Locale(languageCode));
      await openSettings(tester, size: const Size(360, 2000));
      expect(tester.takeException(), isNull);
    });
  }
}
