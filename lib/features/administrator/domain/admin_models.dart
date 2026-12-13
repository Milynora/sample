import '../../../core/constants.dart';
import '../../../model/app_user.dart' as backend_user;
import '../../../model/station.dart' as backend_station;
import '../../../model/subscription_request.dart' as backend_request;

class AdminStation {
  const AdminStation({
    required this.id,
    required this.name,
    required this.owner,
    required this.address,
    required this.plan,
    required this.status,
    required this.ordersThisMonth,
    required this.joinedAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String owner;
  final String address;
  final String plan;
  final String status;
  final int ordersThisMonth;
  final String joinedAt;
  final DateTime? createdAt;

  factory AdminStation.fromBackend(
    backend_station.Station station, {
    required String owner,
    required int ordersThisMonth,
  }) {
    final createdAt = station.createdAt;
    return AdminStation(
      id: station.id,
      name: station.name,
      owner: owner.isEmpty ? 'Station owner' : owner,
      address: station.address,
      plan: station.planLabel,
      status: StationStatus.label(station.status),
      ordersThisMonth: ordersThisMonth,
      joinedAt: createdAt == null
          ? '—'
          : '${createdAt.month}/${createdAt.day}/${createdAt.year}',
      createdAt: createdAt,
    );
  }

  AdminStation copyWith({String? status}) => AdminStation(
    id: id,
    name: name,
    owner: owner,
    address: address,
    plan: plan,
    status: status ?? this.status,
    ordersThisMonth: ordersThisMonth,
    joinedAt: joinedAt,
    createdAt: createdAt,
  );
}

class SubscriptionRequest {
  const SubscriptionRequest({
    required this.id,
    required this.station,
    required this.owner,
    required this.plan,
    required this.amount,
    required this.submittedAt,
    required this.status,
    this.source,
    this.createdAt,
    this.reviewedAt,
  });

  final String id;
  final String station;
  final String owner;
  final String plan;
  final double amount;
  final String submittedAt;
  final String status;
  final backend_request.SubscriptionRequest? source;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  factory SubscriptionRequest.fromBackend(
    backend_request.SubscriptionRequest request,
  ) {
    final createdAt = request.createdAt;
    return SubscriptionRequest(
      id: request.id,
      station: request.stationName,
      owner: request.ownerName,
      plan: request.planName,
      amount: request.price,
      submittedAt: createdAt == null
          ? 'Recently'
          : '${createdAt.month}/${createdAt.day}/${createdAt.year}',
      status: switch (request.status) {
        RequestStatus.pending => 'Pending',
        RequestStatus.approved => 'Approved',
        RequestStatus.rejected => 'Rejected',
        _ => request.status,
      },
      source: request,
      createdAt: createdAt,
      reviewedAt: request.reviewedAt,
    );
  }

  SubscriptionRequest copyWith({String? status}) => SubscriptionRequest(
    id: id,
    station: station,
    owner: owner,
    plan: plan,
    amount: amount,
    submittedAt: submittedAt,
    status: status ?? this.status,
    source: source,
    createdAt: createdAt,
    reviewedAt: reviewedAt,
  );
}

class PlatformUser {
  const PlatformUser({
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.id = '',
  });

  final String name;
  final String email;
  final String role;
  final String status;
  final String joinedAt;
  final String id;

  factory PlatformUser.fromBackend(backend_user.AppUser user) => PlatformUser(
    id: user.uid,
    name: user.name,
    email: user.email,
    role: Roles.label(user.role),
    status: 'Active',
    joinedAt: '—',
  );

  PlatformUser copyWith({String? status}) => PlatformUser(
    name: name,
    email: email,
    role: role,
    status: status ?? this.status,
    joinedAt: joinedAt,
    id: id,
  );
}
