import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme_test.dart' show FailingPreferences;

void main() {
  test('unavailable device languages fall back to English', () {
    const supported = AppLocalizations.supportedLocales;
    for (final (device, expected) in [
      (const Locale('it', 'CH'), 'it'),
      (const Locale('en', 'GB'), 'en'),
      (const Locale('fr'), 'en'),
      (null, 'en'),
    ]) {
      expect(
        LocaleController.resolve(device, supported).languageCode,
        expected,
      );
    }
  });

  test('a saved language that is not available is ignored', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'xx'});
    final preferences = await SharedPreferences.getInstance();
    expect(LocaleController(preferences).locale, isNull);
  });

  test('the language does not change if it cannot be saved', () async {
    final controller = LocaleController(FailingPreferences());
    await expectLater(
      controller.setLocale(const Locale('it')),
      throwsStateError,
    );
    expect(controller.locale, isNull);
    expect(controller.saving, isFalse);
  });

  test('every language translates every text', () {
    Set<String> keys(String languageCode) {
      final file = File('lib/l10n/app_$languageCode.arb');
      final texts =
          json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      return texts.keys.where((key) => !key.startsWith('@')).toSet();
    }

    for (final locale in AppLocalizations.supportedLocales) {
      expect(keys(locale.languageCode), keys('en'));
    }
  });
}
