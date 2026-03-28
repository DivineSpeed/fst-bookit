import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:fst_book_it/config/app_config.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../utils/user_role_util.dart';

class SignUpViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  SignUpViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  // State variables
  bool _isLoading = false;
  String? _errorMessage;
  bool _signUpCompleted = false;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Stream<User?> get authState => _authRepository.authState;
  bool get signUpCompleted => _signUpCompleted;

  /// Clears the error message after it's been shown.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Consumes signup completion flag after UI navigation.
  void consumeSignUpCompleted() {
    _signUpCompleted = false;
    notifyListeners();
  }

  /// Sign up with email, password, profile picture, and user name
  Future<void> signUp({
    required String userName,
    required String email,
    required String password,
    // Optional profile picture path (can be null if user doesn't select one)
    required String? imagePath,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _signUpCompleted = false;
      notifyListeners();

      // Step 1: Upload profile image if provided
      String? imageUrl;
      if (imagePath != null) {
        imageUrl = await _authRepository.uploadProfileImage(
          filePath: imagePath,
          folder: AppConfig.profileImagesFolder,
        );
      }

      // Step 2: Sign up through auth repository to get Firebase uid
      final credential = await _authRepository.signUp(
        email: email,
        password: password,
      );

      // Step 3: Sync with backend — this persists the data in MongoDB
      final role = UserRoleUtil.assignRole(email: email).name;

      try {
        final response = await _authRepository.syncUser(
          name: userName,
          role: role,
          profileImage: imageUrl,
          playerId: OneSignal.User.pushSubscription.id,
        );
        // Step 4: Parse the response
        final user = UserModel.fromJson(response['data']);
        log('userModel after sync: ${user.toJson()}');

        // Step 5: Send verification email only after successful backend sync.
        await _authRepository.sendVerificationEmailToCurrentUser();

        _signUpCompleted = true;
      } catch (e) {
        // Sync failed — roll back by deleting the Firebase account
        final createdUser = credential.user;
        if (createdUser != null) {
          await createdUser.delete();
        } else {}
        throw Exception('Account setup failed. Please try again.');
      }

      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Authentication failed';
    } catch (e) {
      _errorMessage = 'An unexpected error occurred: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
