import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/features/lock/lock_page.dart';

/// Covers the application with [LockPage] when it is not used for some time.
///
/// The pages stay alive behind it, so unsaved texts are not lost.
class InactivityLock extends StatefulWidget {
  const InactivityLock({
    super.key,
    required this.isProtected,
    required this.onSessionEnded,
    required this.child,
  });

  /// Whether the current page needs a session: the others are never locked.
  final bool Function() isProtected;

  /// Must complete when the protected pages are no longer visible.
  final Future<void> Function() onSessionEnded;

  final Widget child;

  @override
  State<InactivityLock> createState() => _InactivityLockState();
}

class _InactivityLockState extends State<InactivityLock>
    with WidgetsBindingObserver {
  static const _checkInterval = Duration(seconds: 5);

  final _autoLock = locator<IAutoLockService>();
  late final Timer _timer;
  bool _locked = false;
  String? _lastText;

  @override
  void initState() {
    super.initState();
    _autoLock.recordActivity();
    HardwareKeyboard.instance.addHandler(_onKey);
    // Registered before the router, to receive the back button first
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(_checkInterval, (_) => _check());
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _check();

  @override
  Future<bool> didPopRoute() async {
    if (!_locked) return false;
    await SystemNavigator.pop();
    return true;
  }

  bool _onKey(KeyEvent event) {
    _onActivity();
    return false;
  }

  void _onActivity() {
    if (_locked) return;
    // After a suspension this can be the first event, before any check
    if (_lockIfExpired()) return;
    _autoLock.recordActivity();
  }

  void _check() {
    if (_locked || _lockIfExpired()) return;
    if (_textChanged()) _autoLock.recordActivity();
    unawaited(_autoLock.save());
  }

  bool _lockIfExpired() {
    if (!_autoLock.isExpired || !widget.isProtected()) return false;
    _lastText = null;
    setState(() => _locked = true);
    return true;
  }

  /// The on-screen keyboard sends neither keys nor touches to the application.
  bool _textChanged() {
    final previous = _lastText;
    _lastText = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>()
        ?.textEditingValue
        .text;
    return previous != null && _lastText != null && previous != _lastText;
  }

  void _unlock() {
    if (!mounted) return;
    _autoLock.recordActivity();
    setState(() => _locked = false);
  }

  Future<void> _endSession() async {
    await widget.onSessionEnded();
    _unlock();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _onActivity(),
    onPointerMove: (_) => _onActivity(),
    onPointerHover: (_) => _onActivity(),
    onPointerSignal: (_) => _onActivity(),
    onPointerPanZoomUpdate: (_) => _onActivity(),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: _locked,
          child: ExcludeFocus(excluding: _locked, child: widget.child),
        ),
        if (_locked)
          // Separate from the navigator and the messages of the pages behind
          HeroControllerScope.none(
            child: ScaffoldMessenger(
              child: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => LockPage(
                    onUnlocked: _unlock,
                    onSessionEnded: _endSession,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
