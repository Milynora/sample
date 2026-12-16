import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/notification_bell.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/rider_models.dart';
import '../widgets/rider_widgets.dart';

class RiderDashboardScreen extends StatelessWidget {
  const RiderDashboardScreen({
    super.key,
    required this.deliveries,
    required this.completedCount,
    required this.riderName,
    required this.stationName,
    required this.onOpenDelivery,
    required this.onOpenAll,
    required this.onOpenHistory,
    required this.onOpenCash,
    required this.onOpenRatings,
    this.cashOnHand = 0,
    this.ratingLabel = '—',
    this.riderId = '',
  });

  final List<RiderDelivery> deliveries;
  final int completedCount;
  final String riderName;
  final String stationName;
  final ValueChanged<RiderDelivery> onOpenDelivery;
  final VoidCallback onOpenAll;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenCash;
  final VoidCallback onOpenRatings;
  final double cashOnHand;
  final String ratingLabel;
  final String riderId;

  // The deliveries assigned to this rider, with new ones marked.
  void _openNotifications(BuildContext context, Set<String> unread) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text('Notifications', style: Theme.of(context).textTheme.titleLarge),
            if (deliveries.isEmpty)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('No assigned deliveries right now.'),
              ),
            for (final delivery in deliveries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(icon: LucideIcons.bike, size: 42),
                title: Text('Delivery ${delivery.number} assigned to you'),
                subtitle: Text(delivery.address),
                trailing: unread.contains(delivery.id)
                    ? const Badge(label: Text('New'))
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onOpenDelivery(delivery);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: RiderPageHeader(
                title: 'Ready to ride, ${riderName.split(' ').first}?',
                subtitle: stationName,
                trailing: NotificationBell(
                  userId: riderId,
                  keys: deliveries.map((delivery) => delivery.id).toList(),
                  onOpen: (unread) => _openNotifications(context, unread),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  _RiderStat(
                    icon: LucideIcons.route,
                    value: '${deliveries.length}',
                    label: 'To deliver',
                    color: AppColors.primary,
                    onTap: onOpenAll,
                  ),
                  _RiderStat(
                    icon: LucideIcons.circleCheck,
                    value: '$completedCount',
                    label: 'Completed',
                    color: AppColors.success,
                    onTap: onOpenHistory,
                  ),
                  _RiderStat(
                    icon: LucideIcons.wallet,
                    value: formatPeso(cashOnHand),
                    label: 'Cash on hand',
                    color: AppColors.warning,
                    onTap: onOpenCash,
                  ),
                  _RiderStat(
                    icon: LucideIcons.star,
                    value: ratingLabel,
                    label: 'Rating',
                    color: AppColors.coral,
                    onTap: onOpenRatings,
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Next delivery',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(onPressed: onOpenAll, child: const Text('See all')),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              sliver: SliverToBoxAdapter(
                child: deliveries.isEmpty
                    ? const _NoDeliveriesCard()
                    : _DeliveryPreviewCard(
                        delivery: deliveries.first,
                        onTap: () => onOpenDelivery(deliveries.first),
                      ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              sliver: const SliverToBoxAdapter(
                child: _RiderSafetyNote(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RiderStat extends StatelessWidget {
  const _RiderStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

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

class _DeliveryPreviewCard extends StatelessWidget {
  const _DeliveryPreviewCard({required this.delivery, required this.onTap});

  final RiderDelivery delivery;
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
                  delivery.number,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge(status: delivery.status),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            delivery.station,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _LocationLine(
            icon: LucideIcons.mapPin,
            text: delivery.address,
          ),
          const SizedBox(height: 7),
          _LocationLine(
            icon: LucideIcons.userRound,
            text: '${delivery.customer} · ETA ${delivery.eta}',
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onTap,
              child: const Text('View delivery details'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationLine extends StatelessWidget {
  const _LocationLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _NoDeliveriesCard extends StatelessWidget {
  const _NoDeliveriesCard();

  @override
  Widget build(BuildContext context) {
    return const AppEmptyState(
      icon: LucideIcons.circleCheck,
      title: 'All caught up',
      message: 'New delivery assignments will appear here.',
      color: AppColors.success,
    );
  }
}

class _RiderSafetyNote extends StatelessWidget {
  const _RiderSafetyNote();

  @override
  Widget build(BuildContext context) {
    return const CustomerCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: LucideIcons.shield,
            color: AppColors.primary,
            size: 36,
            iconSize: 18,
            radius: 12,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Ride safely. Confirm the customer and order before handing over water.',
              style: TextStyle(
                color: AppColors.textSecondary,
                height: 1.4,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
