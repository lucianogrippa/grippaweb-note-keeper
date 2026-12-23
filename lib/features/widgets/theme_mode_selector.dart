import 'package:flutter/material.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/l10n/l10n.dart';

class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeControllerScope.maybeOf(context);
    if (controller == null) return const SizedBox.shrink();

    return PopupMenuButton<ThemeMode>(
      tooltip: context.l10n.theme,
      enabled: !controller.saving,
      icon: const Icon(Icons.palette_outlined),
      onSelected: (mode) async {
        try {
          await controller.setMode(mode);
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.themeSaveFailed(error))),
            );
          }
        }
      },
      itemBuilder: (context) => [
        for (final (mode, label, icon) in [
          (ThemeMode.system, context.l10n.themeSystem, Icons.brightness_auto),
          (ThemeMode.light, context.l10n.themeLight, Icons.light_mode),
          (ThemeMode.dark, context.l10n.themeDark, Icons.dark_mode),
        ])
          CheckedPopupMenuItem<ThemeMode>(
            value: mode,
            checked: controller.mode == mode,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(icon), const SizedBox(width: 8), Text(label)],
            ),
          ),
      ],
    );
  }
}
