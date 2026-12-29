import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/cache_repository.dart';
import '../../../data/repositories/profile_repository.dart';

class LogInViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final CacheRepository _cacheRepository;
  final ProfileRepository _profileRepository;

  LogInViewModel({
    required AuthRepository authRepository,
    required CacheRepository cacheRepository,
    required ProfileRepository profileRepository,
  }) : _authRepository = authRepository,
       _cacheRepository = cacheRepository,
       _profileRepository = profileRepository;

  // State variables
  bool _isLoading = false;
  String? _errorMessage;
  bool _logInCompleted = false;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Stream<User?> get authState => _authRepository.authState;
  bool get logInCompleted => _logInCompleted;

  /// Clears the error message after it's been shown.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Consumes login completion flag after UI navigation.
  void consumeLogInCompleted() {
    _logInCompleted = false;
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
      _logInCompleted = false;
      notifyListeners();
      await _authRepository.logIn(email: email, password: password);
      try {
        final response = await _authRepository.syncUser(
          playerId: OneSignal.User.pushSubscription.id,
        );
        // Step 4: Parse the response
        final user = UserModel.fromJson(response['data']);
        log('userModel after sync: ${user.toJson()}');
        _profileRepository.setProfileFromSyncResponse(user);

        // Step 5: Send verification email only after successful backend sync.
        await _authRepository.sendVerificationEmailToCurrentUser();
        await _cacheRepository.cacheUserEmail(
          email: email,
          rememberMe: rememberMe,
        );
        _logInCompleted = true;
      } catch (e) {
        await _authRepository.logOut();
        throw Exception('Log In failed. Please try again.');
      }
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
