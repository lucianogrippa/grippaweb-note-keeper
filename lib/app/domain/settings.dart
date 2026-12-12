class Settings {
  int maxDurationSessionInHH = 24;
  int maxBackupDays = 30;
  bool automaticBackupEnabled = false;
  String backupLocation = '';

  Settings(
    this.maxDurationSessionInHH,
    this.maxBackupDays,
    this.automaticBackupEnabled,
    this.backupLocation,
  );

  factory Settings.defaults() => Settings(1, 30, false, '');

  Map<String, dynamic> toJson() {
    return {
      "maxDurationSessionInHH": maxDurationSessionInHH,
      "maxBackupDays": maxBackupDays,
      "automaticBackupEnabled": automaticBackupEnabled,
      "backupLocation": backupLocation,
    };
  }

  static Settings fromJson(Map<String, dynamic> json) {
    return Settings(
      (json["maxDurationSessionInHH"] as num?)?.toInt() ?? 1,
      (json["maxBackupDays"] as num?)?.toInt() ?? 30,
      json["automaticBackupEnabled"] as bool? ?? false,
      json["backupLocation"] as String? ?? '',
    );
  }

  Settings copyWith({
    int? maxDurationSessionInHH,
    int? maxBackupDays,
    bool? automaticBackupEnabled,
    String? backupLocation,
  }) {
    return Settings(
      maxDurationSessionInHH ?? this.maxDurationSessionInHH,
      maxBackupDays ?? this.maxBackupDays,
      automaticBackupEnabled ?? this.automaticBackupEnabled,
      backupLocation ?? this.backupLocation,
    );
  }
}
