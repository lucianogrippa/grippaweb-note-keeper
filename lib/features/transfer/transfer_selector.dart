import 'package:flutter/material.dart';
import 'package:note_keeper/app/domain/transfer.dart';

/// Tree of categories, groups and notes with a checkbox for each of them.
class TransferSelector extends StatelessWidget {
  const TransferSelector({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<TransferCategory> items;

  /// Ids of the selected leaves: see [TransferCategory.leafIds]
  final Set<String> selected;

  /// Null when the selection cannot be changed
  final ValueChanged<Set<String>>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in items)
        _branch(
          id: item.category.id,
          name: item.category.name,
          leafIds: item.leafIds,
          indent: 0,
          children: [
            for (final group in item.groups)
              _branch(
                id: group.group.id,
                name: group.group.name,
                leafIds: group.leafIds,
                indent: 1,
                children: [
                  for (final note in group.notes)
                    _leaf(
                      id: note.id,
                      name: note.title,
                      leafIds: [note.id],
                      indent: 2,
                      trailing: note.isEncrypted
                          ? const Icon(Icons.lock_outline)
                          : null,
                    ),
                ],
              ),
          ],
        ),
    ],
  );

  EdgeInsets _padding(int indent) =>
      EdgeInsets.only(left: 24.0 * indent, right: 8);

  Widget _title(String name) =>
      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis);

  Widget _branch({
    required String id,
    required String name,
    required Iterable<String> leafIds,
    required int indent,
    required List<Widget> children,
  }) {
    if (children.isEmpty) {
      return _leaf(id: id, name: name, leafIds: leafIds, indent: indent);
    }
    return ExpansionTile(
      key: PageStorageKey(id),
      tilePadding: _padding(indent),
      leading: _checkbox(name, leafIds),
      title: _title(name),
      children: children,
    );
  }

  Widget _leaf({
    required String id,
    required String name,
    required Iterable<String> leafIds,
    required int indent,
    Widget? trailing,
  }) => ListTile(
    key: ValueKey(id),
    contentPadding: _padding(indent),
    leading: _checkbox(name, leafIds),
    title: _title(name),
    trailing: trailing,
    onTap: onChanged == null ? null : () => _toggle(leafIds),
  );

  /// Shows a dash when only a part of the [leafIds] is selected.
  Widget _checkbox(String name, Iterable<String> leafIds) => Checkbox(
    semanticLabel: name,
    tristate: true,
    value: leafIds.every(selected.contains)
        ? true
        : leafIds.any(selected.contains)
        ? null
        : false,
    onChanged: onChanged == null ? null : (_) => _toggle(leafIds),
  );

  void _toggle(Iterable<String> leafIds) => onChanged!(
    leafIds.every(selected.contains)
        ? selected.difference(leafIds.toSet())
        : selected.union(leafIds.toSet()),
  );
}
