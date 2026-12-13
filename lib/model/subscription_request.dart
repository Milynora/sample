import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/constants.dart';

// An owner's payment for a plan, waiting for the admin: subscriptionRequests/{id}.
// Plan details are COPIED here, so later edits to the plan don't change old requests.
class SubscriptionRequest {
  final String id;
  final String stationId;
  final String stationName;
  final String ownerId;
  final String ownerName;
  final String planId;
  final String planName;
  final double price;
  final int durationDays;
  final int orderLimit;
  final int riderLimit;
  final String methodName;
  final String referenceNo;
  final String receiptUrl;
  final String status; // pending / approved / rejected
  final String rejectReason;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  const SubscriptionRequest({
    this.id = '',
    required this.stationId,
    required this.stationName,
    required this.ownerId,
    required this.ownerName,
    required this.planId,
    required this.planName,
    required this.price,
    required this.durationDays,
    required this.orderLimit,
    required this.riderLimit,
    required this.methodName,
    required this.referenceNo,
    required this.receiptUrl,
    this.status = RequestStatus.pending,
    this.rejectReason = '',
    this.createdAt,
    this.reviewedAt,
  });

  factory SubscriptionRequest.fromMap(String id, Map<String, dynamic> map) {
    return SubscriptionRequest(
      id: id,
      stationId: (map['stationId'] ?? '') as String,
      stationName: (map['stationName'] ?? '') as String,
      ownerId: (map['ownerId'] ?? '') as String,
      ownerName: (map['ownerName'] ?? '') as String,
      planId: (map['planId'] ?? '') as String,
      planName: (map['planName'] ?? '') as String,
      price: ((map['price'] ?? 0) as num).toDouble(),
      durationDays: ((map['durationDays'] ?? 30) as num).toInt(),
      orderLimit: ((map['orderLimit'] ?? 0) as num).toInt(),
      riderLimit: ((map['riderLimit'] ?? 0) as num).toInt(),
      methodName: (map['methodName'] ?? '') as String,
      referenceNo: (map['referenceNo'] ?? '') as String,
      receiptUrl: (map['receiptUrl'] ?? '') as String,
      status: (map['status'] ?? RequestStatus.pending) as String,
      rejectReason: (map['rejectReason'] ?? '') as String,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stationId': stationId,
      'stationName': stationName,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'planId': planId,
      'planName': planName,
      'price': price,
      'durationDays': durationDays,
      'orderLimit': orderLimit,
      'riderLimit': riderLimit,
      'methodName': methodName,
      'referenceNo': referenceNo,
      'receiptUrl': receiptUrl,
      'status': status,
    };
  }
}
