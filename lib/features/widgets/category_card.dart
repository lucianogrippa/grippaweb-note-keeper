import 'package:flutter/material.dart';

import '../../app/domain/categories.dart';
import 'modified_date_text.dart';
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
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8.0),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              onTap: () => onViewClick(category),
              title: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 1,
              child: InkWell(
                onTap: () => onViewClick(category),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      category.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: ModifiedDateText(category.updatedAt),
                  ),
                ),
                IconButton(
                  onPressed: () => onEditClick(category),
                  icon: const Icon(Icons.edit),
                  tooltip: context.l10n.editCategory,
                ),
                IconButton(
                  onPressed: () => onDeleteClick(category),
                  icon: const Icon(Icons.delete),
                  tooltip: context.l10n.deleteCategory,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
