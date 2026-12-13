import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'storefront_screen.dart';
class NearbyStationsScreen extends StatefulWidget {
  const NearbyStationsScreen({
    super.key,
    required this.onAddProduct,
    this.stations,
    this.isStationBound = false,
  });

  final ProductAddCallback onAddProduct;
  final List<StationPreview>? stations;
  final bool isStationBound;

  @override
  State<NearbyStationsScreen> createState() => _NearbyStationsScreenState();
}

class _NearbyStationsScreenState extends State<NearbyStationsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final stations = (widget.stations ?? const <StationPreview>[])
        .where(
          (station) =>
              station.name.toLowerCase().contains(_query.toLowerCase()) ||
              station.address.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: widget.isStationBound ? 'Your station' : 'Nearby stations',
              subtitle: widget.isStationBound
                  ? 'Your account is linked to this station'
                  : 'Find fresh water close to you',
              onBack: () => Navigator.of(context).pop(),
            ),
            if (!widget.isStationBound)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search stations or streets',
                    prefixIcon: Icon(LucideIcons.search),
                  ),
                ),
              ),
            Expanded(
              child: stations.isEmpty
                  ? Center(
                      child: Text(
                        widget.isStationBound
                            ? 'Your registered station is not available for orders right now.'
                            : 'No stations match your search.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      itemCount: stations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final station = stations[index];
                        return CustomerCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => StorefrontScreen(
                                stationName: station.name,
                                stationId: station.id,
                                stationAddress: station.address,
                                stationLogoUrl: station.logoUrl,
                                onAddProduct: widget.onAddProduct,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: station.color.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: station.logoUrl.isEmpty
                                    ? Icon(
                                        LucideIcons.store,
                                        color: station.color,
                                        size: 27,
                                      )
                                    : ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Image.network(
                                          station.logoUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Icon(
                                            LucideIcons.store,
                                            color: station.color,
                                            size: 27,
                                          ),
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      station.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      station.address,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      children: [
                                        if (station.rating.isNotEmpty) ...[
                                          const Icon(
                                            LucideIcons.star,
                                            color: AppColors.warning,
                                            size: 15,
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        Expanded(
                                          child: Text(
                                            [
                                              station.rating,
                                              station.eta,
                                              if (station.deliveryFee == 0)
                                                'Free delivery'
                                              else
                                                'Delivery fee ₱${station.deliveryFee.toStringAsFixed(0)}',
                                            ].where((part) => part.isNotEmpty).join(' · '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ),
                                        Text(
                                          station.isOpen ? 'Open' : 'Closed',
                                          style: TextStyle(
                                            color: station.isOpen
                                                ? AppColors.success
                                                : AppColors.textSecondary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                LucideIcons.chevronRight,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
