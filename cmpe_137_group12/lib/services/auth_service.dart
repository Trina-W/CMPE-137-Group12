import 'package:firebase_auth/firebase_auth.dart';

/// for handling firestore authentication
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// stream of auth state changes (null = signed out)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// currently signed-in user, or null
  User? get currentUser => _auth.currentUser;

  /// register w/ email + password
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// sign in w/ email + password
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// send password reset via email
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// human-readable error messages for Firebase auth codes
  static String parseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with that email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with that email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
