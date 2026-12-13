import 'package:cloud_firestore/cloud_firestore.dart';

import 'base_service.dart';

// The Terms and Conditions text, written by the Super Admin: settings/terms.
class TermsService extends BaseService {
  final DocumentReference<Map<String, dynamic>> _doc =
      FirebaseFirestore.instance.collection('settings').doc('terms');

  Stream<String> watchTerms() =>
      _doc.snapshots().map((d) => (d.data()?['text'] ?? '') as String);

  Future<bool> saveTerms(String text) {
    return runGuarded(() async {
      await _doc.set({'text': text, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
}
