import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/custom_app_bar.dart';
import '../view_model/onboarding_view_model.dart';

class OnboardingView extends StatelessWidget {
  static String routeName = '/onboarding';

  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Watch the viewmodel for reactive updates
    final viewModel = context.watch<OnboardingViewModel>();

    return Scaffold(
      appBar: CustomAppBar(
        onLanguageSelected: (Locale locale) {
          viewModel.changeLocale(locale);
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: IntrinsicWidth(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 32,
              children: [
                Image.asset(Assets.onboardingImg, fit: BoxFit.cover),
                Text(
                  l10n.onboarding_heading,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  l10n.onboarding_subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                FilledButton.icon(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward, color: Colors.white),
                  label: Text(
                    l10n.onboarding_ctaButton,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
