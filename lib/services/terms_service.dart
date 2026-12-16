import 'package:cloud_firestore/cloud_firestore.dart';

import 'base_service.dart';

// The Terms and Conditions text, written by the Super Admin: settings/terms.
class TermsService extends BaseService {
  final DocumentReference<Map<String, dynamic>> _doc =
      FirebaseFirestore.instance.collection('settings').doc('terms');

  Stream<String> watchTerms() =>
      _doc.snapshots().map((d) => (d.data()?['text'] ?? '') as String);

  // One-time read for the editor. Returns null if it could not be loaded,
  // so the admin never overwrites the saved text with an empty box.
  Future<String?> getTerms() async {
    String? text;
    final loaded = await runGuarded(() async {
      final doc = await _doc.get();
      text = (doc.data()?['text'] ?? '') as String;
    });
    return loaded ? text : null;
  }

  Future<bool> saveTerms(String text) {
    return runGuarded(() async {
      await _doc.set({'text': text, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
}
