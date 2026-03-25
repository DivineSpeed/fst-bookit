import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../services/profile_image_service.dart';

class AuthRepository {
  final AuthService _authService;
  final ProfileImageService _profileImageService;

  AuthRepository({
    required AuthService authService,
    required ProfileImageService profileImageService,
  }) : _authService = authService,
       _profileImageService = profileImageService;

  /// Expose auth state stream from AuthService
  Stream<User?> get authState => _authService.authState;

  /// Returns the currently authenticated user, if any.
  User? get currentUser => _authService.currentUser;

  /// Sign up a new user with email and password.
  /// Throws an exception if sign-up fails.
  Future<void> signUp({required String email, required String password}) async {
    await _authService.signUp(email: email, password: password);
  }

  /// Upload a profile image and return the URL.
  Future<String> uploadProfileImage({
    required String filePath,
    required String folder,
  }) async {
    return _profileImageService.uploadProfileImage(
      filePath: filePath,
      folder: folder,
    );
  }

  /// Log in an existing user with email and password.
  /// Returns the UserCredential on successful login.
  /// Throws an exception if login fails.
  Future<UserCredential> logIn({
    required String email,
    required String password,
  }) async {
    return await _authService.logIn(email: email, password: password);
  }

  /// Resend verification email for the currently authenticated user.
  Future<void> resendEmailVerification() async {
    await _authService.resendEmailVerification();
  }

  /// Reloads and returns the currently authenticated user.
  Future<User?> reloadCurrentUser() async {
    return await _authService.reloadCurrentUser();
  }

  /// Sends a password reset email to the provided address.
  Future<void> resetPassword({required String email}) async {
    await _authService.resetPassword(email: email);
  }

  /// Log out the currently authenticated user.
  Future<void> logOut() async {
    await _authService.logOut();
  }
}
