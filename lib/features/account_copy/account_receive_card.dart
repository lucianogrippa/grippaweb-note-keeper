import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/features/settings/password_dialog.dart';
import 'package:note_keeper/features/transfer/network_dialogs.dart';
import 'package:note_keeper/features/transfer/transfer_actions.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Section of the registration that receives an account from another device.
class AccountReceiveCard extends StatefulWidget {
  const AccountReceiveCard({super.key, required this.onCreateNew});

  /// Goes back to the registration form.
  final VoidCallback onCreateNew;

  @override
  State<AccountReceiveCard> createState() => _AccountReceiveCardState();
}

class _AccountReceiveCardState extends State<AccountReceiveCard> {
  bool _busy = false;
  String? _error;

  /// Kept to correct a typing error without writing everything again
  NetworkSource? _lastSource;

  /// Shows the progress during [operation] and its error, if any. Returns null
  /// if it failed.
  Future<T?> _run<T>(Future<T?> Function() operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      return await operation();
    } catch (error) {
      if (mounted) setState(() => _error = _describe(context.l10n, error));
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _describe(AppLocalizations l10n, Object error) => switch (error) {
    InvalidBackupPasswordException() => l10n.invalidPassword,
    AccountAlreadyExistsException() => l10n.accountReceiveExists,
    _ => describeReceiveError(l10n, error) ?? l10n.accountReceiveFailed,
  };

  Future<String?> _ask({required String message, required String label}) =>
      showDialog<String>(
        context: context,
        builder: (context) => PasswordDialog(
          title: context.l10n.accountReceive,
          message: message,
          passwordLabel: label,
          confirmLabel: context.l10n.importContinue,
        ),
      );

  Future<void> _openFile() async {
    final content = await _run(
      () => chooseTransferFile(AccountCopyService.fileExtension),
    );
    if (content == null || !mounted) return;
    final code = await _ask(
      message: context.l10n.importCodeMessage,
      label: context.l10n.importCode,
    );
    if (code == null || !mounted) return;
    await _install(content, code);
  }

  Future<void> _receiveFromNetwork() async {
    final source = await showDialog<NetworkSource>(
      context: context,
      builder: (context) => NetworkReceiveDialog(initial: _lastSource),
    );
    if (source == null || !mounted) return;
    _lastSource = source;
    final content = await _run(
      () => locator<INetworkTransferService>().receive(source.address),
    );
    if (content == null || !mounted) return;
    await _install(content, source.code);
  }

  Future<void> _install(Uint8List content, String code) async {
    final password = await _ask(
      message: context.l10n.accountReceivePasswordMessage,
      label: context.l10n.passwordHint,
    );
    if (password == null || !mounted) return;
    final installed = await _run(() async {
      await locator<IAccountCopyService>().installAccount(
        content,
        code: code,
        password: password,
      );
      return true;
    });
    if (installed != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.accountReceived)));
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      SectionCard(
        icon: Icons.phonelink_setup,
        title: context.l10n.accountReceive,
        children: [
          Text(context.l10n.accountReceiveHelp),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_busy || _error != null) const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _receiveFromNetwork,
                icon: const Icon(Icons.wifi),
                label: Text(context.l10n.networkReceive),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _openFile,
                icon: const Icon(Icons.file_open_outlined),
                label: Text(context.l10n.importChooseFile),
              ),
            ],
          ),
        ],
      ),
      OutlinedButton(
        onPressed: _busy ? null : widget.onCreateNew,
        child: Text(context.l10n.accountReceiveCreateNew),
      ),
    ],
  );
}
