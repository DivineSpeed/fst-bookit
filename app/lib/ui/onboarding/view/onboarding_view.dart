import 'package:flutter/material.dart';
import 'package:fst_book_it/home_screen.dart';
import 'package:fst_book_it/ui/signup/view/sign_up_view.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../core/animations/fade_animation.dart';
import '../../core/animations/staggered_fade_slide_animation.dart';
import '../view_model/onboarding_view_model.dart';

class OnboardingView extends StatefulWidget {
  static String routeName = '/onboarding';

  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with TickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Watch the viewmodel for reactive updates
    final viewModel = context.watch<OnboardingViewModel>();

    return Scaffold(
      appBar: CustomAppBar(),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: IntrinsicWidth(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 32,
              children: [
                FadeAnimation(
                  animationController: _animationController,
                  index: 0,
                  animationDuration: 0.6,
                  child: Image.asset(Assets.onboardingImg, fit: BoxFit.cover),
                ),
                StaggeredFadeSlideAnimation(
                  animationController: _animationController,
                  index: 1,
                  child: Text(
                    l10n.onboarding_heading,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StaggeredFadeSlideAnimation(
                  animationController: _animationController,
                  index: 2,
                  child: Text(
                    l10n.onboarding_subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StaggeredFadeSlideAnimation(
                  animationController: _animationController,
                  index: 3,
                  child: FilledButton.icon(
                    onPressed: () async {
                      // Check auth state to determine navigation
                      final isSignedIn =
                          await viewModel.authState.first != null;
                      if (!context.mounted) return;
                      // Navigate to Home if signed in, otherwise go to Sign Up
                      context.go(
                        isSignedIn
                            ? HomeScreen.routeName
                            : SignUpView.routeName,
                      );
                    },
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
