import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
  });

  final List<RiderDelivery> deliveries;
  final int completedCount;
  final String riderName;
  final String stationName;
  final ValueChanged<RiderDelivery> onOpenDelivery;
  final VoidCallback onOpenAll;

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
                trailing: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Push notifications are not configured.'),
                    ),
                  ),
                  icon: const Icon(LucideIcons.bell),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid.count(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
                children: [
                  _RiderStat(
                    icon: LucideIcons.route,
                    value: '${deliveries.length}',
                    label: 'Assigned',
                    color: AppColors.primary,
                  ),
                  _RiderStat(
                    icon: LucideIcons.circleCheck,
                    value: '$completedCount',
                    label: 'Completed',
                    color: AppColors.success,
                  ),
                  _RiderStat(
                    icon: LucideIcons.wallet,
                    value: '—',
                    label: 'Earnings',
                    color: AppColors.warning,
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
  });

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
