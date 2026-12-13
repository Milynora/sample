// A rider invite code made by the owner: riderCodes/{code}.
// When a rider joins with it, it records who joined.
class RiderCode {
  final String code;
  final String stationId;
  final bool used;
  final String usedBy; // the rider's user id once joined
  final String riderName;

  const RiderCode({
    required this.code,
    required this.stationId,
    this.used = false,
    this.usedBy = '',
    this.riderName = '',
  });

  factory RiderCode.fromMap(String code, Map<String, dynamic> map) {
    return RiderCode(
      code: code,
      stationId: (map['stationId'] ?? '') as String,
      used: (map['used'] ?? false) as bool,
      usedBy: (map['usedBy'] ?? '') as String,
      riderName: (map['riderName'] ?? '') as String,
    );
  }
}

abstract final class RiderCapacity {
  static bool canInvite({
    required int riderLimit,
    required int joinedRiders,
    required int pendingInvites,
  }) =>
      riderLimit <= 0 || joinedRiders + pendingInvites < riderLimit;

  static bool canJoin({
    required int riderLimit,
    required int joinedRiders,
  }) =>
      riderLimit <= 0 || joinedRiders < riderLimit;
}
