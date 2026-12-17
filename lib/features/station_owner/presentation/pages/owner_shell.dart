import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/product.dart' as backend_product;
import '../../../../model/station.dart' as backend_station;
import '../../../../services/order_service.dart';
import '../../../../services/product_service.dart';
import '../../../../services/station_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/domain/customer_models.dart';
import '../../domain/owner_models.dart';
import 'owner_dashboard_screen.dart';
import 'owner_orders_screen.dart';
import 'owner_products_screen.dart';
import 'owner_station_profile_screen.dart';

class StationOwnerShell extends StatefulWidget {
  const StationOwnerShell({super.key, this.user});

  final AppUser? user;

  @override
  State<StationOwnerShell> createState() => _StationOwnerShellState();
}

class _StationOwnerShellState extends State<StationOwnerShell> {
  int _selectedIndex = 0;

  late final OrderService _orderService = OrderService();
  late final ProductService _productService = ProductService();
  late final StationService _stationService = StationService();

  // Created once, so a tab tap does not restart the Firestore listeners.
  late final _stationStream = _stationService.watchStation(
    widget.user!.stationId!,
  );
  late final _orderStream = _orderService.watchStationOrders(
    widget.user!.stationId!,
  );
  late final _productStream = _productService.watchProducts(
    widget.user!.stationId!,
  );

  bool get _hasLiveAccount =>
      Firebase.apps.isNotEmpty &&
      (widget.user?.stationId?.isNotEmpty ?? false);

