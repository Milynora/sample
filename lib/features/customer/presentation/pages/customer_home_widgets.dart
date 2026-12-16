import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';

// The hero banner of the customer's own station.
class CustomerStoreBanner extends StatelessWidget {
  const CustomerStoreBanner({
    super.key,
    required this.station,
  });

  final StationPreview station;

  @override
  Widget build(BuildContext context) {
    const fallback = AppIconBadge(icon: LucideIcons.store, size: 52);
    final fee = station.deliveryFee == 0
        ? 'Free delivery'
        : 'Delivery ${formatPeso(station.deliveryFee)}';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.darkBlue],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: station.logoUrl.isEmpty
                    ? fallback
                    : Image.network(
                        station.logoUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Open now · $fee',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Fresh water, delivered to your door.',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

