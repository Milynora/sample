import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/owner_models.dart';
import '../widgets/owner_widgets.dart';
import 'owner_order_details_screen.dart';

class OwnerOrdersScreen extends StatefulWidget {
  const OwnerOrdersScreen({
    super.key,
    required this.orders,
    required this.onOrderUpdated,
    required this.onPaymentVerified,
  });

  final List<OwnerOrder> orders;
  final Future<bool> Function(OwnerOrder) onOrderUpdated;
  final Future<bool> Function(OwnerOrder) onPaymentVerified;

  @override
  State<OwnerOrdersScreen> createState() => _OwnerOrdersScreenState();
}

class _OwnerOrdersScreenState extends State<OwnerOrdersScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    const filters = ['All', 'Pending', 'In progress', 'Delivered', 'Cancelled'];
    final visibleOrders = widget.orders
        .where((order) => _matchesFilter(order, _filter))
        .toList();
    final orderCounts = {
      for (final filter in filters)
        filter: filter == 'All'
            ? widget.orders.length
            : widget.orders
                  .where((order) => _matchesFilter(order, filter))
                  .length,
    };

    return Scaffold(
      body: SafeArea(
        child: DefaultTabController(
          length: filters.length,
          initialIndex: filters.indexOf(_filter),
          child: Column(
            children: [
              const OwnerPageHeader(
                title: 'Order management',
                subtitle: 'Review and update incoming orders',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  onTap: (index) => setState(() => _filter = filters[index]),
                  tabs: [
                    for (final filter in filters)
                      Tab(text: '$filter (${orderCounts[filter]})'),
                  ],
                ),
              ),
              Expanded(
                child: visibleOrders.isEmpty
                    ? const _OwnerEmptyState(
                        icon: LucideIcons.receiptText,
                        title: 'No orders in this group',
                        message: 'New customer orders will appear here when they come in.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        itemCount: visibleOrders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = visibleOrders[index];
                          return _OwnerOrderCard(
                            order: order,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => OwnerOrderDetailsScreen(
                                  order: order,
                                  onOrderUpdated: widget.onOrderUpdated,
                                  onPaymentVerified: widget.onPaymentVerified,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _matchesFilter(OwnerOrder order, String filter) {
    return switch (filter) {
      'All' => true,
      'In progress' => const {
        'Confirmed',
        'Rider assigned',
        'Out for delivery',
      }.contains(order.status),
      _ => order.status == filter,
    };
  }
}

class _OwnerOrderCard extends StatelessWidget {
  const _OwnerOrderCard({required this.order, required this.onTap});

  final OwnerOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.number,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            '${order.customer} · ${order.time}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(order.items, style: const TextStyle(fontSize: 12)),
              ),
              Text(
                formatPeso(order.total),
                style: const TextStyle(
                  color: AppColors.darkBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 9),
          const Row(
            children: [
              Icon(LucideIcons.mapPin, size: 15, color: AppColors.primary),
              SizedBox(width: 5),
              Expanded(
                child: Text(
                  'View customer delivery details',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: AppColors.primary,
                size: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerEmptyState extends StatelessWidget {
  const _OwnerEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 46),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
