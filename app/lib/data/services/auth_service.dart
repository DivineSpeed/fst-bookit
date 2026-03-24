import 'package:firebase_auth/firebase_auth.dart';

/// Service for handling authentication-related operations using Firebase Auth.
class AuthService {
  /// FirebaseAuth instance for managing authentication.
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Expose auth state stream to listen for authentication changes.
  Stream<User?> get authState => _auth.userChanges();

  /// Sign up a new user with email and password.
  /// Throws an exception if sign-up fails.
  Future<void> signUp({required String email, required String password}) async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Log in an existing user with email and password.
  /// Returns the UserCredential on successful login.
  /// Throws an exception if login fails.
  Future<UserCredential> logIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Log out the currently authenticated user.
  Future<void> logOut() async {
    await _auth.signOut();
  }
}
