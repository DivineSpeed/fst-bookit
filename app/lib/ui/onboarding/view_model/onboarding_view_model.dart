import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/repositories/auth_repository.dart';

/// ViewModel for onboarding screen behavior.
/// Exposes authentication state used for navigation decisions.
class OnboardingViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  OnboardingViewModel(this._authRepository);

  /// Exposes authentication state changes.
  Stream<User?> get authState => _authRepository.authState;

  /// Returns the current authenticated user, if any.
  User? get currentUser => _authRepository.currentUser;
}
