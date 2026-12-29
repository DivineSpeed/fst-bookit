import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../view_model/language_view_model.dart';

/// A reusable language selector button widget.
/// Displays a popup menu with available language options and updates locale
/// through LanguageViewModel.
class LanguageSelectorButton extends StatelessWidget {
  const LanguageSelectorButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageViewModel = context.watch<LanguageViewModel>();
    final currentLanguageCode = languageViewModel.currentLocale.languageCode;

    return PopupMenuButton<Locale>(
      onSelected: languageViewModel.changeLocale,
      itemBuilder: (BuildContext context) => [
        PopupMenuItem<Locale>(
          value: const Locale('en'),
          child: Row(
            children: [
              const SizedBox(width: 8),
              Text(
                l10n.langEnglish,
                style: TextStyle(
                  fontWeight: currentLanguageCode == 'en'
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<Locale>(
          value: const Locale('fr'),
          child: Row(
            children: [
              const SizedBox(width: 8),
              Text(
                l10n.langFrench,
                style: TextStyle(
                  fontWeight: currentLanguageCode == 'fr'
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Center(
          child: Text(
            currentLanguageCode.toUpperCase(),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
