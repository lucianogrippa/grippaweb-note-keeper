/// Version of the application, such as 1.0.1.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final _format = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$');

  /// Returns null if [text] is not a plain version, such as a test one.
  static AppVersion? tryParse(String text) {
    final match = _format.firstMatch(text.trim());
    if (match == null) return null;
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() => '$major.$minor.$patch';
}

/// Package that can be downloaded and installed by the application.
class UpdatePackage {
  const UpdatePackage({
    required this.uri,
    required this.size,
    required this.sha256,
  });

  final Uri uri;
  final int size;

  /// Lowercase hexadecimal digest
  final String sha256;
}

/// Published version, newer than the installed one.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.page,
    this.package,
  });

  final AppVersion version;
  final String notes;

  /// Page where the version can be downloaded by hand
  final Uri page;

  /// Null if the application cannot install the update on this device
  final UpdatePackage? package;
}
