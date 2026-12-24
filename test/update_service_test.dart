import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/domain/app_update.dart';
import 'package:note_keeper/app/services/update_platform.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakePlatform implements IUpdatePlatform {
  @override
  String? packageSuffix = 'android.apk';
  List<int>? installed;
  Exception? error;

  @override
  Future<void> install(File package) async {
    installed = await package.readAsBytes();
    if (error != null) throw error!;
  }

  @override
  Future<bool> openPage(Uri page) async => true;
}

void main() {
  final content = List.generate(200000, (index) => index % 251);
  late HttpServer server;
  late Directory temporary;
  late FakePlatform platform;
  late Map<String, dynamic> release;
  late List<int> served;
  late int status;
  late int requests;
  late int backups;
  late bool backupFails;
  late DateTime now;
  late UpdateService service;

  Map<String, dynamic> asset(String name) => {
    'name': name,
    'size': content.length,
    'digest': 'sha256:${sha256.convert(content)}',
  };

  Future<UpdateService> createService({String installed = '1.0.1'}) async {
    final address = 'http://127.0.0.1:${server.port}';
    return UpdateService(
      preferences: await SharedPreferences.getInstance(),
      platform: platform,
      createBackup: () async {
        if (backupFails) throw const FileSystemException('Denied');
        backups++;
      },
      latestRelease: Uri.parse('$address/latest'),
      repository: Uri.parse('$address/repository'),
      timeout: const Duration(seconds: 5),
      readInstalledVersion: () async => AppVersion.tryParse(installed)!,
      findTemporaryDirectory: () async => temporary,
      now: () => now,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    platform = FakePlatform();
    temporary = await Directory.systemTemp.createTemp('update_test_');
    release = {
      'tag_name': 'v1.1.0',
      'body': 'New features',
      'assets': [
        asset('note-keeper-v1.1.0-linux-x64.tar.gz'),
        asset('note-keeper-v1.1.0-android.apk'),
      ],
    };
    served = content;
    status = HttpStatus.ok;
    requests = 0;
    backups = 0;
    backupFails = false;
    now = DateTime(2026, 1, 1, 12);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      if (request.uri.path == '/latest') {
        requests++;
        response.statusCode = status;
        response.write(json.encode(release));
      } else if (request.uri.path ==
          '/repository/releases/download/v1.1.0/note-keeper-v1.1.0-android.apk') {
        response.add(served);
      } else {
        response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    });
    service = await createService();
  });

  tearDown(() async {
    await server.close(force: true);
    await temporary.delete(recursive: true);
  });

  test('versions are compared by number', () {
    AppVersion version(String text) => AppVersion.tryParse(text)!;
    expect(version('v1.0.10') > version('1.0.9'), isTrue);
    expect(version('1.10.0') > version('1.9.9'), isTrue);
    expect(version('2.0.0') > version('1.9.9'), isTrue);
    expect(version('1.0.1') > version('1.0.1'), isFalse);
    expect(AppVersion.tryParse('v1.1.0-beta'), isNull);
    expect(AppVersion.tryParse('latest'), isNull);
  });

  test('a newer version is found with its package', () async {
    final update = (await service.check())!;
    expect('${update.version}', '1.1.0');
    expect(update.notes, 'New features');
    expect(update.page.path, '/repository/releases/tag/v1.1.0');
    expect(update.package!.size, content.length);
  });

  test('the same or an older version is not offered', () async {
    for (final installed in ['1.1.0', '1.2.0']) {
      service = await createService(installed: installed);
      expect(await service.check(), isNull);
    }
  });

  test('without a verifiable package only the page is offered', () async {
    platform.packageSuffix = null;
    expect((await service.check())!.package, isNull);

    platform.packageSuffix = 'android.apk';
    (release['assets'] as List).last['digest'] = null;
    expect((await service.check())!.package, isNull);

    release['assets'] = [];
    expect((await service.check())!.package, isNull);
  });

  test('an unexpected answer is reported', () async {
    release = {'message': 'Not a release'};
    await expectLater(
      service.check(),
      throwsA(isA<UpdateUnreachableException>()),
    );
    status = HttpStatus.forbidden;
    await expectLater(
      service.check(),
      throwsA(isA<UpdateUnreachableException>()),
    );
  });

  test('an update is offered until postponed, then after a day', () async {
    expect(await service.checkIfDue(), isNotNull);
    expect(await service.checkIfDue(), isNotNull);
    expect(requests, 1);

    await service.postpone();
    now = now.add(const Duration(hours: 23));
    expect(await (await createService()).checkIfDue(), isNull);
    expect(requests, 1);

    now = now.add(const Duration(hours: 1));
    expect(await service.checkIfDue(), isNotNull);
    expect(requests, 2);
  });

  test('without updates the check is repeated after a day', () async {
    release['tag_name'] = 'v1.0.1';
    expect(await service.checkIfDue(), isNull);
    now = now.add(const Duration(hours: 23));
    expect(await service.checkIfDue(), isNull);
    expect(requests, 1);
    now = now.add(const Duration(hours: 1));
    expect(await service.checkIfDue(), isNull);
    expect(requests, 2);
  });

  test('a failed check is silent and repeated after an hour', () async {
    status = HttpStatus.serviceUnavailable;
    expect(await service.checkIfDue(), isNull);
    status = HttpStatus.ok;
    expect(await service.checkIfDue(), isNull);
    expect(requests, 1);
    now = now.add(const Duration(hours: 1));
    expect(await service.checkIfDue(), isNotNull);
  });

  test('a clock moved back does not stop the checks', () async {
    await service.postpone();
    now = now.subtract(const Duration(days: 30));
    expect(await service.checkIfDue(), isNotNull);
  });

  test('the automatic check can be turned off', () async {
    expect(service.checkEnabled, isTrue);
    await service.setCheckEnabled(false);
    service = await createService();
    expect(service.checkEnabled, isFalse);
    expect(await service.checkIfDue(), isNull);
    expect(requests, 0);
    expect(await service.check(), isNotNull);
  });

  test('installs the verified package after a backup', () async {
    final update = (await service.check())!;
    final steps = <UpdateStep>[];
    double? last;
    await service.install(
      update,
      onProgress: (step, progress) {
        if (steps.lastOrNull != step) steps.add(step);
        if (step == UpdateStep.downloading) last = progress;
      },
    );
    expect(steps, UpdateStep.values);
    expect(last, 1);
    expect(backups, 1);
    expect(platform.installed, content);
    expect(temporary.listSync(), isEmpty);
  });

  test('a package that was changed is never installed', () async {
    final update = (await service.check())!;
    for (final changed in [
      [...content]..[10] ^= 1,
      content.sublist(1),
      [...content, 0],
    ]) {
      served = changed;
      await expectLater(
        service.install(update, onProgress: (_, _) {}),
        throwsA(isA<DamagedUpdateException>()),
      );
    }
    expect(platform.installed, isNull);
    expect(backups, 0);
    expect(temporary.listSync(), isEmpty);
  });

  test('nothing is installed if the backup fails', () async {
    backupFails = true;
    final update = (await service.check())!;
    await expectLater(
      service.install(update, onProgress: (_, _) {}),
      throwsA(isA<UpdateBackupException>()),
    );
    expect(platform.installed, isNull);
    expect(temporary.listSync(), isEmpty);
  });

  test('a cancelled installation deletes the package', () async {
    platform.error = const InstallationCancelledException();
    final update = (await service.check())!;
    await expectLater(
      service.install(update, onProgress: (_, _) {}),
      throwsA(isA<InstallationCancelledException>()),
    );
    expect(temporary.listSync(), isEmpty);
  });
}
