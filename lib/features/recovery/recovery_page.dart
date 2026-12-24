import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/features/widgets/auth_scaffold.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Shown when there is a database but its key cannot be read.
class RecoveryPage extends StatefulWidget {
  const RecoveryPage({super.key});

  @override
  State<RecoveryPage> createState() => _RecoveryPageState();
}

class _RecoveryPageState extends State<RecoveryPage> {
  final _recovery = locator<IRecoveryService>();
  final _masterPassword = TextEditingController();
  bool _canRecover = false;
  bool _needsScreenLock = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _masterPassword.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final needsScreenLock = await _recovery.needsScreenLock();
    final canRecover = await _recovery.canRecover();
    if (!mounted) return;
    setState(() {
      _needsScreenLock = needsScreenLock;
      _canRecover = canRecover;
    });
  }

  /// Leaves the page if [operation] succeeds, otherwise shows [failure].
  Future<void> _run(Future<bool> Function() operation, String failure) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      // Lets the page show that it is busy: deriving the key is slow
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!await operation()) error = failure;
    } catch (_) {
      if (mounted) error = context.l10n.recoveryFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      // The router chooses between login and registration
      context.go('/home');
    } else {
      // The user may have added or removed the screen lock in the meantime
      await _loadOptions();
    }
  }

  Future<void> _unlock() async {
    // Trimmed as in the registration
    final masterPassword = _masterPassword.text.trim();
    if (masterPassword.isEmpty) return;
    await _run(
      () => _recovery.recover(masterPassword),
      context.l10n.recoveryWrongPassword,
    );
  }

  Future<void> _startOver() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.recoveryStartOver),
        content: Text(context.l10n.recoveryStartOverMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await _recovery.startOver();
      return true;
    }, '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthScaffold(
      title: _needsScreenLock
          ? l10n.recoveryScreenLockTitle
          : l10n.recoveryTitle,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                _needsScreenLock
                    ? l10n.recoveryScreenLockHelp
                    : l10n.recoveryHelp,
              ),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(_recovery.retry, l10n.recoveryRetryFailed),
                child: Text(l10n.recoveryRetry),
              ),
              if (_canRecover && !_needsScreenLock) ...[
                Text(l10n.recoveryMasterPasswordHelp),
                TextField(
                  controller: _masterPassword,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.masterPassword,
                    prefixIcon: const Icon(Icons.key_outlined),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _unlock,
                  child: Text(l10n.recoveryUnlock),
                ),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (!_needsScreenLock)
                TextButton(
                  onPressed: _busy ? null : _startOver,
                  child: Text(l10n.recoveryStartOver),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
