import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/format.dart';
import '../../../../model/order.dart' as backend_order;
import '../../../../services/order_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/rider_widgets.dart';

// Cash the rider collected on delivery and still has to hand to the owner.
class RiderCashScreen extends StatefulWidget {
  const RiderCashScreen({
    super.key,
    required this.stationId,
    required this.riderId,
  });

  final String stationId;
  final String riderId;

  @override
  State<RiderCashScreen> createState() => _RiderCashScreenState();
}

class _RiderCashScreenState extends State<RiderCashScreen> {
  late final Stream<List<backend_order.AppOrder>> _orders = OrderService()
      .watchRiderOrders(widget.stationId, widget.riderId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            RiderPageHeader(
              title: 'Cash on hand',
              subtitle: 'Collected on delivery',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: StreamBuilder<List<backend_order.AppOrder>>(
                stream: _orders,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Unable to load cash.'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final pending = snapshot.data!
                      .where((order) => order.cashWithRider)
                      .toList();
                  final total = pending.fold<double>(
                    0,
                    (sum, order) => sum + order.total,
                  );
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    children: [
                      CustomerCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'To hand over to your station owner',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatPeso(total),
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Your owner marks it as received. Then it leaves this list.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (pending.isEmpty)
                        const AppEmptyState(
                          icon: LucideIcons.wallet,
                          title: 'No cash on hand',
                          message:
                              'Cash you collect on delivery will show up here.',
                        )
                      else
                        for (final order in pending) ...[
                          CustomerCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.number,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${order.customerName} · ${_when(order)}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  formatPeso(order.total),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _when(backend_order.AppOrder order) {
    final time = order.statusTimes['delivered'];
    return time == null ? 'Delivered' : formatDateTime(time.toLocal());
  }
}
