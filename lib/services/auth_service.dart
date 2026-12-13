import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'base_service.dart';

// All Firebase Auth calls live here. Screens never talk to Firebase directly.
class AuthService extends BaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _google = GoogleSignIn();

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<bool> signInWithEmail(String email, String password) async {
    clearError();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Email accounts must verify their email before they can log in
      if (!(cred.user?.emailVerified ?? false)) {
        await _auth.signOut();
        setError(
          'email-not-verified',
          'Please verify your email before logging in.',
        );
        return false;
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _setAuthError(e);
      return false;
    } catch (e) {
      debugPrint('signInWithEmail error: $e');
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  Future<bool> registerWithEmail(String email, String password) async {
    clearError();
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _setAuthError(e);
      return false;
    } catch (e) {
      debugPrint('registerWithEmail error: $e');
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  // Returns false when cancelled too. In that case errorMessage stays null.
  Future<bool> signInWithGoogle() async {
    clearError();
    try {
      final googleUser = await _google.signIn();
      if (googleUser == null) return false; // user closed the picker
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await _auth.signInWithCredential(credential);
      return true;
    } on FirebaseAuthException catch (e) {
      _setAuthError(e);
      return false;
    } catch (e) {
      // "ApiException: 10" here means the SHA-1 / SHA-256 is missing in Firebase
      debugPrint('signInWithGoogle error: $e');
      setError('google-failed', 'Google sign-in failed. Please try again.');
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    clearError();
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      _setAuthError(e);
      return false;
    } catch (e) {
      debugPrint('sendPasswordReset error: $e');
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  // Runs an auth action and turns any failure into errorMessage
  Future<bool> _run(Future<void> Function() action) async {
    clearError();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _setAuthError(e);
      return false;
    } catch (e) {
      debugPrint('auth error: $e');
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  // For the account that is signed in right now
  Future<bool> sendVerificationEmail() {
    return _run(() async {
      await _auth.currentUser?.sendEmailVerification();
    });
  }

  // From the login screen: sign in, send the link again, sign out
  Future<bool> resendVerification(String email, String password) {
    return _run(() async {
      try {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        await cred.user?.sendEmailVerification();
      } finally {
        await _auth.signOut();
      }
    });
  }

  // Used to undo a half-finished registration so the person can try again
  Future<bool> deleteCurrentUser() {
    return _run(() async {
      await _auth.currentUser?.delete();
    });
  }

  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  void _setAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        setError(e.code, 'Invalid email or password.');
        break;
      case 'invalid-email':
        setError(e.code, 'Enter a valid email address.');
        break;
      case 'email-already-in-use':
        setError(e.code, 'This email is already registered.');
        break;
      case 'weak-password':
        setError(e.code, 'Password is too weak. Use at least 6 characters.');
        break;
      case 'user-disabled':
        setError(e.code, 'This account has been disabled.');
        break;
      case 'too-many-requests':
        setError(e.code, 'Too many attempts. Please try again later.');
        break;
      case 'network-request-failed':
        setError(e.code, 'No internet connection. Please try again.');
        break;
      case 'account-exists-with-different-credential':
        setError(
          e.code,
          'This email is already used with another sign-in method.',
        );
        break;
      default:
        setError(e.code, 'Something went wrong. Please try again.');
    }
  }
}
