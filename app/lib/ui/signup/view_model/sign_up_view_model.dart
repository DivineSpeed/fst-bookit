import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:fst_book_it/config/app_config.dart';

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

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Stream<User?> get authState => _authRepository.authState;

  /// Clears the error message after it's been shown.
  void clearError() {
    _errorMessage = null;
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
      notifyListeners();

      // Step 1: Upload profile image if provided
      String? imageUrl;
      if (imagePath != null) {
        imageUrl = await _authRepository.uploadProfileImage(
          filePath: imagePath,
          folder: AppConfig.profileImagesFolder,
        );
      }

      // Step 2: Create user model
      final now = DateTime.now();
      final userModel = imageUrl == null
          ? UserModel(
              name: userName,
              email: email,
              role: UserRoleUtil.assignRole(email: email).name,
              createdAt: now,
              updatedAt: now,
            )
          : UserModel(
              name: userName,
              email: email,
              role: UserRoleUtil.assignRole(email: email).name,
              imageURL: imageUrl,
              createdAt: now,
              updatedAt: now,
            );

      if (kDebugMode) {
        log('Prepared user profile for ${userModel.toString()}');
      }

      // Step 3: Sign up through auth repository
      await _authRepository.signUp(email: email, password: password);

      notifyListeners();

      // Success - you can save userModel to Firestore here if needed
      // await _userRepository.saveUserProfile(userModel);
    } on FirebaseAuthException catch (e) {
      log(e.message.toString());
      _errorMessage = e.message ?? 'Authentication failed';
    } catch (e) {
      _errorMessage = 'An unexpected error occurred: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
