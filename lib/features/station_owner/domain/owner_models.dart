import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../model/order.dart' as backend_order;

class OwnerOrder {
  const OwnerOrder({
    required this.number,
    required this.customer,
    required this.items,
    required this.total,
    required this.status,
    required this.time,
    required this.address,
    this.id = '',
    this.stationId = '',
    this.phone = '',
    this.paymentName = 'Cash on delivery',
    this.paymentStatus = PaymentStatus.unpaid,
    this.referenceNo = '',
    this.receiptUrl = '',
    this.riderId = '',
    this.riderName = '',
    this.statusValue = OrderStatus.pending,
    this.cancelReason = '',
    this.source,
    this.createdAt,
  });

  final String number;
  final String customer;
  final String items;
  final double total;
  final String status;
  final String time;
  final String address;
  final String id;
  final String stationId;
  final String phone;
  final String paymentName;
  final String paymentStatus;
  final String referenceNo;
  final String receiptUrl;
  final String riderId;
  final String riderName;
  final String statusValue;
  final String cancelReason;
  final backend_order.AppOrder? source;
  final DateTime? createdAt;

  OwnerOrder copyWith({
    String? status,
    String? riderId,
    String? riderName,
    String? statusValue,
    String? paymentStatus,
    String? cancelReason,
  }) => OwnerOrder(
    number: number,
    customer: customer,
    items: items,
    total: total,
    status: status ?? this.status,
    time: time,
    address: address,
    id: id,
    stationId: stationId,
    phone: phone,
    paymentName: paymentName,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    referenceNo: referenceNo,
    receiptUrl: receiptUrl,
    riderId: riderId ?? this.riderId,
    riderName: riderName ?? this.riderName,
    statusValue: statusValue ?? this.statusValue,
    cancelReason: cancelReason ?? this.cancelReason,
    source: source,
    createdAt: createdAt,
  );

  factory OwnerOrder.fromBackend(backend_order.AppOrder order) {
    final status = switch (order.status) {
      OrderStatus.pending => 'Pending',
      OrderStatus.confirmed => 'Confirmed',
      OrderStatus.riderAssigned => 'Rider assigned',
      OrderStatus.outForDelivery => 'Out for delivery',
      OrderStatus.delivered => 'Delivered',
      OrderStatus.cancelled => 'Cancelled',
      _ => order.status,
    };
    final createdAt = order.createdAt?.toLocal();
    final time = createdAt == null
        ? 'Just now'
        : '${createdAt.hour % 12 == 0 ? 12 : createdAt.hour % 12}:${createdAt.minute.toString().padLeft(2, '0')} ${createdAt.hour < 12 ? 'AM' : 'PM'}';
    return OwnerOrder(
      id: order.id,
      stationId: order.stationId,
      number: order.number,
      customer: order.customerName,
      phone: order.phone,
      items: order.items.map((item) => '${item.qty} × ${item.name}').join(' · '),
      total: order.total,
      status: status,
      statusValue: order.status,
      time: time,
      address: order.isPickup
          ? 'Store pickup — the customer collects it at your station'
          : order.address,
      paymentName: order.paymentName,
      paymentStatus: order.paymentStatus,
      referenceNo: order.referenceNo,
      receiptUrl: order.receiptUrl,
      riderId: order.riderId,
      riderName: order.riderName,
      source: order,
      createdAt: order.createdAt,
      cancelReason: order.cancelReason,
    );
  }
}

const ownerAccent = Color(0xFF0759C7);
