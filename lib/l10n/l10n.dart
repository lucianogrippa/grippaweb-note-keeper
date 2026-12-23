import 'package:flutter/widgets.dart';
import 'package:note_keeper/l10n/app_localizations.dart';

export 'package:note_keeper/l10n/app_localizations.dart';

extension LocalizedContext on BuildContext {
  /// Texts in the current language of the application.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Error whose [message] is already translated and can be shown to the user.
class LocalizedException implements Exception {
  const LocalizedException(this.message);

  final String message;

  @override
  String toString() => message;
}
