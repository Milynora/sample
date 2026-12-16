import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_components.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'customer_home_widgets.dart';
import 'product_details_screen.dart';
import 'storefront_screen.dart';

// The storefront of the customer's registered station.
class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({
    super.key,
    required this.onAddProduct,
    this.notificationBell,
    this.onOrderAgain,
    this.station,
    this.products = const [],
    this.customerName,
    this.deliveryAddress,
  });

  final ProductAddCallback onAddProduct;
  final Widget? notificationBell;
  final VoidCallback? onOrderAgain;
  final StationPreview? station;
  final List<WaterProduct> products;
  final String? customerName;
  final String? deliveryAddress;

  @override
  Widget build(BuildContext context) {
    final station = this.station;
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
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            CustomerHeader(
              title: greeting,
              subtitle: address,
              logoUrl: station?.logoUrl,
              trailing: notificationBell,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (station == null)
                    const AppEmptyState(
                      icon: LucideIcons.store,
                      title: 'Your station is unavailable',
                      message:
                          'Your station has no active storefront right now.',
                    )
                  else
                    CustomerStoreBanner(station: station),
                  if (station != null) ...[
                    if (onOrderAgain != null) ...[
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: onOrderAgain,
                        icon: const Icon(LucideIcons.repeat, size: 18),
                        label: const Text('Order again'),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SectionHeading(
                      title: 'Our products',
                      actionLabel: 'View all',
                      onAction: () => _open(
                        context,
                        StorefrontScreen(
                          stationName: station.name,
                          stationAddress: station.address,
                          stationLogoUrl: station.logoUrl,
                          stationId: station.id,
                          onAddProduct: onAddProduct,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (products.isEmpty)
                      const AppEmptyState(
                        icon: LucideIcons.package,
                        title: 'No refills available',
                        message:
                            'Available products from your station will appear here.',
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              mainAxisExtent: 198,
                            ),
                        itemCount: products.length < 4 ? products.length : 4,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return ProductCard(
                            product: product,
                            onTap: () => _open(
                              context,
                              ProductDetailsScreen(
                                product: product,
                                onAddProduct: onAddProduct,
                              ),
                            ),
                            onAdd: () => onAddProduct(product, 1),
                          );
                        },
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}
