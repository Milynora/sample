import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/plan.dart';
import 'base_service.dart';

// Plans are made and edited by the Super Admin (nothing is hard-coded).
class PlanService extends BaseService {
  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('plans');

  List<Plan> _sorted(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map((d) => Plan.fromMap(d.id, d.data())).toList();
    list.sort((a, b) {
      final bySort = a.sortOrder.compareTo(b.sortOrder);
      return bySort != 0 ? bySort : a.price.compareTo(b.price);
    });
    return list;
  }

  // For the admin: every plan
  Stream<List<Plan>> watchAll() => _col.snapshots().map(_sorted);

  // For owners: only plans the admin switched on
  Stream<List<Plan>> watchActive() =>
      watchAll().map((list) => list.where((p) => p.isActive).toList());

  Future<bool> savePlan(Plan plan) {
    return runGuarded(() async {
      if (plan.id.isEmpty) {
        await _col.add({
          ...plan.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _col.doc(plan.id).update(plan.toMap());
      }
    });
  }

  Future<bool> setActive(String id, bool isActive) {
    return runGuarded(() async {
      await _col.doc(id).update({'isActive': isActive});
    });
  }

  Future<bool> deletePlan(String id) {
    return runGuarded(() async {
      await _col.doc(id).delete();
    });
  }
}
