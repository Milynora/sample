import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/station.dart' as backend_station;
import '../../../../services/order_service.dart';
import '../../../../services/station_service.dart';
import '../../domain/rider_models.dart';
import 'rider_deliveries_screen.dart';
import 'rider_delivery_details_screen.dart';
import 'rider_dashboard_screen.dart';
import 'rider_profile_screen.dart';

class RiderShell extends StatefulWidget {
  const RiderShell({super.key, this.user});

  final AppUser? user;

  @override
  State<RiderShell> createState() => _RiderShellState();
}

class _RiderShellState extends State<RiderShell> {
  int _selectedIndex = 0;
  late final OrderService _orderService = OrderService();
  late final StationService _stationService = StationService();

  bool get _hasLiveAccount =>
      Firebase.apps.isNotEmpty && (widget.user?.stationId?.isNotEmpty ?? false);

  Future<bool> _updateDelivery(
    RiderDelivery updated, {
    bool? collectedCash,
  }) async {
    final source = updated.source;
    if (source != null) {
      final success = switch (updated.status) {
        'On the way' => await _orderService.startDelivery(source),
        'Delivered' => await _orderService.completeDelivery(
          source,
          collectedCash:
              source.paymentKind == PaymentKind.onDelivery &&
              source.paymentStatus != PaymentStatus.paid &&
              collectedCash == true,
        ),
        _ => false,
      };
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _orderService.errorMessage ?? 'Unable to update delivery status.',
            ),
          ),
        );
      }
      return success;
    }

    return false;
  }

  void _openDetails(RiderDelivery delivery) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RiderDeliveryDetailsScreen(
          delivery: delivery,
          onDeliveryUpdated: _updateDelivery,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user != null &&
        Firebase.apps.isNotEmpty &&
        (widget.user!.stationId?.isNotEmpty ?? false) == false) {
      return _messageScreen(
        'Your rider account is not linked to a station. Please contact support.',
      );
    }
    if (!_hasLiveAccount) {
      return _messageScreen('Sign in with a linked rider account.');
    }
    final stationId = widget.user!.stationId!;
    return StreamBuilder<backend_station.Station?>(
      stream: _stationService.watchStation(stationId),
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
          stream: _orderService.watchRiderOrders(stationId, widget.user!.uid),
          builder: (context, orderSnapshot) {
            if (orderSnapshot.hasError) {
              return _messageScreen(
                'Unable to load assigned deliveries. Check your connection and try again.',
              );
            }
            if (!orderSnapshot.hasData) {
              return _messageScreen('Loading assigned deliveries…');
            }
            final deliveries = orderSnapshot.data!
                .map(
                  (order) => RiderDelivery.fromBackend(
                    order,
                    stationName: station.name,
                  ),
                )
                .toList();
            return _buildShell(deliveries, station.name);
          },
        );
      },
    );
  }

  Widget _messageScreen(String message) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    ),
  );

  Widget _buildShell(List<RiderDelivery> deliveries, String stationName) {
    final activeDeliveries = deliveries
        .where((delivery) => delivery.status != 'Delivered')
        .toList();
    final completedDeliveries = deliveries
        .where((delivery) => delivery.status == 'Delivered')
        .toList();

    final pages = [
      RiderDashboardScreen(
        deliveries: activeDeliveries,
        completedCount: completedDeliveries.length,
        riderName: widget.user?.name ?? 'Rider',
        stationName: stationName,
        onOpenDelivery: _openDetails,
        onOpenAll: () => setState(() => _selectedIndex = 1),
      ),
      RiderDeliveriesScreen(
        deliveries: activeDeliveries,
        onOpenDelivery: _openDetails,
      ),
      RiderHistoryScreen(
        deliveries: completedDeliveries,
        onOpenDelivery: _openDetails,
      ),
      RiderProfileScreen(
        user: widget.user,
        completedDeliveries: completedDeliveries.length,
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
            icon: Icon(LucideIcons.bike),
            selectedIcon: Icon(LucideIcons.bike),
            label: 'Deliveries',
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
}
