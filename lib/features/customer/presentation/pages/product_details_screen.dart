import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.onAddProduct,
  });

  final WaterProduct product;
  final ProductAddCallback onAddProduct;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Product details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  Center(
                    child: ProductIllustration(product: product, size: 220),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (product.detail.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      product.detail,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    formatPeso(product.price),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: AppColors.primary),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    product.description,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  const Row(
                    children: [
                      Icon(
                        LucideIcons.shieldCheck,
                        color: AppColors.success,
                        size: 19,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Quality checked by the station',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Quantity',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _QuantityButton(
                        icon: LucideIcons.minus,
                        onTap: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '$_quantity',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _QuantityButton(
                        icon: LucideIcons.plus,
                        onTap: () => setState(() => _quantity++),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: ElevatedButton(
                onPressed: () {
                  widget.onAddProduct(product, _quantity);
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Add to cart · ${formatPeso(product.price * _quantity)}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 18),
    );
  }
}
