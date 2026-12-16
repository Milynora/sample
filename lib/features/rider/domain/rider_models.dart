import '../../../core/constants.dart';
import '../../../model/order.dart' as backend_order;

class RiderDelivery {
  const RiderDelivery({
    required this.number,
    required this.station,
    required this.customer,
    required this.address,
    required this.items,
    required this.total,
    required this.status,
    required this.eta,
    this.id = '',
    this.stationId = '',
    this.phone = '',
    this.paymentKind = PaymentKind.onDelivery,
    this.paymentStatus = PaymentStatus.unpaid,
    this.source,
  });

  final String number;
  final String station;
  final String customer;
  final String address;
  final String items;
  final double total;
  final String status;
  final String eta;
  final String id;
  final String stationId;
  final String phone;
  final String paymentKind;
  final String paymentStatus;
  final backend_order.AppOrder? source;

  // Cash collected from the customer that still has to be handed to the owner.
  bool get cashToTurnIn => source?.cashWithRider ?? false;

  RiderDelivery copyWith({String? status, String? paymentStatus}) =>
      RiderDelivery(
    number: number,
    station: station,
    customer: customer,
    address: address,
    items: items,
    total: total,
    status: status ?? this.status,
    eta: eta,
    id: id,
    stationId: stationId,
    phone: phone,
    paymentKind: paymentKind,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    source: source,
  );

  factory RiderDelivery.fromBackend(
    backend_order.AppOrder order, {
    required String stationName,
  }) {
    final status = switch (order.status) {
      OrderStatus.riderAssigned => 'Assigned',
      OrderStatus.outForDelivery => 'On the way',
      OrderStatus.delivered => 'Delivered',
      _ => order.status,
    };
    return RiderDelivery(
      id: order.id,
      stationId: order.stationId,
      number: order.number,
      station: stationName,
      customer: order.customerName,
      phone: order.phone,
      address: order.address,
      items: order.items.map((item) => '${item.qty} × ${item.name}').join(' · '),
      total: order.total,
      status: status,
      eta: 'ETA unavailable',
      paymentKind: order.paymentKind,
      paymentStatus: order.paymentStatus,
      source: order,
    );
  }
}

