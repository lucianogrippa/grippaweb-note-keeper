import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:note_keeper/app/domain/global_containts.dart';
import 'package:note_keeper/app/domain/settings.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

abstract class ISettingsService {
  Future<Settings> load();
  Settings getSettings();
  Future<void> saveSettings(Settings settings);

}

class SettingsService extends ChangeNotifier implements ISettingsService{

  late Settings _settings;

  final settingsFile = "/$appNoteKeeperFolderName/settings.json";

  SettingsService(){}


  @override
  Settings getSettings() {
    return this._settings;
  }

  ///
  /// get settings if not exits store defaults and then get it
  @override
  Future<Settings> load() async {
    final dir = await getApplicationDocumentsDirectory();
    final localSettingsFile = "${dir.path}$settingsFile";

    var file = File(localSettingsFile);

    if(!file.existsSync()){
      var defaultSettings = Settings(1,30,false);
      await saveSettings(defaultSettings);
    }

    var jsonString = await file.readAsString();
    this._settings = Settings.fromJson(json.decode(jsonString));
    notifyListeners();
    return this._settings;
  }

  @override
  Future<void> saveSettings(Settings settings) async {
    final dir = await getApplicationDocumentsDirectory();
    final localSettingsFile = "${dir.path}$settingsFile";

    var jsonSettings = const JsonEncoder.withIndent(' ').convert(settings.toJson());

    // creates folders if not exists
    await Directory(dirname(localSettingsFile)).create(recursive: true);

    var file = File(localSettingsFile);

    await file.writeAsString(jsonSettings);
    this._settings = settings;
    notifyListeners();
  }

}