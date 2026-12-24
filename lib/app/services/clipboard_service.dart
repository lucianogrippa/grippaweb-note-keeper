import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

abstract class IClipboardService {
  /// Copies [text] for a short time, and hides it from the previews of the
  /// system where possible.
  Future<void> copySecret(String text);
}

class ClipboardService implements IClipboardService {
  ClipboardService({this.duration = const Duration(minutes: 1)});

  static const _channel = MethodChannel('com.grippaweb.note_keeper/clipboard');

  final Duration duration;
  Timer? _timer;
  String? _secret;
  bool _expired = false;
  AppLifecycleListener? _lifecycle;

  @override
  Future<void> copySecret(String text) async {
    if (Platform.isAndroid) {
      await _channel.invokeMethod<void>('copySecret', text);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
    }
    _secret = text;
    _expired = false;
    _timer?.cancel();
    _timer = Timer(duration, () {
      _expired = true;
      _clear();
    });
    // The clipboard can be unreadable while another application is in use
    _lifecycle ??= AppLifecycleListener(
      onResume: () {
        if (_expired) _clear();
      },
    );
  }

  /// Leaves the clipboard alone if the user has copied something else.
  Future<void> _clear() async {
    try {
      final current = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (current == null) return;
      if (_expired && current == _secret) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
      if (_expired) _secret = null;
    } on PlatformException catch (error) {
      debugPrint('Clipboard not cleared: ${error.code}');
    }
  }
}
