import 'package:flutter/material.dart';
import 'package:fst_book_it/ui/language/view/language_view.dart';

import '../../../l10n/app_localizations.dart';

/// A reusable AppBar widget with integrated language selector.
/// Used across screens that need localization support.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Whether to center the title. Defaults to true.
  final bool centerTitle;

  const CustomAppBar({
    this.centerTitle = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppBar(
      title: Text(l10n.onboarding_appTitle),
      centerTitle: centerTitle,
      titleTextStyle: Theme.of(context).textTheme.headlineLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.bold,
      ),
      actions: [LanguageSelectorButton()],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
