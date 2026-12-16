import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../model/rider_code.dart';
import '../../../../model/station.dart' as backend_station;
import '../../../../services/order_service.dart';
import '../../../../services/rider_code_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/owner_widgets.dart';

class OwnerRidersScreen extends StatefulWidget {
  const OwnerRidersScreen({super.key, this.station});

  final backend_station.Station? station;

  @override
  State<OwnerRidersScreen> createState() => _OwnerRidersScreenState();
}

class _OwnerRidersScreenState extends State<OwnerRidersScreen> {
  late final RiderCodeService _service = RiderCodeService();
  late final OrderService _orderService = OrderService();

  bool get _isLive =>
      Firebase.apps.isNotEmpty && (widget.station?.id.isNotEmpty ?? false);

  bool get _stationCanInvite {
    final station = widget.station;
    return station != null &&
        station.status == StationStatus.active &&
        !station.isExpired;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Rider management',
              subtitle: 'Invite and manage station riders',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: !_isLive
                  ? _message('Sign in to a station account to manage riders.')
                  : StreamBuilder<List<RiderCode>>(
                      stream: _service.watchForStation(widget.station!.id),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _message(
                            'Unable to load riders. Check your connection and permissions.',
                          );
                        }
                        if (!snapshot.hasData) {
                          return _message('Loading riders…', loading: true);
                        }
                        return StreamBuilder<List<backend_order.AppOrder>>(
                          stream: _orderService.watchStationOrders(
                            widget.station!.id,
                          ),
                          builder: (context, orderSnapshot) => _buildContent(
                            snapshot.data!,
                            orderSnapshot.data ?? const [],
                          ),
                        );
                      },
                    )
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    List<RiderCode> codes,
    List<backend_order.AppOrder> orders,
  ) {
    final joinedRiders = codes.where((code) => code.used).length;
    final pendingInvites = codes.where((code) => !code.used).length;
    final riderLimit = widget.station?.riderLimit ?? 0;
    final hasCapacity = RiderCapacity.canInvite(
      riderLimit: riderLimit,
      joinedRiders: joinedRiders,
      pendingInvites: pendingInvites,
    );
    final canCreate = hasCapacity && _stationCanInvite;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              CustomerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registered riders · $joinedRiders / ${riderLimit == 0 ? 'Unlimited' : riderLimit}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '$pendingInvites pending ${pendingInvites == 1 ? 'invite' : 'invites'} · Each pending invite reserves a rider slot.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_stationCanInvite) ...[
                const SizedBox(height: 10),
                const CustomerCard(
                  child: Text(
                    'Your station must be active and within its paid period to invite riders.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              if (!hasCapacity) ...[
                const SizedBox(height: 10),
                const CustomerCard(
                  child: Text(
                    'Rider limit reached. Upgrade your plan or remove a pending invite to make room.',
                    style: TextStyle(color: AppColors.warning, height: 1.4),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (codes.isEmpty)
                const CustomerCard(
                  child: Text(
                    'No riders or pending invites yet. Create an invite code to add a rider.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                )
              else
                for (final code in codes) ...[
                  _codeCard(
                    code,
                    orders
                        .where(
                          (order) =>
                              order.riderId == code.usedBy &&
                              order.cashWithRider,
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: canCreate ? _createInvite : null,
            icon: const Icon(LucideIcons.userPlus),
            label: const Text('Create invite code'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ),
      ],
    );
  }

  Widget _codeCard(RiderCode code, List<backend_order.AppOrder> cashOrders) {
    final cash = cashOrders.fold<double>(0, (sum, order) => sum + order.total);
    return CustomerCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.lightBlue,
            child: Icon(
              code.used
                  ? LucideIcons.bike
                  : LucideIcons.keyRound,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  code.used ? code.riderName : code.code,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  code.used
                      ? 'Joined rider · Cash on hand ${formatPeso(cash)}'
                      : 'Pending invite',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (code.used && cashOrders.isNotEmpty)
            TextButton(
              onPressed: () => _receiveCash(code, cashOrders, cash),
              child: const Text('Mark received'),
            ),
          if (!code.used) ...[
            IconButton(
              tooltip: 'Copy invite code',
              onPressed: () => _copyCode(code.code),
              icon: const Icon(LucideIcons.copy),
            ),
            IconButton(
              tooltip: 'Delete invite code',
              onPressed: () => _deleteInvite(code),
              icon: const Icon(
                LucideIcons.trash2,
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _message(String message, {bool loading = false}) {
    return Center(
      child: loading
          ? const CircularProgressIndicator()
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message, textAlign: TextAlign.center),
            ),
    );
  }

  Future<void> _createInvite() async {
    if (!_isLive) {
      return;
    }

    final code = await _service.createCode(widget.station!.id);
    if (!mounted) return;
    if (code == null) {
      _showMessage(_service.errorMessage ?? 'Unable to create an invite.');
      return;
    }
    _showMessage('Invite created. Copy it from the list to share with a rider.');
  }

  // The owner confirms the rider handed over the cash collected on delivery.
  Future<void> _receiveCash(
    RiderCode code,
    List<backend_order.AppOrder> orders,
    double amount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark cash as received?'),
        content: Text(
          'Confirm that ${code.riderName} handed you ${formatPeso(amount)} '
          'for ${orders.length} ${orders.length == 1 ? 'order' : 'orders'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Mark received'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final done = await _orderService.markCashReceived(orders);
    if (!mounted) return;
    _showMessage(
      done
          ? 'Cash marked as received.'
          : _orderService.errorMessage ?? 'Unable to update the cash.',
    );
  }

  Future<void> _copyCode(String code) async {
    try {
      await Clipboard.setData(ClipboardData(text: code));
      if (mounted) _showMessage('Invite code copied.');
    } on PlatformException {
      if (mounted) _showMessage('Could not copy the invite code.');
    }
  }

  Future<void> _deleteInvite(RiderCode code) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete invite code?'),
        content: Text(
          'Delete ${code.code}? This will release its reserved rider slot.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await _service.deleteCode(code.code);
    if (!mounted) return;
    _showMessage(
      success
          ? 'Invite deleted.'
          : _service.errorMessage ?? 'Unable to delete the invite.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
