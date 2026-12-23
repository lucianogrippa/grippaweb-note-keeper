import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/transfer_codec.dart';
import 'package:note_keeper/app/services/transfer_service.dart';
import 'package:note_keeper/features/home/home_scaffold.dart';
import 'package:note_keeper/features/settings/password_dialog.dart';
import 'package:note_keeper/features/transfer/transfer_dialogs.dart';
import 'package:note_keeper/features/transfer/transfer_selector.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Exports and imports categories, groups and notes with an encrypted file.
class TransferPage extends StatefulWidget {
  const TransferPage({super.key});

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  /// A file with only texts is much smaller: avoids loading a wrong one
  static const _maxFileSize = 64 * 1024 * 1024;

  final _transferService = locator<ITransferService>();
  final _accountService = locator<IAccountService>();
  List<TransferCategory> _items = [];
  Set<String> _selected = {};
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(_loadItems, (l10n, _) => l10n.transferLoadFailed);
  }

  /// Shows the progress during [operation] and its error, if any.
  Future<void> _run(
    Future<void> Function() operation,
    String Function(AppLocalizations l10n, Object error) describeError,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is LocalizedException
              ? error.message
              : describeError(context.l10n, error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _requireUserId() async {
    final session = await _accountService.checkSessionFromStoredToken();
    if (session.status != AuthStatus.authenticated) {
      throw LocalizedException(mounted ? context.l10n.sessionExpired : '');
    }
    return session.account.id;
  }

  Future<void> _loadItems() async {
    final items = await _transferService.loadItems(await _requireUserId());
    if (!mounted) return;
    setState(() {
      _items = items;
      _selected = {};
    });
  }

  Future<void> _export() async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => PasswordDialog(
        title: context.l10n.exportItems,
        message: context.l10n.exportPasswordMessage,
        passwordLabel: context.l10n.currentPassword,
        confirmLabel: context.l10n.importContinue,
      ),
    );
    if (password == null || !mounted) return;
    final l10n = context.l10n;

    TransferExport? result;
    await _run(
      () async {
        await _requireUserId();
        if (!await _accountService.verifyCurrentPassword(password)) {
          throw LocalizedException(l10n.invalidPassword);
        }
        final directory = await getDirectoryPath(
          confirmButtonText: l10n.select,
        );
        if (directory == null) return;
        result = await _transferService.exportItems(
          _items.map((item) => item.select(_selected)).nonNulls.toList(),
          directory: directory,
        );
      },
      (l10n, error) => switch (error) {
        UnreadableNoteException(:final title) => l10n.exportNoteUnreadable(
          title,
        ),
        // Android cannot give a path for every folder, such as cloud ones
        FileSystemException() ||
        PlatformException() => l10n.exportLocationUnavailable,
        _ => l10n.exportFailed,
      },
    );
    final completed = result;
    if (completed == null || !mounted) return;
    await showDialog<void>(
      context: context,
      // The code is shown only once
      barrierDismissible: false,
      builder: (context) => ExportCompletedDialog(result: completed),
    );
  }

  Future<XFile?> _chooseFile() => openFile(
    acceptedTypeGroups: [
      // Mobile systems do not know this extension and would hide the file
      if (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)
        const XTypeGroup(
          label: 'Note Keeper',
          extensions: [TransferService.fileExtension],
        ),
    ],
  );

  String _describeImportError(AppLocalizations l10n, Object error) =>
      switch (error) {
        InvalidTransferFileException() => l10n.importFileInvalid,
        UnsupportedTransferVersionException() => l10n.importFileUnsupported,
        InvalidTransferCodeException() => l10n.importCodeInvalid,
        _ => l10n.importFailed,
      };

  Future<void> _import() async {
    Uint8List? content;
    await _run(() async {
      final file = await _chooseFile();
      if (file == null) return;
      if (await file.length() > _maxFileSize) {
        throw const InvalidTransferFileException();
      }
      content = await file.readAsBytes();
    }, _describeImportError);
    final bytes = content;
    if (bytes == null || !mounted) return;

    final code = await showDialog<String>(
      context: context,
      builder: (context) => PasswordDialog(
        title: context.l10n.importItems,
        message: context.l10n.importCodeMessage,
        passwordLabel: context.l10n.importCode,
        confirmLabel: context.l10n.importContinue,
      ),
    );
    if (code == null || !mounted) return;

    ImportPlan? prepared;
    await _run(() async {
      prepared = await _transferService.prepareImport(
        bytes,
        code: code,
        userId: await _requireUserId(),
      );
    }, _describeImportError);
    final plan = prepared;
    if (plan == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ImportPreviewDialog(plan: plan),
    );
    if (confirmed != true || !mounted) return;

    await _run(() async {
      await _requireUserId();
      await _transferService.applyImport(plan);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.importCompleted)));
      }
    }, (l10n, _) => l10n.importIncomplete);
    if (!mounted || _error != null) return;
    await _run(_loadItems, (l10n, _) => l10n.transferLoadFailed);
  }

  Widget _card(String title, String help, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(help),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allIds = _items.expand((item) => item.leafIds).toSet();
    return HomeScaffold(
      onBack: () => context.go('/settings'),
      title: Text(l10n.transfer, maxLines: 1, overflow: TextOverflow.ellipsis),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 12),
                _card(l10n.importItems, l10n.importHelp, [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _import,
                      icon: const Icon(Icons.file_open_outlined),
                      label: Text(l10n.importChooseFile),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                _card(l10n.exportItems, l10n.exportHelp, [
                  if (_items.isNotEmpty)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(l10n.selectAll),
                      value: _selected.length == allIds.length,
                      onChanged: _busy
                          ? null
                          : (value) => setState(
                              () => _selected = value == true ? allIds : {},
                            ),
                    ),
                  TransferSelector(
                    items: _items,
                    selected: _selected,
                    onChanged: _busy
                        ? null
                        : (selected) => setState(() => _selected = selected),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy || _selected.isEmpty ? null : _export,
                        icon: const Icon(Icons.lock_outline),
                        label: Text(l10n.exportItems),
                      ),
                      Text(l10n.exportSelected(_selected.length)),
                    ],
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
