import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/product.dart' as backend_product;
import '../../../../model/station.dart' as backend_station;
import '../../../../services/order_service.dart';
import '../../../../services/product_service.dart';
import '../../../../services/station_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import 'customer_cart_screen.dart';
import 'customer_history_screen.dart';
import 'customer_home_screen.dart';
import 'customer_orders_screen.dart';
import 'customer_profile_screen.dart';
import 'order_tracking_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, this.user});

  final AppUser? user;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _selectedIndex = 0;
  AppUser? _currentUser;
  final Map<WaterProduct, int> _cart = {};
  List<backend_station.Station> _knownStations = const [];

  int get _cartCount => _cart.values.fold(0, (total, count) => total + count);

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
  }

  void _addProduct(WaterProduct product, int quantity) {
    if (!product.isAvailable) return;
    if (_currentUser != null && _currentUser!.stationId != product.stationId) {
      _showCartMessage('You can only order from your registered station.');
      return;
    }
    if (_cart.keys.any((item) => item.stationId != product.stationId)) {
      _showCartMessage(
        'Remove items from your current station before adding this refill.',
      );
      return;
    }
    setState(() {
      _cart.update(
        product,
        (current) => current + quantity,
        ifAbsent: () => quantity,
      );
    });
    _showCartMessage(
      '${product.capacity} added to your cart',
      action: SnackBarAction(label: 'View cart', onPressed: _openCart),
    );
  }

  void _showCartMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          action: action,
        ),
      );
  }

  void _updateQuantity(WaterProduct product, int quantity) {
    setState(() {
      if (quantity <= 0) {
        _cart.remove(product);
      } else {
        _cart[product] = quantity;
      }
    });
  }

  void _openCart() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CartScreen(
          cart: Map.unmodifiable(_cart),
          onQuantityChanged: _updateQuantity,
          onOrderPlaced: _placeOrder,
          user: _currentUser,
          station: _stationForCart(),
        ),
      ),
    );
  }

  backend_station.Station? _stationForCart() {
    if (_cart.isEmpty) return null;
    final cartStationId = _cart.keys.first.stationId;
    if (_cart.keys.any((product) => product.stationId != cartStationId) ||
        (_currentUser != null && _currentUser!.stationId != cartStationId)) {
      return null;
    }
    for (final station in _knownStations) {
      if (station.id == cartStationId) return station;
    }
    return null;
  }

  void _placeOrder(CustomerOrder order) {
    setState(() {
      _cart.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _currentUser;
    if (user == null) {
      return _dataUnavailable('Sign in to view your station and orders.');
    }

    final stationId = user.stationId;
    if (stationId == null || stationId.isEmpty) {
      return _dataUnavailable('Your account is not linked to a water station.');
    }

    return StreamBuilder<backend_station.Station?>(
      stream: StationService().watchStation(stationId),
      builder: (context, stationSnapshot) {
        if (stationSnapshot.hasError) {
          return _dataUnavailable('Could not load your station.');
        }
        if (stationSnapshot.connectionState == ConnectionState.waiting) {
          return const _CustomerLoadingScreen();
        }

        final registeredStation = stationSnapshot.data;
        _knownStations = [?registeredStation];
        final stations =
            registeredStation != null &&
                registeredStation.status == StationStatus.active &&
                !registeredStation.isExpired
            ? [
                StationPreview.fromBackend(
                  registeredStation,
                  color: _stationColors.first,
                ),
              ]
            : <StationPreview>[];
        final stationAvailable = stations.isNotEmpty;
        final stationNames = registeredStation == null
            ? <String, String>{}
            : {registeredStation.id: registeredStation.name};

        return StreamBuilder<List<backend_product.Product>>(
          stream: ProductService().watchProducts(stationId),
          builder: (context, productSnapshot) {
            if (productSnapshot.hasError) {
              return _dataUnavailable('Could not load station products.');
            }
            if (productSnapshot.connectionState == ConnectionState.waiting) {
              return const _CustomerLoadingScreen();
            }

            final products = stationAvailable
                ? (productSnapshot.data ?? const <backend_product.Product>[])
                      .where((product) => product.isAvailable)
                      .toList()
                      .asMap()
                      .entries
                      .map(
                        (entry) => WaterProduct.fromBackend(
                          entry.value,
                          stationId: stationId,
                          color:
                              _productColors[entry.key % _productColors.length],
                        ),
                      )
                      .toList()
                : <WaterProduct>[];

            return StreamBuilder<List<backend_order.AppOrder>>(
              stream: OrderService().watchCustomerOrders(stationId, user.uid),
              builder: (context, orderSnapshot) {
                if (orderSnapshot.hasError) {
                  if (kDebugMode) {
                    debugPrint(
                      'Customer orders query failed: ${orderSnapshot.error}',
                    );
                  }
                  return _dataUnavailable('Could not load your orders.');
                }
                if (orderSnapshot.connectionState == ConnectionState.waiting) {
                  return const _CustomerLoadingScreen();
                }

                final orders = (orderSnapshot.data ?? const [])
                    .map(
                      (order) => CustomerOrder.fromBackend(
                        order,
                        stationName:
                            stationNames[order.stationId] ??
                            'Water refilling station',
                      ),
                    )
                    .toList();
                return _buildShell(stations, products, orders);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildShell(
    List<StationPreview> stations,
    List<WaterProduct> products,
    List<CustomerOrder> orders,
  ) {
    final activeOrders = orders.where((order) => !order.isHistory).toList();
    final activeOrder = activeOrders.isEmpty ? null : activeOrders.first;
    final pages = [
      CustomerHomeScreen(
        cartCount: _cartCount,
        onOpenCart: _openCart,
        onAddProduct: _addProduct,
        stations: stations,
        products: products,
        activeOrder: activeOrder,
        customerName: _currentUser?.name.split(' ').first,
        deliveryAddress: _currentUser?.address,
        isStationBound: _currentUser?.stationId?.isNotEmpty ?? false,
      ),
      CustomerOrdersScreen(
        orders: orders,
        onTrackOrder: (order) => _openOrderTracking(order),
      ),
      CustomerHistoryScreen(
        orders: orders,
        onTrackOrder: (order) => _openOrderTracking(order),
      ),
      CustomerProfileScreen(
        user: _currentUser,
        onProfileUpdated: (user) => setState(() => _currentUser = user),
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
            icon: Icon(LucideIcons.house),
            selectedIcon: Icon(LucideIcons.house),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.receiptText),
            selectedIcon: Icon(LucideIcons.receiptText),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.userRound),
            selectedIcon: Icon(LucideIcons.userRound),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _openOrderTracking(CustomerOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderTrackingScreen(order: order),
      ),
    );
  }

  Widget _dataUnavailable(String message) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerLoadingScreen extends StatelessWidget {
  const _CustomerLoadingScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

const _stationColors = [
  AppColors.primary,
  AppColors.aqua,
  AppColors.primary,
];

const _productColors = [
  AppColors.primary,
  AppColors.aqua,
  AppColors.primary,
  AppColors.lightBlue,
];
