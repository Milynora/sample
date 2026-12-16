import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/station.dart';
import 'base_service.dart';

class StationService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Looks a station up by the code on its QR (works before login: station
  // documents are public to read). Returns null if not found; check errorCode:
  // 'station-not-found' = no such code, anything else = a real error.
  Future<Station?> findByCode(String code) async {
    clearError();
    try {
      final result = await _db
          .collection('stations')
          .where('stationCode', isEqualTo: code.trim().toUpperCase())
          .limit(1)
          .get();
      if (result.docs.isEmpty) {
        setError('station-not-found', 'Station code not found.');
        return null;
      }
      final doc = result.docs.first;
      return Station.fromMap(doc.id, doc.data());
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return null;
    } catch (_) {
      setError('unknown', 'Something went wrong. Please try again.');
      return null;
    }
  }

  // Logo of the station owned by this user ('' if none), updates by itself
  Stream<String> watchOwnerLogo(String ownerId) {
    return _db
        .collection('stations')
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .snapshots()
        .map(
          (snap) => snap.docs.isEmpty
              ? ''
              : (snap.docs.first.data()['logoUrl'] ?? '') as String,
        );
  }

  // Admin: every station, A to Z
  Stream<List<Station>> watchAllStations() {
    return _db.collection('stations').snapshots().map((snap) {
      final list = snap.docs.map((d) => Station.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // Admin: suspend or reactivate
  Future<bool> setStatus(String stationId, String status) {
    return runGuarded(() async {
      await _db.collection('stations').doc(stationId).update({'status': status});
    });
  }

  // Orders placed in the current paid period (0 if none yet)
  Stream<int> watchOrderCount(String stationId) {
    return _db
        .collection('stations')
        .doc(stationId)
        .collection('counters')
        .doc('orders')
        .snapshots()
        .map((doc) => ((doc.data()?['count'] ?? 0) as num).toInt());
  }

  // Live copy of stations/{id}, so status changes show up by themselves
  Stream<Station?> watchStation(String stationId) {
    return _db.collection('stations').doc(stationId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return Station.fromMap(doc.id, data);
    });
  }

  // Owner edits the basic details. Status, plan and station code are NOT
  // editable here (the Firestore rules also block that).
  Future<bool> updateStation(
    String stationId, {
    required String name,
    required String address,
    required String contact,
    required double deliveryFee,
    required String logoUrl,
  }) {
    return runGuarded(() async {
      await _db.collection('stations').doc(stationId).update({
        'name': name,
        'address': address,
        'contact': contact,
        'deliveryFee': deliveryFee,
        'logoUrl': logoUrl,
      });
    });
  }
}
