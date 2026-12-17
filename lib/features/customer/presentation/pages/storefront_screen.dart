import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/product.dart' as backend;
import '../../../../services/product_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'product_details_screen.dart';
class StorefrontScreen extends StatelessWidget {
  const StorefrontScreen({
    super.key,
    required this.stationName,
    required this.stationAddress,
    required this.onAddProduct,
    this.stationId = '',
    this.stationLogoUrl = '',
  });

  final String stationName;
  final String stationAddress;
  final ProductAddCallback onAddProduct;
  final String stationId;
  final String stationLogoUrl;

  @override
  Widget build(BuildContext context) {
    if (stationId.isEmpty) {
      return _storefrontMessage(context, 'This station is unavailable.');
    }

    return StreamBuilder<List<backend.Product>>(
      stream: ProductService().watchProducts(stationId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _storefrontMessage(
            context,
            'Products are unavailable right now. Please try again later.',
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        const colors = [
          Color(0xFF2C9BE8),
          Color(0xFF63B8F2),
          Color(0xFF34AFA0),
          Color(0xFF7459C8),
        ];
        final products = (snapshot.data ?? const <backend.Product>[])
            .where((product) => product.isAvailable)
            .toList()
            .asMap()
            .entries
            .map(
              (entry) => WaterProduct.fromBackend(
                entry.value,
                stationId: stationId,
                color: colors[entry.key % colors.length],
              ),
            )
            .toList();
        return _buildStorefront(context, products);
      },
    );
  }

  Widget _storefrontMessage(BuildContext context, String message) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: stationName,
              logoUrl: stationLogoUrl,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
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

  Widget _buildStorefront(
    BuildContext context,
    List<WaterProduct> products,
  ) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: CustomerHeader(
                title: stationName,
                subtitle: 'Station storefront',
                logoUrl: stationLogoUrl,
                onBack: () => Navigator.of(context).pop(),
                trailing: IconButton(
                  tooltip: 'Station information',
                  onPressed: () => _showStationInfo(context),
                  icon: const Icon(LucideIcons.info),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                child: _StoreBanner(stationName: stationName),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Available refills',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.separated(
                itemCount: products.isEmpty ? 1 : products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (products.isEmpty) {
                    return const CustomerCard(
                      child: Text(
                        'This station has no available products right now.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  final product = products[index];
                  return CustomerCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProductDetailsScreen(
                          product: product,
                          onAddProduct: onAddProduct,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        ProductIllustration(product: product, size: 74),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (product.detail.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  product.detail,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                              const SizedBox(height: 7),
                              Text(
                                formatPeso(product.price),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: AppColors.darkBlue,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          tooltip: 'Add ${product.name} to cart',
                          onPressed: () => onAddProduct(product, 1),
                          icon: const Icon(LucideIcons.plus),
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

  void _showStationInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stationName, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              stationAddress.isEmpty
                  ? 'Station address is not available.'
                  : stationAddress,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _StoreBanner extends StatelessWidget {
  const _StoreBanner({required this.stationName});

  final String stationName;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B82D9), Color(0xFF064A91)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            bottom: -28,
            child: Icon(
              LucideIcons.droplet,
              size: 132,
              color: Colors.white.withValues(alpha: 0.13),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.badgeCheck,
                    color: Color(0xFF83E2BA),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      stationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Pure water.\nBetter every day.',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: Colors.white, height: 1.2),
              ),
              const SizedBox(height: 5),
              const Text(
                'Browse available products from this station.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

