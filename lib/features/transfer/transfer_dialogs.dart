import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/clipboard_service.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Shows where the file is and the code that opens it.
class ExportCompletedDialog extends StatefulWidget {
  const ExportCompletedDialog({super.key, required this.result});

  final TransferExport result;

  @override
  State<ExportCompletedDialog> createState() => _ExportCompletedDialogState();
}

class _ExportCompletedDialogState extends State<ExportCompletedDialog> {
  String? _copyMessage;

  Future<void> _copy() async {
    final l10n = context.l10n;
    String message;
    try {
      await locator<IClipboardService>().copySecret(widget.result.code);
      message = l10n.codeCopied;
    } on PlatformException catch (error) {
      message = l10n.copyFailed(error.message ?? error.code);
    } on MissingPluginException {
      message = l10n.clipboardUnavailable;
    }
    if (mounted) setState(() => _copyMessage = message);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(context.l10n.exportCompleted),
    content: SizedBox(
      width: 500,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(context.l10n.exportFile(widget.result.path)),
          const SizedBox(height: 16),
          Text(context.l10n.exportCodeHelp),
          const SizedBox(height: 16),
          SelectableText(
            widget.result.code,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontFamily: 'monospace'),
          ),
          if (_copyMessage != null) Text(_copyMessage!),
          const SizedBox(height: 16),
          Text(context.l10n.exportDeleteHelp),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: _copy, child: Text(context.l10n.copyCode)),
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.close),
      ),
    ],
  );
}

/// Shows what the import changes. Closes with true if the user confirms.
class ImportPreviewDialog extends StatelessWidget {
  const ImportPreviewDialog({super.key, required this.plan});

  final ImportPlan plan;

  int _countNew(TransferItemType type) => plan
      .withAction(ImportAction.add)
      .where((item) => item.type == type)
      .length;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final replaced = plan.withAction(ImportAction.replace).toList();
    final kept = plan.withAction(ImportAction.keepLocal).toList();
    final merged = plan.withAction(ImportAction.merge).toList();
    final renamed = plan.items.where((item) => item.renamedTo != null).toList();

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.importPreview),
      content: SizedBox(
        width: 540,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.importExportedOn(
                l10n.backupDate(plan.exportedAt, plan.exportedAt),
              ),
            ),
            const SizedBox(height: 12),
            if (!plan.hasChanges)
              Text(l10n.importNoChanges)
            else
              Text(
                l10n.importNewItems(
                  _countNew(TransferItemType.category),
                  _countNew(TransferItemType.group),
                  _countNew(TransferItemType.note),
                ),
              ),
            Text(
              l10n.importUnchanged(
                plan.withAction(ImportAction.unchanged).length,
              ),
            ),
            _Section(
              title: l10n.importReplaced(replaced.length),
              items: replaced,
            ),
            _Section(title: l10n.importKept(kept.length), items: kept),
            _Section(title: l10n.importMerged(merged.length), items: merged),
            _Section(title: l10n.importRenamed(renamed.length), items: renamed),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(plan.hasChanges ? l10n.cancel : l10n.close),
        ),
        if (plan.hasChanges)
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.importItems),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});

  final String title;
  final List<ImportItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                [
                  item.path.join(' / '),
                  if (item.renamedTo != null) item.renamedTo!,
                ].join(' → '),
              ),
            ),
        ],
      ),
    );
  }
}
