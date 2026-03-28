import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import 'external_api_response_mixin.dart';

/// Service for handling authentication-related operations using Firebase Auth.
class AuthService with ExternalApiResponseMixin {
  /// FirebaseAuth instance for managing authentication.
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Returns the currently authenticated user, if any.
  User? get currentUser => _auth.currentUser;

  /// Expose auth state stream to listen for authentication changes.
  Stream<User?> get authState => _auth.userChanges();

  /// Sign up a new user with email and password.
  /// Throws an exception if sign-up fails.
  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    return credential;
  }

  /// Log in an existing user with email and password.
  /// Returns the UserCredential on successful login.
  /// Throws an exception if login fails.
  Future<UserCredential> logIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }

    return credential;
  }

  /// Sends a password reset email to the provided address.
  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Log out the currently authenticated user.
  Future<void> logOut() async {
    await _auth.signOut();
  }

  /// Sends a verification email to the currently authenticated user.
  /// Throws [StateError] if no user is signed in.
  Future<void> sendVerificationEmailToCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No authenticated user to verify.');
    }

    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  /// Reloads the current user from Firebase and returns the refreshed user.
  Future<User?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }

    await user.reload();
    return _auth.currentUser;
  }

  /// Returns the current Firebase ID token for the signed-in user.
  /// Throws [StateError] if no user is authenticated.
  Future<String> getCurrentUserToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No authenticated user. Please log in first.');
    }

    final token = await user.getIdToken(forceRefresh);
    if ((token == null || token.isEmpty)) {
      throw StateError('No authenticated user. Please log in first.');
    }
    return token;
  }

  /// Common headers for authenticated API requests.
  ///
  /// Injects the current Firebase ID token and throws when no user is logged in.
  Future<Map<String, String>> authHeaders({
    bool forceRefreshToken = false,
  }) async {
    final token = await getCurrentUserToken(forceRefresh: forceRefreshToken);

    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  /// POST /api/auth/sync
  /// For new users: pass name, role, playerID and profileImage.
  /// For returning users (login): pass an empty map — the body is ignored.
  Future<Map<String, dynamic>> syncUser({
    String? name,
    String? role,
    String? profileImage,
    String? playerId,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (role != null) body['role'] = role;
    if (profileImage != null) body['profileImage'] = profileImage;
    if (playerId != null) body['playerId'] = playerId;

    final headers = await authHeaders();
    final response = await http.post(
      AppConfig.apiUri(AppConfig.authSyncEndpoint),
      headers: headers,
      body: jsonEncode(body),
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'syncUser');

    return payload;
  }

  /// GET /api/auth/me
  Future<Map<String, dynamic>> getMe() async {
    final headers = await authHeaders();
    final response = await http.get(
      AppConfig.apiUri(AppConfig.authMeEndpoint),
      headers: headers,
    );

    final payload = decodeJsonObject(response.body);
    ensureSuccessfulPayload(payload, operation: 'getMe');

    return payload;
  }

  /// GET /api/auth/me.
  Future<Map<String, dynamic>> getCurrentBackendUser() async {
    final response = await getMe();
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid API response: expected "data" object for current user.',
      );
    }

    return data;
  }
}
