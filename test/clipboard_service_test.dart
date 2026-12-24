import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/clipboard_service.dart';

/// Copies without the timer, which would outlive a widget test.
class FakeClipboard implements IClipboardService {
  final secrets = <String>[];

  @override
  Future<void> copySecret(String text) async {
    secrets.add(text);
    await Clipboard.setData(ClipboardData(text: text));
  }
}

void main() {
  String? content;
  var readable = true;

  Future<void> prepare(WidgetTester tester) async {
    content = null;
    readable = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          content = (call.arguments as Map)['text'] as String?;
        }
        if (call.method == 'Clipboard.getData') {
          return readable ? {'text': content} : null;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  testWidgets('a copied secret is removed after a minute', (tester) async {
    await prepare(tester);
    final clipboard = ClipboardService();
    await clipboard.copySecret('1234');
    await tester.pump(const Duration(seconds: 40));
    expect(content, '1234');

    // A new copy starts the minute again
    await clipboard.copySecret('5678');
    await tester.pump(const Duration(seconds: 40));
    expect(content, '5678');
    await tester.pump(const Duration(seconds: 21));
    expect(content, '');
  });

  testWidgets('a text copied later by the user is kept', (tester) async {
    await prepare(tester);
    await ClipboardService().copySecret('1234');
    content = 'shopping list';
    await tester.pump(const Duration(minutes: 2));
    expect(content, 'shopping list');
  });

  testWidgets('an unreadable clipboard is cleared on return', (tester) async {
    await prepare(tester);
    await ClipboardService().copySecret('1234');
    readable = false;
    await tester.pump(const Duration(minutes: 2));
    expect(content, '1234');

    readable = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(content, '');
  });
}
