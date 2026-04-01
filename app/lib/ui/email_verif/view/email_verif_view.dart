import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/animations/fade_animation.dart';
import '../../core/animations/staggered_fade_slide_animation.dart';
import '../../navbar/view/narbar_view.dart';
import '../../login/view/login_view.dart';
import '../view_model/email_verif_view_model.dart';

class EmailVerifView extends StatefulWidget {
  static String routeName = '/email-verification';
  const EmailVerifView({super.key});

  @override
  State<EmailVerifView> createState() => _EmailVerifViewState();
}

class _EmailVerifViewState extends State<EmailVerifView>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  Timer? _resendCooldownTimer;
  static const Duration _resendCooldownDuration = Duration(minutes: 5);
  int _remainingCooldownSeconds = 0;

  bool get _isResendOnCooldown => _remainingCooldownSeconds > 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    );
    _animationController.forward();
    _startResendCooldown();
  }

  void _startResendCooldown() {
    _resendCooldownTimer?.cancel();
    setState(() {
      _remainingCooldownSeconds = _resendCooldownDuration.inSeconds;
    });
    _resendCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingCooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingCooldownSeconds = 0;
        });
        return;
      }
      setState(() {
        _remainingCooldownSeconds--;
      });
    });
  }

  Future<void> _onResendEmailPressed(EmailVerifViewModel viewModel) async {
    await viewModel.sendVerificationEmailToCurrentUser();
    _startResendCooldown();
  }

  String _formatCooldown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _resendCooldownTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewModel = context.watch<EmailVerifViewModel>();

    final error = viewModel.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error)));
          viewModel.clearError();
        }
      });
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: IntrinsicWidth(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  FadeAnimation(
                    animationController: _animationController,
                    index: 0,
                    animationDuration: 0.6,
                    child: Lottie.asset(
                      Assets.emailVerifAnimation,
                      width: 200,
                      height: 200,
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 1,
                    child: Text(
                      l10n.emailVerifTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 2,
                    child: Text(
                      l10n.emailVerifSubtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 3,
                    child: FilledButton.icon(
                      onPressed: _isResendOnCooldown
                          ? null
                          : () => _onResendEmailPressed(viewModel),

                      icon: const Icon(Icons.send, color: Colors.white),
                      label: Text(
                        _isResendOnCooldown
                            ? l10n.emailVerifResendIn(
                                _formatCooldown(_remainingCooldownSeconds),
                              )
                            : l10n.emailVerifResendEmail,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 4,
                    child: FilledButton.tonalIcon(
                      onPressed: viewModel.isRefreshing
                          ? null
                          : () async {
                              final isVerified = await viewModel
                                  .refreshVerificationStatus();
                              if (!mounted) {
                                return;
                              }

                              if (isVerified && context.mounted) {
                                context.go(NavBarView.routeName);
                              }
                            },

                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: Text(
                        l10n.emailVerifRefreshStatus,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 5,
                    child: Text(
                      l10n.emailVerifAlreadyVerifiedHint,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  StaggeredFadeSlideAnimation(
                    animationController: _animationController,
                    index: 5,
                    child: TextButton.icon(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: viewModel.isLoggingOut
                          ? null
                          : () async {
                              final didLogOut = await viewModel.logOut();
                              if (!mounted || !didLogOut) {
                                return;
                              }
                              if (context.mounted) {
                                context.go(LoginView.routeName);
                              }
                            },
                      label: Text(l10n.emailVerifBackToLogin),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
