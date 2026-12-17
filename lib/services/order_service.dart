import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../model/app_user.dart';
import '../model/order.dart';
import '../model/payment_method.dart';
import '../model/station.dart';
import 'base_service.dart';
import 'cart.dart';

class _OrderLimitReached implements Exception {}

class OrderService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _closedMessage =
      'This station is not accepting new orders right now.';

  CollectionReference<Map<String, dynamic>> _orders(String stationId) =>
      _db.collection('stations').doc(stationId).collection('orders');

  // Newest first (sorted in the app, so no Firestore index is needed)
  List<AppOrder> _toList(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs
        .map((d) => AppOrder.fromMap(d.id, d.data()))
        .toList();
    list.sort(
      (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
        a.createdAt ?? DateTime.now(),
      ),
    );
    return list;
  }

  // Customer: only their own orders
  Stream<List<AppOrder>> watchCustomerOrders(
    String stationId,
    String customerId,
  ) {
    return _orders(stationId)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map(_toList);
  }

  // Customer: all of their orders, including orders from another station.
  Stream<List<AppOrder>> watchAllCustomerOrders(String customerId) {
    return _db
        .collectionGroup('orders')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map(_toList);
  }

  // Owner: every order of the station
  Stream<List<AppOrder>> watchStationOrders(String stationId) =>
      _orders(stationId).snapshots().map(_toList);

  // Rider: only the orders assigned to them
  Stream<List<AppOrder>> watchRiderOrders(String stationId, String riderId) {
    return _orders(stationId)
        .where('riderId', isEqualTo: riderId)
        .snapshots()
        .map(_toList);
  }

  // Admin: the orders of every station (collection group)
  Stream<List<AppOrder>> watchAllOrders() =>
      _db.collectionGroup('orders').snapshots().map(_toList);

  Stream<AppOrder?> watchOrder(String stationId, String orderId) {
    return _orders(stationId).doc(orderId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return AppOrder.fromMap(doc.id, data);
    });
  }

  // ---- moving an order forward ----

  DocumentReference<Map<String, dynamic>> _doc(AppOrder o) =>
      _orders(o.stationId).doc(o.id);

  // Sets the new status and the time it happened (shown on the timeline)
  Future<bool> _setStatus(
    AppOrder o,
    String status, [
    Map<String, dynamic> extra = const {},
  ]) {
    return runGuarded(() async {
      await _doc(o).update({
        'status': status,
        'statusTimes.$status': FieldValue.serverTimestamp(),
        ...extra,
      });
    });
  }

  Future<bool> confirm(AppOrder o) => _setStatus(o, OrderStatus.confirmed);

  Future<bool> cancel(AppOrder o, String reason) =>
      _setStatus(o, OrderStatus.cancelled, {'cancelReason': reason});

  Future<bool> assignRider(AppOrder o, String riderId, String riderName) =>
      _setStatus(o, OrderStatus.riderAssigned, {
        'riderId': riderId,
        'riderName': riderName,
      });

  Future<bool> startDelivery(AppOrder o) =>
      _setStatus(o, OrderStatus.outForDelivery);

  // collectedCash = the rider collected the cash (pay on delivery)
  Future<bool> completeDelivery(AppOrder o, {required bool collectedCash}) {
    return _setStatus(o, OrderStatus.delivered, {
      if (collectedCash) 'paymentStatus': PaymentStatus.paid,
      if (collectedCash) 'paidAt': FieldValue.serverTimestamp(),
    });
  }

  // Owner received the cash a rider collected on delivery
  Future<bool> markCashReceived(List<AppOrder> orders) {
    return runGuarded(() async {
      final batch = _db.batch();
      for (final order in orders) {
        batch.update(_doc(order), {'remittedAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();
    });
  }

  // Owner checked the receipt of an online payment
  Future<bool> markPaid(AppOrder o) {
    return runGuarded(() async {
      await _doc(o).update({
        'paymentStatus': PaymentStatus.paid,
        'paidAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ---- placing an order (customer) ----

  // The order counter and the order are written together (transaction), and
  // the plan's order limit is checked on the way.
  Future<bool> placeOrder({
    required Station station,
    required AppUser user,
    required List<CartItem> items,
    required String phone,
    required String address,
    required String landmark,
    required String note,
    required PaymentMethod method,
    required String referenceNo,
    required String receiptUrl,
  }) async {
    final orderId = await placeOrderWithId(
      station: station,
      user: user,
      items: items,
      phone: phone,
      address: address,
      landmark: landmark,
      note: note,
      method: method,
      referenceNo: referenceNo,
      receiptUrl: receiptUrl,
    );
    return orderId != null;
  }

  Future<String?> placeOrderWithId({
    required Station station,
    required AppUser user,
    required List<CartItem> items,
    required String phone,
    required String address,
    required String landmark,
    required String note,
    required PaymentMethod method,
    required String referenceNo,
    required String receiptUrl,
    bool pickup = false,
  }) async {
    clearError();
    try {
      if (user.stationId != station.id) {
        setError(
          'station-mismatch',
          'Your account can only order from its registered station.',
        );
        return null;
      }

      final expired =
          station.validUntil != null &&
          station.validUntil!.isBefore(DateTime.now());
      if (station.status != StationStatus.active || expired) {
        setError('station-closed', _closedMessage);
        return null;
      }

      final subtotal = items.fold<double>(
        0,
        (runningTotal, item) => runningTotal + item.lineTotal,
      );
      final deliveryFee = pickup ? 0.0 : station.deliveryFee;
      final stationRef = _db.collection('stations').doc(station.id);
      final counterRef = stationRef.collection('counters').doc('orders');
      final orderRef = stationRef.collection('orders').doc();

      await _db.runTransaction((tx) async {
        final counter = await tx.get(counterRef);
        final used = ((counter.data()?['count'] ?? 0) as num).toInt();
        if (station.orderLimit > 0 && used >= station.orderLimit) {
          throw _OrderLimitReached();
        }
        tx.set(counterRef, {
          'count': used + 1,
          'lastOrderId': orderRef.id,
        }, SetOptions(merge: true));
        tx.set(orderRef, {
          'stationId': station.id,
          'customerId': user.uid,
          'customerName': user.name,
          'phone': phone,
          'address': address,
          'landmark': landmark,
          'items': items
              .map(
                (i) => {
                  'productId': i.product.id,
                  'name': i.product.name,
                  'price': i.product.price,
                  'qty': i.qty,
                },
              )
              .toList(),
          'subtotal': subtotal,
          'deliveryFee': deliveryFee,
          'total': subtotal + deliveryFee,
          'fulfillment': pickup ? 'pickup' : 'delivery',
          'paymentName': method.name,
          'paymentKind': method.kind,
          'paymentStatus': method.kind == PaymentKind.online
              ? PaymentStatus.forVerification
              : PaymentStatus.unpaid,
          'referenceNo': referenceNo,
          'receiptUrl': receiptUrl,
          'note': note,
          'status': OrderStatus.pending,
          'createdAt': FieldValue.serverTimestamp(),
          'statusTimes': {OrderStatus.pending: FieldValue.serverTimestamp()},
        });
      });
      return orderRef.id;
    } on _OrderLimitReached {
      setError('limit-reached', _closedMessage);
      return null;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return null;
    } catch (_) {
      setError('unknown', 'Something went wrong. Please try again.');
      return null;
    }
  }
}
