import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/features/widgets/item_card.dart';
import 'package:note_keeper/l10n/l10n.dart';

class CategoryCard extends StatelessWidget {
  final void Function(NoteCategory category) onViewClick;
  final void Function(NoteCategory category) onEditClick;
  final void Function(NoteCategory category) onDeleteClick;

  const CategoryCard({
    super.key,
    required this.category,
    required this.onViewClick,
    required this.onEditClick,
    required this.onDeleteClick,
  });

  final NoteCategory category;

  @override
  Widget build(BuildContext context) => ItemCard(
    icon: Icons.category_outlined,
    title: category.name,
    updatedAt: category.updatedAt,
    onTap: () => onViewClick(category),
    body: Text(
      category.description,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
    actions: [
      IconButton(
        onPressed: () => onEditClick(category),
        icon: const Icon(Icons.edit_outlined),
        tooltip: context.l10n.editCategory,
      ),
      IconButton(
        onPressed: () => onDeleteClick(category),
        icon: const Icon(Icons.delete_outline),
        tooltip: context.l10n.deleteCategory,
      ),
    ],
  );
}
