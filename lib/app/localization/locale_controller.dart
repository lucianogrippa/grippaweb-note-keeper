import 'package:flutter/widgets.dart';
import 'package:note_keeper/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language chosen by the user, saved in the preferences.
class LocaleController extends ChangeNotifier {
  LocaleController(this._preferences)
    : _locale = _readLocale(_preferences.getString(_key));

  static const _key = 'language_code';
  static const fallback = Locale('en');

  final SharedPreferences _preferences;
  Locale? _locale;
  bool _saving = false;

  /// Null means that the application follows the device language.
  Locale? get locale => _locale;
  bool get saving => _saving;

  /// A language that is no longer available is treated as not chosen.
  static Locale? _readLocale(String? languageCode) => AppLocalizations
      .supportedLocales
      .where((locale) => locale.languageCode == languageCode)
      .firstOrNull;

  /// Only the main device language counts: if it is not available, English is
  /// used, whatever the other languages set on the device are.
  static Locale resolve(Locale? requested, Iterable<Locale> supported) =>
      supported
          .where((locale) => locale.languageCode == requested?.languageCode)
          .firstOrNull ??
      fallback;

  Future<void> setLocale(Locale? locale) async {
    if (_saving || locale == _locale) return;
    _saving = true;
    notifyListeners();
    try {
      final saved = locale == null
          ? await _preferences.remove(_key)
          : await _preferences.setString(_key, locale.languageCode);
      if (!saved) throw StateError('Failed to save language preference.');
      _locale = locale;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
