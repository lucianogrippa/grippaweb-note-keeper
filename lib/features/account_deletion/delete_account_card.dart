import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/notifiers/note_groups_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/features/account_deletion/delete_account_dialog.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Section of the settings that deletes the account from this device.
class DeleteAccountCard extends StatelessWidget {
  const DeleteAccountCard({super.key});

  Future<void> _delete(BuildContext context) async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const DeleteAccountDialog(),
    );
    if (deleted != true) return;
    // Nothing of the account must stay in memory
    locator<NoteCategoryNotifier>().clear();
    locator<NoteGroupsNotifier>().clear();
    await locator<AuthNotifier>().logout();
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.deleteAccountDone)));
    context.go('/registration');
  }

  @override
  Widget build(BuildContext context) => SectionCard(
    icon: Icons.person_remove_outlined,
    title: context.l10n.deleteAccount,
    children: [
      Text(context.l10n.deleteAccountHelp),
      const SizedBox(height: 12),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: () => _delete(context),
        child: Text(context.l10n.deleteAccount),
      ),
    ],
  );
}
