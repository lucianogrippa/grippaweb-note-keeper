import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/account_copy/account_copy_card.dart';
import 'package:note_keeper/features/registration/registration_page.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_page_test.dart' show PasswordAccount;
import 'transfer_page_test.dart' show FakeNetwork, TransferFileSelector;

const _code = 'AAAA-BBBB';

class FakeAccountCopy implements IAccountCopyService {
  Object? error;
  String? directory;
  int installed = 0;

  @override
  Future<EncryptedTransfer> encryptAccount() async {
    if (error != null) throw error!;
    return const EncryptedTransfer(content: 'account', code: _code);
  }

  @override
  Future<TransferExport> exportAccount({required String directory}) async {
    this.directory = directory;
    return const TransferExport(path: '/folder/account', code: _code);
  }

  @override
  Future<void> installAccount(
    Uint8List content, {
    required String code,
    required String password,
  }) async {
    if (error != null) throw error!;
    if (code != _code) throw const InvalidTransferCodeException();
    if (password != 'Password1!') throw const InvalidBackupPasswordException();
    installed++;
  }
}

void main() {
  late FakeAccountCopy copies;
  late FakeNetwork network;
  late TransferFileSelector files;
  late ThemeController theme;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    theme = ThemeController(await SharedPreferences.getInstance());
    copies = FakeAccountCopy();
    network = FakeNetwork();
    files = TransferFileSelector()..selected = '/folder';
    FileSelectorPlatform.instance = files;
    locator.registerSingleton<IAccountCopyService>(copies);
    locator.registerSingleton<INetworkTransferService>(network);
    locator.registerSingleton<IAccountService>(PasswordAccount());
  });

  tearDown(() async {
    theme.dispose();
    await locator.reset();
  });

  Future<void> open(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(800, 1400),
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Login page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ThemeControllerScope(
        controller: theme,
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// Types [text] in the only field of the open dialog.
  Future<void> answer(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tap(tester, 'Continue');
  }

  group('send', () {
    const card = Scaffold(
      body: SingleChildScrollView(child: AccountCopyCard()),
    );

    testWidgets('the account is saved to a file', (tester) async {
      await open(tester, card);
      await tap(tester, 'Save to file');
      await answer(tester, 'Wrong123!');
      expect(find.text('Invalid password'), findsOneWidget);
      expect(copies.directory, isNull);

      await tap(tester, 'Save to file');
      await answer(tester, 'Password1!');
      expect(copies.directory, '/folder');
      expect(find.widgetWithText(SelectableText, _code), findsOneWidget);
      expect(find.text('Invalid password'), findsNothing);
    });

    testWidgets('the account is sent while the dialog is open', (tester) async {
      await open(tester, card);
      await tap(tester, 'Send via Wi-Fi');
      await tester.enterText(find.byType(TextField), 'Password1!');
      await tester.tap(find.text('Continue'));
      // The progress of the dialog never settles
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(network.shared, 'account');
      expect(find.widgetWithText(SelectableText, _code), findsOneWidget);
      expect(find.textContaining('I already have an account'), findsOneWidget);
      expect(network.current.closed, isFalse);
      network.current.status.value = ShareStatus.delivered;
      await tester.pumpAndSettle();
      await tap(tester, 'Close');
      expect(network.current.closed, isTrue);
    });

    testWidgets('errors are explained', (tester) async {
      await open(tester, card);
      for (final (error, message) in [
        (const BackupInProgressException(), 'backup'),
        (const AccountTooLargeException(), 'too big'),
        (StateError('unexpected'), 'Could not copy the account'),
      ]) {
        copies.error = error;
        await tap(tester, 'Send via Wi-Fi');
        await answer(tester, 'Password1!');
        expect(find.textContaining(message), findsOneWidget);
      }
      expect(network.shared, isNull);
    });
  });

  group('receive', () {
    Future<void> openReceive(WidgetTester tester) async {
      await open(tester, const RegistrationPage());
      await tap(tester, 'I already have an account');
      expect(find.text('Register'), findsNothing);
    }

    testWidgets('from a file', (tester) async {
      await openReceive(tester);
      await tap(tester, 'Choose file');
      await answer(tester, _code);
      await answer(tester, 'Password1!');
      expect(copies.installed, 1);
      expect(find.text('Login page'), findsOneWidget);
    });

    testWidgets('via Wi-Fi, keeping the values after an error', (tester) async {
      await openReceive(tester);
      await tap(tester, 'Receive via Wi-Fi');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Address'),
        '192.168.1.20',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Code'), _code);
      await tap(tester, 'Continue');
      await answer(tester, 'Wrong123!');
      expect(find.text('Invalid password'), findsOneWidget);
      expect(find.text('Login page'), findsNothing);

      await tap(tester, 'Receive via Wi-Fi');
      expect(find.text(_code), findsOneWidget);
      await tap(tester, 'Continue');
      await answer(tester, 'Password1!');
      expect(copies.installed, 1);
      expect(find.text('Login page'), findsOneWidget);
    });

    testWidgets('errors are explained', (tester) async {
      await openReceive(tester);
      for (final (error, message) in [
        (const AccountAlreadyExistsException(), 'already has an account'),
        (const InvalidTransferCodeException(), 'The code is wrong'),
        (StateError('unexpected'), 'was not copied'),
      ]) {
        copies.error = error;
        await tap(tester, 'Choose file');
        await answer(tester, _code);
        await answer(tester, 'Password1!');
        expect(find.textContaining(message), findsOneWidget);
      }
      expect(find.text('Login page'), findsNothing);
    });

    testWidgets('the typed profile is kept when going back', (tester) async {
      await open(tester, const RegistrationPage());
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your first name'),
        'Mario',
      );
      await tester.pumpAndSettle();
      await tap(tester, 'I already have an account');
      await tap(tester, 'Create a new account');
      expect(find.text('Mario'), findsOneWidget);
    });
  });

  testWidgets('both sections fit a phone screen in Italian', (tester) async {
    const phone = Size(360, 700);
    const italian = Locale('it');
    await open(
      tester,
      const Scaffold(body: SingleChildScrollView(child: AccountCopyCard())),
      size: phone,
      locale: italian,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await open(tester, const RegistrationPage(), size: phone, locale: italian);
    await tap(tester, 'Ho già un account');
    expect(find.text('Crea un nuovo account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
