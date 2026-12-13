import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';
class AdminSubscriptionRequestDetailsScreen extends StatefulWidget {
  const AdminSubscriptionRequestDetailsScreen({
    super.key,
    required this.request,
    required this.onRequestUpdated,
  });

  final SubscriptionRequest request;
  final Future<bool> Function(SubscriptionRequest) onRequestUpdated;

  @override
  State<AdminSubscriptionRequestDetailsScreen> createState() =>
      _AdminSubscriptionRequestDetailsScreenState();
}

class _AdminSubscriptionRequestDetailsScreenState
    extends State<AdminSubscriptionRequestDetailsScreen> {
  late SubscriptionRequest _request;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
  }

  @override
  Widget build(BuildContext context) {
    final isPending = _request.status == 'Pending';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'Request details',
              subtitle: _request.id,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  AdminCard(
                    child: Row(
                      children: [
                        Container(
                          width: 55,
                          height: 55,
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            LucideIcons.store,
                            color: AppColors.primary,
                            size: 27,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _request.station,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Submitted ${_request.submittedAt}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  AdminDetailCard(
                    title: 'Business owner',
                    rows: [
                      ('Owner name', _request.owner),
                      ('Station', _request.station),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminDetailCard(
                    title: 'Subscription',
                    rows: [
                      ('Requested plan', _request.plan),
                      ('Monthly fee', '₱${_request.amount.toStringAsFixed(0)}'),
                      ('Request status', _request.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_request.source != null) ...[
                    AdminDetailCard(
                      title: 'Payment evidence',
                      rows: [
                        ('Payment method', _request.source!.methodName),
                        ('Reference number', _request.source!.referenceNo),
                      ],
                    ),
                    if (_request.source!.receiptUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AdminCard(
                        child: Image.network(
                          _request.source!.receiptUrl,
                          height: 200,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Text(
                            'Payment receipt could not be loaded.',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const AdminCard(
                      child: Text(
                        'Approving activates the station for the selected plan and billing period. Verify the payment evidence before approving.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.45,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ] else
                    const AdminCard(
                      child: Text(
                        'Payment evidence is not attached to this request. Verify the request with the station before approving it.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.45,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isPending)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateStatus('Rejected'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _request.source == null
                            ? null
                            : () => _updateStatus('Approved'),
                        child: const Text('Approve'),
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

  Future<void> _updateStatus(String status) async {
    final updated = _request.copyWith(status: status);
    final success = await widget.onRequestUpdated(updated);
    if (!success || !mounted) return;
    setState(() => _request = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Request ${status.toLowerCase()}')));
  }
}

