import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/app_user.dart';
import '../model/customer.dart';
import 'base_service.dart';

class CustomerService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Owner: the customers of the station (A to Z)
  Stream<List<Customer>> watchStationCustomers(String stationId) {
    return _db
        .collection('stations')
        .doc(stationId)
        .collection('customers')
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => Customer.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // Customer edits their own details. The user document and the station's
  // customer record are updated together.
  Future<bool> updateProfile(
    AppUser user, {
    required String name,
    required String phone,
    required String address,
    required String landmark,
  }) {
    return runGuarded(() async {
      final batch = _db.batch();
      batch.update(_db.collection('users').doc(user.uid), {
        'name': name,
        'phone': phone,
        'address': address,
        'landmark': landmark,
      });
      batch.set(
        _db
            .collection('stations')
            .doc(user.stationId)
            .collection('customers')
            .doc(user.uid),
        {'name': name, 'phone': phone, 'address': address, 'landmark': landmark},
        SetOptions(merge: true),
      );
      await batch.commit();
    });
  }
}
