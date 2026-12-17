import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/platform_settings.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/station.dart' as backend_station;
import '../../../../model/subscription_request.dart' as backend_request;
import '../../../../services/station_service.dart';
import '../../../../services/order_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../../services/user_service.dart';
import '../../domain/admin_models.dart';
import 'admin_dashboard_screen.dart';
import 'admin_stations_screen.dart';
import 'admin_subscription_requests_screen.dart';
import 'admin_settings_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.user});

  final AppUser? user;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;
  PlatformSettings _platformSettings = const PlatformSettings();
  StreamSubscription<PlatformSettings>? _settingsSubscription;
  Set<String>? _previousPendingStationIds;
  Set<String>? _previousPendingRequestIds;

  late final StationService _stationService = StationService();
  late final OrderService _orderService = OrderService();
  late final SubscriptionService _subscriptionService = SubscriptionService();
  late final UserService _userService = UserService();

  // Created once, so a tab tap does not restart the Firestore listeners.
  late final _stationsStream = _stationService.watchAllStations();
  late final _requestsStream = _subscriptionService.watchAll();
  late final _ordersStream = _orderService.watchAllOrders();
  late final _usersStream = _userService.watchAllUsers();

  @override
  void initState() {
    super.initState();
    _settingsSubscription = PlatformSettingsService().watchSettings().listen((
      settings,
    ) {
      if (mounted) setState(() => _platformSettings = settings);
    });
  }

  @override
  void dispose() {
    _settingsSubscription?.cancel();
    super.dispose();
  }

  bool get _hasLiveAdmin =>
      Firebase.apps.isNotEmpty && widget.user?.role == Roles.superAdmin;

  Future<bool> _updateStation(AdminStation updated) async {
    if (_hasLiveAdmin) {
      final success = await _stationService.setStatus(
        updated.id,
        updated.status == 'Active'
            ? StationStatus.active
            : StationStatus.suspended,
      );
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _stationService.errorMessage ??
                  'Unable to update station status.',
            ),
          ),
        );
      }
      return success;
    }
    return false;
  }

  Future<bool> _updateRequest(SubscriptionRequest updated) async {
    final request = updated.source;
    if (_hasLiveAdmin && request != null) {
      final success = updated.status == 'Approved'
          ? await _subscriptionService.approve(request, widget.user!.uid)
          : await _subscriptionService.reject(
              request,
              'Rejected by platform administrator',
              widget.user!.uid,
            );
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _subscriptionService.errorMessage ??
                  'Unable to update the subscription request.',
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
    if (widget.user != null &&
        Firebase.apps.isNotEmpty &&
        widget.user!.role != Roles.superAdmin) {
      return _messageScreen('This account does not have administrator access.');
    }
    if (!_hasLiveAdmin) {
      return _messageScreen('Sign in with an administrator account.');
    }
    return StreamBuilder<List<backend_station.Station>>(
      stream: _stationsStream,
      builder: (context, stationSnapshot) {
        if (stationSnapshot.hasError) {
          return _messageScreen(
            'Unable to load stations. Check your connection and try again.',
          );
        }
        if (!stationSnapshot.hasData) {
          return _messageScreen('Loading stations…', loading: true);
        }
        return StreamBuilder<List<backend_request.SubscriptionRequest>>(
          stream: _requestsStream,
          builder: (context, requestSnapshot) {
            if (requestSnapshot.hasError) {
              return _messageScreen(
                'Unable to load subscription requests. Check your connection and try again.',
              );
            }
            if (!requestSnapshot.hasData) {
              return _messageScreen(
                'Loading subscription requests…',
                loading: true,
              );
            }
            return StreamBuilder<List<backend_order.AppOrder>>(
              stream: _ordersStream,
              builder: (context, orderSnapshot) {
                if (orderSnapshot.hasError) {
                  return _messageScreen(
                    'Unable to load platform orders. Check your connection and try again.',
                  );
                }
                if (!orderSnapshot.hasData) {
                  return _messageScreen(
                    'Loading platform metrics…',
                    loading: true,
                  );
                }
                return StreamBuilder<List<AppUser>>(
                  stream: _usersStream,
                  builder: (context, userSnapshot) {
                    if (userSnapshot.hasError) {
                      return _messageScreen(
                        'Unable to load platform users. Check your administrator permissions.',
                      );
                    }
                    if (!userSnapshot.hasData) {
                      return _messageScreen(
                        'Loading platform users…',
                        loading: true,
                      );
                    }
                    final ownerNames = {
                      for (final user in userSnapshot.data!)
                        user.uid: user.name,
                    };
                    final orders = orderSnapshot.data!;
                    final stations = stationSnapshot.data!
                        .map(
                          (station) => AdminStation.fromBackend(
                            station,
                            owner: ownerNames[station.ownerId] ?? '',
                            ordersThisMonth: orders.where((order) {
                              final createdAt = order.createdAt;
                              final now = DateTime.now();
                              return order.stationId == station.id &&
                                  createdAt != null &&
                                  createdAt.year == now.year &&
                                  createdAt.month == now.month;
                            }).length,
                          ),
                        )
                        .toList();
                    final requestModels = requestSnapshot.data!
                        .map(SubscriptionRequest.fromBackend)
                        .toList();
                    _scheduleNewEventAlerts(stations, requestModels);
                    return _buildShell(
                      stations: stations,
                      requests: requestModels,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _messageScreen(String message, {bool loading = false}) => Scaffold(
    body: SafeArea(
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message, textAlign: TextAlign.center),
              ),
      ),
    ),
  );

  void _scheduleNewEventAlerts(
    List<AdminStation> stations,
    List<SubscriptionRequest> requests,
  ) {
    final pendingStations = stations
        .where((station) => station.status == 'Pending approval')
        .map((station) => station.id)
        .toSet();
    final pendingRequests = requests
        .where((request) => request.status == 'Pending')
        .map((request) => request.id)
        .toSet();

    final newStationCount = _previousPendingStationIds == null
        ? 0
        : pendingStations.difference(_previousPendingStationIds!).length;
    final newRequestCount = _previousPendingRequestIds == null
        ? 0
        : pendingRequests.difference(_previousPendingRequestIds!).length;
    _previousPendingStationIds = pendingStations;
    _previousPendingRequestIds = pendingRequests;

    final messages = <String>[];
    if (_platformSettings.notifyNewRegistrations && newStationCount > 0) {
      messages.add(
        '$newStationCount new station registration${newStationCount == 1 ? '' : 's'}',
      );
    }
    if (_platformSettings.notifySubscriptionRequests && newRequestCount > 0) {
      messages.add(
        '$newRequestCount new subscription request${newRequestCount == 1 ? '' : 's'}',
      );
    }
    if (messages.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reviewTab = newRequestCount > 0 ? 2 : 1;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(messages.join(' • ')),
            action: SnackBarAction(
              label: 'Review',
              onPressed: () => setState(() => _selectedIndex = reviewTab),
            ),
          ),
        );
    });
  }

  Widget _buildShell({
    required List<AdminStation> stations,
    required List<SubscriptionRequest> requests,
  }) {
    final pages = [
      AdminDashboardScreen(
        stations: stations,
        requests: requests,
        onOpenTab: (index) => setState(() => _selectedIndex = index),
        onRequestUpdated: _updateRequest,
      ),
      AdminStationsScreen(stations: stations, onStationUpdated: _updateStation),
      AdminSubscriptionRequestsScreen(
        requests: requests,
        onRequestUpdated: _updateRequest,
      ),
      AdminSettingsScreen(user: widget.user),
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
            icon: Icon(LucideIcons.store),
            selectedIcon: Icon(LucideIcons.store),
            label: 'Stations',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.award),
            selectedIcon: Icon(LucideIcons.award),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.settings),
            selectedIcon: Icon(LucideIcons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
