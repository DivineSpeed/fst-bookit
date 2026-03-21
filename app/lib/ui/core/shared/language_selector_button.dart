import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// A reusable language selector button widget.
/// Displays a popup menu with available language options.
class LanguageSelectorButton extends StatelessWidget {
  /// Callback when a language is selected.
  final Function(Locale locale) onLanguageSelected;

  const LanguageSelectorButton({required this.onLanguageSelected, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentLanguageCode = Localizations.localeOf(context).languageCode;

    return PopupMenuButton<Locale>(
      onSelected: onLanguageSelected,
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
