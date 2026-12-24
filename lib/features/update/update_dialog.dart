import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/app_update.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/update_platform.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Shows the update to offer today, if there is one.
Future<void> offerUpdateIfDue(BuildContext context) async {
  final updates = locator<IUpdateService>();
  final update = await updates.checkIfDue();
  if (update == null) return;
  final installed = await updates.installedVersion();
  // If the user left the page, the next one offers the update
  if (!context.mounted) return;
  await showUpdateDialog(context, update, installed);
}

Future<void> showUpdateDialog(
  BuildContext context,
  AppUpdate update,
  AppVersion installed,
) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => UpdateDialog(update: update, installed: installed),
  );
  // Not reached if the system closes the application to update it
  await locator<IUpdateService>().postpone();
}

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.update,
    required this.installed,
  });

  final AppUpdate update;
  final AppVersion installed;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  UpdateStep? _step;
  double? _progress;
  String? _error;

  bool get _canInstall => widget.update.package != null;

  /// While Android waits for the confirmation the dialog can be closed.
  bool get _canClose => _step == null || _step == UpdateStep.installing;

  Future<void> _install() async {
    setState(() {
      _step = UpdateStep.downloading;
      _progress = 0;
      _error = null;
    });
    String? error;
    try {
      await locator<IUpdateService>().install(
        widget.update,
        onProgress: (step, progress) {
          if (!mounted) return;
          setState(() {
            _step = step;
            _progress = progress;
          });
        },
      );
    } catch (exception) {
      if (!mounted) return;
      error = switch (exception) {
        UpdateUnreachableException() => context.l10n.updateUnreachable,
        DamagedUpdateException() => context.l10n.updateDamaged,
        UpdateBackupException() => context.l10n.updateBackupFailed,
        InstallationCancelledException() => context.l10n.updateCancelled,
        _ => context.l10n.updateFailed('${widget.update.page}'),
      };
    }
    if (!mounted) return;
    setState(() {
      _step = null;
      _error = error;
    });
  }

  Future<void> _openPage() async {
    final opened = await locator<IUpdateService>().openPage(widget.update);
    if (!mounted) return;
    if (opened) {
      Navigator.pop(context);
      return;
    }
    setState(
      () => _error = context.l10n.updatePageFailed('${widget.update.page}'),
    );
  }

  String _stepText(UpdateStep step) => switch (step) {
    UpdateStep.downloading => context.l10n.updateDownloading(
      ((_progress ?? 0) * 100).floor(),
    ),
    UpdateStep.backingUp => context.l10n.updateBackingUp,
    UpdateStep.installing => context.l10n.updateInstalling,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final step = _step;
    return PopScope(
      canPop: _canClose,
      child: AlertDialog(
        title: Text(l10n.updateAvailable),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  l10n.updateVersions(
                    '${widget.update.version}',
                    '${widget.installed}',
                  ),
                ),
                Text(
                  _canInstall ? l10n.updateInstallHelp : l10n.updatePageHelp,
                ),
                if (step != null) ...[
                  LinearProgressIndicator(value: _progress, minHeight: 8),
                  Text(_stepText(step)),
                ],
                if (_error != null)
                  SelectableText(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                if (widget.update.notes.isNotEmpty) ...[
                  Text(l10n.updateNotes, style: theme.textTheme.titleMedium),
                  Text(widget.update.notes),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _canClose ? () => Navigator.pop(context) : null,
            child: Text(l10n.updateLater),
          ),
          FilledButton(
            onPressed: step != null
                ? null
                : (_canInstall ? _install : _openPage),
            child: Text(_canInstall ? l10n.updateInstall : l10n.updateOpenPage),
          ),
        ],
      ),
    );
  }
}
