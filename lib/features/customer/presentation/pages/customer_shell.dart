import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../core/notification_bell.dart';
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
import 'customer_notifications_screen.dart';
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
  static const _cartSlot = 2; // middle of the bottom bar
  List<backend_order.AppOrder> _backendOrders = const [];
  AppUser? _currentUser;
  final Map<WaterProduct, int> _cart = {};
  List<backend_station.Station> _knownStations = const [];

  // The streams are created once. Creating them inside build() restarts
  // them on every tab tap or cart change, which flashes the loading screen.
  String _streamsKey = '';
  late Stream<backend_station.Station?> _stationStream;
  late Stream<List<backend_product.Product>> _productStream;
  late Stream<List<backend_order.AppOrder>> _orderStream;

  void _ensureStreams(String stationId, String uid) {
    final key = '$stationId/$uid';
    if (_streamsKey == key) return;
    _streamsKey = key;
    _stationStream = StationService().watchStation(stationId);
    _productStream = ProductService().watchProducts(stationId);
    _orderStream = OrderService().watchCustomerOrders(stationId, uid);
  }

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
      '${product.name} added to your cart',
      action: SnackBarAction(label: 'View cart', onPressed: _openCart),
    );
  }

  // The newest delivered order, used by "Order again".
  backend_order.AppOrder? get _lastDelivered {
    backend_order.AppOrder? last;
    for (final order in _backendOrders) {
      if (order.status != OrderStatus.delivered) continue;
      final date = order.createdAt;
      if (last == null ||
          (date != null && (last.createdAt?.isBefore(date) ?? true))) {
        last = order;
      }
    }
    return last;
  }

  // Puts the last order's items in the cart at today's prices.
  void _orderAgain(List<WaterProduct> products) {
    final last = _lastDelivered;
    if (last == null) return;
    final items = <WaterProduct, int>{};
    var missing = false;
    for (final item in last.items) {
      final matches = products.where((product) => product.id == item.productId);
      if (matches.isEmpty) {
        missing = true;
      } else {
        items[matches.first] = item.qty;
      }
    }
    if (items.isEmpty) {
      _showCartMessage('Those products are no longer available.');
      return;
    }
    setState(() => _cart.addAll(items));
    _openCart();
    if (missing) _showCartMessage('Some products are no longer available.');
  }

  void _openNotifications(List<CustomerOrder> orders, Set<String> unread) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerNotificationsScreen(
          orders: orders,
          unread: unread,
          onTrackOrder: _openOrderTracking,
        ),
      ),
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

    _ensureStreams(stationId, user.uid);
    return StreamBuilder<backend_station.Station?>(
      stream: _stationStream,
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
          stream: _productStream,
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
              stream: _orderStream,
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

                _backendOrders = orderSnapshot.data ?? const [];
                final orders = _backendOrders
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
    final logoUrl = stations.isEmpty ? '' : stations.first.logoUrl;
    final pages = [
      CustomerHomeScreen(
        onAddProduct: _addProduct,
        notificationBell: NotificationBell(
          userId: _currentUser!.uid,
          keys: orders.take(20).map((o) => '${o.id}:${o.status}').toList(),
          onOpen: (unread) => _openNotifications(orders, unread),
        ),
        onOrderAgain: _lastDelivered == null
            ? null
            : () => _orderAgain(products),
        station: stations.isEmpty ? null : stations.first,
        products: products,
        customerName: _currentUser?.name.split(' ').first,
        deliveryAddress: _currentUser?.address,
      ),
      CustomerOrdersScreen(
        logoUrl: logoUrl,
        orders: orders,
        onTrackOrder: (order) => _openOrderTracking(order),
      ),
      CustomerHistoryScreen(
        logoUrl: logoUrl,
        orders: orders,
        onTrackOrder: (order) => _openOrderTracking(order),
      ),
      CustomerProfileScreen(
        logoUrl: logoUrl,
        user: _currentUser,
        onProfileUpdated: (user) => setState(() => _currentUser = user),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Cart',
        onPressed: _openCart,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: Badge(
          isLabelVisible: _cartCount > 0,
          label: Text('$_cartCount'),
          child: const Icon(LucideIcons.shoppingBag),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        // Pages skip the middle slot, which belongs to the cart button.
        selectedIndex: _selectedIndex < _cartSlot
            ? _selectedIndex
            : _selectedIndex + 1,
        onDestinationSelected: (index) {
          if (index == _cartSlot) {
            _openCart();
            return;
          }
          setState(() {
            _selectedIndex = index < _cartSlot ? index : index - 1;
          });
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(LucideIcons.house),
            label: 'Home',
          ),
          NavigationDestination(
            // A dot while an order is in progress.
            icon: Badge(
              isLabelVisible: activeOrders.isNotEmpty,
              smallSize: 9,
              child: const Icon(LucideIcons.receiptText),
            ),
            label: 'Orders',
          ),
          const NavigationDestination(
            icon: SizedBox(height: 24),
            label: 'Cart',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.history),
            label: 'History',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.userRound),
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
