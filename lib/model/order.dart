import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/constants.dart';

class OrderItem {
  final String productId;
  final String name;
  final double price; // price at the time of ordering
  final int qty;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
  });

  double get lineTotal => price * qty;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: (map['productId'] ?? '') as String,
      name: (map['name'] ?? '') as String,
      price: ((map['price'] ?? 0) as num).toDouble(),
      qty: ((map['qty'] ?? 1) as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'productId': productId, 'name': name, 'price': price, 'qty': qty};
  }
}

// An order: stations/{stationId}/orders/{orderId}
class AppOrder {
  final String id;
  final String stationId;
  final String customerId;
  final String customerName;
  final String phone;
  final String address;
  final String landmark;
  final List<OrderItem> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String paymentName;
  final String paymentKind;
  final String referenceNo;
  final String receiptUrl;
  final String note;
  final String fulfillment; // 'delivery' or 'pickup'
  final String riderId; // empty until the owner assigns a rider
  final String riderName;
  final String paymentStatus;
  final String cancelReason;
  final String status;
  final DateTime? createdAt;
  final DateTime? remittedAt; // when the owner received the rider's cash
  final Map<String, DateTime> statusTimes; // when each step happened

  const AppOrder({
    required this.id,
    required this.stationId,
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.address,
    this.landmark = '',
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.paymentName,
    required this.paymentKind,
    this.referenceNo = '',
    this.receiptUrl = '',
    this.note = '',
    this.fulfillment = 'delivery',
    this.riderId = '',
    this.riderName = '',
    this.paymentStatus = PaymentStatus.unpaid,
    this.cancelReason = '',
    this.status = OrderStatus.pending,
    this.createdAt,
    this.remittedAt,
    this.statusTimes = const {},
  });

  bool get isPickup => fulfillment == 'pickup';

  // Cash the rider collected on delivery and has not handed over yet.
  bool get cashWithRider =>
      status == OrderStatus.delivered &&
      paymentKind == PaymentKind.onDelivery &&
      paymentStatus == PaymentStatus.paid &&
      remittedAt == null;

  // short readable number, e.g. #H2G-4F9A2C
  String get number {
    final short = id.length < 6 ? id : id.substring(0, 6);
    return '#H2G-${short.toUpperCase()}';
  }

  factory AppOrder.fromMap(String id, Map<String, dynamic> map) {
    final times = <String, DateTime>{};
    final raw = map['statusTimes'];
    if (raw is Map) {
      raw.forEach((key, value) {
        // a just-written server time can still be empty on this phone
        times['$key'] = value is Timestamp ? value.toDate() : DateTime.now();
      });
    }
    final created = map['createdAt'];
    final kind = (map['paymentKind'] ?? PaymentKind.online) as String;
    return AppOrder(
      id: id,
      stationId: (map['stationId'] ?? '') as String,
      customerId: (map['customerId'] ?? '') as String,
      customerName: (map['customerName'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      address: (map['address'] ?? '') as String,
      landmark: (map['landmark'] ?? '') as String,
      items: ((map['items'] ?? const []) as List)
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      subtotal: ((map['subtotal'] ?? 0) as num).toDouble(),
      deliveryFee: ((map['deliveryFee'] ?? 0) as num).toDouble(),
      total: ((map['total'] ?? 0) as num).toDouble(),
      paymentName: (map['paymentName'] ?? '') as String,
      paymentKind: kind,
      referenceNo: (map['referenceNo'] ?? '') as String,
      receiptUrl: (map['receiptUrl'] ?? '') as String,
      note: (map['note'] ?? '') as String,
      fulfillment: (map['fulfillment'] ?? 'delivery') as String,
      riderId: (map['riderId'] ?? '') as String,
      riderName: (map['riderName'] ?? '') as String,
      paymentStatus:
          (map['paymentStatus'] ??
                  (kind == PaymentKind.online
                      ? PaymentStatus.forVerification
                      : PaymentStatus.unpaid))
              as String,
      cancelReason: (map['cancelReason'] ?? '') as String,
      status: (map['status'] ?? OrderStatus.pending) as String,
      createdAt: created is Timestamp ? created.toDate() : null,
      remittedAt: map['remittedAt'] is Timestamp
          ? (map['remittedAt'] as Timestamp).toDate()
          : null,
      statusTimes: times,
    );
  }
}
