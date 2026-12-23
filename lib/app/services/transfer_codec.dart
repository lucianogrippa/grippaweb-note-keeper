import 'dart:convert';
import 'dart:math';

import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/services/security_service.dart';

/// The file is not a transfer file, or its content is not valid.
class InvalidTransferFileException implements Exception {
  const InvalidTransferFileException();
}

/// The file was created by a more recent version of the application.
class UnsupportedTransferVersionException implements Exception {
  const UnsupportedTransferVersionException();
}

/// The code does not open the file, or the file is damaged.
class InvalidTransferCodeException implements Exception {
  const InvalidTransferCodeException();
}

/// Converts a [TransferPackage] to an encrypted text and back.
///
/// The key is derived with Argon2id from a random code and a salt stored in
/// the file. Dates are in UTC, as the devices can have different time zones.
class TransferCodec {
  static const _format = 'note-keeper-transfer';
  static const _version = 1;

  /// Transfers only contain texts: a bigger one is certainly not valid
  static const maxFileSize = 64 * 1024 * 1024;

  /// 32 symbols, without the ones that look alike: I, L, O and U
  static const _codeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const _codeGroups = 5;
  static const _codeGroupLength = 4;

  /// Random code of 100 bits, such as `7KQ2-M9XT-04BD-RWE8-HN3V`.
  static String generateCode() {
    final random = Random.secure();
    return List.generate(
      _codeGroups,
      (_) => List.generate(
        _codeGroupLength,
        (_) => _codeAlphabet[random.nextInt(_codeAlphabet.length)],
      ).join(),
    ).join('-');
  }

  /// Accepts lower case, missing separators and look-alike characters.
  static String _normalizeCode(String code) => code
      .toUpperCase()
      .replaceAll(RegExp(r'[\s-]'), '')
      .replaceAll('O', '0')
      .replaceAll(RegExp('[IL]'), '1');

  static String _deriveKey(String code, String salt) =>
      SecurityService.initV13FixedSalt(salt).deriveKey(_normalizeCode(code));

  /// Slow on purpose: run it in another isolate.
  static String encode(TransferPackage package, String code) {
    final salt = SecurityService.generateUniqueKeySalt();
    return json.encode({
      'format': _format,
      'version': _version,
      'salt': salt,
      'data': SecurityService.encryptNoteContent(
        json.encode(_packageToJson(package)),
        _deriveKey(code, salt),
      ),
    });
  }

  /// Slow on purpose: run it in another isolate.
  static TransferPackage decode(List<int> bytes, String code) {
    final (:salt, :data) = _readEnvelope(bytes);
    final content = SecurityService.decryptNoteContent(
      data,
      _deriveKey(code, salt),
    );
    if (content == null) throw const InvalidTransferCodeException();
    return _parse(() => _packageFromJson(json.decode(content)));
  }

  static ({String salt, String data}) _readEnvelope(List<int> bytes) =>
      _parse(() {
        final envelope = json.decode(utf8.decode(bytes));
        if (envelope['format'] != _format) {
          throw const InvalidTransferFileException();
        }
        if ((envelope['version'] as int) > _version) {
          throw const UnsupportedTransferVersionException();
        }
        return (
          salt: _requiredText(envelope, 'salt'),
          data: _requiredText(envelope, 'data'),
        );
      });

  /// Reports any unexpected structure as an invalid file.
  static T _parse<T>(T Function() read) {
    try {
      return read();
    } on FormatException {
      throw const InvalidTransferFileException();
      // Wrong types in the JSON raise these errors
      // ignore: avoid_catching_errors
    } on TypeError {
      throw const InvalidTransferFileException();
      // ignore: avoid_catching_errors
    } on NoSuchMethodError {
      throw const InvalidTransferFileException();
    }
  }

  static String _requiredText(dynamic source, String field) {
    final value = source[field] as String;
    if (value.trim().isEmpty) throw const InvalidTransferFileException();
    return value;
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
            ..id = _requiredText(category, 'id')
            ..userId = ''
            ..name = _requiredText(category, 'name')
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
      ..id = _requiredText(source, 'id')
      ..categoriesId = categoryId
      ..name = _requiredText(source, 'name')
      ..createdAt = _readDate(source, 'createdAt')
      ..updatedAt = _readDate(source, 'updatedAt');
    return TransferGroup(
      group: group,
      notes: [
        for (final note in source['notes'] as List)
          Notes()
            ..id = _requiredText(note, 'id')
            ..groupsId = group.id
            ..title = _requiredText(note, 'title')
            ..description = note['description'] as String
            ..content = note['content'] as String
            ..isEncrypted = note['isEncrypted'] as bool
            ..createdAt = _readDate(note, 'createdAt')
            ..updatedAt = _readDate(note, 'updatedAt'),
      ],
    );
  }
}
