import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../model/subscription_request.dart';
import 'base_service.dart';

// Payment requests from owners, and the admin's approve / reject.
class SubscriptionService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('subscriptionRequests');

  // Newest first (sorted in the app, so no Firestore index is needed)
  List<SubscriptionRequest> _sorted(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs
        .map((d) => SubscriptionRequest.fromMap(d.id, d.data()))
        .toList();
    list.sort((a, b) => (b.createdAt ?? DateTime.now())
        .compareTo(a.createdAt ?? DateTime.now()));
    return list;
  }

  // Admin: every request
  Stream<List<SubscriptionRequest>> watchAll() =>
      _col.snapshots().map(_sorted);

  // Owner: only their own requests
  Stream<List<SubscriptionRequest>> watchForOwner(String ownerId) =>
      _col.where('ownerId', isEqualTo: ownerId).snapshots().map(_sorted);

  // Owner pays again, or for the first time with an existing account
  Future<bool> submit(SubscriptionRequest request) {
    return runGuarded(() async {
      await _col.add({
        ...request.toMap(),
        'status': RequestStatus.pending,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Approve = mark the request AND activate the station with the plan
  // (both succeed or both fail). Renewing the SAME plan while it is still
  // running adds the days after the current end date; a new or expired plan
  // starts today.
  Future<bool> approve(SubscriptionRequest r, String adminUid) {
    return runGuarded(() async {
      final stationRef = _db.collection('stations').doc(r.stationId);
      final current = (await stationRef.get()).data() ?? {};
      final currentUntil = (current['validUntil'] as Timestamp?)?.toDate();
      final now = DateTime.now();
      final extend = current['planId'] == r.planId &&
          currentUntil != null &&
          currentUntil.isAfter(now);
      final start = extend ? currentUntil : now;
      final until = start.add(Duration(days: r.durationDays));

      final batch = _db.batch();
      batch.update(_col.doc(r.id), {
        'status': RequestStatus.approved,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
      });
      batch.update(stationRef, {
        'status': StationStatus.active,
        'planId': r.planId,
        'planName': r.planName,
        'orderLimit': r.orderLimit,
        'riderLimit': r.riderLimit,
        'planStartedAt': Timestamp.fromDate(now),
        'validUntil': Timestamp.fromDate(until),
      });
      // a new paid period starts with a fresh order count
      batch.set(
        stationRef.collection('counters').doc('orders'),
        {'count': 0, 'cycleStart': Timestamp.fromDate(now)},
        SetOptions(merge: true),
      );
      await batch.commit();
    });
  }

  Future<bool> reject(SubscriptionRequest r, String reason, String adminUid) {
    return runGuarded(() async {
      await _col.doc(r.id).update({
        'status': RequestStatus.rejected,
        'rejectReason': reason,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
      });
    });
  }
}
