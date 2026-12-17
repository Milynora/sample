import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../domain/customer_models.dart';
import '../widgets/customer_order_widgets.dart';
import '../widgets/customer_widgets.dart';

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({
    super.key,
    required this.orders,
    required this.onTrackOrder,
    this.logoUrl = '',
  });

  final List<CustomerOrder> orders;
  final ValueChanged<CustomerOrder> onTrackOrder;
  final String logoUrl;

  @override
  Widget build(BuildContext context) {
    final activeOrders = orders.where((order) => !order.isHistory).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              logoUrl: logoUrl,
              title: 'My orders',
              subtitle: 'Follow your water deliveries',
            ),
            Expanded(
              child: activeOrders.isEmpty
                  ? const CustomerOrdersEmptyState(
                      icon: LucideIcons.receiptText,
                      title: 'No active orders',
                      message:
                          'Your active orders will appear here once you place one.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: activeOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => CustomerOrderCard(
                        order: activeOrders[index],
                        onTap: () => onTrackOrder(activeOrders[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
