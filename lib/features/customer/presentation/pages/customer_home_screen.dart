import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_components.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'customer_home_widgets.dart';
import 'nearby_stations_screen.dart';
import 'order_tracking_screen.dart';
import 'product_details_screen.dart';
import 'storefront_screen.dart';
class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({
    super.key,
    required this.cartCount,
    required this.onOpenCart,
    required this.onAddProduct,
    this.stations,
    this.products,
    this.activeOrder,
    this.customerName,
    this.deliveryAddress,
    this.isStationBound = false,
  });

  final int cartCount;
  final VoidCallback onOpenCart;
  final ProductAddCallback onAddProduct;
  final List<StationPreview>? stations;
  final List<WaterProduct>? products;
  final CustomerOrder? activeOrder;
  final String? customerName;
  final String? deliveryAddress;
  final bool isStationBound;

  @override
  Widget build(BuildContext context) {
    final stations = this.stations ?? const <StationPreview>[];
    final products = this.products ?? const <WaterProduct>[];
    final activeOrder = this.activeOrder;
    final hour = DateTime.now().hour;
    final timeGreeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final greeting = customerName?.trim().isNotEmpty == true
        ? '$timeGreeting, $customerName'
        : timeGreeting;
    final address = deliveryAddress?.trim().isNotEmpty == true
        ? deliveryAddress!
        : 'Delivery address not set';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: CustomerHeader(
                title: greeting,
                subtitle: address,
                trailing: CustomerHomeCartButton(count: cartCount, onTap: onOpenCart),
              ),
            ),
            if (activeOrder != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverToBoxAdapter(
                  child: CustomerActiveOrderCard(
                    order: activeOrder,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OrderTrackingScreen(order: activeOrder),
                      ),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              sliver: SliverToBoxAdapter(
                child: CustomerPromotionBanner(
                  actionLabel:
                      isStationBound ? 'Visit your station' : 'Explore stations',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NearbyStationsScreen(
                        onAddProduct: onAddProduct,
                        stations: stations,
                        isStationBound: isStationBound,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: CustomerHomeSearchField(
                  hint: isStationBound
                      ? 'Shop from your registered station'
                      : 'Find water stations near you',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NearbyStationsScreen(
                        onAddProduct: onAddProduct,
                        stations: stations,
                        isStationBound: isStationBound,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 14, 10),
              sliver: SliverToBoxAdapter(
                child: SectionHeading(
                  title: isStationBound ? 'Your station' : 'Nearby stations',
                  actionLabel: isStationBound ? 'View' : 'See all',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NearbyStationsScreen(
                        onAddProduct: onAddProduct,
                        stations: stations,
                        isStationBound: isStationBound,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: stations.isEmpty
                    ? AppEmptyState(
                        icon: LucideIcons.droplet,
                        title: isStationBound
                            ? 'Your station is unavailable'
                            : 'No nearby stations yet',
                        message: isStationBound
                            ? 'Your station has no active storefront right now.'
                            : 'Try exploring stations or check back in a little while.',
                        showMascot: true,
                        actionLabel: isStationBound ? null : 'Explore stations',
                        onAction: isStationBound
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => NearbyStationsScreen(
                                    onAddProduct: onAddProduct,
                                    stations: stations,
                                    isStationBound: isStationBound,
                                  ),
                                ),
                              ),
                      )
                    : SizedBox(
                        height: 128,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: stations.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final station = stations[index];
                            return CustomerNearbyStationCard(
                              name: station.name,
                              address: station.address,
                              rating: station.rating,
                              eta: station.eta,
                              deliveryFee: station.deliveryFee,
                              color: station.color,
                              isOpen: station.isOpen,
                              logoUrl: station.logoUrl,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => StorefrontScreen(
                                    stationName: station.name,
                                    stationAddress: station.address,
                                    stationLogoUrl: station.logoUrl,
                                    stationId: station.id,
                                    onAddProduct: onAddProduct,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 10),
              sliver: SliverToBoxAdapter(
                child: SectionHeading(
                  title: 'Popular refills',
                  actionLabel: stations.isEmpty ? null : 'Browse store',
                  onAction: stations.isEmpty
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StorefrontScreen(
                              stationName: stations.first.name,
                              stationAddress: stations.first.address,
                              stationLogoUrl: stations.first.logoUrl,
                              stationId: stations.first.id,
                              onAddProduct: onAddProduct,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: products.isEmpty
                    ? AppEmptyState(
                        icon: LucideIcons.package,
                        title: 'No refills available',
                        message: 'Available products from your station will appear here.',
                        showMascot: true,
                      )
                    : SizedBox(
                        height: 198,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: products.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ProductDetailsScreen(
                                    product: product,
                                    onAddProduct: onAddProduct,
                                  ),
                                ),
                              ),
                              onAdd: () => onAddProduct(product, 1),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
