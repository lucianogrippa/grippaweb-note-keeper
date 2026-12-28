import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:path/path.dart' as path;

/// The database is too big to be sent in one file.
class AccountTooLargeException implements Exception {
  const AccountTooLargeException();
}

/// Copies the whole account, with its passwords and notes, to a device where
/// there is none. Afterwards the two devices are independent.
///
/// The content is a snapshot of [IBackupService], encrypted once more: the code
/// opens it, the account password opens the database key inside.
abstract class IAccountCopyService {
  /// Encrypts the account with a new code.
  Future<EncryptedTransfer> encryptAccount();

  /// Writes the account in a new encrypted file inside [directory].
  Future<TransferExport> exportAccount({required String directory});

  /// Saves the received account. Throws [AccountAlreadyExistsException] if the
  /// device has one, and [InvalidBackupPasswordException] if [password] is not
  /// the one of the received account.
  Future<void> installAccount(
    Uint8List content, {
    required String code,
    required String password,
  });
}

class AccountCopyService implements IAccountCopyService {
  AccountCopyService({required this._backupService});

  static const fileExtension = 'nkaccount';

  final IBackupService _backupService;

  @override
  Future<EncryptedTransfer> encryptAccount() =>
      _withTemporaryFolder((folder) async {
        await _backupService.writeSnapshot(folder);
        final code = TransferEnvelope.generateCode();
        final content = await _encode(folder, code);
        if (content.length > TransferEnvelope.maxFileSize) {
          throw const AccountTooLargeException();
        }
        return EncryptedTransfer(content: content, code: code);
      });

  @override
  Future<TransferExport> exportAccount({required String directory}) async {
    final account = await encryptAccount();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(
      path.join(directory, 'note-keeper_$timestamp.$fileExtension'),
    );
    await file.writeAsString(account.content, flush: true);
    return TransferExport(path: file.path, code: account.code);
  }

  @override
  Future<void> installAccount(
    Uint8List content, {
    required String code,
    required String password,
  }) => _withTemporaryFolder((folder) async {
    await _decode(content, code, folder);
    await _backupService.installSnapshot(folder, password: password);
  });

  /// The files inside are always encrypted, as in a backup.
  Future<T> _withTemporaryFolder<T>(
    Future<T> Function(String folder) operation,
  ) async {
    final folder = await Directory.systemTemp.createTemp('note-keeper-');
    try {
      return await operation(folder.path);
    } finally {
      await folder.delete(recursive: true);
    }
  }

  // Static, so that the isolate does not receive the services

  static Future<String> _encode(String folder, String code) =>
      Isolate.run(() => AccountCodec.encode(folder, code));

  static Future<void> _decode(Uint8List content, String code, String folder) =>
      Isolate.run(() => AccountCodec.decode(content, code, folder));
}

/// Converts the files of a snapshot to an encrypted text and back.
class AccountCodec {
  static const _envelope = TransferEnvelope(
    format: 'note-keeper-account',
    version: 1,
  );

  /// The only accepted names: they come from outside, so a path must never
  /// reach another folder.
  static final _allowedName = RegExp(
    r'^([a-z0-9_]+\.hive|manifest\.json|master-password\.enc)$',
  );

  static bool isAllowedName(String name) => _allowedName.hasMatch(name);

  /// Slow on purpose: run it in another isolate.
  static String encode(String folder, String code) => _envelope.seal(
    json.encode({
      'files': {
        for (final file in Directory(folder).listSync().whereType<File>())
          if (isAllowedName(path.basename(file.path)))
            path.basename(file.path): base64.encode(file.readAsBytesSync()),
      },
    }),
    code,
  );

  /// Writes the files in [folder]. Slow on purpose: run it in another isolate.
  static void decode(List<int> bytes, String code, String folder) {
    final content = _envelope.open(bytes, code);
    final files = TransferEnvelope.parse(
      () => {
        for (final MapEntry(:key, :value)
            in (json.decode(content)['files'] as Map<String, dynamic>).entries)
          key: base64.decode(value as String),
      },
    );
    if (files.isEmpty || !files.keys.every(isAllowedName)) {
      throw const InvalidTransferFileException();
    }
    for (final MapEntry(key: name, value: data) in files.entries) {
      File(path.join(folder, name)).writeAsBytesSync(data);
    }
  }
}
