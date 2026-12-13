import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../core/support_contact.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/rider_models.dart';
import '../widgets/rider_widgets.dart';
import 'rider_delivery_detail_widgets.dart';
class RiderDeliveryDetailsScreen extends StatefulWidget {
  const RiderDeliveryDetailsScreen({
    super.key,
    required this.delivery,
    required this.onDeliveryUpdated,
  });

  final RiderDelivery delivery;
  final Future<bool> Function(
    RiderDelivery, {
    bool? collectedCash,
  }) onDeliveryUpdated;

  @override
  State<RiderDeliveryDetailsScreen> createState() =>
      _RiderDeliveryDetailsScreenState();
}

class _RiderDeliveryDetailsScreenState
    extends State<RiderDeliveryDetailsScreen> {
  late RiderDelivery _delivery;

  @override
  void initState() {
    super.initState();
    _delivery = widget.delivery;
  }

  @override
  Widget build(BuildContext context) {
    final nextStatus = switch (_delivery.status) {
      'Assigned' => 'On the way',
      'On the way' => 'Delivered',
      _ => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            RiderPageHeader(
              title: 'Delivery details',
              subtitle: _delivery.number,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
                children: [
                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            LucideIcons.navigation,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Next stop',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _delivery.address,
                                style: const TextStyle(
                                  color: AppColors.darkBlue,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Open navigation',
                          onPressed: () => ScaffoldMessenger.of(context)
                              .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Map navigation will be available when maps are connected.',
                                  ),
                                ),
                              ),
                          icon: const Icon(
                            LucideIcons.navigation,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  CustomerCard(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Current status',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(status: _delivery.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  RiderInfoCard(
                    icon: LucideIcons.store,
                    title: 'Pickup station',
                    primary: _delivery.station,
                    secondary: 'Ready for rider pickup',
                    actionLabel: 'Contact station',
                    onAction: null,
                  ),
                  const SizedBox(height: 12),
                  RiderInfoCard(
                    icon: LucideIcons.userRound,
                    title: 'Customer',
                    primary: _delivery.customer,
                    secondary: _delivery.phone.isEmpty
                        ? _delivery.address
                        : '${_delivery.phone} · ${_delivery.address}',
                    actionLabel: 'Contact customer',
                    onAction: _delivery.phone.isEmpty
                        ? null
                        : () => showPhoneContactDialog(
                            context,
                            title: 'Contact customer',
                            phoneNumber: _delivery.phone,
                          ),
                  ),
                  const SizedBox(height: 12),
                  CustomerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Order information',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        RiderDetailRow(label: 'Items', value: _delivery.items),
                        const SizedBox(height: 9),
                        RiderDetailRow(
                          label: 'Cash to collect',
                          value: _delivery.paymentStatus == PaymentStatus.paid
                              ? 'Already paid'
                              : _delivery.paymentKind == PaymentKind.onDelivery
                              ? '₱${_delivery.total.toStringAsFixed(0)}'
                              : 'No cash collection',
                        ),
                        const SizedBox(height: 9),
                        RiderDetailRow(
                          label: 'Delivery ETA',
                          value: _delivery.eta,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Delivery checklist',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        const RiderChecklistRow(
                          icon: LucideIcons.package,
                          label: 'Confirm the correct water containers',
                        ),
                        const SizedBox(height: 8),
                        const RiderChecklistRow(
                          icon: LucideIcons.coins,
                          label: 'Collect the correct payment',
                        ),
                        const SizedBox(height: 8),
                        const RiderChecklistRow(
                          icon: LucideIcons.shieldCheck,
                          label: 'Hand over the order safely',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (nextStatus != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ElevatedButton(
                  onPressed: _advanceDelivery,
                  child: Text(
                    nextStatus == 'On the way'
                        ? 'Start delivery'
                        : 'Complete delivery',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _advanceDelivery() async {
    final nextStatus = switch (_delivery.status) {
      'Assigned' => 'On the way',
      'On the way' => 'Delivered',
      _ => null,
    };
    if (nextStatus == null) return;

    bool? collectedCash;
    if (nextStatus == 'Delivered' &&
        _delivery.paymentKind == PaymentKind.onDelivery &&
        _delivery.paymentStatus != PaymentStatus.paid) {
      collectedCash = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cash collection'),
          content: Text(
            'Did you collect ₱${_delivery.total.toStringAsFixed(0)} '
            'from ${_delivery.customer}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not collected'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cash collected'),
            ),
          ],
        ),
      );
      if (collectedCash == null || !mounted) return;
    }

    final updated = _delivery.copyWith(
      status: nextStatus,
      paymentStatus: collectedCash == true ? PaymentStatus.paid : null,
    );
    final success = await widget.onDeliveryUpdated(
      updated,
      collectedCash: collectedCash,
    );
    if (!success || !mounted) return;
    setState(() => _delivery = updated);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Status updated: $nextStatus')));
  }
}
