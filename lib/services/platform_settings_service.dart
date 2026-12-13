import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/platform_settings.dart';
import 'base_service.dart';

class PlatformSettingsService extends BaseService {
  final DocumentReference<Map<String, dynamic>> _document = FirebaseFirestore
      .instance
      .collection('settings')
      .doc('platform');

  Stream<PlatformSettings> watchSettings() => _document.snapshots().map(
    (snapshot) => PlatformSettings.fromMap(snapshot.data()),
  );

  Future<PlatformSettings> getSettings() async {
    clearError();
    try {
      final snapshot = await _document.get();
      return PlatformSettings.fromMap(snapshot.data());
    } on FirebaseException catch (error) {
      setFirestoreError(error);
      return const PlatformSettings();
    } catch (_) {
      setError('unknown', 'Unable to load platform settings.');
      return const PlatformSettings();
    }
  }

  Future<bool> saveSettings(PlatformSettings settings) {
    return runGuarded(() async {
      await _document.set({
        ...settings.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<bool> saveNotificationPreferences({
    required bool notifyNewRegistrations,
    required bool notifySubscriptionRequests,
  }) {
    return runGuarded(() async {
      await _document.set({
        'notifyNewRegistrations': notifyNewRegistrations,
        'notifySubscriptionRequests': notifySubscriptionRequests,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }
}
