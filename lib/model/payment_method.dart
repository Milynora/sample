import '../core/constants.dart';

// A payment option, stored globally for subscriptions or under a station for customers.
class PaymentMethod {
  final String id;
  final String name;
  final String accountName;
  final String accountNumber;
  final String instructions;
  final String qrUrl; // optional QR image (Cloudinary link)
  final String kind; // PaymentKind: online or on_delivery (station options)
  final bool isActive;

  const PaymentMethod({
    required this.id,
    required this.name,
    this.accountName = '',
    this.accountNumber = '',
    this.instructions = '',
    this.qrUrl = '',
    this.kind = PaymentKind.online,
    this.isActive = true,
  });

  factory PaymentMethod.fromMap(String id, Map<String, dynamic> map) {
    return PaymentMethod(
      id: id,
      name: (map['name'] ?? '') as String,
      accountName: (map['accountName'] ?? '') as String,
      accountNumber: (map['accountNumber'] ?? '') as String,
      instructions: (map['instructions'] ?? '') as String,
      qrUrl: (map['qrUrl'] ?? '') as String,
      kind: (map['kind'] ?? PaymentKind.online) as String,
      isActive: (map['isActive'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'accountName': accountName,
      'accountNumber': accountNumber,
      'instructions': instructions,
      'qrUrl': qrUrl,
      'kind': kind,
      'isActive': isActive,
    };
  }

  PaymentMethod copyWith({
    String? id,
    String? name,
    String? accountName,
    String? accountNumber,
    String? instructions,
    String? qrUrl,
    String? kind,
    bool? isActive,
  }) {
    return PaymentMethod(
      id: id ?? this.id,
      name: name ?? this.name,
      accountName: accountName ?? this.accountName,
      accountNumber: accountNumber ?? this.accountNumber,
      instructions: instructions ?? this.instructions,
      qrUrl: qrUrl ?? this.qrUrl,
      kind: kind ?? this.kind,
      isActive: isActive ?? this.isActive,
    );
  }
}
