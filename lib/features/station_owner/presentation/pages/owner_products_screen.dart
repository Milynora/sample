import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/app_network_image.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../../customer/domain/customer_models.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/owner_widgets.dart';
import 'owner_product_form_screen.dart';

class OwnerProductsScreen extends StatelessWidget {
  const OwnerProductsScreen({
    super.key,
    required this.products,
    required this.onProductSaved,
    required this.onProductAvailabilityChanged,
    required this.onProductDeleted,
  });

  final List<WaterProduct> products;
  final Future<bool> Function(WaterProduct) onProductSaved;
  final Future<bool> Function(WaterProduct, bool) onProductAvailabilityChanged;
  final Future<bool> Function(WaterProduct) onProductDeleted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Manage products',
              subtitle: '${products.length} active listings',
            ),
            Expanded(
              child: products.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: AppEmptyState(
                          icon: LucideIcons.package,
                          title: 'No products yet',
                          message:
                              'Add your first product to make it available to customers.',
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 104),
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 11),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return CustomerCard(
                          child: Row(
                            children: [
                              product.imageUrl.isEmpty
                                  ? const _ProductIcon()
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: Container(
                                        width: 54,
                                        height: 54,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: AppColors.lightBlue,
                                          borderRadius: BorderRadius.circular(
                                            13,
                                          ),
                                        ),
                                        child: AppNetworkImage(
                                          url: product.imageUrl,
                                          fit: BoxFit.contain,
                                          fallback: const Icon(
                                            LucideIcons.droplet,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${product.detail.isEmpty ? '' : '${product.detail} · '}${formatPeso(product.price)} · ${product.isAvailable ? 'Available' : 'Unavailable'}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit ${product.name}',
                                onPressed: () =>
                                    _openProductForm(context, product: product),
                                icon: const Icon(LucideIcons.pencil),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Product options',
                                onSelected: (value) {
                                  if (value == 'availability') {
                                    onProductAvailabilityChanged(
                                      product,
                                      !product.isAvailable,
                                    ).then((updated) {
                                      if (updated && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              product.isAvailable
                                                  ? '${product.name} is now unavailable.'
                                                  : '${product.name} is available for orders.',
                                            ),
                                          ),
                                        );
                                      }
                                    });
                                  } else if (value == 'delete') {
                                    _confirmDelete(context, product);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'availability',
                                    child: Text(
                                      product.isAvailable
                                          ? 'Mark unavailable'
                                          : 'Mark available',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete product',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ),
                                ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(context),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Add product'),
      ),
    );
  }

  Future<void> _openProductForm(
    BuildContext context, {
    WaterProduct? product,
  }) async {
    final savedProduct = await Navigator.of(context).push<WaterProduct>(
      MaterialPageRoute<WaterProduct>(
        builder: (_) => OwnerProductFormScreen(product: product),
      ),
    );
    if (savedProduct == null) return;
    final saved = await onProductSaved(savedProduct);
    if (saved && context.mounted) {
      _showMessage(
        context,
        product == null ? 'Product added.' : 'Product updated.',
      );
    }
  }

  // Asks first, because a deleted product cannot be brought back.
  Future<void> _confirmDelete(BuildContext context, WaterProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this product?'),
        content: Text(
          '${product.name} will be removed from your station and customers '
          'will no longer see it. Past orders keep their details.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await onProductDeleted(product);
    if (deleted && context.mounted) {
      _showMessage(context, '${product.name} was deleted.');
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProductIcon extends StatelessWidget {
  const _ProductIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Icon(
        LucideIcons.droplet,
        color: AppColors.primary,
        size: 27,
      ),
    );
  }
}

