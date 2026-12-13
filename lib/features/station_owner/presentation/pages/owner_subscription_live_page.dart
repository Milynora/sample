import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/payment_method.dart' as backend_method;
import '../../../../model/plan.dart' as backend_plan;
import '../../../../model/station.dart' as backend_station;
import '../../../../model/subscription_request.dart' as backend_request;
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/owner_widgets.dart';
import 'owner_plan_card.dart';

class OwnerSubscriptionLivePage extends StatelessWidget {
  const OwnerSubscriptionLivePage({
    super.key,
    required this.station,
    required this.plans,
    required this.methods,
    required this.requests,
    required this.selectedPlan,
    required this.selectedMethod,
    required this.referenceController,
    required this.receiptUrl,
    required this.isUploading,
    required this.isSubmitting,
    required this.onPlanSelected,
    required this.onPaymentMethodSelected,
    required this.onReferenceChanged,
    required this.onUploadReceipt,
    required this.onSubmit,
  });

  final backend_station.Station station;
  final List<backend_plan.Plan> plans;
  final List<backend_method.PaymentMethod> methods;
  final List<backend_request.SubscriptionRequest> requests;
  final backend_plan.Plan? selectedPlan;
  final backend_method.PaymentMethod? selectedMethod;
  final TextEditingController referenceController;
  final String receiptUrl;
  final bool isUploading;
  final bool isSubmitting;
  final ValueChanged<String> onPlanSelected;
  final ValueChanged<String> onPaymentMethodSelected;
  final VoidCallback onReferenceChanged;
  final VoidCallback onUploadReceipt;
  final VoidCallback onSubmit;
  
  @override
  Widget build(BuildContext context) {
    final paymentMethod = selectedMethod;
    final pendingRequest = requests.any(
      (request) => request.status == 'pending',
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Subscription plan',
              subtitle: 'Manage your station membership',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  CustomerCard(
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.award,
                          color: AppColors.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                station.planName.isEmpty
                                    ? 'No active plan'
                                    : station.planName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                station.validUntil == null
                                    ? 'Subscription not active'
                                    : 'Valid until ${_dateLabel(station.validUntil!)}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pendingRequest) ...[
                    const SizedBox(height: 12),
                    const CustomerCard(
                      child: Text(
                        'A subscription request is already awaiting review. You can submit another after it is reviewed.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    'Available plans',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (plans.isEmpty)
                    const CustomerCard(
                      child: Text(
                        'There are no active plans right now. Please contact support.',
                      ),
                    ),
                  for (final plan in plans) ...[
                    OwnerPlanCard(
                      name: plan.name,
                      price: formatPeso(plan.price),
                      description: plan.tier.isEmpty
                          ? plan.periodLabel
                          : plan.tier,
                      features: plan.highlights,
                      selected: selectedPlan?.id == plan.id,
                      onTap: () => onPlanSelected(plan.id),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Payment',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (methods.isEmpty)
                    const CustomerCard(
                      child: Text(
                        'No payment methods are currently available. Contact support before requesting a subscription.',
                      ),
                    ),
                  if (methods.isNotEmpty)
                    RadioGroup<String>(
                      groupValue: paymentMethod?.id,
                      onChanged: (id) {
                        if (id != null) onPaymentMethodSelected(id);
                      },
                      child: Column(
                        children: [
                          for (final method in methods)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: CustomerCard(
                                onTap: () => onPaymentMethodSelected(method.id),
                                child: Row(
                                  children: [
                                    Radio<String>(value: method.id),
                                    Expanded(
                                      child: Text(
                                        method.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (paymentMethod != null) ...[
                    CustomerCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (paymentMethod.accountName.isNotEmpty)
                            Text('Account name: ${paymentMethod.accountName}'),
                          if (paymentMethod.accountNumber.isNotEmpty)
                            Text(
                              'Account number: ${paymentMethod.accountNumber}',
                            ),
                          if (paymentMethod.instructions.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                paymentMethod.instructions,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          if (paymentMethod.qrUrl.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: Image.network(
                                paymentMethod.qrUrl,
                                height: 150,
                                errorBuilder: (_, _, _) => const Text(
                                  'Payment QR code could not be loaded.',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: referenceController,
                      onChanged: (_) => onReferenceChanged(),
                      decoration: const InputDecoration(
                        labelText: 'Payment reference number',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: isUploading ? null : onUploadReceipt,
                      icon: isUploading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.receiptText),
                      label: Text(
                        isUploading
                            ? 'Uploading receipt…'
                            : receiptUrl.isEmpty
                            ? 'Upload payment receipt'
                            : 'Receipt uploaded',
                      ),
                    ),
                  ],
                  if (requests.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Recent requests',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    for (final request in requests.take(3))
                      CustomerCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${request.planName} · ${_dateLabel(request.createdAt ?? DateTime.now())}',
                              ),
                            ),
                            StatusBadge(
                              status:
                                  request.status[0].toUpperCase() +
                                  request.status.substring(1),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                onPressed:
                    selectedPlan == null ||
                        selectedMethod == null ||
                        pendingRequest ||
                        referenceController.text.trim().isEmpty ||
                        receiptUrl.isEmpty ||
                        isSubmitting
                    ? null
                    : () => onSubmit(),
                child: Text(
                  isSubmitting
                      ? 'Submitting…'
                      : 'Request ${selectedPlan?.name ?? 'subscription'} review',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime date) => '${date.month}/${date.day}/${date.year}';
}
