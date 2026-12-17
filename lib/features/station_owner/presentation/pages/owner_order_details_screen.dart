import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../core/support_contact.dart';
import '../../../../model/rider_code.dart';
import '../../../../services/order_feedback_service.dart';
import '../../../../services/rider_code_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/owner_models.dart';
import '../widgets/owner_widgets.dart';

class OwnerOrderDetailsScreen extends StatefulWidget {
  const OwnerOrderDetailsScreen({
    super.key,
    required this.order,
    required this.onOrderUpdated,
    required this.onPaymentVerified,
  });

  final OwnerOrder order;
  final Future<bool> Function(OwnerOrder) onOrderUpdated;
  final Future<bool> Function(OwnerOrder) onPaymentVerified;

  @override
  State<OwnerOrderDetailsScreen> createState() =>
      _OwnerOrderDetailsScreenState();
}

class _OwnerOrderDetailsScreenState extends State<OwnerOrderDetailsScreen> {
  late OwnerOrder _order;
  Stream<OrderFeedback?>? _feedbackStream;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _updateFeedbackStream();
  }

  void _updateFeedbackStream() {
    _feedbackStream =
        Firebase.apps.isNotEmpty &&
            _order.id.isNotEmpty &&
            _order.statusValue == OrderStatus.delivered
        ? OrderFeedbackService().watchForStationOwner(
            stationId: _order.stationId,
            orderId: _order.id,
          )
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final nextStatus = switch (_order.status) {
      'Pending' => 'Confirmed',
      'Confirmed' => _order.source?.isPickup == true ? 'Delivered' : 'Rider assigned',
      _ => null,
    };
    final canCancel =
        _order.status != 'Delivered' && _order.status != 'Cancelled';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Order details',
              subtitle: _order.number,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  CustomerCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Order status',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(status: _order.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _OwnerInfoCard(
                    title: 'Customer',
                    icon: LucideIcons.userRound,
                    lines: [
                      _order.customer,
                      if (_order.phone.isNotEmpty) _order.phone,
                    ],
                    trailing: IconButton(
                      tooltip: 'Contact customer',
                      onPressed: _order.phone.isEmpty
                          ? null
                          : () => showPhoneContactDialog(
                              context,
                              title: 'Contact customer',
                              phoneNumber: _order.phone,
                            ),
                      icon: const Icon(LucideIcons.phone),
                    ),
                  ),
                  if (_order.paymentStatus == PaymentStatus.forVerification)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: CustomerCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Payment receipt',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (_order.receiptUrl.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Image.network(
                                _order.receiptUrl,
                                height: 190,
                                width: double.infinity,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Text(
                                  'Payment receipt could not be loaded.',
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: _verifyPayment,
                              child: const Text('Mark payment received'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  _OwnerInfoCard(
                    title: 'Delivery address',
                    icon: LucideIcons.mapPin,
                    lines: [_order.address],
                  ),
                  const SizedBox(height: 12),
                  _OwnerInfoCard(
                    title: 'Items',
                    icon: LucideIcons.droplet,
                    lines: [
                      _order.items,
                      _order.paymentName,
                      'Payment: ${PaymentStatus.label(_order.paymentStatus)}',
                      if (_order.referenceNo.isNotEmpty)
                        'Reference: ${_order.referenceNo}',
                    ],
                    trailing: Text(
                      formatPeso(_order.total),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Order activity',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Received at ${_order.time}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        if (_order.status != 'Pending')
                          Text(
                            'Status updated to ${_order.status}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        if (_order.cancelReason.isNotEmpty)
                          Text(
                            'Cancellation reason: ${_order.cancelReason}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_feedbackStream != null) ...[
                    const SizedBox(height: 12),
                    _OwnerOrderFeedbackCard(stream: _feedbackStream!),
                  ],
                ],
              ),
            ),
            if (nextStatus != null || canCancel)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (nextStatus != null)
                      ElevatedButton(
                        onPressed:
                            _order.paymentStatus ==
                                PaymentStatus.forVerification
                            ? null
                            : _advanceOrder,
                        child: Text(
                          nextStatus == 'Rider assigned'
                              ? 'Assign a rider'
                              : nextStatus == 'Delivered'
                              ? 'Mark picked up'
                              : 'Mark as $nextStatus',
                        ),
                      ),
                    if (_order.status == 'Rider assigned' ||
                        _order.status == 'Out for delivery')
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                          'Your rider marks this order out for delivery and delivered.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    if (canCancel)
                      TextButton.icon(
                        onPressed: _cancelOrder,
                        icon: const Icon(LucideIcons.circleX),
                        label: const Text('Cancel order'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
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

  Future<void> _advanceOrder() async {
    final nextStatus = switch (_order.status) {
      'Pending' => 'Confirmed',
      'Confirmed' => _order.source?.isPickup == true ? 'Delivered' : 'Rider assigned',
      _ => null,
    };
    if (nextStatus == null) return;

    String? riderId;
    String? riderName;
    if (nextStatus == 'Rider assigned') {
      if (_order.id.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This order is not available in Firestore.'),
          ),
        );
        return;
      }
      final rider = await _selectRider();
      if (rider == null) return;
      riderId = rider.usedBy;
      riderName = rider.riderName;
    }

    final statusValue = switch (nextStatus) {
      'Confirmed' => OrderStatus.confirmed,
      'Rider assigned' => OrderStatus.riderAssigned,
      'Out for delivery' => OrderStatus.outForDelivery,
      'Delivered' => OrderStatus.delivered,
      _ => _order.statusValue,
    };
    final updated = _order.copyWith(
      status: nextStatus,
      statusValue: statusValue,
      riderId: riderId,
      riderName: riderName,
    );
    final success = await widget.onOrderUpdated(updated);
    if (!success || !mounted) return;
    setState(() {
      _order = updated;
      _updateFeedbackStream();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Order marked $nextStatus')));
  }

  Future<void> _verifyPayment() async {
    final success = await widget.onPaymentVerified(_order);
    if (!success || !mounted) return;
    setState(() => _order = _order.copyWith(paymentStatus: PaymentStatus.paid));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment marked as received.')),
    );
  }

  Future<void> _cancelOrder() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelOrderDialog(),
    );
    if (reason == null || !mounted) return;

    final updated = _order.copyWith(
      status: 'Cancelled',
      statusValue: OrderStatus.cancelled,
      cancelReason: reason,
    );
    final success = await widget.onOrderUpdated(updated);
    if (!success || !mounted) return;
    setState(() => _order = updated);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Order cancelled.')));
  }

  Future<RiderCode?> _selectRider() {
    if (Firebase.apps.isEmpty || _order.stationId.isEmpty) {
      return Future.value(null);
    }
    final service = RiderCodeService();
    return showDialog<RiderCode>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign a rider'),
        content: SizedBox(
          width: 360,
          child: StreamBuilder<List<RiderCode>>(
            stream: service.watchForStation(_order.stationId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Unable to load riders. Please try again later.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final riders = snapshot.data!
                  .where((rider) => rider.used && rider.usedBy.isNotEmpty)
                  .toList();
              if (riders.isEmpty) {
                return const Text(
                  'No registered riders are available. Invite a rider before assigning deliveries.',
                );
              }
              return ListView(
                shrinkWrap: true,
                children: [
                  for (final rider in riders)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(LucideIcons.bike),
                      ),
                      title: Text(rider.riderName),
                      onTap: () => Navigator.of(context).pop(rider),
                    ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class _CancelOrderDialog extends StatefulWidget {
  const _CancelOrderDialog();

  @override
  State<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<_CancelOrderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cancel order?'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _reasonController,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for cancellation',
            hintText: 'Tell the customer why the order is being cancelled',
          ),
          validator: (value) => (value?.trim().isNotEmpty ?? false)
              ? null
              : 'Enter a cancellation reason',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Keep order'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_reasonController.text.trim());
          },
          child: const Text('Confirm cancellation'),
        ),
      ],
    );
  }
}

class _OwnerOrderFeedbackCard extends StatelessWidget {
  const _OwnerOrderFeedbackCard({required this.stream});

  final Stream<OrderFeedback?> stream;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      child: StreamBuilder<OrderFeedback?>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Unable to load customer feedback.',
              style: TextStyle(color: AppColors.textSecondary),
            );
          }
          if (!snapshot.hasData) {
            return const Text(
              'Loading customer feedback…',
              style: TextStyle(color: AppColors.textSecondary),
            );
          }
          final feedback = snapshot.data;
          if (feedback == null) {
            return const Text(
              'No customer feedback submitted yet.',
              style: TextStyle(color: AppColors.textSecondary),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customer feedback',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var value = 1; value <= 5; value++)
                    Icon(
                      LucideIcons.star,
                      size: 18,
                      color: value <= feedback.rating
                          ? AppColors.softYellow
                          : AppColors.textSecondary,
                      fill: value <= feedback.rating ? 1 : 0,
                    ),
                ],
              ),
              if (feedback.comment.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(feedback.comment),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _OwnerInfoCard extends StatelessWidget {
  const _OwnerInfoCard({
    required this.title,
    required this.icon,
    required this.lines,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final List<String> lines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      line,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
