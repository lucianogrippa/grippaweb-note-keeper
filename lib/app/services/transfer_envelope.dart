import 'dart:convert';
import 'dart:math';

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

/// Encrypts a text that leaves the device, and opens it on the other one.
///
/// The key is derived with Argon2id from a random code and a salt stored with
/// the data. The format keeps different kinds of content apart.
class TransferEnvelope {
  const TransferEnvelope({required this.format, required this.version});

  final String format;
  final int version;

  /// A bigger content is refused by the device that receives it
  static const maxFileSize = 64 * 1024 * 1024;

  /// 32 symbols, without the ones that look alike: I, L, O and U
  static const _codeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const _codeGroups = 5;
  static const _codeGroupLength = 4;

  /// Random code, such as `7KQ2-M9XT-04BD-RWE8-HN3V`. Each group has 20 bits:
  /// the default is needed when the code protects data.
  static String generateCode({int groups = _codeGroups}) {
    final random = Random.secure();
    return List.generate(
      groups,
      (_) => List.generate(
        _codeGroupLength,
        (_) => _codeAlphabet[random.nextInt(_codeAlphabet.length)],
      ).join(),
    ).join('-');
  }

  /// Accepts lower case, missing separators and look-alike characters.
  static String normalizeCode(String code) => code
      .toUpperCase()
      .replaceAll(RegExp(r'[\s-]'), '')
      .replaceAll('O', '0')
      .replaceAll(RegExp('[IL]'), '1');

  static String _deriveKey(String code, String salt) =>
      SecurityService.initV13FixedSalt(salt).deriveKey(normalizeCode(code));

  /// Slow on purpose: run it in another isolate.
  String seal(String content, String code) {
    final salt = SecurityService.generateUniqueKeySalt();
    return json.encode({
      'format': format,
      'version': version,
      'salt': salt,
      'data': SecurityService.encryptNoteContent(
        content,
        _deriveKey(code, salt),
      ),
    });
  }

  /// Slow on purpose: run it in another isolate.
  String open(List<int> bytes, String code) {
    final (:salt, :data) = _read(bytes);
    final content = SecurityService.decryptNoteContent(
      data,
      _deriveKey(code, salt),
    );
    if (content == null) throw const InvalidTransferCodeException();
    return content;
  }

  ({String salt, String data}) _read(List<int> bytes) => parse(() {
    final envelope = json.decode(utf8.decode(bytes));
    if (envelope['format'] != format) {
      throw const InvalidTransferFileException();
    }
    if ((envelope['version'] as int) > version) {
      throw const UnsupportedTransferVersionException();
    }
    return (
      salt: requiredText(envelope, 'salt'),
      data: requiredText(envelope, 'data'),
    );
  });

  /// Reports any unexpected structure as an invalid file.
  static T parse<T>(T Function() read) {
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

  static String requiredText(dynamic source, String field) {
    final value = source[field] as String;
    if (value.trim().isEmpty) throw const InvalidTransferFileException();
    return value;
  }
}
