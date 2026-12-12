import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/settings.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/features/home/home_scaffold.dart';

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

  Future<void> _loadBackups() async {
    final backups = await locator<IBackupService>().listBackups();
    if (mounted) {
      setState(() => _backups = backups);
    }
  }

  Future<void> _chooseBackupLocation() async {
    final selected = await getDirectoryPath(confirmButtonText: 'Seleziona');
    if (selected == null || !mounted) return;
    setState(() {
      _draft.backupLocation = selected;
      _error = null;
    });
  }

  Future<void> _reopenDatabase() async {
    await locator<IAccountRepository>().open();
    await locator<INoteCategoryRepository>().open();
    await locator<INoteGroupRepository>().open();
    await locator<INoteRepository>().open();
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
        ).showSnackBar(const SnackBar(content: Text('Impostazioni salvate')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Impossibile salvare le impostazioni');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _createBackup() async {
    final password = await _requestPasswordConfirmation(
      title: 'Esegui Backup',
      message: 'Conferma e inserisci la password attuale per creare il backup.',
      confirmLabel: 'Esegui Backup',
    );
    if (password == null) return;

    final isPasswordValid = await locator<IAccountService>()
        .verifyCurrentPassword(password);
    if (!isPasswordValid) {
      if (mounted) {
        const message = 'Password non valida';
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(message)));
      }
      return;
    }

    if (_backingUp) return;
    setState(() {
      _backingUp = true;
      _error = null;
    });
    try {
      await locator<IBackupService>().createBackup(password: password);
      await _reopenDatabase();
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Backup creato')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Impossibile creare il backup');
      }
      await _reopenDatabase();
    } finally {
      if (mounted) {
        setState(() => _backingUp = false);
      }
    }
  }

  Future<void> _restoreBackup(BackupEntry backup) async {
    final password = await _requestPasswordConfirmation(
      title: 'Ripristina Backup',
      message:
          'Ripristina il backup del ${backup.name.replaceFirst('Backup ', '')}.\nInserisci la password attuale per confermare.',
      confirmLabel: 'Conferma',
    );
    if (password == null) return;

    final isPasswordValid = await locator<IAccountService>()
        .verifyCurrentPassword(password);
    if (!isPasswordValid) {
      if (mounted) {
        const message = 'Password non valida';
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(message)));
      }
      return;
    }

    setState(() {
      _backingUp = true;
      _error = null;
    });
    try {
      await locator<IBackupService>().restoreBackup(backup, password: password);
      await _reopenDatabase();
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Backup ripristinato')));
      }
    } catch (error) {
      final message = error is StateError
          ? error.message.toString()
          : 'Impossibile ripristinare il backup';
      if (mounted) {
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
      await _reopenDatabase();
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
  }) async {
    final controller = TextEditingController();
    var obscure = true;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocalState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Password attuale',
                  suffixIcon: IconButton(
                    onPressed: () {
                      setLocalState(() => obscure = !obscure);
                    },
                    icon: Icon(
                      obscure ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) return;
                Navigator.pop(dialogContext, value);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _deleteBackup(BackupEntry backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Elimina backup'),
        content: Text('Eliminare definitivamente ${backup.archiveName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Elimina'),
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
        setState(() => _error = 'Impossibile eliminare il backup');
      }
    }
  }

  Future<void> _showBackupHistory() async {
    await _loadBackups();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Storico backup'),
        content: SizedBox(
          width: 540,
          child: _backups.isEmpty
              ? const Text('Nessun backup disponibile')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _backups.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    final backup = _backups[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(backup.name.replaceFirst('Backup ', '')),
                      subtitle: Text('${backup.archiveName} · ${backup.mode}'),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _restoreBackup(backup);
                        },
                        child: const Text('Ripristina'),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HomeScaffold(
      onBack: () => context.go('/home'),
      title: const Text('Impostazioni'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sessione',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _draft.maxDurationSessionInHH,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Durata Massima della sessione Utente espressa in ore',
                                  helperText:
                                      'Se impostato a 0 il valore viene letto dalle impostazioni di default',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text('1 ora'),
                                  ),
                                  DropdownMenuItem(
                                    value: 6,
                                    child: Text('6 ore'),
                                  ),
                                  DropdownMenuItem(
                                    value: 12,
                                    child: Text('12 ore'),
                                  ),
                                  DropdownMenuItem(
                                    value: 24,
                                    child: Text('24 ore'),
                                  ),
                                  DropdownMenuItem(
                                    value: 72,
                                    child: Text('3 giorni'),
                                  ),
                                  DropdownMenuItem(
                                    value: 168,
                                    child: Text('7 giorni'),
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
                              child: const Text('Salva'),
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
                              'Impostazioni',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    initialValue: _draft.maxBackupDays,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Giorni di permanenza del Backup nello storico',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 7,
                                        child: Text('7 giorni'),
                                      ),
                                      DropdownMenuItem(
                                        value: 14,
                                        child: Text('14 giorni'),
                                      ),
                                      DropdownMenuItem(
                                        value: 30,
                                        child: Text('30 giorni'),
                                      ),
                                      DropdownMenuItem(
                                        value: 60,
                                        child: Text('60 giorni'),
                                      ),
                                      DropdownMenuItem(
                                        value: 90,
                                        child: Text('90 giorni'),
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
                                  child: const Text('Salva'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Backup Automatico'),
                              subtitle: const Text(
                                'Se ON verrà abilitato il backup giornaliero',
                              ),
                              value: _draft.automaticBackupEnabled,
                              onChanged: (value) {
                                setState(() {
                                  _draft.automaticBackupEnabled = value;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Posizione sul disco del Backup',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _draft.backupLocation.isEmpty
                                        ? 'Cartella predefinita'
                                        : _draft.backupLocation,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _chooseBackupLocation,
                                  child: const Text('Cambia'),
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
                                child: const Text('Usa posizione predefinita'),
                              ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: _backingUp ? null : _createBackup,
                                  child: const Text('Esegui Backup'),
                                ),
                                OutlinedButton(
                                  onPressed: () => context.go('/home'),
                                  child: const Text('Chiudi'),
                                ),
                                OutlinedButton(
                                  onPressed: _backingUp || _backups.isEmpty
                                      ? null
                                      : () => _restoreBackup(_backups.first),
                                  child: const Text('Ripristina Backup'),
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
                              'Ripristino Backup',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            if (_backingUp)
                              const LinearProgressIndicator(minHeight: 8),
                            if (_backingUp) const SizedBox(height: 12),
                            if (_backups.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Text('Nessun backup disponibile'),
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
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Data: ${backup.name.replaceFirst('Backup ', '')}',
                                                ),
                                                Text(
                                                  'Archivio: ${backup.archiveName}',
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(
                                            width: 100,
                                            child: Text(
                                              backup.mode,
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: _backingUp
                                                ? null
                                                : () => _restoreBackup(backup),
                                            child: const Text('Ripristina'),
                                          ),
                                          TextButton(
                                            onPressed: _backingUp
                                                ? null
                                                : () => _deleteBackup(backup),
                                            child: const Text('Elimina'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _backingUp
                                      ? null
                                      : _showBackupHistory,
                                  icon: const Icon(Icons.history),
                                  label: const Text('Storico'),
                                ),
                                const Spacer(),
                                OutlinedButton(
                                  onPressed: () => context.go('/home'),
                                  child: const Text('Chiudi'),
                                ),
                              ],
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
