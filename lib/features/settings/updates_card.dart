import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/app_update.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:note_keeper/features/update/update_dialog.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Turns the automatic check on or off, applied immediately, and looks for a
/// new version on request.
class UpdatesCard extends StatefulWidget {
  const UpdatesCard({super.key});

  @override
  State<UpdatesCard> createState() => _UpdatesCardState();
}

class _UpdatesCardState extends State<UpdatesCard> {
  final _updates = locator<IUpdateService>();
  late bool _checkEnabled = _updates.checkEnabled;
  AppVersion? _installed;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final installed = await _updates.installedVersion();
    if (mounted) setState(() => _installed = installed);
  }

  Future<void> _setCheckEnabled(bool enabled) async {
    setState(() => _checkEnabled = enabled);
    try {
      await _updates.setCheckEnabled(enabled);
    } catch (_) {
      if (!mounted) return;
      setState(() => _checkEnabled = _updates.checkEnabled);
      _showMessage(context.l10n.updateSettingFailed);
    }
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    AppUpdate? update;
    var reachable = true;
    try {
      update = await _updates.check();
    } on UpdateUnreachableException {
      reachable = false;
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (update != null) {
      await showUpdateDialog(context, update, _installed!);
      return;
    }
    _showMessage(
      reachable ? context.l10n.updateNotFound : context.l10n.updateUnreachable,
    );
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => SectionCard(
    icon: Icons.system_update_alt,
    title: context.l10n.updates,
    children: [
      if (_installed != null)
        Text(context.l10n.updateInstalledVersion('$_installed')),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l10n.updateAutomaticCheck),
        subtitle: Text(context.l10n.updateAutomaticCheckHelp),
        value: _checkEnabled,
        onChanged: _setCheckEnabled,
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: _checking || _installed == null ? null : _check,
        child: Text(context.l10n.updateCheckNow),
      ),
    ],
  );
}
