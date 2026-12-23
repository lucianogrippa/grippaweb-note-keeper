import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/theme/app_theme.dart';
import 'package:note_keeper/features/widgets/delete_dialog.dart';
import 'package:note_keeper/features/widgets/empty_state.dart';
import 'package:note_keeper/features/widgets/item_card.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.create(Brightness.light),
    home: Scaffold(body: child),
  );

  testWidgets('item card separates its tap from the actions', (tester) async {
    var opened = 0;
    var edited = 0;
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 300,
          height: 200,
          child: ItemCard(
            icon: Icons.notes,
            title: 'A very long title ' * 10,
            subtitle: 'Subtitle',
            updatedAt: DateTime(2026, 2, 3),
            onTap: () => opened++,
            body: const Text('Body'),
            actions: [
              IconButton(
                onPressed: () => edited++,
                icon: const Icon(Icons.edit),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Modified: Feb 3, 2026'), findsOneWidget);
    await tester.tap(find.text('Body'));
    expect((opened, edited), (1, 0));
    await tester.tap(find.byIcon(Icons.edit));
    expect((opened, edited), (1, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('section card and empty state show their texts', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            SectionCard(
              icon: Icons.language,
              title: 'Section',
              children: [Text('Child')],
            ),
            Expanded(
              child: EmptyState(icon: Icons.search, message: 'Nothing here'),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Section'), findsOneWidget);
    expect(find.text('Child'), findsOneWidget);
    expect(find.text('Nothing here'), findsOneWidget);
  });

  testWidgets('a deletion needs an explicit confirmation', (tester) async {
    bool? confirmed;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => confirmed = await confirmDelete(
              context,
              title: 'Title',
              message: 'Message',
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    Future<void> open() async {
      confirmed = null;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Message'), findsOneWidget);
    }

    await open();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);

    await open();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);

    await open();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });
}
