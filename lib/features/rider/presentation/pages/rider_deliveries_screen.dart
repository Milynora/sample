import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/rider_models.dart';
import '../widgets/rider_widgets.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
class RiderDeliveriesScreen extends StatelessWidget {
  const RiderDeliveriesScreen({
    super.key,
    required this.deliveries,
    required this.onOpenDelivery,
  });

  final List<RiderDelivery> deliveries;
  final ValueChanged<RiderDelivery> onOpenDelivery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const RiderPageHeader(
              title: 'Assigned deliveries',
              subtitle: 'Your stops for today',
            ),
            Expanded(
              child: deliveries.isEmpty
                  ? const _RiderEmptyState(
                      icon: LucideIcons.circleCheck,
                      title: 'No active deliveries',
                      message: 'You have finished your assigned stops for now.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      itemCount: deliveries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _DeliveryCard(
                        delivery: deliveries[index],
                        onTap: () => onOpenDelivery(deliveries[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class RiderHistoryScreen extends StatelessWidget {
  const RiderHistoryScreen({
    super.key,
    required this.deliveries,
    required this.onOpenDelivery,
  });

  final List<RiderDelivery> deliveries;
  final ValueChanged<RiderDelivery> onOpenDelivery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const RiderPageHeader(
              title: 'Delivery history',
              subtitle: 'Completed stops',
            ),
            Expanded(
              child: deliveries.isEmpty
                  ? const _RiderEmptyState(
                      icon: LucideIcons.history,
                      title: 'No completed deliveries',
                      message: 'Your completed stops will be listed here.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      itemCount: deliveries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _DeliveryCard(
                        delivery: deliveries[index],
                        onTap: () => onOpenDelivery(deliveries[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.delivery, required this.onTap});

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.store,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      delivery.station,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      delivery.address,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(
                LucideIcons.userRound,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${delivery.customer} · ETA ${delivery.eta}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              const Icon(LucideIcons.chevronRight, color: AppColors.primary),
            ],
          ),
        ],
      ),
    );
  }
}
class _RiderEmptyState extends StatelessWidget {
  const _RiderEmptyState({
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
        padding: const EdgeInsets.all(34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.primary),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
