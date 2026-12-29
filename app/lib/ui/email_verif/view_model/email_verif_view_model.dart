import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';

class EmailVerifViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  EmailVerifViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  bool _isRefreshing = false;
  bool _isResending = false;
  bool _isLoggingOut = false;
  String? _errorMessage;

  bool get isRefreshing => _isRefreshing;
  bool get isResending => _isResending;
  bool get isLoggingOut => _isLoggingOut;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> sendVerificationEmailToCurrentUser() async {
    try {
      _isResending = true;
      _errorMessage = null;
      notifyListeners();
      await _authRepository.sendVerificationEmailToCurrentUser();
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Failed to resend verification email.';
      notifyListeners();
    } catch (_) {
      _errorMessage = 'An unexpected error occurred while resending email.';
      notifyListeners();
    } finally {
      _isResending = false;
      notifyListeners();
    }
  }

  Future<bool> refreshVerificationStatus() async {
    try {
      _isRefreshing = true;
      _errorMessage = null;
      notifyListeners();

      final user = await _authRepository.reloadCurrentUser();
      return user?.emailVerified ?? false;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Failed to refresh verification status.';
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage =
          'An unexpected error occurred while refreshing verification status.';
      notifyListeners();
      return false;
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<bool> logOut() async {
    try {
      _isLoggingOut = true;
      _errorMessage = null;
      notifyListeners();

      await _authRepository.logOut();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Failed to log out.';
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'An unexpected error occurred while logging out.';
      notifyListeners();
      return false;
    } finally {
      _isLoggingOut = false;
      notifyListeners();
    }
  }
}
