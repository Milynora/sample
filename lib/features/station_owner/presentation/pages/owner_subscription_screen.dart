import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../model/app_user.dart';
import '../../../../model/payment_method.dart' as backend_method;
import '../../../../model/plan.dart' as backend_plan;
import '../../../../model/station.dart' as backend_station;
import '../../../../model/subscription_request.dart' as backend_request;
import '../../../../services/cloudinary_service.dart';
import '../../../../services/payment_method_service.dart';
import '../../../../services/plan_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../../theme/app_colors.dart';
import '../widgets/owner_widgets.dart';
import 'owner_subscription_live_page.dart';

class OwnerSubscriptionScreen extends StatefulWidget {
  const OwnerSubscriptionScreen({super.key, this.user, this.station});

  final AppUser? user;
  final backend_station.Station? station;

  @override
  State<OwnerSubscriptionScreen> createState() =>
      _OwnerSubscriptionScreenState();
}

class _OwnerSubscriptionScreenState extends State<OwnerSubscriptionScreen> {
  String _selectedPlan = 'Premium';
  String? _selectedPaymentMethodId;
  final _referenceController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _cloudinaryService = CloudinaryService();
  late final PlanService _planService = PlanService();
  late final PaymentMethodService _paymentMethodService =
      PaymentMethodService();
  late final SubscriptionService _subscriptionService = SubscriptionService();
  bool _isUploading = false;
  bool _isSubmitting = false;
  String _receiptUrl = '';

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isNotEmpty &&
        widget.user != null &&
        widget.station != null) {
      return _buildLiveSubscription();
    }
    return _liveMessage(
      'Station subscription details are unavailable. Sign in with an active owner account.',
    );
  }

  Widget _buildLiveSubscription() {
    return StreamBuilder<List<backend_plan.Plan>>(
      stream: _planService.watchActive(),
      builder: (context, planSnapshot) {
        if (planSnapshot.hasError) {
          return _liveMessage('Unable to load subscription plans.');
        }
        if (!planSnapshot.hasData) {
          return _liveMessage('Loading subscription plans…', loading: true);
        }
        final plans = planSnapshot.data!;
        return StreamBuilder<List<backend_method.PaymentMethod>>(
          stream: _paymentMethodService.watchActive(),
          builder: (context, methodSnapshot) {
            if (methodSnapshot.hasError) {
              return _liveMessage('Unable to load payment instructions.');
            }
            if (!methodSnapshot.hasData) {
              return _liveMessage(
                'Loading payment instructions…',
                loading: true,
              );
            }
            final methods = methodSnapshot.data!;
            backend_plan.Plan? selectedPlan;
            for (final plan in plans) {
              if (plan.id == _selectedPlan) {
                selectedPlan = plan;
                break;
              }
            }
            selectedPlan ??= plans.isEmpty ? null : plans.first;
            backend_method.PaymentMethod? selectedMethod;
            for (final method in methods) {
              if (method.id == _selectedPaymentMethodId) {
                selectedMethod = method;
                break;
              }
            }
            selectedMethod ??= methods.isEmpty ? null : methods.first;
            return StreamBuilder<List<backend_request.SubscriptionRequest>>(
              stream: _subscriptionService.watchForOwner(widget.user!.uid),
              builder: (context, requestSnapshot) {
                if (requestSnapshot.hasError) {
                  return _liveMessage('Unable to load subscription requests.');
                }
                if (!requestSnapshot.hasData) {
                  return _liveMessage(
                    'Loading subscription history…',
                    loading: true,
                  );
                }
                final currentPlan = selectedPlan;
                final currentMethod = selectedMethod;
                return OwnerSubscriptionLivePage(
                  station: widget.station!,
                  plans: plans,
                  methods: methods,
                  requests: requestSnapshot.data!,
                  selectedPlan: selectedPlan,
                  selectedMethod: selectedMethod,
                  referenceController: _referenceController,
                  receiptUrl: _receiptUrl,
                  isUploading: _isUploading,
                  isSubmitting: _isSubmitting,
                  onPlanSelected: (planId) =>
                      setState(() => _selectedPlan = planId),
                  onPaymentMethodSelected: (methodId) =>
                      setState(() => _selectedPaymentMethodId = methodId),
                  onReferenceChanged: () => setState(() {}),
                  onUploadReceipt: _pickReceipt,
                  onSubmit: () {
                    if (currentPlan != null && currentMethod != null) {
                      _submitRequest(currentPlan, currentMethod);
                    }
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _liveMessage(String message, {bool loading = false}) {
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
              child: Center(
                child: loading
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickReceipt() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
      );
      if (image == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await _cloudinaryService.uploadImage(
        image.path,
        folder: 'h2go/subscriptions',
      );
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (url == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _cloudinaryService.errorMessage ??
                  'Unable to upload the receipt.',
            ),
          ),
        );
        return;
      }
      setState(() => _receiptUrl = url);
    } on Exception {
      if (!mounted) return;
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker.')),
      );
    }
  }

  Future<void> _submitRequest(
    backend_plan.Plan plan,
    backend_method.PaymentMethod method,
  ) async {
    final station = widget.station!;
    final user = widget.user!;
    setState(() => _isSubmitting = true);
    final success = await _subscriptionService.submit(
      backend_request.SubscriptionRequest(
        stationId: station.id,
        stationName: station.name,
        ownerId: user.uid,
        ownerName: user.name,
        planId: plan.id,
        planName: plan.name,
        price: plan.price,
        durationDays: plan.durationDays,
        orderLimit: plan.orderLimit,
        riderLimit: plan.riderLimit,
        methodName: method.name,
        referenceNo: _referenceController.text.trim(),
        receiptUrl: _receiptUrl,
      ),
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _subscriptionService.errorMessage ??
                'Unable to submit the subscription request.',
          ),
        ),
      );
      return;
    }
    _referenceController.clear();
    setState(() => _receiptUrl = '');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subscription request sent for review.')),
    );
  }
}
