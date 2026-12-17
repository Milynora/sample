import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/app_network_image.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../domain/customer_models.dart';

typedef ProductAddCallback = void Function(WaterProduct product, int quantity);

String formatPeso(double amount) => '₱${amount.toStringAsFixed(0)}';

class CustomerHeader extends StatelessWidget {
  const CustomerHeader({
    super.key,
    this.horizontalPadding = 20,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.logoUrl,
  });

  final double horizontalPadding;
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 14),
      child: Row(
        children: [
          if (onBack != null) ...[
            IconButton(
              onPressed: onBack,
              tooltip: 'Go back',
              icon: const Icon(LucideIcons.arrowLeft),
            ),
            const SizedBox(width: 4),
          ] else if (logoUrl == null || logoUrl!.isEmpty) ...[
            const AppIconBadge(icon: LucideIcons.droplet),
            const SizedBox(width: 10),
          ],
          if (logoUrl?.isNotEmpty == true) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: AppNetworkImage(
                url: logoUrl!,
                width: 40,
                height: 40,
                fallback: const AppIconBadge(
                  icon: LucideIcons.store,
                  size: 40,
                  iconSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppSectionHeading(
      title: title,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

class ProductIllustration extends StatelessWidget {
  const ProductIllustration({super.key, required this.product, this.size = 82});

  final WaterProduct product;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (product.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(6),
          color: AppColors.lightBlue,
          child: AppNetworkImage(
            url: product.imageUrl,
            fit: BoxFit.contain,
            fallback: _placeholder(),
          ),
        ),
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 0.42,
            height: size * 0.62,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(size * 0.15),
              border: Border.all(
                color: AppColors.aqua.withValues(alpha: 0.65),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.aqua.withValues(alpha: 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              LucideIcons.droplet,
              color: AppColors.primary,
              size: size * 0.34,
            ),
          ),
          Positioned(
            top: size * 0.1,
            child: Container(
              width: size * 0.18,
              height: size * 0.08,
              decoration: BoxDecoration(
                color: AppColors.aqua,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAdd,
  });

  final WaterProduct product;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 156,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: ProductIllustration(product: product, size: 88)),
              const SizedBox(height: 11),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatPeso(product.price),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.darkBlue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkResponse(
                    onTap: product.isAvailable ? onAdd : null,
                    radius: 22,
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: product.isAvailable
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      child: Icon(
                        product.isAvailable
                            ? LucideIcons.plus
                            : LucideIcons.minus,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = normalized.contains('deliver') || normalized.contains('picked')
        ? AppColors.success
        : normalized.contains('cancel')
        ? AppColors.error
        : normalized.contains('route') || normalized.contains('rider')
        ? AppColors.primary
        : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class CustomerCard extends StatelessWidget {
  const CustomerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.darkBlue.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
