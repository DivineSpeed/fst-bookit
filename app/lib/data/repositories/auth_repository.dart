import 'package:firebase_auth/firebase_auth.dart';

import '../models/user/user_model.dart';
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
  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) async {
    return await _authService.signUp(email: email, password: password);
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

  /// Sends a password reset email to the provided address.
  Future<void> resetPassword({required String email}) async {
    await _authService.resetPassword(email: email);
  }

  /// Log out the currently authenticated user.
  Future<void> logOut() async {
    await _authService.logOut();
  }

  /// Sends a verification email to the currently authenticated user.
  Future<void> sendVerificationEmailToCurrentUser() async {
    await _authService.sendVerificationEmailToCurrentUser();
  }

  /// Reloads and returns the currently authenticated user.
  Future<User?> reloadCurrentUser() async {
    return await _authService.reloadCurrentUser();
  }

  /// Returns the current Firebase ID token for the signed-in user.
  /// Throws [StateError] if no user is authenticated.
  Future<String> getCurrentUserToken({bool forceRefresh = false}) async {
    return await _authService.getCurrentUserToken(forceRefresh: forceRefresh);
  }

  /// Returns common authenticated headers with a Firebase bearer token.
  Future<Map<String, String>> authHeaders({
    bool forceRefreshToken = false,
  }) async {
    return await _authService.authHeaders(forceRefreshToken: forceRefreshToken);
  }

  /// POST /api/auth/sync
  Future<Map<String, dynamic>> syncUser({
    String? name,
    String? role,
    String? profileImage,
    String? playerId,
  }) async {
    return await _authService.syncUser(
      name: name,
      role: role,
      profileImage: profileImage,
      playerId: playerId,
    );
  }

  /// GET /api/auth/me
  Future<Map<String, dynamic>> getMe() async {
    return await _authService.getMe();
  }

  /// GET /api/auth/me as a typed [UserModel].
  Future<Map<String, dynamic>> getCurrentBackendUser() async {
    return await _authService.getCurrentBackendUser();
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
}
