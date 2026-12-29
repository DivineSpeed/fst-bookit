import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/app_config.dart';
import '../../../config/assets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../utils/email_validator.dart';
import '../../../utils/password_validator.dart';
import '../../navbar/view/narbar_view.dart';
import '../../core/animations/fade_animation.dart';
import '../../core/animations/staggered_fade_slide_animation.dart';
import '../../core/shared/account_prompt_row.dart';
import '../../core/shared/continue_with_google_button.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../core/shared/divider_with_text.dart';
import '../../email_verif/view/email_verif_view.dart';
import '../../signup/view/sign_up_view.dart';
import '../view_model/log_in_view_model.dart';

class LoginView extends StatefulWidget {
  static String routeName = '/log-in';
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> with TickerProviderStateMixin {
  late AnimationController _animationController;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String email = '';
  String password = '';

  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;

  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _rememberMe = false;

  String? _validateEmail(String? value, AppLocalizations l10n) {
    return EmailValidatorUtil(
      requiredMessage: l10n.authEmailRequired,
      invalidMessage: l10n.authEmailInvalid,
      domainMessage: l10n.authEmailDomainNotAllowed,
      allowedDomains: AppConfig.validEmailDomains,
    ).validate(value);
  }

  Future<void> _showResetPasswordDialog(
    LogInViewModel viewModel,
    AppLocalizations l10n,
  ) async {
    final resetEmail = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _ResetPasswordDialog(
          initialEmail: emailController.text.trim(),
          title: l10n.authForgotPassword,
          explanation: l10n.authResetPasswordExplanation,
          accountEmailNote: l10n.authResetPasswordUseAccountEmail,
          emailLabel: l10n.authEmailLabel,
          emailHint: l10n.authEmailHint,
          cancelLabel: l10n.authCancel,
          resetLabel: l10n.authResetPasswordButton,
          validator: (value) => _validateEmail(value, l10n),
        );
      },
    );

    if (!mounted || resetEmail == null) {
      return;
    }

    final success = await viewModel.resetPassword(email: resetEmail);
    if (!mounted || !success) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.authResetPasswordEmailSent)));
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    );
    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      final viewModel = context.read<LogInViewModel>();
      final cachedEmail = viewModel.getCachedEmail();

      setState(() {
        _rememberMe = cachedEmail != null && cachedEmail.isNotEmpty;
        emailController.text = cachedEmail ?? '';
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    emailController.dispose();
    passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LogInViewModel>();
    final l10n = AppLocalizations.of(context)!;

    // Show snackbar reactively when error changes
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

    return StreamBuilder<User?>(
      stream: viewModel.authState,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (viewModel.logInCompleted && snapshot.hasData && user != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              viewModel.consumeLogInCompleted();
              context.go(
                user.emailVerified
                    ? NavBarView.routeName
                    : EmailVerifView.routeName,
              );
            }
          });
        }

        return Scaffold(
          appBar: CustomAppBar(),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 32),
                    FadeAnimation(
                      animationController: _animationController,
                      index: 0,
                      animationDuration: 0.6,
                      child: Image.asset(Assets.splashImg, fit: BoxFit.cover),
                    ),
                    SizedBox(height: 32),

                    Form(
                      key: _formKey,
                      child: Column(
                        spacing: 32,
                        children: [
                          StaggeredFadeSlideAnimation(
                            animationController: _animationController,
                            index: 1,
                            child: TextFormField(
                              controller: emailController,
                              focusNode: _emailFocus,
                              decoration: InputDecoration(
                                labelText: l10n.authEmailLabel,
                                hintText: l10n.authEmailHint,
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) => _validateEmail(value, l10n),
                              onSaved: (value) => email = value ?? '',
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) =>
                                  _passwordFocus.requestFocus(),
                            ),
                          ),
                          StaggeredFadeSlideAnimation(
                            animationController: _animationController,
                            index: 2,
                            child: TextFormField(
                              controller: passwordController,
                              focusNode: _passwordFocus,
                              decoration: InputDecoration(
                                labelText: l10n.authPasswordLabel,
                                hintText: l10n.authPasswordHint,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              obscureText: _obscurePassword,
                              validator: (value) => PasswordValidatorUtil(
                                minLengthMessage: l10n.authPasswordMinLength,
                                numberMessage: l10n.authPasswordNumber,
                                requiredMessage: l10n.authPasswordRequired,
                                specialCharMessage:
                                    l10n.authPasswordSpecialChar,
                                uppercaseMessage: l10n.authPasswordUppercase,
                              ).validate(value),
                              onSaved: (value) => password = value ?? '',
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => _passwordFocus.unfocus(),
                            ),
                          ),

                          StaggeredFadeSlideAnimation(
                            animationController: _animationController,
                            index: 3,
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: viewModel.isLoading
                                    ? null
                                    : () {
                                        final form = _formKey.currentState;
                                        if (form == null || !form.validate()) {
                                          return;
                                        }
                                        form.save();
                                        viewModel.logIn(
                                          email: email,
                                          password: password,
                                          rememberMe: _rememberMe,
                                        );
                                      },
                                child: viewModel.isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onPrimary,
                                        ),
                                      )
                                    : Text(l10n.authLogInButton),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),

                    // Remember me and forgot password row
                    StaggeredFadeSlideAnimation(
                      animationController: _animationController,
                      index: 4,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: (v) async {
                                  setState(() {
                                    _rememberMe = v ?? false;
                                  });
                                },
                              ),
                              Text(
                                l10n.authRememberMe,
                                style: TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () =>
                                _showResetPasswordDialog(viewModel, l10n),
                            child: Text(
                              l10n.authForgotPassword,
                              style: TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),

                    Column(
                      spacing: 32,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 5,
                          child: DividerWithText(text: l10n.authLogInWith),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 6,
                          child: SizedBox(
                            width: double.infinity,
                            child: ContinueWithGoogleButton(onPressed: () {}),
                          ),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 7,
                          child: AccountPromptRow(
                            promptText: l10n.authDontHaveAccount,
                            actionText: l10n.authSignUp,
                            onActionPressed: () {
                              context.go(SignUpView.routeName);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({
    required this.initialEmail,
    required this.title,
    required this.explanation,
    required this.accountEmailNote,
    required this.emailLabel,
    required this.emailHint,
    required this.cancelLabel,
    required this.resetLabel,
    required this.validator,
  });

  final String initialEmail;
  final String title;
  final String explanation;
  final String accountEmailNote;
  final String emailLabel;
  final String emailHint;
  final String cancelLabel;
  final String resetLabel;
  final String? Function(String?) validator;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.explanation),
            const SizedBox(height: 8),
            Text(widget.accountEmailNote),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: widget.emailLabel,
                hintText: widget.emailHint,
              ),
              validator: widget.validator,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) {
              return;
            }

            Navigator.of(context).pop(_emailController.text.trim());
          },
          child: Text(widget.resetLabel),
        ),
      ],
    );
  }
}
