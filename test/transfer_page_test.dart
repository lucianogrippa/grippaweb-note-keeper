import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/clipboard_service.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:note_keeper/app/services/transfer_service.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/features/transfer/transfer_page.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_page_test.dart' show FakeFileSelector, PasswordAccount;
import 'clipboard_service_test.dart' show FakeClipboard;

class TransferFileSelector extends FakeFileSelector {
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => XFile.fromData(Uint8List.fromList([1, 2, 3]));
}

class FakeTransfers implements ITransferService {
  final date = DateTime(2026, 2, 3, 14, 5);
  List<TransferCategory>? exported;
  String? directory;
  String? code;
  int imported = 0;

  @override
  Future<List<TransferCategory>> loadItems(String userId) async => [
    TransferCategory(
      category: NoteCategory()
        ..id = 'c1'
        ..name = 'Banks',
      groups: [
        TransferGroup(
          group: NoteGroups()
            ..id = 'g1'
            ..name = 'Unicredit',
          notes: [
            for (final title in ['PIN', 'Address'])
              Notes()
                ..id = title
                ..title = title
                ..isEncrypted = title == 'PIN',
          ],
        ),
      ],
    ),
    TransferCategory(
      category: NoteCategory()
        ..id = 'c2'
        ..name = 'Work',
      groups: [],
    ),
  ];

  @override
  Future<EncryptedTransfer> encryptItems(List<TransferCategory> items) async {
    exported = items;
    return const EncryptedTransfer(content: 'encrypted', code: 'AAAA-BBBB');
  }

  @override
  Future<TransferExport> exportItems(
    List<TransferCategory> items, {
    required String directory,
  }) async {
    exported = items;
    this.directory = directory;
    return const TransferExport(path: '/folder/file', code: 'AAAA-BBBB');
  }

  @override
  Future<ImportPlan> prepareImport(
    Uint8List file, {
    required String code,
    required String userId,
  }) async {
    if (code != 'AAAA-BBBB') throw const InvalidTransferCodeException();
    return ImportPlan(
      exportedAt: date,
      items: const [
        ImportItem(
          type: TransferItemType.note,
          action: ImportAction.replace,
          path: ['Banks', 'Unicredit', 'PIN'],
        ),
        ImportItem(
          type: TransferItemType.note,
          action: ImportAction.add,
          path: ['Banks', 'Unicredit', 'Address'],
          renamedTo: 'Address (2)',
        ),
      ],
      categories: [],
      groups: [],
      notes: [Notes()],
    );
  }

  @override
  Future<void> applyImport(ImportPlan plan) async => imported++;
}

class FakeShare implements NetworkShare {
  bool closed = false;

  @override
  final addresses = ['192.168.1.20', '10.0.0.5'];

  @override
  final ValueNotifier<ShareStatus> status = ValueNotifier(ShareStatus.waiting);

  @override
  Future<void> close() async => closed = true;
}

class FakeNetwork implements INetworkTransferService {
  final current = FakeShare();
  bool connected = true;
  String? shared;

  @override
  Future<NetworkShare> share(String encryptedContent) async {
    if (!connected) throw const NoLocalNetworkException();
    shared = encryptedContent;
    return current;
  }

  @override
  Future<Uint8List> receive(String address) async =>
      address == '192.168.1.20'
      ? Uint8List(3)
      : throw const DeviceUnreachableException();
}

