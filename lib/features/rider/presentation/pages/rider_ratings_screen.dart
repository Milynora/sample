import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/format.dart';
import '../../../../services/order_feedback_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/rider_widgets.dart';

// Average rating text for cards, or a dash when nobody rated yet.
String riderRatingLabel(List<RiderReview> reviews) {
  if (reviews.isEmpty) return '—';
  final total = reviews.fold<int>(0, (sum, review) => sum + review.rating);
  return (total / reviews.length).toStringAsFixed(1);
}

// What customers said about the rider's deliveries.
class RiderRatingsScreen extends StatelessWidget {
  const RiderRatingsScreen({super.key, required this.reviews});

  final List<RiderReview> reviews;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            RiderPageHeader(
              title: 'My ratings',
              subtitle: 'From your recent deliveries',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: reviews.isEmpty
                  ? const Center(
                      child: AppEmptyState(
                        icon: LucideIcons.star,
                        title: 'No ratings yet',
                        message:
                            'Ratings from customers show up here after deliveries.',
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      children: [
                        CustomerCard(
                          child: Row(
                            children: [
                              Text(
                                riderRatingLabel(reviews),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                LucideIcons.star,
                                color: AppColors.warning,
                              ),
                              const Spacer(),
                              Text(
                                '${reviews.length} ${reviews.length == 1 ? 'rating' : 'ratings'}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final review in reviews) ...[
                          CustomerCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    for (var i = 1; i <= 5; i++)
                                      Icon(
                                        LucideIcons.star,
                                        size: 16,
                                        color: i <= review.rating
                                            ? AppColors.warning
                                            : AppColors.border,
                                      ),
                                    const Spacer(),
                                    Text(
                                      review.orderNumber,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                if (review.comment.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(review.comment),
                                ],
                                if (review.createdAt != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    formatDateTime(review.createdAt!.toLocal()),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
