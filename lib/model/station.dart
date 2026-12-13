import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

// Model: data only. Matches the stations/{stationId} document.
// The plan fields are filled in by the Super Admin when a payment is approved.

class Station {
  final String id;
  final String name;
  final String address;
  final String contact;
  final String logoUrl;
  final String ownerId;
  final String stationCode; // what customers scan or type, e.g. TRIN-4821
  final String status; // pending / active / suspended
  final double deliveryFee; // 0 = free delivery
  final String? planId;
  final String planName; // empty = no plan yet
  final int orderLimit; // 0 = unlimited
  final int riderLimit; // 0 = unlimited
  final DateTime? validUntil;
  final DateTime? createdAt; // when the station registered

  const Station({
    required this.id,
    required this.name,
    required this.address,
    required this.contact,
    this.logoUrl = '',
    required this.ownerId,
    required this.stationCode,
    required this.status,
    this.deliveryFee = 0,
    this.planId,
    this.planName = '',
    this.orderLimit = 0,
    this.riderLimit = 0,
    this.validUntil,
    this.createdAt,
  });

  factory Station.fromMap(String id, Map<String, dynamic> map) {
    return Station(
      id: id,
      name: (map['name'] ?? '') as String,
      address: (map['address'] ?? '') as String,
      contact: (map['contact'] ?? '') as String,
      logoUrl: (map['logoUrl'] ?? '') as String,
      ownerId: (map['ownerId'] ?? '') as String,
      stationCode: (map['stationCode'] ?? '') as String,
      status: (map['status'] ?? 'pending') as String,
      // Old stations have no fee yet: treat missing as 0
      deliveryFee: ((map['deliveryFee'] ?? 0) as num).toDouble(),
      planId: map['planId'] as String?,
      planName: (map['planName'] ?? '') as String,
      orderLimit: ((map['orderLimit'] ?? 0) as num).toInt(),
      riderLimit: ((map['riderLimit'] ?? 0) as num).toInt(),
      validUntil: (map['validUntil'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // Only the fields set at registration (plan fields come from the admin)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'contact': contact,
      'logoUrl': logoUrl,
      'ownerId': ownerId,
      'stationCode': stationCode,
      'status': status,
      'deliveryFee': deliveryFee,
    };
  }

  String get planLabel => planName.isEmpty ? 'No plan yet' : planName;

  // The paid period has ended (history stays, new orders stop)
  bool get isExpired => validUntil != null && validUntil!.isBefore(DateTime.now());

  // Whole days left in the paid period (null if there is no end date)
  int? get daysLeft => validUntil?.difference(DateTime.now()).inDays;
}
