import '../core/format.dart';

// A subscription plan made by the Super Admin: plans/{planId}.
// 0 for a limit means "unlimited".
class Plan {
  final String id;
  final String name;
  final String tier; // optional label, e.g. "Tier 1"
  final double price;
  final int durationDays;
  final int orderLimit; // orders per billing cycle
  final int riderLimit;
  final List<String> features; // extra bullet points shown to owners
  final bool isActive; // only active plans can be chosen
  final int sortOrder;

  const Plan({
    required this.id,
    required this.name,
    this.tier = '',
    required this.price,
    this.durationDays = 30,
    this.orderLimit = 0,
    this.riderLimit = 0,
    this.features = const [],
    this.isActive = true,
    this.sortOrder = 0,
  });

  factory Plan.fromMap(String id, Map<String, dynamic> map) {
    return Plan(
      id: id,
      name: (map['name'] ?? '') as String,
      tier: (map['tier'] ?? '') as String,
      price: ((map['price'] ?? 0) as num).toDouble(),
      durationDays: ((map['durationDays'] ?? 30) as num).toInt(),
      orderLimit: ((map['orderLimit'] ?? 0) as num).toInt(),
      riderLimit: ((map['riderLimit'] ?? 0) as num).toInt(),
      features: List<String>.from(map['features'] ?? const []),
      isActive: (map['isActive'] ?? true) as bool,
      sortOrder: ((map['sortOrder'] ?? 0) as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'tier': tier,
      'price': price,
      'durationDays': durationDays,
      'orderLimit': orderLimit,
      'riderLimit': riderLimit,
      'features': features,
      'isActive': isActive,
      'sortOrder': sortOrder,
    };
  }

  String get periodLabel => durationDays == 30 ? 'month' : '$durationDays days';

  String get orderLimitText => orderLimit == 0
      ? 'Unlimited orders'
      : 'Up to ${withCommas(orderLimit)} orders per $periodLabel';

  String get riderLimitText =>
      riderLimit == 0 ? 'Unlimited riders' : 'Up to $riderLimit riders';

  // Bullet list shown on plan cards
  List<String> get highlights => [orderLimitText, riderLimitText, ...features];
}
