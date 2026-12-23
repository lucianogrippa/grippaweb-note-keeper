import 'package:flutter/material.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Last modification date shown on category, group and note cards.
class ModifiedDateText extends StatelessWidget {
  const ModifiedDateText(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      context.l10n.modifiedOn(date),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
