import 'dart:convert';

import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';

/// Converts a [TransferPackage] to an encrypted text and back. Dates are in
/// UTC, as the devices can have different time zones.
class TransferCodec {
  static const _envelope = TransferEnvelope(
    format: 'note-keeper-transfer',
    version: 1,
  );

  /// Slow on purpose: run it in another isolate.
  static String encode(TransferPackage package, String code) =>
      _envelope.seal(json.encode(_packageToJson(package)), code);

  /// Slow on purpose: run it in another isolate.
  static TransferPackage decode(List<int> bytes, String code) {
    final content = _envelope.open(bytes, code);
    return TransferEnvelope.parse(() => _packageFromJson(json.decode(content)));
  }

  static String _writeDate(DateTime date) => date.toUtc().toIso8601String();

  static DateTime _readDate(dynamic source, String field) =>
      DateTime.parse(source[field] as String).toLocal();

  static Map<String, dynamic> _packageToJson(TransferPackage package) => {
    'exportedAt': _writeDate(package.exportedAt),
    'categories': [
      for (final TransferCategory(:category, :groups) in package.categories)
        {
          'id': category.id,
          'name': category.name,
          'description': category.description,
          'createdAt': _writeDate(category.createdAt),
          'updatedAt': _writeDate(category.updatedAt),
          'groups': [
            for (final TransferGroup(:group, :notes) in groups)
              {
                'id': group.id,
                'name': group.name,
                'createdAt': _writeDate(group.createdAt),
                'updatedAt': _writeDate(group.updatedAt),
                'notes': [for (final note in notes) _noteToJson(note)],
              },
          ],
        },
    ],
  };

  static Map<String, dynamic> _noteToJson(Notes note) => {
    'id': note.id,
    'title': note.title,
    'description': note.description ?? '',
    'content': note.content,
    'isEncrypted': note.isEncrypted,
    'createdAt': _writeDate(note.createdAt),
    'updatedAt': _writeDate(note.updatedAt),
  };

  static TransferPackage _packageFromJson(dynamic source) => TransferPackage(
    exportedAt: _readDate(source, 'exportedAt'),
    categories: [
      for (final category in source['categories'] as List)
        TransferCategory(
          category: NoteCategory()
            ..id = TransferEnvelope.requiredText(category, 'id')
            ..userId = ''
            ..name = TransferEnvelope.requiredText(category, 'name')
            ..description = category['description'] as String
            ..createdAt = _readDate(category, 'createdAt')
            ..updatedAt = _readDate(category, 'updatedAt'),
          groups: [
            for (final group in category['groups'] as List)
              _groupFromJson(group, category['id'] as String),
          ],
        ),
    ],
  );

  static TransferGroup _groupFromJson(dynamic source, String categoryId) {
    final group = NoteGroups()
      ..id = TransferEnvelope.requiredText(source, 'id')
      ..categoriesId = categoryId
      ..name = TransferEnvelope.requiredText(source, 'name')
      ..createdAt = _readDate(source, 'createdAt')
      ..updatedAt = _readDate(source, 'updatedAt');
    return TransferGroup(
      group: group,
      notes: [
        for (final note in source['notes'] as List)
          Notes()
            ..id = TransferEnvelope.requiredText(note, 'id')
            ..groupsId = group.id
            ..title = TransferEnvelope.requiredText(note, 'title')
            ..description = note['description'] as String
            ..content = note['content'] as String
            ..isEncrypted = note['isEncrypted'] as bool
            ..createdAt = _readDate(note, 'createdAt')
            ..updatedAt = _readDate(note, 'updatedAt'),
      ],
    );
  }
}
