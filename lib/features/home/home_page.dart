// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/features/home/home_scaffold.dart';
import 'package:note_keeper/features/home/note_search.dart';
import 'package:note_keeper/features/widgets/category_card.dart';
import 'package:note_keeper/features/widgets/category_dialog.dart';
import 'package:note_keeper/features/widgets/responsive_grid.dart';
import 'package:note_keeper/l10n/l10n.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final authNotifier = locator<AuthNotifier>();
  final loadNotifier = locator<LoadingNotifier>();
  final groupsRepository = locator<INoteGroupRepository>();

  final noteCategoryNotifier = locator<NoteCategoryNotifier>();

  @override
  void initState() {
    super.initState();

    var userId = authNotifier.state.account.id;

    loadNotifier.show();

    Future.delayed(Duration(milliseconds: 300), () {
      if (!context.mounted) return;

      noteCategoryNotifier.loadCategories(userId);
      loadNotifier.hide();
    });
  }

  @override
  Widget build(BuildContext context) {
    return HomeScaffold(
      title: const Text('Note Keeper'),
      actions: [
        const NoteSearchButton(),
        IconButton(
          onPressed: () => _showAddCategory(context),
          tooltip: context.l10n.addCategory,
          icon: const Icon(Icons.add),
        ),
      ],
      body: Center(
        child: ListenableBuilder(
          listenable: noteCategoryNotifier,
          builder: (context, child) {
            var totalCategories = noteCategoryNotifier.categoryList.length;

            if (totalCategories == 0) {
              return Text(context.l10n.emptyCategories);
            }

            return ResponsiveGrid(
              itemHeight: 220,
              itemCount: totalCategories,

              itemBuilder: (context, index) {
                var category = noteCategoryNotifier.categoryList.elementAt(
                  index,
                ); // insert card for each items
                return CategoryCard(
                  category: category,
                  onViewClick: (category) {
                    _onGoToGroupView(context, category);
                  },
                  onEditClick: (category) {
                    _showEditDialog(context, category);
                  },
                  onDeleteClick: (category) {
                    _showDeleteDialog(context, category);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, NoteCategory category) {
    _showCategoryDialog(
      context,
      title: context.l10n.editCategoryTitle,
      category: category,
      save: (edited) => noteCategoryNotifier.updateCategory(
        // The dialog only returns the id and the editable fields
        edited
          ..userId = category.userId
          ..createdAt = category.createdAt,
      ),
    );
  }

  void _showAddCategory(BuildContext context) {
    _showCategoryDialog(
      context,
      title: context.l10n.newCategory,
      save: (category) => noteCategoryNotifier.addCategory(
        category..userId = authNotifier.state.account.id,
      ),
    );
  }

  /// Keeps the dialog open, with its content, until [save] succeeds.
  void _showCategoryDialog(
    BuildContext context, {
    required String title,
    required Future<NoteCategory?> Function(NoteCategory category) save,
    NoteCategory? category,
  }) {
    showDialog(
      context: context,
      builder: (context) => NoteCategoryDialog(
        title: title,
        category: category,
        onSubmit: (NoteCategory categoryItem) async {
          var error = _validateCategory(categoryItem);
          if (error == null) {
            loadNotifier.show();
            try {
              if (await save(categoryItem) == null) {
                error = context.l10n.categoryNotSaved;
              }
            } catch (e) {
              error = context.l10n.categorySaveFailed(e);
            } finally {
              loadNotifier.hide();
            }
          }
          if (!context.mounted) return;
          if (error == null) {
            Navigator.of(context).pop();
            return;
          }
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(error)));
        },
      ),
    );
  }

  /// Returns the error to show, or null if the category is valid.
  String? _validateCategory(NoteCategory category) {
    if (category.name.isEmpty) return context.l10n.categoryNameRequired;
    if (category.name.length > 150) {
      return context.l10n.categoryNameTooLong(150);
    }
    if (category.description.isEmpty) {
      return context.l10n.categoryDescriptionRequired;
    }
    if (category.description.length > 300) {
      return context.l10n.categoryDescriptionTooLong(300);
    }
    return null;
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    NoteCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.l10n.deleteCategoryTitle),
          content: Text(
            context.l10n.deleteCategoryMessage,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text(context.l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: Text(context.l10n.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    await _confirmDelete(category);
  }

  void _onGoToGroupView(BuildContext context, NoteCategory category) {
    context.go('/groups/${category.id}');
  }

  Future<void> _confirmDelete(NoteCategory category) async {
    final groups = await groupsRepository.getAllGroups(category.id);
    if (groups.isNotEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.categoryHasGroups),
        ),
      );
      return;
    }

    await noteCategoryNotifier.deleteCategory(category);
  }
}
