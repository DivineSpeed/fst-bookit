import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';

class LogInViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  LogInViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  // State variables
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Stream<User?> get authState => _authRepository.authState;

  /// Clears the error message after it's been shown.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Log in with email and password
  Future<void> logIn({required String email, required String password}) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
      await _authRepository.logIn(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'An unknown error occurred.';
      notifyListeners();
    } catch (e) {
      _errorMessage = 'An error occurred. Please try again.';
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
