// Model: data only. Matches the users/{uid} document.

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? stationId; // null for the Super Admin
  final String? phone; // customers: saved for deliveries
  final String? address;
  final String? landmark;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.stationId,
    this.phone,
    this.address,
    this.landmark,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: (map['role'] ?? '') as String,
      stationId: map['stationId'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      landmark: map['landmark'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      'stationId': stationId,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (landmark != null && landmark!.isNotEmpty) 'landmark': landmark,
    };
  }
}
