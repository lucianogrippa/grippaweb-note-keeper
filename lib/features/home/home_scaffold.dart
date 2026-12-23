import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/features/widgets/theme_mode_selector.dart';
import 'package:note_keeper/l10n/l10n.dart';

class HomeScaffold extends StatelessWidget {
  const HomeScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.onBack,
    this.floatingActionButton,
  });

  final Widget title;
  final Widget body;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: onBack == null ? null : BackButton(onPressed: onBack),
        titleSpacing: onBack == null ? null : 0,
        title: title,
        actions: [
          ...actions,
          // settings button
          IconButton(
            onPressed: () => context.go('/settings'),
            tooltip: context.l10n.settings,
            icon: const Icon(Icons.settings_outlined),
          ),

          // theme selector
          const ThemeModeSelector(),
          IconButton(
            onPressed: () async {
              await locator<AuthNotifier>().logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            tooltip: context.l10n.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }
}