  Future<bool> _updateOrder(OwnerOrder updated) async {
    if (updated.source != null) {
      final source = updated.source!;
      final success = switch (updated.statusValue) {
        OrderStatus.confirmed => await _orderService.confirm(source),
        OrderStatus.riderAssigned => await _orderService.assignRider(
          source,
          updated.riderId,
          updated.riderName,
        ),
        // Only store-pickup orders end here; riders complete deliveries.
        OrderStatus.delivered => await _orderService.completeDelivery(
          source,
          collectedCash:
              source.paymentKind == PaymentKind.onDelivery &&
              source.paymentStatus != PaymentStatus.paid,
        ),
        OrderStatus.cancelled =>
          await _orderService.cancel(source, updated.cancelReason),
        _ => false,
      };
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _orderService.errorMessage ?? 'Unable to update this order.',
            ),
          ),
        );
      }
      return success;
    }

    return false;
  }

  Future<bool> _markPaymentReceived(OwnerOrder order) async {
    final source = order.source;
    if (source == null) return false;
    final success = await _orderService.markPaid(source);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _orderService.errorMessage ?? 'Unable to verify this payment.',
          ),
        ),
      );
    }
    return success;
  }

  Future<bool> _saveProduct(WaterProduct product) async {
    if (_hasLiveAccount) {
      final stationId = widget.user!.stationId!;
      final success = product.id.isEmpty
          ? await _productService.addProduct(
              stationId,
              product.toBackend(),
            )
          : await _productService.updateProduct(
              stationId,
              product.toBackend(),
            );
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _productService.errorMessage ?? 'Unable to save this product.',
            ),
          ),
        );
      }
      return success;
    }

    return false;
  }

  Future<bool> _deleteProduct(WaterProduct product) async {
    if (!_hasLiveAccount || product.id.isEmpty) return false;
    final success = await _productService.deleteProduct(
      widget.user!.stationId!,
      product.id,
    );
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _productService.errorMessage ?? 'Unable to delete this product.',
          ),
        ),
      );
    }
    return success;
  }

  Future<bool> _setProductAvailability(
    WaterProduct product,
    bool isAvailable,
  ) async {
    if (_hasLiveAccount) {
      final success = await _productService.setAvailability(
        widget.user!.stationId!,
        product.id,
        isAvailable,
      );
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _productService.errorMessage ??
                  'Unable to update product availability.',
            ),
          ),
        );
      }
      return success;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user != null && Firebase.apps.isNotEmpty &&
        (widget.user!.stationId?.isNotEmpty ?? false) == false) {
      return _messageScreen(
        'Your owner account is not linked to a station. Please contact support.',
      );
    }
    if (!_hasLiveAccount) {
      return _messageScreen('Sign in with a linked station owner account.');
    }

    return StreamBuilder<backend_station.Station?>(
      stream: _stationStream,
      builder: (context, stationSnapshot) {
        if (stationSnapshot.hasError) {
          return _messageScreen(
            'Unable to load your station. Check your connection and try again.',
          );
        }
        if (!stationSnapshot.hasData) {
          return _messageScreen('Loading your station…');
        }
        final station = stationSnapshot.data;
        if (station == null) {
          return _messageScreen(
            'Your station profile could not be found. Please contact support.',
          );
        }
        return StreamBuilder<List<backend_order.AppOrder>>(
          stream: _orderStream,
          builder: (context, orderSnapshot) {
            if (orderSnapshot.hasError) {
              return _messageScreen(
                'Unable to load station orders. Check your connection and try again.',
              );
            }
            if (!orderSnapshot.hasData) {
              return _messageScreen('Loading station orders…');
            }
            return StreamBuilder<List<backend_product.Product>>(
              stream: _productStream,
              builder: (context, productSnapshot) {
                if (productSnapshot.hasError) {
                  return _messageScreen(
                    'Unable to load station products. Check your connection and try again.',
                  );
                }
                if (!productSnapshot.hasData) {
                  return _messageScreen('Loading station products…');
                }
                final orders = orderSnapshot.data!
                    .map(OwnerOrder.fromBackend)
                    .toList();
                final products = _toWaterProducts(
                    productSnapshot.data!,
                    station.id,
                  );
                return _buildShell(
                  orders: orders,
                  products: products,
                  stationName: station.name,
                  ownerName: widget.user!.name,
                  todaySales: _todaySales(orders),
                  station: station,
                );
              },
            );
          },
        );
      },
    );
  }

  List<WaterProduct> _toWaterProducts(
    List<backend_product.Product> products,
    String stationId,
  ) {
    const colors = [
      AppColors.primary,
      AppColors.aqua,
      AppColors.primary,
      AppColors.lightBlue,
    ];
    return [
      for (var index = 0; index < products.length; index++)
        WaterProduct.fromBackend(
          products[index],
          stationId: stationId,
          color: colors[index % colors.length],
        ),
    ];
  }

  Widget _messageScreen(String message) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );

  double _todaySales(List<OwnerOrder> orders) {
    final today = DateTime.now();
    return orders
        .where(
          (order) =>
              order.statusValue == OrderStatus.delivered &&
              order.createdAt != null &&
              order.createdAt!.year == today.year &&
              order.createdAt!.month == today.month &&
              order.createdAt!.day == today.day,
        )
        .fold<double>(0, (total, order) => total + order.total);
  }

  Widget _buildShell({
    required List<OwnerOrder> orders,
    required List<WaterProduct> products,
    required String stationName,
    required String ownerName,
    required double todaySales,
    required backend_station.Station? station,
  }) {
    final pages = [
      OwnerDashboardScreen(
        orders: orders,
        onOrderUpdated: _updateOrder,
        onPaymentVerified: _markPaymentReceived,
        onOpenOrders: () => setState(() => _selectedIndex = 1),
        onOpenProducts: () => setState(() => _selectedIndex = 2),
        stationId: station?.id ?? '',
        stationName: stationName,
        ownerName: ownerName,
        productCount: products.length,
        todaySales: todaySales,
      ),
      OwnerOrdersScreen(
        orders: orders,
        onOrderUpdated: _updateOrder,
        onPaymentVerified: _markPaymentReceived,
      ),
      OwnerProductsScreen(
        products: products,
        onProductSaved: _saveProduct,
        onProductAvailabilityChanged: _setProductAvailability,
        onProductDeleted: _deleteProduct,
      ),
      OwnerStationProfileScreen(
        user: widget.user,
        station: station,
        orders: orders,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.layoutDashboard),
            selectedIcon: Icon(LucideIcons.layoutDashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.receiptText),
            selectedIcon: Icon(LucideIcons.receiptText),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.package),
            selectedIcon: Icon(LucideIcons.package),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.store),
            selectedIcon: Icon(LucideIcons.store),
            label: 'Station',
          ),
        ],
      ),
    );
  }
}
