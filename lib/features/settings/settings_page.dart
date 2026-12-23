import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/settings.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/features/home/home_scaffold.dart';
import 'package:note_keeper/features/settings/language_card.dart';
import 'package:note_keeper/features/settings/password_dialog.dart';
import 'package:note_keeper/l10n/l10n.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Settings _draft;
  bool _saving = false;
  bool _backingUp = false;
  List<BackupEntry> _backups = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _draft = locator<ISettingsService>().getSettings().copyWith();
    _loadBackups();
  }

  String _backupDate(BackupEntry backup) =>
      context.l10n.backupDate(backup.createdAt, backup.createdAt);

  String _backupMode(BackupEntry backup) => backup.automatic
      ? context.l10n.backupAutomatic
      : context.l10n.backupManual;

  Future<void> _loadBackups() async {
    try {
      final backups = await locator<IBackupService>().listBackups();
      if (mounted) setState(() => _backups = backups);
    } on FileSystemException {
      if (!mounted) return;
      setState(() {
        _backups = [];
        _error = context.l10n.backupLocationUnavailable;
      });
    }
  }

  Future<void> _chooseBackupLocation() async {
    String? selected;
    var writable = false;
    try {
      selected = await getDirectoryPath(confirmButtonText: context.l10n.select);
      if (selected == null) return;
      writable = await locator<IBackupService>().isLocationWritable(selected);
    } on PlatformException {
      // Android cannot give a path for every folder, such as cloud ones
      writable = false;
    }
    if (!mounted) return;
    setState(() {
      if (writable) _draft.backupLocation = selected!;
      _error = writable ? null : context.l10n.backupLocationUnavailable;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await locator<ISettingsService>().saveSettings(_draft);
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.settingsSaved)));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.settingsSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _createBackup() async {
    final password = await _requestPasswordConfirmation(
      title: context.l10n.createBackup,
      message: context.l10n.createBackupMessage,
      confirmLabel: context.l10n.createBackup,
    );
    if (password == null) return;

    final isPasswordValid = await locator<IAccountService>()
        .verifyCurrentPassword(password);
    if (!isPasswordValid) {
      if (mounted) {
        final message = context.l10n.invalidPassword;
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
      return;
    }

    if (_backingUp) return;
    setState(() {
      _backingUp = true;
      _error = null;
    });
    try {
      await locator<IBackupService>().createBackup();
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.backupCreated)));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.backupCreationFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _backingUp = false);
      }
    }
  }

  Future<void> _restoreBackup(BackupEntry backup) async {
    final password = await _requestPasswordConfirmation(
      title: context.l10n.restoreBackup,
      message: context.l10n.restoreBackupMessage(_backupDate(backup)),
      passwordLabel: context.l10n.backupPassword,
      confirmLabel: context.l10n.confirm,
    );
    if (password == null) return;

    setState(() {
      _backingUp = true;
      _error = null;
    });
    try {
      await locator<IBackupService>().restoreBackup(backup, password: password);
      // The restored account can differ from the signed-in one
      final auth = locator<AuthNotifier>();
      await auth.checkSession();
      if (auth.state.account.id.isEmpty) {
        await auth.logout();
        if (mounted) context.go('/login');
        return;
      }
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.backupRestored)));
      }
    } catch (error) {
      if (mounted) {
        final message = switch (error) {
          InvalidBackupPasswordException() => context.l10n.invalidPassword,
          BackupInProgressException() => context.l10n.backupInProgress,
          _ => context.l10n.backupRestoreFailed,
        };
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) {
        setState(() => _backingUp = false);
      }
    }
  }

  Future<String?> _requestPasswordConfirmation({
    required String title,
    required String message,
    required String confirmLabel,
    String? passwordLabel,
  }) => showDialog<String>(
    context: context,
    builder: (context) => PasswordDialog(
      title: title,
      message: message,
      passwordLabel: passwordLabel ?? context.l10n.currentPassword,
      confirmLabel: confirmLabel,
    ),
  );

  Future<void> _deleteBackup(BackupEntry backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.deleteBackup),
        content: Text(context.l10n.deleteBackupMessage(backup.archiveName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await locator<IBackupService>().deleteBackup(backup);
      await _loadBackups();
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.backupDeleteFailed);
      }
    }
  }

  Future<void> _showBackupHistory() async {
    await _loadBackups();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.backupHistory),
        content: SizedBox(
          width: 540,
          child: _backups.isEmpty
              ? Text(context.l10n.noBackups)
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _backups.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    final backup = _backups[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_backupDate(backup)),
                      subtitle: Text(
                        '${backup.archiveName} · ${_backupMode(backup)}',
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _restoreBackup(backup);
                        },
                        child: Text(context.l10n.restore),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HomeScaffold(
      onBack: () => context.go('/home'),
      title: Text(context.l10n.settings),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const LanguageCard(),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.session,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                isExpanded: true,
                                initialValue: _draft.maxDurationSessionInHH,
                                decoration: InputDecoration(
                                  labelText: context.l10n.sessionDuration,
                                  helperText: context.l10n.sessionDurationHelp,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text(context.l10n.loginAtEveryStart),
                                  ),
                                  for (final hours in [1, 6, 12, 24])
                                    DropdownMenuItem(
                                      value: hours,
                                      child: Text(context.l10n.hours(hours)),
                                    ),
                                  for (final days in [3, 7, 30])
                                    DropdownMenuItem(
                                      value: days * 24,
                                      child: Text(context.l10n.days(days)),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _draft.maxDurationSessionInHH = value;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: _saving ? null : _save,
                              child: Text(context.l10n.save),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final left = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.backup,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    initialValue: _draft.maxBackupDays,
                                    decoration: InputDecoration(
                                      labelText: context.l10n.backupRetention,
                                    ),
                                    items: [
                                      DropdownMenuItem(
                                        value: 0,
                                        child: Text(context.l10n.neverDeleted),
                                      ),
                                      for (final days in [7, 14, 30, 60, 90])
                                        DropdownMenuItem(
                                          value: days,
                                          child: Text(context.l10n.days(days)),
                                        ),
                                    ],
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(() {
                                          _draft.maxBackupDays = value;
                                        });
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                FilledButton(
                                  onPressed: _saving ? null : _save,
                                  child: Text(context.l10n.save),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(context.l10n.automaticBackup),
                              subtitle: Text(context.l10n.automaticBackupHelp),
                              value: _draft.automaticBackupEnabled,
                              onChanged: (value) {
                                setState(() {
                                  _draft.automaticBackupEnabled = value;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.backupLocation,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _draft.backupLocation.isEmpty
                                        ? context.l10n.defaultFolder
                                        : _draft.backupLocation,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _chooseBackupLocation,
                                  child: Text(context.l10n.change),
                                ),
                              ],
                            ),
                            if (_draft.backupLocation.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _draft.backupLocation = '';
                                  });
                                },
                                child: Text(context.l10n.useDefaultLocation),
                              ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: _backingUp ? null : _createBackup,
                                  child: Text(context.l10n.createBackup),
                                ),
                                OutlinedButton(
                                  onPressed: () => context.go('/home'),
                                  child: Text(context.l10n.close),
                                ),
                                OutlinedButton(
                                  onPressed: _backingUp || _backups.isEmpty
                                      ? null
                                      : () => _restoreBackup(_backups.first),
                                  child: Text(context.l10n.restoreBackup),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );

                    final right = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.restoreBackup,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            if (_backingUp)
                              const LinearProgressIndicator(minHeight: 8),
                            if (_backingUp) const SizedBox(height: 12),
                            if (_backups.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Text(context.l10n.noBackups),
                              )
                            else
                              ..._backups
                                  .take(8)
                                  .map(
                                    (backup) => Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 12,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                context.l10n.backupDateLabel(
                                                  _backupDate(backup),
                                                ),
                                              ),
                                              Text(
                                                context.l10n.backupArchive(
                                                  backup.archiveName,
                                                ),
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                          Text(_backupMode(backup)),
                                          Wrap(
                                            children: [
                                              TextButton(
                                                onPressed: _backingUp
                                                    ? null
                                                    : () => _restoreBackup(
                                                        backup,
                                                      ),
                                                child: Text(
                                                  context.l10n.restore,
                                                ),
                                              ),
                                              TextButton(
                                                onPressed: _backingUp
                                                    ? null
                                                    : () =>
                                                          _deleteBackup(backup),
                                                child: Text(
                                                  context.l10n.delete,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _backingUp
                                        ? null
                                        : _showBackupHistory,
                                    icon: const Icon(Icons.history),
                                    label: Text(context.l10n.history),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => context.go('/home'),
                                    child: Text(context.l10n.close),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );

                    if (constraints.maxWidth < 760) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [left, right],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 12),
                        Expanded(child: right),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.transfer,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(context.l10n.transferHelp),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _backingUp
                              ? null
                              : () => context.go('/transfer'),
                          child: Text(context.l10n.transferOpen),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
