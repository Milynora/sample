import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../model/order.dart' as backend_order;
import '../../../model/product.dart' as backend_product;
import '../../../model/station.dart' as backend_station;

class WaterProduct {
  const WaterProduct({
    required this.id,
    required this.name,
    required this.capacity,
    required this.price,
    required this.color,
    this.description = 'Purified, quality-tested water, ready for your home.',
    this.stationId = '',
    this.imageUrl = '',
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String capacity;
  final double price;
  final Color color;
  final String description;
  final String stationId;
  final String imageUrl;
  final bool isAvailable;

  // The size or category, shown under the name when it adds something.
  String get detail => capacity == name ? '' : capacity;

  factory WaterProduct.fromBackend(
    backend_product.Product product, {
    required String stationId,
    required Color color,
  }) {
    return WaterProduct(
      id: product.id,
      stationId: stationId,
      name: product.name,
      capacity: product.category.isEmpty ? product.name : product.category,
      price: product.price,
      color: color,
      imageUrl: product.imageUrl,
      isAvailable: product.isAvailable,
    );
  }

  backend_product.Product toBackend() => backend_product.Product(
    id: id,
    name: name,
    price: price,
    isAvailable: isAvailable,
    imageUrl: imageUrl,
    category: capacity,
  );

  @override
  bool operator ==(Object other) =>
      other is WaterProduct && other.id == id && other.stationId == stationId;

  @override
  int get hashCode => Object.hash(stationId, id);
}

class CustomerOrder {
  const CustomerOrder({
    required this.number,
    required this.createdAt,
    required this.total,
    required this.status,
    required this.address,
    required this.itemSummary,
    this.isHistory = false,
    this.id = '',
    this.stationId = '',
    this.stationName = '',
    this.cancelReason = '',
    this.isPickup = false,
  });

  final bool isPickup;
  final String number;
  final String createdAt;
  final double total;
  final String status;
  final String address;
  final String itemSummary;
  final bool isHistory;
  final String id;
  final String stationId;
  final String stationName;
  final String cancelReason;

  factory CustomerOrder.fromBackend(
    backend_order.AppOrder order, {
    required String stationName,
  }) {
    final status = switch (order.status) {
      OrderStatus.pending => 'Pending',
      OrderStatus.confirmed => order.isPickup ? 'Ready for pickup' : 'Confirmed',
      OrderStatus.riderAssigned => 'Rider assigned',
      OrderStatus.outForDelivery => 'Out for delivery',
      OrderStatus.delivered => order.isPickup ? 'Picked up' : 'Delivered',
      OrderStatus.cancelled => 'Cancelled',
      _ => order.status,
    };
    final createdAt = order.createdAt;
    return CustomerOrder(
      id: order.id,
      stationId: order.stationId,
      stationName: stationName,
      number: order.number,
      createdAt: createdAt == null
          ? 'Just now'
          : '${createdAt.toLocal().month}/${createdAt.toLocal().day}/${createdAt.toLocal().year}',
      total: order.total,
      status: status,
      cancelReason: order.cancelReason,
      isPickup: order.isPickup,
      address: order.address,
      itemSummary: order.items
          .map((item) => '${item.qty} × ${item.name}')
          .join(' · '),
      isHistory:
          order.status == OrderStatus.delivered ||
          order.status == OrderStatus.cancelled,
    );
  }
}

class StationPreview {
  const StationPreview({
    required this.name,
    required this.address,
    required this.rating,
    required this.eta,
    required this.color,
    required this.isOpen,
    this.id = '',
    this.deliveryFee = 0,
    this.logoUrl = '',
  });

  final String name;
  final String address;
  final String rating;
  final String eta;
  final Color color;
  final bool isOpen;
  final String id;
  final double deliveryFee;
  final String logoUrl;

  factory StationPreview.fromBackend(
    backend_station.Station station, {
    required Color color,
  }) {
    return StationPreview(
      id: station.id,
      name: station.name,
      address: station.address,
      rating: '',
      eta: '',
      color: color,
      isOpen: station.status == StationStatus.active && !station.isExpired,
      deliveryFee: station.deliveryFee,
      logoUrl: station.logoUrl,
    );
  }
}
