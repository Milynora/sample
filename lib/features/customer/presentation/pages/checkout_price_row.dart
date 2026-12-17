import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../widgets/customer_widgets.dart';

class CheckoutPriceRow extends StatelessWidget {
  const CheckoutPriceRow({
    super.key,
    required this.label,
    this.amount,
    this.value,
    this.isTotal = false,
  });

  final String label;
  final double? amount;
  final String? value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
      fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: 12),
        SizedBox(
          width: 96,
          child: Text(
            value ?? formatPeso(amount ?? 0),
            textAlign: TextAlign.right,
            style: style?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
