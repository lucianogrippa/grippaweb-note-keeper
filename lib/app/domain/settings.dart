class Settings {
  static const defaultSessionInHH = 30 * 24;
  static const defaultBackupDays = 30;

  /// 0 means that the login is required every time the application starts
  int maxDurationSessionInHH = defaultSessionInHH;

  /// 0 means that backups are never deleted automatically
  int maxBackupDays = defaultBackupDays;
  bool automaticBackupEnabled = false;
  String backupLocation = '';

  Settings(
    this.maxDurationSessionInHH,
    this.maxBackupDays,
    this.automaticBackupEnabled,
    this.backupLocation,
  );

  factory Settings.defaults() =>
      Settings(defaultSessionInHH, defaultBackupDays, false, '');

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
      (json["maxDurationSessionInHH"] as num?)?.toInt() ?? defaultSessionInHH,
      (json["maxBackupDays"] as num?)?.toInt() ?? defaultBackupDays,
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
