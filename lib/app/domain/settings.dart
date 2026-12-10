class Settings {
  int maxDurationSessionInHH = 24;
  int maxBackupDays = 30;
  bool automaticBackupEnabled = false;

  Settings(this.maxDurationSessionInHH,this.maxBackupDays, this.automaticBackupEnabled);

  Map<String, dynamic> toJson() {

    return {
      "maxDurationSessionInHH": maxDurationSessionInHH,
      "maxBackupDays": maxBackupDays,
      "automaticBackupEnabled": automaticBackupEnabled
    };
  }

  static Settings fromJson(Map<String, dynamic> json) {
    return Settings(
      json["maxDurationSessionInHH"],
      json["maxBackupDays"],
      json["automaticBackupEnabled"]
    );
  }
}