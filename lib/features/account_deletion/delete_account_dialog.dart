import 'dart:io';

import 'package:flutter/material.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_deletion_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Deletes the account after the user has typed the code shown and the current
/// password. Closes with true only if the account was deleted.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  /// It only avoids mistakes, so it can be short
  final _expectedCode = TransferEnvelope.generateCode(groups: 2);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _deleteCopies = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _confirmed =>
      _password.text.trim().isNotEmpty &&
      TransferEnvelope.normalizeCode(_code.text) ==
          TransferEnvelope.normalizeCode(_expectedCode);

  String _describe(AppLocalizations l10n, Object error) => switch (error) {
    InvalidAccountPasswordException() => l10n.invalidPassword,
    BackupInProgressException() => l10n.backupInProgress,
    FileSystemException() when _deleteCopies => l10n.deleteAccountCopiesFailed,
    _ => l10n.deleteAccountFailed,
  };

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await locator<IAccountDeletionService>().deleteAccount(
        password: _password.text.trim(),
        deleteCopies: _deleteCopies,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _describe(context.l10n, error);
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.deleteAccount),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.deleteAccountHelp),
              const SizedBox(height: 12),
              Text(
                l10n.deleteAccountWarning,
                style: TextStyle(color: scheme.error),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.deleteAccountCopies),
                subtitle: Text(l10n.deleteAccountCopiesHelp),
                value: _deleteCopies,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _deleteCopies = value == true),
              ),
              const SizedBox(height: 12),
              Text(l10n.deleteAccountCodeHelp),
              SelectableText(
                _expectedCode,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontFamily: 'monospace'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _code,
                enabled: !_busy,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: l10n.deleteAccountCode),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _password,
                enabled: !_busy,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: l10n.currentPassword,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (_busy || _error != null) const SizedBox(height: 12),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(_error!, style: TextStyle(color: scheme.error)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: _busy || !_confirmed ? null : _delete,
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
  }
}
