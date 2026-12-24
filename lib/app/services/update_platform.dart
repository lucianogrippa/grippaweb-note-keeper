import 'dart:io';

import 'package:flutter/services.dart';

/// The user did not confirm the installation.
class InstallationCancelledException implements Exception {
  const InstallationCancelledException();
}

/// The system refused the package.
class InstallationFailedException implements Exception {
  const InstallationFailedException();
}

/// What the current platform can do with an update.
abstract class IUpdatePlatform {
  /// End of the name of the package the application can install by itself, or
  /// null if the user has to download the update from its page.
  String? get packageSuffix;

  /// Asks the system to install [package]. If it succeeds, the system closes
  /// the application, so this normally ends only with an exception.
  Future<void> install(File package);

  /// Opens [page] in the browser and returns whether it succeeded.
  Future<bool> openPage(Uri page);
}

class UpdatePlatform implements IUpdatePlatform {
  static const _channel = MethodChannel('com.grippaweb.note_keeper/update');

  @override
  String? get packageSuffix => Platform.isAndroid ? 'android.apk' : null;

  @override
  Future<void> install(File package) async {
    try {
      await _channel.invokeMethod<void>('install', package.path);
    } on PlatformException catch (error) {
      if (error.code == 'cancelled') {
        throw const InstallationCancelledException();
      }
      throw const InstallationFailedException();
    }
  }

  @override
  Future<bool> openPage(Uri page) async {
    try {
      if (Platform.isAndroid) {
        return await _channel.invokeMethod<bool>('openPage', '$page') ?? false;
      }
      final (command, arguments) = switch (Platform.operatingSystem) {
        // The full path keeps out a file with the same name in another folder
        'windows' => (
          '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}'
              r'\System32\rundll32.exe',
          ['url.dll,FileProtocolHandler', '$page'],
        ),
        'macos' => ('/usr/bin/open', ['$page']),
        _ => ('xdg-open', ['$page']),
      };
      final result = await Process.run(command, arguments);
      return result.exitCode == 0;
    } on PlatformException {
      return false;
    } on ProcessException {
      return false;
    }
  }
}
