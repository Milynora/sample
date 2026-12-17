import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/station.dart' as backend_station;
import '../../../../services/order_feedback_service.dart';
import '../../../../services/order_service.dart';
import '../../../../services/station_service.dart';
import '../../domain/rider_models.dart';
import 'rider_deliveries_screen.dart';
import 'rider_delivery_details_screen.dart';
import 'rider_cash_screen.dart';
import 'rider_dashboard_screen.dart';
import 'rider_profile_screen.dart';
import 'rider_ratings_screen.dart';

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

  // Created once, so a tab tap does not restart the Firestore listeners.
  late final _stationStream = _stationService.watchStation(
    widget.user!.stationId!,
  );
  late final _orderStream = _orderService.watchRiderOrders(
    widget.user!.stationId!,
    widget.user!.uid,
  );
  late final OrderFeedbackService _feedbackService = OrderFeedbackService();
  Future<List<RiderReview>> _reviews = Future.value(const []);
  String _reviewsKey = '';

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

  void _openCash() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RiderCashScreen(
          stationId: widget.user!.stationId!,
          riderId: widget.user!.uid,
        ),
      ),
    );
  }

  void _openRatings(List<RiderReview> reviews) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RiderRatingsScreen(reviews: reviews),
      ),
    );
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

    // Ratings are fetched again only when a new delivery is completed.
    final key = completedDeliveries.map((d) => d.id).join(',');
    if (key != _reviewsKey) {
      _reviewsKey = key;
      _reviews = _feedbackService.loadForRider(
        completedDeliveries
            .map((d) => d.source)
            .whereType<backend_order.AppOrder>()
            .toList(),
      );
    }
    final cashOnHand = deliveries
        .where((delivery) => delivery.cashToTurnIn)
        .fold<double>(0, (sum, delivery) => sum + delivery.total);

    return FutureBuilder<List<RiderReview>>(
      future: _reviews,
      builder: (context, snapshot) {
        final reviews = snapshot.data ?? const <RiderReview>[];
        final rating = riderRatingLabel(reviews);
        final pages = [
          RiderDashboardScreen(
            deliveries: activeDeliveries,
            completedCount: completedDeliveries.length,
            cashOnHand: cashOnHand,
            ratingLabel: rating,
            riderName: widget.user?.name ?? 'Rider',
            riderId: widget.user?.uid ?? '',
            stationName: stationName,
            onOpenDelivery: _openDetails,
            onOpenAll: () => setState(() => _selectedIndex = 1),
            onOpenHistory: () => setState(() => _selectedIndex = 2),
            onOpenCash: _openCash,
            onOpenRatings: () => _openRatings(reviews),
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
            cashOnHand: cashOnHand,
            ratingLabel: rating,
            onOpenHistory: () => setState(() => _selectedIndex = 2),
            onOpenCash: _openCash,
            onOpenRatings: () => _openRatings(reviews),
          ),
        ];
        return _scaffold(pages);
      },
    );
  }

  Widget _scaffold(List<Widget> pages) {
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
