import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';

/// A group with the notes to transfer to another device.
class TransferGroup {
  const TransferGroup({required this.group, required this.notes});

  final NoteGroups group;
  final List<Notes> notes;

  /// Smallest items that can be selected: the notes, or the group if empty.
  Iterable<String> get leafIds =>
      notes.isEmpty ? [group.id] : notes.map((note) => note.id);

  /// Keeps only the [selected] leaves, or returns null if there are none.
  TransferGroup? select(Set<String> selected) {
    if (!leafIds.any(selected.contains)) return null;
    return TransferGroup(
      group: group,
      notes: notes.where((note) => selected.contains(note.id)).toList(),
    );
  }
}

/// A category with the groups to transfer to another device.
class TransferCategory {
  const TransferCategory({required this.category, required this.groups});

  final NoteCategory category;
  final List<TransferGroup> groups;

  /// Smallest items that can be selected: see [TransferGroup.leafIds].
  Iterable<String> get leafIds => groups.isEmpty
      ? [category.id]
      : groups.expand((group) => group.leafIds);

  /// Keeps only the [selected] leaves, or returns null if there are none.
  TransferCategory? select(Set<String> selected) {
    if (!leafIds.any(selected.contains)) return null;
    return TransferCategory(
      category: category,
      groups: groups
          .map((group) => group.select(selected))
          .nonNulls
          .toList(),
    );
  }
}

/// Content of a transfer file once decrypted.
class TransferPackage {
  const TransferPackage({required this.exportedAt, required this.categories});

  final DateTime exportedAt;
  final List<TransferCategory> categories;
}

/// Encrypted content, ready to be sent, and the [code] that opens it.
class EncryptedTransfer {
  const EncryptedTransfer({required this.content, required this.code});

  final String content;
  final String code;
}

/// File created by an export. The [code] is not stored anywhere else.
class TransferExport {
  const TransferExport({required this.path, required this.code});

  final String path;
  final String code;
}

enum TransferItemType { category, group, note }

enum ImportAction {
  /// Not on this device yet
  add,

  /// Its content goes into a local item with the same name
  merge,

  /// The imported version is more recent than the local one
  replace,

  /// The local version is more recent than the imported one
  keepLocal,

  /// Same version on both sides
  unchanged,
}

/// What the import does with a single item.
class ImportItem {
  const ImportItem({
    required this.type,
    required this.action,
    required this.path,
    this.renamedTo,
  });

  final TransferItemType type;
  final ImportAction action;

  /// Names from the category to the item
  final List<String> path;

  /// New name, when the original one is already used by another item
  final String? renamedTo;
}

/// Changes to apply to this device, shown to the user before saving them.
class ImportPlan {
  const ImportPlan({
    required this.exportedAt,
    required this.items,
    required this.categories,
    required this.groups,
    required this.notes,
  });

  final DateTime exportedAt;
  final List<ImportItem> items;

  /// Items to save, already linked to the local ones
  final List<NoteCategory> categories;
  final List<NoteGroups> groups;

  /// Notes to save, with the content in plain text
  final List<Notes> notes;

  bool get hasChanges =>
      categories.isNotEmpty || groups.isNotEmpty || notes.isNotEmpty;

  Iterable<ImportItem> withAction(ImportAction action) =>
      items.where((item) => item.action == action);
}
