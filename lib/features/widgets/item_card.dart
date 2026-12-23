import 'package:flutter/material.dart';
import 'package:note_keeper/features/widgets/modified_date_text.dart';
import 'package:note_keeper/features/widgets/tonal_icon.dart';

/// Card of a category, a group or a note: all of them share this layout.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.icon,
    required this.title,
    required this.updatedAt,
    required this.onTap,
    required this.actions,
    this.subtitle,
    this.body,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final DateTime updatedAt;
  final VoidCallback onTap;
  final List<Widget> actions;

  /// Fills the space between the title and the actions
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  TonalIcon(icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (subtitle?.isNotEmpty == true)
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(alignment: Alignment.topLeft, child: body),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 4, bottom: 4),
              child: Row(
                children: [
                  Expanded(child: ModifiedDateText(updatedAt)),
                  ...actions,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
