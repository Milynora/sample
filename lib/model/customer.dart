import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

// A customer of one station: stations/{stationId}/customers/{uid}.
// The owner reads these to see their customers.
class Customer {
  final String uid;
  final String name;
  final String phone;
  final String address;
  final String landmark;
  final DateTime? createdAt;

  const Customer({
    required this.uid,
    required this.name,
    this.phone = '',
    this.address = '',
    this.landmark = '',
    this.createdAt,
  });

  factory Customer.fromMap(String uid, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return Customer(
      uid: uid,
      name: (map['name'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      address: (map['address'] ?? '') as String,
      landmark: (map['landmark'] ?? '') as String,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
