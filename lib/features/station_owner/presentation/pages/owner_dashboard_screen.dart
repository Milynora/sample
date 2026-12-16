import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../model/customer.dart';
import '../../../../services/customer_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/owner_models.dart';
import 'owner_customers_screen.dart';
import 'owner_order_details_screen.dart';
import 'owner_reports_screen.dart';
import '../widgets/owner_widgets.dart';

class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({
    super.key,
    required this.orders,
    required this.onOrderUpdated,
    required this.onPaymentVerified,
    required this.onOpenOrders,
    this.onOpenProducts,
    this.stationId = '',
    this.stationName = 'Station',
    this.ownerName = 'there',
    this.productCount = 0,
    this.todaySales = 0,
  });

  final List<OwnerOrder> orders;
  final Future<bool> Function(OwnerOrder) onOrderUpdated;
  final Future<bool> Function(OwnerOrder) onPaymentVerified;
  final VoidCallback onOpenOrders;
  final VoidCallback? onOpenProducts;
  final String stationId;
  final String stationName;
  final String ownerName;
  final int productCount;
  final double todaySales;

  @override
  Widget build(BuildContext context) {
    final pendingOrders = orders
        .where((order) => order.statusValue == OrderStatus.pending)
        .toList();
    final paymentsToVerify = orders
        .where((order) => order.paymentStatus == PaymentStatus.forVerification)
        .toList();
    final notificationCount = pendingOrders.length + paymentsToVerify.length;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: OwnerPageHeader(
                title: 'Good morning, ${ownerName.split(' ').first}',
                subtitle: stationName,
                trailing: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => _openNotifications(
                    context,
                    pendingOrders,
                    paymentsToVerify,
                  ),
                  icon: Badge(
                    isLabelVisible: notificationCount > 0,
                    label: Text('$notificationCount'),
                    child: const Icon(LucideIcons.bell),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              sliver: SliverToBoxAdapter(
                child: _SalesHero(
                  sales: todaySales,
                  onTap: () => _openReports(context),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: const SliverToBoxAdapter(
                child: _SectionTitle(title: 'Today at a glance'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid.count(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
                children: [
                  _OwnerMetric(
                    icon: LucideIcons.receiptText,
                    value: '${orders.length}',
                    label: 'Orders',
                    color: AppColors.primary,
                    onTap: onOpenOrders,
                  ),
                  _CustomersMetric(stationId: stationId),
                  _OwnerMetric(
                    icon: LucideIcons.package,
                    value: '$productCount',
                    label: 'Products',
                    color: AppColors.warning,
                    onTap: onOpenProducts,
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 14, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(child: _SectionTitle(title: 'Recent orders')),
                    TextButton(
                      onPressed: onOpenOrders,
                      child: const Text('See all'),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              sliver: orders.isEmpty
                  ? SliverToBoxAdapter(
                      child: AppEmptyState(
                        icon: LucideIcons.receiptText,
                        title: 'No orders yet',
                        message: 'New customer orders will show up here.',
                        color: AppColors.violet,
                      ),
                    )
                  : SliverList.separated(
                      itemCount: orders.take(2).length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _RecentOwnerOrder(
                        order: orders[index],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OwnerOrderDetailsScreen(
                              order: orders[index],
                              onOrderUpdated: onOrderUpdated,
                              onPaymentVerified: onPaymentVerified,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openReports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OwnerReportsScreen(orders: orders),
      ),
    );
  }

  void _openNotifications(
    BuildContext context,
    List<OwnerOrder> pendingOrders,
    List<OwnerOrder> paymentsToVerify,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (pendingOrders.isEmpty && paymentsToVerify.isEmpty)
              const AppEmptyState(
                icon: LucideIcons.bell,
                title: 'You’re all caught up',
                message: 'There are no orders or payments to review.',
              ),
            if (pendingOrders.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(
                  icon: LucideIcons.receiptText,
                  size: 42,
                ),
                title: const Text('Orders awaiting confirmation'),
                subtitle: Text(
                  '${pendingOrders.length} order${pendingOrders.length == 1 ? '' : 's'} need confirmation',
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onOpenOrders();
                },
              ),
            if (paymentsToVerify.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(
                  icon: LucideIcons.wallet,
                  color: AppColors.violet,
                  size: 42,
                ),
                title: const Text('Payments to verify'),
                subtitle: Text(
                  '${paymentsToVerify.length} payment${paymentsToVerify.length == 1 ? '' : 's'} need review',
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onOpenOrders();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SalesHero extends StatelessWidget {
  const _SalesHero({required this.sales, required this.onTap});

  final double sales;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 168,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.23),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.darkBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: -5,
              child: Icon(
                LucideIcons.chartNoAxesColumn,
                size: 96,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TODAY’S SALES',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  formatPeso(sales),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                  ),
                ),
                const Spacer(),
                const Row(
                  children: [
                    Text(
                      'From completed orders',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerMetric extends StatelessWidget {
  const _OwnerMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.onTap,
  });

  final VoidCallback? onTap;
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppMetricCard(
      icon: icon,
      value: value,
      label: label,
      color: color,
      onTap: onTap,
    );
  }
}

// Counts the station's registered customers and opens their list.
class _CustomersMetric extends StatefulWidget {
  const _CustomersMetric({required this.stationId});

  final String stationId;

  @override
  State<_CustomersMetric> createState() => _CustomersMetricState();
}

class _CustomersMetricState extends State<_CustomersMetric> {
  Stream<List<Customer>>? _customers;

  @override
  void initState() {
    super.initState();
    if (widget.stationId.isNotEmpty) {
      _customers = CustomerService().watchStationCustomers(widget.stationId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Customer>>(
      stream: _customers,
      builder: (context, snapshot) => _OwnerMetric(
        icon: LucideIcons.usersRound,
        value: snapshot.hasData ? '${snapshot.data!.length}' : '–',
        label: 'Customers',
        color: AppColors.aqua,
        onTap: widget.stationId.isEmpty
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      OwnerCustomersScreen(stationId: widget.stationId),
                ),
              ),
      ),
    );
  }
}

class _RecentOwnerOrder extends StatelessWidget {
  const _RecentOwnerOrder({required this.order, required this.onTap});

  final OwnerOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  LucideIcons.droplet,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.number,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${order.customer} · ${order.time}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return AppSectionHeading(title: title);
  }
}
