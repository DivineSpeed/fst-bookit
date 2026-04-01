import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../../../config/app_config.dart';
import '../../../data/models/user/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../utils/user_role_util.dart';

class SignUpViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  SignUpViewModel({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
  }) : _authRepository = authRepository,
       _profileRepository = profileRepository;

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

      // Step 1: Sign up through auth repository to get Firebase uid
      final credential = await _authRepository.signUp(
        email: email,
        password: password,
      );

      // Step 2: Upload profile image if provided
      String? imageUrl;
      if (imagePath != null) {
        imageUrl = await _authRepository.uploadProfileImage(
          filePath: imagePath,
          folder: AppConfig.profileImagesFolder,
        );
      }

      final role = UserRoleUtil.assignRole(email: email).name;

      // Step 3: Sync with backend — this persists the data in MongoDB
      try {
        final response = await _authRepository.syncUser(
          name: userName,
          role: role,
          profileImage: imageUrl,
          playerId: OneSignal.User.pushSubscription.id,
        );
        // Parse the response
        final user = UserModel.fromJson(response['data']);
        log('userModel after sync: ${user.toJson()}');
        _profileRepository.setProfileFromSyncResponse(user);
        _signUpCompleted = true;
      } catch (e) {
        // Sync failed — roll back by deleting the Firebase account
        if (credential.user != null) {
          await credential.user?.delete();
        }
        throw Exception('Account setup failed. Please try again.');
      }

      // Step 4: Send verification email only after successful backend sync.
      await _authRepository.sendVerificationEmailToCurrentUser();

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
