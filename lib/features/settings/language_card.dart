import 'package:flutter/material.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Lets the user choose the application language, applied immediately.
class LanguageCard extends StatelessWidget {
  const LanguageCard({super.key});

  static const _deviceLanguage = '';

  Future<void> _select(BuildContext context, String languageCode) async {
    try {
      await locator<LocaleController>().setLocale(
        languageCode == _deviceLanguage ? null : Locale(languageCode),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.languageSaveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = locator<LocaleController>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.language,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => DropdownButtonFormField<String>(
                isExpanded: true,
                // Shows the saved language again if a change fails
                key: ValueKey((controller.locale, controller.saving)),
                initialValue:
                    controller.locale?.languageCode ?? _deviceLanguage,
                decoration: InputDecoration(
                  labelText: context.l10n.languageLabel,
                ),
                items: [
                  DropdownMenuItem(
                    value: _deviceLanguage,
                    child: Text(context.l10n.languageDevice),
                  ),
                  // Every language is listed with its own name
                  for (final locale in AppLocalizations.supportedLocales)
                    DropdownMenuItem(
                      value: locale.languageCode,
                      child: Text(lookupAppLocalizations(locale).languageName),
                    ),
                ],
                onChanged: controller.saving
                    ? null
                    : (value) => _select(context, value!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
