import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/domain/app_update.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/update_platform.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/features/settings/updates_card.dart';
import 'package:note_keeper/features/update/update_dialog.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Without an [update] it behaves as an application already up to date.
class FakeUpdates implements IUpdateService {
  AppUpdate? update;
  Exception? checkError;
  Completer<void>? installation;
  bool opensPage = true;
  int postponed = 0;
  late void Function(UpdateStep, double?) progress;

  @override
  bool checkEnabled = true;

  @override
  Future<void> setCheckEnabled(bool enabled) async => checkEnabled = enabled;

  @override
  Future<AppVersion> installedVersion() async => const AppVersion(1, 0, 1);

  @override
  Future<AppUpdate?> checkIfDue() async => update;

  @override
  Future<AppUpdate?> check() async =>
      checkError == null ? update : throw checkError!;

  @override
  Future<void> postpone() async => postponed++;

  @override
  Future<void> install(
    AppUpdate update, {
    required void Function(UpdateStep step, double? progress) onProgress,
  }) {
    progress = onProgress;
    return (installation = Completer()).future;
  }

  @override
  Future<bool> openPage(AppUpdate update) async => opensPage;
}

AppUpdate createUpdate({bool installable = true}) => AppUpdate(
  version: const AppVersion(1, 1, 0),
  notes: 'Better search\n' * 60,
  page: Uri.parse('https://example.com/v1.1.0'),
  package: installable
      ? UpdatePackage(
          uri: Uri.parse('https://example.com/app.apk'),
          size: 1,
          sha256: '',
        )
      : null,
);

void main() {
  late FakeUpdates updates;

  setUp(() {
    updates = FakeUpdates();
    locator.registerSingleton<IUpdateService>(updates);
  });

  tearDown(() async => locator.reset());

  Future<void> open(
    WidgetTester tester,
    Widget home, {
    String language = 'en',
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openDialog(
    WidgetTester tester, {
    bool installable = true,
    String language = 'en',
  }) async {
    updates.update = createUpdate(installable: installable);
    await open(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => offerUpdateIfDue(context),
          child: const Text('Start'),
        ),
      ),
      language: language,
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
  }

  VoidCallback? later(WidgetTester tester) => tester
      .widget<TextButton>(find.widgetWithText(TextButton, 'Later'))
      .onPressed;

  testWidgets('no dialog without an update', (tester) async {
    await open(tester, const SizedBox());
    await offerUpdateIfDue(tester.element(find.byType(Scaffold)));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final language in ['en', 'it']) {
    testWidgets('the update is described and postponed in $language', (
      tester,
    ) async {
      await openDialog(tester, language: language);
      expect(find.textContaining('1.1.0'), findsOneWidget);
      expect(find.textContaining('Better search'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(updates.postponed, 0);

      await tester.tap(find.text(language == 'en' ? 'Later' : 'Più tardi'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(updates.postponed, 1);
    });
  }

  testWidgets('the installation shows its steps', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Update'));
    updates.progress(UpdateStep.downloading, 0.426);
    await tester.pump();
    expect(find.text('Downloading: 42%'), findsOneWidget);
    expect(later(tester), isNull);

    updates.progress(UpdateStep.backingUp, null);
    await tester.pump();
    expect(find.textContaining('Backing up'), findsOneWidget);
    expect(later(tester), isNull);

    updates.progress(UpdateStep.installing, null);
    await tester.pump();
    expect(find.textContaining('Confirm the installation'), findsOneWidget);
    // The answer of Android may never arrive
    expect(later(tester), isNotNull);
  });

  for (final (error, message) in [
    (const UpdateUnreachableException(), 'GitHub does not answer'),
    (const DamagedUpdateException(), 'not the published one'),
    (const UpdateBackupException(), 'backup failed'),
    (const InstallationCancelledException(), 'Installation cancelled'),
    (const InstallationFailedException(), 'https://example.com/v1.1.0'),
    (const FileSystemException(), 'https://example.com/v1.1.0'),
  ]) {
    testWidgets('reports ${error.runtimeType} and can retry', (tester) async {
      await openDialog(tester);
      await tester.tap(find.text('Update'));
      await tester.pump();
      updates.installation!.completeError(error);
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(find.text('Update'));
      await tester.pump();
      expect(find.textContaining(message), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  }

  testWidgets('without a package the page is opened', (tester) async {
    updates.opensPage = false;
    await openDialog(tester, installable: false);
    expect(find.text('Update'), findsNothing);
    await tester.tap(find.text('Open the download page'));
    await tester.pumpAndSettle();
    expect(find.textContaining('https://example.com/v1.1.0'), findsOneWidget);

    updates.opensPage = true;
    await tester.tap(find.text('Open the download page'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the settings turn off the check and look for updates', (
    tester,
  ) async {
    await open(tester, const SingleChildScrollView(child: UpdatesCard()));
    expect(find.text('Installed version: 1.0.1'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(updates.checkEnabled, isFalse);

    await tester.tap(find.text('Check now'));
    await tester.pumpAndSettle();
    expect(find.text('The app is up to date'), findsOneWidget);

    ScaffoldMessenger.of(
      tester.element(find.byType(UpdatesCard)),
    ).clearSnackBars();
    updates.checkError = const UpdateUnreachableException();
    await tester.tap(find.text('Check now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('GitHub does not answer'), findsOneWidget);

    updates
      ..checkError = null
      ..update = createUpdate();
    await tester.tap(find.text('Check now'));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDialog), findsOneWidget);
  });

  testWidgets('the installed version is the one of pubspec.yaml', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = UpdateService(
      preferences: await SharedPreferences.getInstance(),
      platform: UpdatePlatform(),
      createBackup: () async {},
    );
    final version = await tester.runAsync(service.installedVersion);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('\nversion: $version'));
  });
}
