import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_components.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';

// In-app updates built from the customer's own orders.
class CustomerNotificationsScreen extends StatelessWidget {
  const CustomerNotificationsScreen({
    super.key,
    required this.orders,
    required this.onTrackOrder,
    this.unread = const {},
  });

  final List<CustomerOrder> orders;
  final ValueChanged<CustomerOrder> onTrackOrder;
  final Set<String> unread;

  String _message(String status) => switch (status) {
    'Pending' => 'Waiting for the station to confirm',
    'Confirmed' => 'The station confirmed your order',
    'Rider assigned' => 'A rider was assigned to your order',
    'Out for delivery' => 'Your water is on the way',
    'Delivered' => 'Your order was delivered',
    'Cancelled' => 'Your order was cancelled',
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    final recent = orders.take(20).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: recent.isEmpty
          ? const Center(
              child: AppEmptyState(
                icon: LucideIcons.bell,
                title: 'No notifications yet',
                message: 'Updates about your orders show up here.',
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: recent.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final order = recent[index];
                final isNew = unread.contains('${order.id}:${order.status}');
                return CustomerCard(
                  onTap: () => onTrackOrder(order),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const AppIconBadge(icon: LucideIcons.bell),
                    title: Text(
                      _message(order.status),
                      style: TextStyle(
                        fontWeight: isNew ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                    trailing: isNew ? const Badge(label: Text('New')) : null,
                    subtitle: Text('Order ${order.number} · ${order.createdAt}'),
                  ),
                );
              },
            ),
    );
  }
}
