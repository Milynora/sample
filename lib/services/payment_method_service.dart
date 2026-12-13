import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/payment_method.dart';
import 'base_service.dart';

// Payment options. Without a stationId they are the ones the Super Admin set
// up for owners paying H2Go. With a stationId they are the owner's own options
// for that station's customers (stations/{id}/paymentMethods).
class PaymentMethodService extends BaseService {
  final String? stationId;

  PaymentMethodService({this.stationId});

  CollectionReference<Map<String, dynamic>> get _col {
    final db = FirebaseFirestore.instance;
    return stationId == null
        ? db.collection('paymentMethods')
        : db.collection('stations').doc(stationId).collection('paymentMethods');
  }

  List<PaymentMethod> _sorted(QuerySnapshot<Map<String, dynamic>> snap) {
    final list =
        snap.docs.map((d) => PaymentMethod.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Stream<List<PaymentMethod>> watchAll() => _col.snapshots().map(_sorted);

  Stream<List<PaymentMethod>> watchActive() =>
      watchAll().map((list) => list.where((m) => m.isActive).toList());

  Future<bool> saveMethod(PaymentMethod method) {
    return runGuarded(() async {
      if (method.id.isEmpty) {
        await _col.add({
          ...method.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _col.doc(method.id).update(method.toMap());
      }
    });
  }

  Future<bool> setActive(String id, bool isActive) {
    return runGuarded(() async {
      await _col.doc(id).update({'isActive': isActive});
    });
  }

  Future<bool> deleteMethod(String id) {
    return runGuarded(() async {
      await _col.doc(id).delete();
    });
  }
}
