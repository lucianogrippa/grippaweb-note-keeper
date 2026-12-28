import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/transfer_codec.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:path/path.dart' as path;

const _code = 'CODE';

void main() {
  late Directory source;
  late Directory target;

  setUp(() async {
    source = await Directory.systemTemp.createTemp('note_keeper_codec_test');
    target = await Directory(path.join(source.path, 'target')).create();
  });

  tearDown(() => source.delete(recursive: true));

  test('only the files of the account are copied', () async {
    for (final name in ['notes.hive', 'notes.lock', 'other.txt']) {
      await File(path.join(source.path, name)).writeAsBytes([1, 2, 3]);
    }
    final content = utf8.encode(AccountCodec.encode(source.path, _code));
    AccountCodec.decode(content, _code, target.path);
    final file = target.listSync().single as File;
    expect(path.basename(file.path), 'notes.hive');
    expect(file.readAsBytesSync(), [1, 2, 3]);

    // An account cannot be imported as notes
    expect(
      () => TransferCodec.decode(content, _code),
      throwsA(isA<InvalidTransferFileException>()),
    );
  });

  test('exported notes are not an account', () {
    final notes = TransferCodec.encode(
      TransferPackage(exportedAt: DateTime(2026), categories: []),
      _code,
    );
    expect(
      () => AccountCodec.decode(utf8.encode(notes), _code, target.path),
      throwsA(isA<InvalidTransferFileException>()),
    );
  });

  test('a file for another folder is refused and nothing is written', () {
    final content =
        const TransferEnvelope(format: 'note-keeper-account', version: 1).seal(
          json.encode({
            'files': {'notes.hive': 'AQ==', '../evil.hive': 'AQ=='},
          }),
          _code,
        );
    expect(
      () => AccountCodec.decode(utf8.encode(content), _code, target.path),
      throwsA(isA<InvalidTransferFileException>()),
    );
    expect(target.listSync(), isEmpty);
    expect(File(path.join(source.path, 'evil.hive')).existsSync(), isFalse);
  });

  test('only plain names of the database are allowed', () {
    for (final name in ['user_profile.hive', 'manifest.json']) {
      expect(AccountCodec.isAllowedName(name), isTrue, reason: name);
    }
    for (final name in [
      '',
      '../evil.hive',
      '/tmp/evil.hive',
      r'..\evil.hive',
      'C:evil.hive',
      'evil.sh',
      'notes.hive\n',
      'salt.txt',
    ]) {
      expect(AccountCodec.isAllowedName(name), isFalse, reason: name);
    }
  });
}
