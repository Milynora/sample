import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/order.dart';
import 'base_service.dart';

class OrderFeedback {
  const OrderFeedback({
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory OrderFeedback.fromMap(Map<String, dynamic> data) {
    final rating = data['rating'];
    final comment = data['comment'];
    if (rating is! num || comment is! String) {
      throw const FormatException('Order feedback has an invalid format.');
    }
    final createdAt = data['createdAt'];
    return OrderFeedback(
      rating: rating.toInt(),
      comment: comment,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}

// One customer rating, as shown to the rider who made the delivery.
class RiderReview {
  const RiderReview({
    required this.orderNumber,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String orderNumber;
  final int rating;
  final String comment;
  final DateTime? createdAt;
}

class OrderFeedbackService extends BaseService {
  OrderFeedbackService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  // Ratings left on a rider's own delivered orders (newest 30 orders).
  Future<List<RiderReview>> loadForRider(List<AppOrder> orders) async {
    final recent = [...orders]
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );
    final results = await Future.wait(
      recent.take(30).map((order) async {
        try {
          final snapshot = await _db
              .collection('stations')
              .doc(order.stationId)
              .collection('orders')
              .doc(order.id)
              .collection('feedback')
              .doc(order.customerId)
              .get();
          final data = snapshot.data();
          if (data == null) return null;
          final feedback = OrderFeedback.fromMap(data);
          return RiderReview(
            orderNumber: order.number,
            rating: feedback.rating,
            comment: feedback.comment,
            createdAt: feedback.createdAt,
          );
        } catch (_) {
          return null;
        }
      }),
    );
    return results.whereType<RiderReview>().toList();
  }

  Stream<OrderFeedback?> watchForStationOwner({
    required String stationId,
    required String orderId,
  }) {
    return _db
        .collection('stations')
        .doc(stationId)
        .collection('orders')
        .doc(orderId)
        .collection('feedback')
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return OrderFeedback.fromMap(snapshot.docs.first.data());
        });
  }

  Future<OrderFeedback?> getForOrder({
    required String stationId,
    required String orderId,
  }) async {
    clearError();
    final user = _auth.currentUser;
    if (user == null) {
      setError('unauthenticated', 'Sign in to leave delivery feedback.');
      return null;
    }

    try {
      final snapshot = await _db
          .collection('stations')
          .doc(stationId)
          .collection('orders')
          .doc(orderId)
          .collection('feedback')
          .doc(user.uid)
          .get();
      final data = snapshot.data();
      return snapshot.exists && data != null
          ? OrderFeedback.fromMap(data)
          : null;
    } on FormatException catch (error) {
      setError('invalid-feedback', error.message);
      return null;
    } on FirebaseException catch (error) {
      setFirestoreError(error);
      return null;
    }
  }

  Future<bool> submit({
    required String stationId,
    required String orderId,
    required int rating,
    required String comment,
  }) async {
    clearError();
    final user = _auth.currentUser;
    if (user == null) {
      setError('unauthenticated', 'Sign in to leave delivery feedback.');
      return false;
    }
    if (rating < 1 || rating > 5) {
      setError('invalid-rating', 'Choose a rating from 1 to 5 stars.');
      return false;
    }

    try {
      await _db
          .collection('stations')
          .doc(stationId)
          .collection('orders')
          .doc(orderId)
          .collection('feedback')
          .doc(user.uid)
          .set({
            'rating': rating,
            'comment': comment.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          });
      return true;
    } on FirebaseException catch (error) {
      setFirestoreError(error);
      return false;
    }
  }
}
