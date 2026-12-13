class PlatformSettings {
  const PlatformSettings({
    this.name = 'H2Go',
    this.logoUrl = '',
    this.supportPhone = '09512581974',
    this.supportEmail = '',
    this.defaultDeliveryFee = 0,
    this.notifyNewRegistrations = true,
    this.notifySubscriptionRequests = true,
  });

  final String name;
  final String logoUrl;
  final String supportPhone;
  final String supportEmail;
  final double defaultDeliveryFee;
  final bool notifyNewRegistrations;
  final bool notifySubscriptionRequests;

  factory PlatformSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PlatformSettings();
    return PlatformSettings(
      name: (map['name'] as String?)?.trim().isNotEmpty == true
          ? (map['name'] as String).trim()
          : 'H2Go',
      logoUrl: (map['logoUrl'] ?? '') as String,
      supportPhone: (map['supportPhone'] as String?)?.trim().isNotEmpty == true
          ? (map['supportPhone'] as String).trim()
          : '09512581974',
      supportEmail: (map['supportEmail'] ?? '') as String,
      defaultDeliveryFee: ((map['defaultDeliveryFee'] ?? 0) as num).toDouble(),
      notifyNewRegistrations: map['notifyNewRegistrations'] as bool? ?? true,
      notifySubscriptionRequests:
          map['notifySubscriptionRequests'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name.trim(),
    'logoUrl': logoUrl,
    'supportPhone': supportPhone.trim(),
    'supportEmail': supportEmail.trim(),
    'defaultDeliveryFee': defaultDeliveryFee,
    'notifyNewRegistrations': notifyNewRegistrations,
    'notifySubscriptionRequests': notifySubscriptionRequests,
  };

  PlatformSettings copyWith({
    bool? notifyNewRegistrations,
    bool? notifySubscriptionRequests,
  }) => PlatformSettings(
    name: name,
    logoUrl: logoUrl,
    supportPhone: supportPhone,
    supportEmail: supportEmail,
    defaultDeliveryFee: defaultDeliveryFee,
    notifyNewRegistrations:
        notifyNewRegistrations ?? this.notifyNewRegistrations,
    notifySubscriptionRequests:
        notifySubscriptionRequests ?? this.notifySubscriptionRequests,
  );
}
