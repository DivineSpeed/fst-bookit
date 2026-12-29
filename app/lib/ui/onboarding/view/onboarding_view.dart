import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';

import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/animations/fade_animation.dart';
import '../../core/animations/staggered_fade_slide_animation.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../email_verif/view/email_verif_view.dart';
import '../../navbar/view/narbar_view.dart';
import '../../login/view/login_view.dart';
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

  void _requestNotificationPermission() async {
    await OneSignal.Notifications.requestPermission(false);
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    );
    _animationController.forward();

    _requestNotificationPermission();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context
          .read<OnboardingViewModel>()
          .logCurrentBackendUserIfAuthenticated();
    });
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

    if (viewModel.shouldRedirectToLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        viewModel.consumeRedirectToLogin();
        context.go(LoginView.routeName);
      });
    }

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
                    onPressed: viewModel.isCheckingCurrentUser
                        ? null
                        : () async {
                            // Read the current auth snapshot to avoid stream race redirects.
                            final user = viewModel.currentUser;
                            if (!context.mounted) return;

                            // Verified users go to home; unverified users go to verification.
                            context.go(
                              user == null
                                  ? LoginView.routeName
                                  : (user.emailVerified
                                        ? NavBarView.routeName
                                        : EmailVerifView.routeName),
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
                    icon: viewModel.isCheckingCurrentUser
                        ? null
                        : const Icon(Icons.arrow_forward, color: Colors.white),
                    label: viewModel.isCheckingCurrentUser
                        ? CircularProgressIndicator()
                        : Text(
                            l10n.onboarding_ctaButton,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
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
