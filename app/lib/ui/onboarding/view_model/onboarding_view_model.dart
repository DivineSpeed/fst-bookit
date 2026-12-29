import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

/// ViewModel for onboarding screen behavior.
/// Exposes authentication state used for navigation decisions.
class OnboardingViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  /// Flag indicating whether we're currently validating the signed-in user with auth/me.
  bool _isCheckingCurrentUser = false;

  /// Flag indicating whether onboarding should force navigation to login.
  bool _shouldRedirectToLogin = false;

  OnboardingViewModel(this._authRepository);

  /// Exposes authentication state changes.
  Stream<User?> get authState => _authRepository.authState;

  /// Returns the current authenticated user, if any.
  User? get currentUser => _authRepository.currentUser;

  /// True while validating the current signed-in user with auth/me.
  bool get isCheckingCurrentUser => _isCheckingCurrentUser;

  /// True when onboarding should force navigation to login.
  bool get shouldRedirectToLogin => _shouldRedirectToLogin;

  /// Resets the redirect to login flag after navigation.
  void consumeRedirectToLogin() {
    _shouldRedirectToLogin = false;
    notifyListeners();
  }

  /// Fetches current user profile from backend and logs it when already signed in.
  Future<void> logCurrentBackendUserIfAuthenticated() async {
    final user = _authRepository.currentUser;
    if (user == null) {
      return;
    }

    try {
      _isCheckingCurrentUser = true;
      _shouldRedirectToLogin = false;
      notifyListeners();

      final data = await _authRepository.getCurrentBackendUser();
      final userModel = UserModel.fromJson(data);
      log('Onboarding: current backend user: ${userModel.toString()}');
    } catch (e) {
      await _authRepository.logOut();
      _shouldRedirectToLogin = true;
      notifyListeners();
    } finally {
      _isCheckingCurrentUser = false;

      notifyListeners();
    }
  }
}
