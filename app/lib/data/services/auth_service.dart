import 'package:firebase_auth/firebase_auth.dart';

/// Service for handling authentication-related operations using Firebase Auth.
class AuthService {
  /// FirebaseAuth instance for managing authentication.
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Returns the currently authenticated user, if any.
  User? get currentUser => _auth.currentUser;

  /// Expose auth state stream to listen for authentication changes.
  Stream<User?> get authState => _auth.userChanges();

  /// Sign up a new user with email and password.
  /// Throws an exception if sign-up fails.
  Future<void> signUp({required String email, required String password}) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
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

  /// Resend verification email for the currently authenticated user.
  /// Throws [StateError] if no user is signed in.
  Future<void> resendEmailVerification() async {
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

  /// Sends a password reset email to the provided address.
  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Log out the currently authenticated user.
  Future<void> logOut() async {
    await _auth.signOut();
  }
}
