import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/features/settings/password_dialog.dart';
import 'package:note_keeper/features/transfer/transfer_actions.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Section of the settings that sends the whole account to a new device.
class AccountCopyCard extends StatefulWidget {
  const AccountCopyCard({super.key});

  @override
  State<AccountCopyCard> createState() => _AccountCopyCardState();
}

class _AccountCopyCardState extends State<AccountCopyCard> {
  bool _busy = false;
  String? _error;

  /// Asks for the password, then runs [send]. Returns null if it was cancelled
  /// or if it failed, after showing the error.
  Future<T?> _send<T>(Future<T?> Function() send) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => PasswordDialog(
        title: context.l10n.accountCopy,
        message: context.l10n.accountCopyPasswordMessage,
        passwordLabel: context.l10n.currentPassword,
        confirmLabel: context.l10n.importContinue,
      ),
    );
    if (password == null || !mounted) return null;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await locator<IAccountService>().verifyCurrentPassword(password)) {
        if (mounted) setState(() => _error = context.l10n.invalidPassword);
        return null;
      }
      return await send();
    } catch (error) {
      if (mounted) setState(() => _error = _describe(context.l10n, error));
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _describe(AppLocalizations l10n, Object error) => switch (error) {
    AccountTooLargeException() => l10n.accountCopyTooLarge,
    BackupInProgressException() => l10n.backupInProgress,
    _ => describeSendError(l10n, error) ?? l10n.accountCopyFailed,
  };

  Future<void> _saveToFile() async {
    final selectLabel = context.l10n.select;
    final result = await _send<TransferExport>(() async {
      final directory = await getDirectoryPath(confirmButtonText: selectLabel);
      if (directory == null) return null;
      return locator<IAccountCopyService>().exportAccount(directory: directory);
    });
    if (result == null || !mounted) return;
    await showExportCompleted(context, result);
  }

  Future<void> _sendToNetwork() async {
    final result = await _send<(NetworkShare, String)>(() async {
      final account = await locator<IAccountCopyService>().encryptAccount();
      final share = await locator<INetworkTransferService>().share(
        account.content,
      );
      return (share, account.code);
    });
    if (result == null) return;
    final (share, code) = result;
    if (!mounted) return share.close();
    await showNetworkShare(
      context,
      share,
      code: code,
      help: context.l10n.accountCopySendHelp,
    );
  }

  @override
  Widget build(BuildContext context) => SectionCard(
    icon: Icons.phonelink_setup,
    title: context.l10n.accountCopy,
    children: [
      Text(context.l10n.accountCopyHelp),
      const SizedBox(height: 12),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null)
        Text(
          _error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (_busy || _error != null) const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : _saveToFile,
            icon: const Icon(Icons.save_outlined),
            label: Text(context.l10n.exportToFile),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _sendToNetwork,
            icon: const Icon(Icons.wifi),
            label: Text(context.l10n.networkSend),
          ),
        ],
      ),
    ],
  );
}
