import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/app_user.dart';
import '../../../../model/station.dart' as backend_station;
import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'checkout_price_row.dart';
import 'customer_checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({
    super.key,
    required this.cart,
    required this.onQuantityChanged,
    required this.onOrderPlaced,
    this.user,
    this.station,
  });

  final Map<WaterProduct, int> cart;
  final void Function(WaterProduct product, int quantity) onQuantityChanged;
  final ValueChanged<CustomerOrder> onOrderPlaced;
  final AppUser? user;
  final backend_station.Station? station;

  double get _deliveryFee => station?.deliveryFee ?? 30;
  double get _subtotal => cart.entries.fold(
    0,
    (total, entry) => total + entry.key.price * entry.value,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Your cart',
              subtitle: '${cart.values.fold(0, (a, b) => a + b)} items',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: cart.isEmpty
                  ? const _EmptyCart()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                      children: [
                        ...cart.entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: CustomerCard(
                              child: Row(
                                children: [
                                  ProductIllustration(
                                    product: entry.key,
                                    size: 68,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.key.capacity,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          formatPeso(entry.key.price),
                                          style: const TextStyle(
                                            color: AppColors.darkBlue,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 9),
                                        Row(
                                          children: [
                                            _SmallQuantityButton(
                                              icon: LucideIcons.minus,
                                              onTap: () => onQuantityChanged(
                                                entry.key,
                                                entry.value - 1,
                                              ),
                                            ),
                                            SizedBox(
                                              width: 34,
                                              child: Text(
                                                '${entry.value}',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            _SmallQuantityButton(
                                              icon: LucideIcons.plus,
                                              onTap: () => onQuantityChanged(
                                                entry.key,
                                                entry.value + 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove ${entry.key.capacity}',
                                    onPressed: () =>
                                        onQuantityChanged(entry.key, 0),
                                    icon: const Icon(
                                      LucideIcons.trash2,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        CustomerCard(
                          child: Column(
                            children: [
                              CheckoutPriceRow(label: 'Subtotal', amount: _subtotal),
                              const SizedBox(height: 10),
                              CheckoutPriceRow(
                                label: 'Delivery fee',
                                amount: _deliveryFee,
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(height: 1),
                              ),
                              CheckoutPriceRow(
                                label: 'Total',
                                amount: _subtotal + _deliveryFee,
                                isTotal: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            if (cart.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CheckoutScreen(
                        cart: cart,
                        onOrderPlaced: onOrderPlaced,
                        user: user,
                        station: station,
                      ),
                    ),
                  ),
                  child: Text(
                    'Continue to checkout · ${formatPeso(_subtotal + _deliveryFee)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SmallQuantityButton extends StatelessWidget {
  const _SmallQuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: const BoxDecoration(
                color: AppColors.lightBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.shoppingBag,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Your cart is waiting',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 7),
            const Text(
              'Add a refill from a nearby station and it’ll show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
