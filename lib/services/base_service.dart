import 'package:cloud_firestore/cloud_firestore.dart';

// Shared by every service: keeps errorMessage and errorCode so screens
// can show a clear message (DRY: written once).
class BaseService {
  String? errorMessage;
  String? errorCode;

  void clearError() {
    errorMessage = null;
    errorCode = null;
  }

  void setError(String code, String message) {
    errorCode = code;
    errorMessage = message;
  }

  void setFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        setError(e.code, 'You do not have permission to do that.');
        break;
      case 'unavailable':
        setError(e.code, 'No internet connection. Please try again.');
        break;
      default:
        setError(e.code, 'Something went wrong. Please try again.');
    }
  }

  // Runs a Firestore action and turns any failure into errorMessage.
  // Returns true on success. (Added in step 2 so we don't repeat try/catch.)
  Future<bool> runGuarded(Future<void> Function() action) async {
    clearError();
    try {
      await action();
      return true;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return false;
    } catch (_) {
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }
}
