import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/features/widgets/empty_state.dart';
import 'package:note_keeper/features/widgets/tonal_icon.dart';
import 'package:note_keeper/l10n/l10n.dart';

class NoteSearchButton extends StatelessWidget {
  const NoteSearchButton({
    super.key,
    this.categoryId,
    this.groupId,
    this.enabled = true,
    this.onSelected,
  });

  final String? categoryId;
  final String? groupId;
  final bool enabled;
  final ValueChanged<Notes>? onSelected;

  Future<void> _open(BuildContext context) async {
    final result = await showSearch<_SearchResult?>(
      context: context,
      delegate: _NoteSearchDelegate(
        context.l10n,
        categoryId: categoryId,
        groupId: groupId,
      ),
    );
    if (!context.mounted || result == null) return;
    if (onSelected != null && result.group.id == groupId) {
      onSelected!(result.note);
    } else {
      context.go(
        Uri(
          path: '/notes/${result.group.id}',
          queryParameters: {'note': result.note.id},
        ).toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.searchNotes,
    onPressed: !enabled ? null : () => _open(context),
    icon: const Icon(Icons.search),
  );
}

class _SearchResult {
  const _SearchResult(this.note, this.group, this.category);
  final Notes note;
  final NoteGroups group;
  final NoteCategory category;
}

class _NoteSearchDelegate extends SearchDelegate<_SearchResult?> {
  _NoteSearchDelegate(this._l10n, {this.categoryId, this.groupId})
    : super(searchFieldLabel: _l10n.searchFieldLabel);

  final AppLocalizations _l10n;
  final String? categoryId;
  final String? groupId;

  Future<List<_SearchResult>> _search(String text) async {
    final session = await locator<IAccountService>()
        .checkSessionFromStoredToken();
    if (session.status != AuthStatus.authenticated ||
        session.account.id.isEmpty) {
      throw LocalizedException(_l10n.sessionExpired);
    }
    final categories = await locator<INoteCategoryRepository>().findByUserId(
      session.account.id,
    );
    final selected = categories.where(
      (category) => categoryId == null || category.id == categoryId,
    );
    final results = <_SearchResult>[];
    for (final category in selected) {
      final groups = await locator<INoteGroupRepository>().getAllGroups(
        category.id,
      );
      for (final group in groups) {
        if (groupId != null && group.id != groupId) continue;
        final notes = await locator<INoteRepository>().searchWithTitleOrContent(
          group.id,
          text,
          text,
        );
        results.addAll(
          notes.map((note) => _SearchResult(note, group, category)),
        );
      }
    }
    results.sort(
      (a, b) =>
          a.note.title.toLowerCase().compareTo(b.note.title.toLowerCase()),
    );
    return results;
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        tooltip: context.l10n.clearSearch,
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    tooltip: context.l10n.closeSearch,
    icon: const Icon(Icons.arrow_back),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _buildMatches(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildMatches(context);

  Widget _buildMatches(BuildContext context) {
    final text = query.trim();
    if (text.isEmpty) {
      return EmptyState(icon: Icons.search, message: context.l10n.searchPrompt);
    }
    return FutureBuilder<List<_SearchResult>>(
      future: _search(text),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(context.l10n.searchFailed(snapshot.error!)),
          );
        }
        final results = snapshot.requireData;
        if (results.isEmpty) {
          return EmptyState(
            icon: Icons.search_off,
            message: context.l10n.searchNoResults,
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView.builder(
              itemCount: results.length,
              itemBuilder: (context, index) {
                final result = results[index];
                return ListTile(
                  leading: const TonalIcon(Icons.notes),
                  title: Text(
                    result.note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${result.category.name} / ${result.group.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: result.note.isEncrypted
                      ? const Icon(Icons.lock_outline)
                      : null,
                  onTap: () {
                    close(context, result);
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
