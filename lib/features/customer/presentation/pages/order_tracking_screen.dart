import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../model/order.dart' as backend_order;
import '../../../../core/support_contact.dart';
import '../../../../services/order_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import 'customer_feedback_dialog.dart';
import '../widgets/customer_widgets.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.order});

  static final _orderService = OrderService();

  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    if (order.id.isNotEmpty && Firebase.apps.isNotEmpty) {
      return StreamBuilder<backend_order.AppOrder?>(
        stream: _orderService.watchOrder(order.stationId, order.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _trackingMessage(
              context,
              'Unable to load order updates. Please try again later.',
            );
          }
          if (!snapshot.hasData) {
            return _trackingMessage(context, 'Loading order updates…');
          }
          final liveOrder = snapshot.data;
          if (liveOrder == null) {
            return _trackingMessage(
              context,
              'This order is no longer available.',
            );
          }
          return _buildTrackingScreen(
            context,
            CustomerOrder.fromBackend(
              liveOrder,
              stationName: order.stationName,
            ),
          );
        },
      );
    }
    return _buildTrackingScreen(context, order);
  }

  Future<void> _openFeedback(
    BuildContext context,
    CustomerOrder order,
  ) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => CustomerFeedbackDialog(
        stationId: order.stationId,
        orderId: order.id,
      ),
    );
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you for your feedback.')),
      );
    }
  }

  Widget _trackingMessage(BuildContext context, String message) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Track order',
              subtitle: order.number,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingScreen(BuildContext context, CustomerOrder order) {
    final isDelivered =
        order.status.toLowerCase() == 'delivered' ||
        order.status.toLowerCase() == 'picked up';
    final isOutForDelivery =
        order.status.toLowerCase().contains('route') ||
        order.status.toLowerCase().contains('delivery');
    final isConfirmed =
        order.status != 'Pending' && order.status != 'Cancelled';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Track order',
              subtitle: order.number,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  Container(
                    height: 190,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(23),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0C80D6), Color(0xFF064A91)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: 2,
                          bottom: -28,
                          child: Icon(
                            order.isPickup ? LucideIcons.store : LucideIcons.bike,
                            color: Colors.white.withValues(alpha: 0.22),
                            size: 132,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.id.isEmpty
                                  ? 'ESTIMATED ARRIVAL'
                                  : 'ORDER STATUS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              order.status,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              order.status == 'Pending'
                                  ? 'Waiting for the station to confirm your order'
                                  : 'Status updates are shown live from the station',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  CustomerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                order.isPickup ? 'Pickup progress' : 'Delivery progress',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(status: order.status),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _TimelineStep(
                          title: 'Order placed',
                          detail: order.createdAt,
                          isComplete: isConfirmed,
                          isLast: false,
                        ),
                        if (order.isPickup) ...[
                          _TimelineStep(
                            title: 'Ready for pickup',
                            detail: isConfirmed
                                ? 'Pick it up at ${order.address}'
                                : 'Waiting for confirmation',
                            isComplete: isConfirmed,
                            isLast: false,
                          ),
                          _TimelineStep(
                            title: 'Picked up',
                            detail: isDelivered
                                ? 'You collected your order'
                                : 'Waiting for you to pick it up',
                            isComplete: isDelivered,
                            isLast: true,
                          ),
                        ] else ...[
                        _TimelineStep(
                          title: 'Order confirmed',
                          detail: isConfirmed
                              ? 'The station is preparing your refill'
                              : 'Waiting for confirmation',
                          isComplete: isConfirmed,
                          isLast: false,
                        ),
                        _TimelineStep(
                          title: 'Out for delivery',
                          detail: isDelivered
                              ? 'Rider completed the delivery'
                              : isOutForDelivery
                              ? 'Rider is on the way'
                              : 'Not out for delivery yet',
                          isComplete: isOutForDelivery || isDelivered,
                          isLast: false,
                        ),
                        _TimelineStep(
                          title: 'Delivered',
                          detail: isDelivered
                              ? 'Delivered successfully'
                              : 'Waiting for delivery completion',
                          isComplete: isDelivered,
                          isLast: true,
                        ),
                        ],
                      ],
                    ),
                  ),
                  if (order.cancelReason.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    CustomerCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cancellation reason',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.cancelReason,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  CustomerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Delivery details',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        _DetailRow(
                          icon: LucideIcons.store,
                          text: order.stationName.isEmpty
                              ? 'Water station'
                              : order.stationName,
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          icon: LucideIcons.mapPin,
                          text: order.address,
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          icon: LucideIcons.receiptText,
                          text: order.itemSummary,
                        ),
                        const Divider(height: 22),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Order total',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              formatPeso(order.total),
                              style: const TextStyle(
                                color: AppColors.darkBlue,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isDelivered && order.id.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _openFeedback(context, order),
                      icon: const Icon(LucideIcons.star),
                      label: Text(order.isPickup ? 'Rate this order' : 'Rate this delivery'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => order.stationId.isEmpty
                        ? showSupportContactDialog(context)
                        : showStationContactDialog(context, order.stationId),
                    icon: const Icon(LucideIcons.headset),
                    label: Text(
                      order.stationId.isEmpty
                          ? 'Contact support'
                          : 'Contact station',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.detail,
    required this.isComplete,
    required this.isLast,
  });

  final String title;
  final String detail;
  final bool isComplete;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = isComplete ? AppColors.success : const Color(0xFFD8E1EC);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isComplete ? color : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: isComplete
                      ? const Icon(
                          LucideIcons.check,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isComplete
                          ? AppColors.success.withValues(alpha: 0.4)
                          : const Color(0xFFE1E8F0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isComplete
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
        ),
      ],
    );
  }
}
