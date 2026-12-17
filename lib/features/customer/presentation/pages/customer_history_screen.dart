import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../domain/customer_models.dart';
import '../widgets/customer_order_widgets.dart';
import '../widgets/customer_widgets.dart';

class CustomerHistoryScreen extends StatelessWidget {
  const CustomerHistoryScreen({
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
    final history = orders.where((order) => order.isHistory).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              logoUrl: logoUrl,
              title: 'Order history',
              subtitle: 'Your previous water refills',
            ),
            Expanded(
              child: history.isEmpty
                  ? const CustomerOrdersEmptyState(
                      icon: LucideIcons.history,
                      title: 'No past orders yet',
                      message:
                          'Completed orders will be saved here for easy reordering.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: history.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => CustomerOrderCard(
                        order: history[index],
                        onTap: () => onTrackOrder(history[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
