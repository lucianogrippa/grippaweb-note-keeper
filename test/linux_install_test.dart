@TestOn('linux')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporary;
  late File entry;

  /// A package with the real scripts, in a folder called [name].
  Directory createPackage(String name) {
    final package = Directory('${temporary.path}/$name')..createSync();
    Directory('${package.path}/data').createSync();
    File('${package.path}/data/app_icon.png').createSync();
    final executable = File('${package.path}/note_keeper')
      ..writeAsStringSync('#!/bin/sh\n');
    Process.runSync('chmod', ['755', executable.path]);
    for (final script in ['install.sh', 'uninstall.sh']) {
      File('linux/packaging/$script').copySync('${package.path}/$script');
    }
    return package;
  }

  ProcessResult run(Directory package, String script) => Process.runSync(
    'sh',
    ['${package.path}/$script'],
    environment: {
      'HOME': temporary.path,
      'XDG_DATA_HOME': '${temporary.path}/share',
    },
  );

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('note_keeper_install');
    entry = File(
      '${temporary.path}/share/applications/com.grippaweb.note_keeper.desktop',
    );
  });

  tearDown(() => temporary.deleteSync(recursive: true));

  test('adds the application to the menu and removes it', () {
    final package = createPackage('app');
    final path = package.resolveSymbolicLinksSync();
    final result = run(package, 'install.sh');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final lines = entry.readAsLinesSync();
    expect(lines, contains('Exec="$path/note_keeper"'));
    expect(lines, contains('Icon=$path/data/app_icon.png'));
    expect(lines, contains('StartupWMClass=com.grippaweb.note_keeper'));

    expect(run(package, 'uninstall.sh').exitCode, 0);
    expect(entry.existsSync(), isFalse);
    expect(File('${package.path}/note_keeper').existsSync(), isTrue);
    expect(run(package, 'uninstall.sh').exitCode, 0);
  });

  test('a new version replaces the entry', () {
    run(createPackage('old'), 'install.sh');
    run(createPackage('new'), 'install.sh');
    final content = entry.readAsStringSync();
    expect(content, contains('/new/note_keeper'));
    expect(content, isNot(contains('/old/')));
    expect(entry.parent.listSync(), hasLength(1));
  });

  test('special characters in the path are escaped', () {
    run(createPackage(r'My $app "a" \b'), 'install.sh');
    final content = entry.readAsStringSync();
    expect(content, contains(r'/My \\$app \\"a\\" \\\\b/note_keeper"'));
    expect(content, contains(r'/My $app "a" \\b/data/app_icon.png'));
  });

  test('a path that the desktop does not support is refused', () {
    final result = run(createPackage('100%'), 'install.sh');
    expect(result.exitCode, 1);
    expect(result.stderr, contains('not supported'));
    expect(entry.existsSync(), isFalse);
  });

  test('an incomplete package is refused', () {
    final package = createPackage('app');
    File('${package.path}/note_keeper').deleteSync();
    expect(run(package, 'install.sh').exitCode, 1);
    expect(entry.existsSync(), isFalse);
  });

  test('the name of the entry is the application id', () {
    final build = File('linux/CMakeLists.txt').readAsStringSync();
    expect(build, contains('set(APPLICATION_ID "com.grippaweb.note_keeper")'));
  });
}