void main() {
  late FakeNetwork network;
  late FakeTransfers transfers;
  late TransferFileSelector files;

  setUp(() {
    transfers = FakeTransfers();
    files = TransferFileSelector();
    FileSelectorPlatform.instance = files;
    network = FakeNetwork();
    locator.registerSingleton<INetworkTransferService>(network);
    locator.registerSingleton<ITransferService>(transfers);
    locator.registerSingleton<IAccountService>(PasswordAccount());
    locator.registerSingleton<IClipboardService>(FakeClipboard());
  });

  tearDown(() async => locator.reset());

  Future<void> openPage(
    WidgetTester tester, {
    Size size = const Size(1000, 1400),
    Locale locale = const Locale('en'),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final theme = ThemeController(await SharedPreferences.getInstance());
    addTearDown(theme.dispose);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ThemeControllerScope(
        controller: theme,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const TransferPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder checkbox(String name) => find.byWidgetPredicate(
    (widget) => widget is Checkbox && widget.semanticLabel == name,
  );

  Future<void> confirm(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  Finder exportButton() => find.widgetWithText(FilledButton, 'Save to file');

  testWidgets('exports only the selected items', (tester) async {
    files.selected = '/folder';
    await openPage(tester);
    expect(tester.widget<FilledButton>(exportButton()).onPressed, isNull);

    await tester.tap(checkbox('Banks'));
    await tester.pumpAndSettle();
    expect(find.text('2 items selected'), findsOneWidget);
    await tester.tap(find.text('Banks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unicredit'));
    await tester.pumpAndSettle();
    await tester.tap(checkbox('PIN'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox('Banks')).value, isNull);
    expect(tester.widget<Checkbox>(checkbox('Unicredit')).value, isNull);
    expect(tester.widget<Checkbox>(checkbox('Work')).value, isFalse);

    await tester.tap(exportButton());
    await tester.pumpAndSettle();
    await confirm(tester, 'wrong');
    expect(find.text('Invalid password'), findsOneWidget);
    expect(transfers.exported, isNull);

    await tester.tap(exportButton());
    await tester.pumpAndSettle();
    await confirm(tester, 'Password1!');
    expect(find.text('AAAA-BBBB'), findsOneWidget);
    expect(find.text('File: /folder/file'), findsOneWidget);
    expect(transfers.directory, '/folder');
    final category = transfers.exported!.single;
    expect(category.category.name, 'Banks');
    expect(category.groups.single.notes.single.title, 'Address');
  });

  testWidgets('closing the folder dialog exports nothing', (tester) async {
    await openPage(tester);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(exportButton());
    await tester.pumpAndSettle();
    await confirm(tester, 'Password1!');
    expect(transfers.exported, isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('3 items selected'), findsOneWidget);
  });

  testWidgets('shows a preview before importing', (tester) async {
    await openPage(tester);
    Future<void> chooseFile() async {
      await tester.tap(find.text('Choose file'));
      await tester.pumpAndSettle();
    }

    await chooseFile();
    await confirm(tester, 'wrong');
    expect(
      find.text('The code is wrong or the data is damaged'),
      findsOneWidget,
    );

    await chooseFile();
    await confirm(tester, 'AAAA-BBBB');
    expect(find.text('Banks / Unicredit / PIN'), findsOneWidget);
    expect(
      find.text('Banks / Unicredit / Address → Address (2)'),
      findsOneWidget,
    );
    expect(find.text('New: 0 categories, 0 groups, 1 note'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(transfers.imported, 0);

    await chooseFile();
    await confirm(tester, 'AAAA-BBBB');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Import'),
      ),
    );
    await tester.pumpAndSettle();
    expect(transfers.imported, 1);
    expect(find.text('Import completed'), findsOneWidget);
  });

  testWidgets('sends via Wi-Fi only while the dialog is open', (tester) async {
    await openPage(tester);
    await tester.tap(checkbox('Work'));
    await tester.pumpAndSettle();
    final send = find.widgetWithText(FilledButton, 'Send via Wi-Fi');

    network.connected = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    await confirm(tester, 'Password1!');
    expect(find.textContaining('No local network found'), findsOneWidget);

    network.connected = true;
    await tester.tap(send);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Password1!');
    await tester.tap(find.text('Continue'));
    // The progress bar never settles while waiting
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(network.shared, 'encrypted');
    expect(find.text('192.168.1.20'), findsOneWidget);
    expect(find.text('AAAA-BBBB'), findsOneWidget);
    expect(find.text('Waiting for the other device...'), findsOneWidget);
    expect(network.current.closed, isFalse);

    network.current.status.value = ShareStatus.delivered;
    await tester.pumpAndSettle();
    expect(find.textContaining('Data sent.'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(network.current.closed, isTrue);
  });

  testWidgets('receives via Wi-Fi and keeps the typed values', (tester) async {
    await openPage(tester);
    Future<void> receive(String address) async {
      await tester.tap(find.text('Receive via Wi-Fi'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Address'),
        address,
      );
    }

    await receive('192.168.1.99');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Code'),
      'AAAA-BBBB',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The other device does not answer'),
      findsOneWidget,
    );

    await receive('192.168.1.20');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Import preview'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Import'),
      ),
    );
    await tester.pumpAndSettle();
    expect(transfers.imported, 1);
  });

  testWidgets('fits a phone screen in Italian', (tester) async {
    await openPage(
      tester,
      size: const Size(360, 640),
      locale: const Locale('it'),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Scegli file'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'AAAA-BBBB');
    await tester.tap(find.text('Continua'));
    await tester.pumpAndSettle();
    expect(find.text("Anteprima dell'importazione"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
