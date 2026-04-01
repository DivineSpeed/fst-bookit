import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fst_book_it/config/app_config.dart';
import 'package:fst_book_it/ui/login/view/login_view.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../../utils/email_validator.dart';
import '../../../utils/name_validator.dart';
import '../../../utils/password_validator.dart';
import '../../navbar/view/narbar_view.dart';
import '../../email_verif/view/email_verif_view.dart';
import '../../core/animations/fade_animation.dart';
import '../../core/animations/staggered_fade_slide_animation.dart';
import '../../core/shared/account_prompt_row.dart';
import '../../core/shared/continue_with_google_button.dart';
import '../../core/shared/custom_app_bar.dart';
import '../../core/shared/divider_with_text.dart';
import '../view_model/sign_up_view_model.dart';

class SignUpView extends StatefulWidget {
  static String routeName = '/sign-up';
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> with TickerProviderStateMixin {
  static final ImagePicker _picker = ImagePicker();
  late AnimationController _animationController;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  TextEditingController passwordController = TextEditingController();
  bool _obscureConfirmPassword = true;

  String userName = '';
  String email = '';
  String password = '';

  XFile? _selectedProfilePicture;
  bool _isPickingProfilePhoto = false;

  Future<void> _selectProfilePhoto() async {
    if (_isPickingProfilePhoto) {
      return;
    }

    _isPickingProfilePhoto = true;
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (image != null && mounted) {
        setState(() {
          _selectedProfilePicture = image;
        });
      }
    } on PlatformException catch (e) {
      if (e.code != 'already_active') {
        rethrow;
      }
    } finally {
      _isPickingProfilePhoto = false;
    }
  }

  final FocusNode _userNameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _userNameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SignUpViewModel>();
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
        if (viewModel.signUpCompleted && snapshot.hasData && user != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              viewModel.consumeSignUpCompleted();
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
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                spacing: 32,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  FadeAnimation(
                    animationController: _animationController,
                    index: 0,
                    animationDuration: 0.6,
                    child: Column(
                      spacing: 8,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _selectProfilePhoto,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 96 / 2,
                                backgroundImage: _selectedProfilePicture != null
                                    ? Image.file(
                                        File(_selectedProfilePicture!.path),
                                      ).image
                                    : null,
                                child: _selectedProfilePicture != null
                                    ? null
                                    : Icon(Icons.person, size: 96 * 0.5),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Material(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    child: Padding(
                                      padding: const EdgeInsets.all(6.0),
                                      child: Icon(
                                        Icons.add_a_photo,
                                        size: 18,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          l10n.signUpAddProfilePhoto,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Form(
                    key: _formKey,
                    child: Column(
                      spacing: 24,
                      children: [
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 1,
                          child: TextFormField(
                            focusNode: _userNameFocus,
                            decoration: InputDecoration(
                              labelText: l10n.signUpUserNameLabel,
                              hintText: l10n.signUpUserNameHint,
                            ),
                            validator: (value) => NameValidatorUtil(
                              requiredMessage: l10n.signUpUserNameRequired,
                              minLengthMessage: l10n.signUpUserNameMinLength,
                              invalidCharactersMessage:
                                  l10n.signUpUserNameInvalidChars,
                            ).validate(value),
                            onSaved: (value) => userName = value ?? '',
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                          ),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 2,
                          child: TextFormField(
                            focusNode: _emailFocus,
                            decoration: InputDecoration(
                              labelText: l10n.authEmailLabel,
                              hintText: l10n.authEmailHint,
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) => EmailValidatorUtil(
                              requiredMessage: l10n.authEmailRequired,
                              invalidMessage: l10n.authEmailInvalid,
                              domainMessage: l10n.authEmailDomainNotAllowed,
                              allowedDomains: AppConfig.validEmailDomains,
                            ).validate(value),
                            onSaved: (value) => email = value ?? '',
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) =>
                                _passwordFocus.requestFocus(),
                          ),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 3,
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
                              specialCharMessage: l10n.authPasswordSpecialChar,
                              uppercaseMessage: l10n.authPasswordUppercase,
                            ).validate(value),
                            onSaved: (value) => password = value ?? '',
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) =>
                                _confirmPasswordFocus.requestFocus(),
                          ),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 4,
                          child: TextFormField(
                            focusNode: _confirmPasswordFocus,
                            decoration: InputDecoration(
                              labelText: l10n.signUpConfirmPasswordLabel,
                              hintText: l10n.signUpConfirmPasswordHint,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                                ),
                              ),
                            ),
                            obscureText: _obscureConfirmPassword,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return l10n.signUpConfirmPasswordRequired;
                              }
                              if (value != passwordController.text) {
                                return l10n.signUpConfirmPasswordMismatch;
                              }
                              return null;
                            },
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                _confirmPasswordFocus.unfocus(),
                          ),
                        ),
                        StaggeredFadeSlideAnimation(
                          animationController: _animationController,
                          index: 5,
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
                                      viewModel.signUp(
                                        userName: userName,
                                        email: email,
                                        password: password,
                                        imagePath:
                                            _selectedProfilePicture?.path,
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
                                  : Text(l10n.signUpButton),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    spacing: 32,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      StaggeredFadeSlideAnimation(
                        animationController: _animationController,
                        index: 6,
                        child: DividerWithText(text: l10n.signUpOrSignUpWith),
                      ),
                      StaggeredFadeSlideAnimation(
                        animationController: _animationController,
                        index: 7,
                        child: SizedBox(
                          width: double.infinity,
                          child: ContinueWithGoogleButton(onPressed: () {}),
                        ),
                      ),
                      StaggeredFadeSlideAnimation(
                        animationController: _animationController,
                        index: 8,
                        child: AccountPromptRow(
                          promptText: l10n.signUpAlreadyHaveAccount,
                          actionText: l10n.signUpLogIn,
                          onActionPressed: () {
                            context.go(LoginView.routeName);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
