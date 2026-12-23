import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';

/// Compares a [TransferPackage] with the local data, without saving anything.
///
/// - The same id means the same item: the most recent version wins, and the
///   item stays in its local category or group.
/// - Categories and groups with another id but the same name are merged.
/// - A new note whose title is already used in the group is renamed, so that
///   no content is lost.
class ImportPlanner {
  ImportPlanner({
    required this._userId,
    required List<TransferCategory> local,
  }) {
    for (final TransferCategory(:category, :groups) in local) {
      _categories[category.id] = category;
      for (final TransferGroup(:group, :notes) in groups) {
        _groups[group.id] = group;
        for (final note in notes) {
          _notes[note.id] = note;
        }
      }
    }
  }

  final String _userId;

  /// Local items by id, updated with the planned changes
  final _categories = <String, NoteCategory>{};
  final _groups = <String, NoteGroups>{};
  final _notes = <String, Notes>{};

  final _items = <ImportItem>[];
  final _savedCategories = <NoteCategory>[];
  final _savedGroups = <NoteGroups>[];
  final _savedNotes = <Notes>[];

  ImportPlan plan(TransferPackage package) {
    for (final category in package.categories) {
      _planCategory(category);
    }
    return ImportPlan(
      exportedAt: package.exportedAt,
      items: _items,
      categories: _savedCategories,
      groups: _savedGroups,
      notes: _savedNotes,
    );
  }

  void _planCategory(TransferCategory source) {
    final incoming = source.category;
    final path = [incoming.name];
    final existing = _categories[incoming.id];
    final sameName = _categories.values
        .where((category) => category.name == incoming.name)
        .firstOrNull;

    // Null when every group is already in another local category
    String? targetId;
    if (existing != null) {
      targetId = existing.id;
      final action = _compare(incoming.updatedAt, existing.updatedAt);
      _addItem(TransferItemType.category, action, path);
      if (action == ImportAction.replace) {
        final nameTaken = sameName != null && sameName.id != existing.id;
        _saveCategory(
          incoming,
          name: nameTaken ? existing.name : incoming.name,
          createdAt: existing.createdAt,
        );
      }
    } else if (sameName != null) {
      targetId = sameName.id;
      _addItem(TransferItemType.category, ImportAction.merge, path);
    } else if (source.groups.isEmpty || !source.groups.every(_isKnownGroup)) {
      targetId = incoming.id;
      _addItem(TransferItemType.category, ImportAction.add, path);
      _saveCategory(
        incoming,
        name: incoming.name,
        createdAt: incoming.createdAt,
      );
    }

    for (final group in source.groups) {
      _planGroup(group, targetId, path);
    }
  }

  /// Whether the group, or all of its notes, are already on this device. This
  /// happens when it was merged and the local one was renamed afterwards.
  bool _isKnownGroup(TransferGroup source) =>
      _groups.containsKey(source.group.id) ||
      (source.notes.isNotEmpty &&
          source.notes.every((note) => _notes.containsKey(note.id)));

  void _planGroup(
    TransferGroup source,
    String? categoryId,
    List<String> categoryPath,
  ) {
    final incoming = source.group;
    final path = [...categoryPath, incoming.name];
    final existing = _groups[incoming.id];
    final sameName = _groups.values
        .where(
          (group) =>
              group.categoriesId == categoryId && group.name == incoming.name,
        )
        .firstOrNull;

    // Null when every note is already in another local group
    String? targetId;
    if (existing != null) {
      targetId = existing.id;
      final action = _compare(incoming.updatedAt, existing.updatedAt);
      _addItem(TransferItemType.group, action, path);
      if (action == ImportAction.replace) {
        _saveGroup(
          incoming,
          categoryId: existing.categoriesId,
          createdAt: existing.createdAt,
        );
      }
    } else if (sameName != null) {
      targetId = sameName.id;
      _addItem(TransferItemType.group, ImportAction.merge, path);
    } else if (!_isKnownGroup(source)) {
      targetId = incoming.id;
      _addItem(TransferItemType.group, ImportAction.add, path);
      _saveGroup(
        incoming,
        categoryId: categoryId!,
        createdAt: incoming.createdAt,
      );
    }

    for (final note in source.notes) {
      _planNote(note, targetId, path);
    }
  }

  void _planNote(Notes incoming, String? groupId, List<String> groupPath) {
    final existing = _notes[incoming.id];
    final action = existing == null
        ? ImportAction.add
        : _compare(incoming.updatedAt, existing.updatedAt);
    final saved = action == ImportAction.add || action == ImportAction.replace;
    final targetGroupId = existing?.groupsId ?? groupId!;
    final title = saved ? _freeTitle(incoming, targetGroupId) : incoming.title;

    _addItem(
      TransferItemType.note,
      action,
      [...groupPath, incoming.title],
      renamedTo: title == incoming.title ? null : title,
    );
    if (!saved) return;

    final note = Notes()
      ..id = incoming.id
      ..groupsId = targetGroupId
      ..title = title
      ..description = incoming.description
      ..content = incoming.content
      ..isEncrypted = incoming.isEncrypted
      ..createdAt = existing?.createdAt ?? incoming.createdAt
      ..updatedAt = incoming.updatedAt;
    _notes[note.id] = note;
    _savedNotes.add(note);
  }

  /// Titles are unique in a group: adds a number if another note has the same.
  String _freeTitle(Notes incoming, String groupId) {
    final usedTitles = _notes.values
        .where((note) => note.groupsId == groupId && note.id != incoming.id)
        .map((note) => note.title)
        .toSet();
    var title = incoming.title;
    for (var number = 2; usedTitles.contains(title); number++) {
      title = '${incoming.title} ($number)';
    }
    return title;
  }

  ImportAction _compare(DateTime incoming, DateTime local) {
    if (incoming.isAfter(local)) return ImportAction.replace;
    if (incoming.isBefore(local)) return ImportAction.keepLocal;
    return ImportAction.unchanged;
  }

  void _addItem(
    TransferItemType type,
    ImportAction action,
    List<String> path, {
    String? renamedTo,
  }) => _items.add(
    ImportItem(type: type, action: action, path: path, renamedTo: renamedTo),
  );

  void _saveCategory(
    NoteCategory incoming, {
    required String name,
    required DateTime createdAt,
  }) {
    final category = NoteCategory()
      ..id = incoming.id
      ..userId = _userId
      ..name = name
      ..description = incoming.description
      ..createdAt = createdAt
      ..updatedAt = incoming.updatedAt;
    _categories[category.id] = category;
    _savedCategories.add(category);
  }

  void _saveGroup(
    NoteGroups incoming, {
    required String categoryId,
    required DateTime createdAt,
  }) {
    final group = NoteGroups()
      ..id = incoming.id
      ..categoriesId = categoryId
      ..name = incoming.name
      ..createdAt = createdAt
      ..updatedAt = incoming.updatedAt;
    _groups[group.id] = group;
    _savedGroups.add(group);
  }
}
