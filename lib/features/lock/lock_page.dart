import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/features/widgets/auth_scaffold.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Asks for the account password after a period of inactivity.
class LockPage extends StatefulWidget {
  const LockPage({
    super.key,
    required this.onUnlocked,
    required this.onSessionEnded,
  });

  final VoidCallback onUnlocked;

  /// The session has expired, or the user wants to log out.
  final Future<void> Function() onSessionEnded;

  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<String?> Function(AppLocalizations l10n) action,
  ) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    // The key derivation blocks the interface: show the progress first
    await WidgetsBinding.instance.endOfFrame;
    String? error;
    try {
      error = await action(l10n);
    } catch (exception) {
      // For example, the database is closed while a backup is running
      debugPrint('Unlock failed: ${exception.runtimeType}');
      error = l10n.recoveryFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error != null) _focus.requestFocus();
  }

  Future<void> _unlock() => _run((l10n) async {
    final password = _password.text.trim();
    if (password.isEmpty) return l10n.passwordRequired;

    final account = locator<IAccountService>();
    if (await account.verifyCurrentPassword(password)) {
      widget.onUnlocked();
      return null;
    }
    final session = await account.checkSessionFromStoredToken();
    if (session.status != AuthStatus.authenticated) {
      await widget.onSessionEnded();
      return null;
    }
    _password.clear();
    return l10n.invalidPassword;
  });

  Future<void> _logout() => _run((_) async {
    await widget.onSessionEnded();
    return null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthScaffold(
      title: l10n.lockTitle,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(l10n.lockHelp),
              TextField(
                controller: _password,
                focusNode: _focus,
                autofocus: true,
                obscureText: _obscure,
                onSubmitted: (_) => _unlock(),
                decoration: InputDecoration(
                  labelText: l10n.passwordHint,
                  errorText: _error,
                  errorMaxLines: 3,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
              FilledButton(
                onPressed: _busy ? null : _unlock,
                child: Text(l10n.recoveryUnlock),
              ),
              TextButton(
                onPressed: _busy ? null : _logout,
                child: Text(l10n.logout),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
