import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/cache_repository.dart';

class LogInViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final CacheRepository _cacheRepository;

  LogInViewModel({
    required AuthRepository authRepository,
    required CacheRepository cacheRepository,
  }) : _authRepository = authRepository,
       _cacheRepository = cacheRepository;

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

  /// Returns cached email when available.
  String? getCachedEmail() {
    return _cacheRepository.getCachedUserEmail();
  }

  /// Sends a password reset email.
  Future<bool> resetPassword({required String email}) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _authRepository.resetPassword(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Failed to send password reset email.';
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'An error occurred. Please try again.';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Log in with email and password
  Future<void> logIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
      await _authRepository.logIn(email: email, password: password);
      await _cacheRepository.cacheUserEmail(
        email: email,
        rememberMe: rememberMe,
      );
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
