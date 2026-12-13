import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../model/payment_method.dart';
import '../../../../model/station.dart' as backend_station;
import '../../../../services/payment_method_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/owner_widgets.dart';
import 'owner_payment_method_form_dialog.dart';

class OwnerPaymentMethodsScreen extends StatefulWidget {
  const OwnerPaymentMethodsScreen({super.key, this.station});

  final backend_station.Station? station;

  @override
  State<OwnerPaymentMethodsScreen> createState() =>
      _OwnerPaymentMethodsScreenState();
}

class _OwnerPaymentMethodsScreenState extends State<OwnerPaymentMethodsScreen> {
  late final PaymentMethodService _service = PaymentMethodService(
    stationId: widget.station?.id,
  );

  bool get _isLive =>
      Firebase.apps.isNotEmpty && (widget.station?.id.isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Customer payment methods',
              subtitle: 'Options customers can choose at checkout',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: !_isLive
                  ? _message('Sign in to a station account to manage payment methods.')
                  : StreamBuilder<List<PaymentMethod>>(
                      stream: _service.watchAll(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _message(
                            'Unable to load payment methods. Check your connection and permissions.',
                          );
                        }
                        if (!snapshot.hasData) {
                          return _message('Loading payment methods…', loading: true);
                        }
                        return _buildMethods(snapshot.data!);
                      },
                    )
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton.icon(
                onPressed: _isLive ? _editMethod : null,
                icon: const Icon(LucideIcons.plus),
                label: const Text('Add payment method'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethods(List<PaymentMethod> methods) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        const CustomerCard(
          child: Text(
            'These options are shown to customers during checkout. They are separate from the payment methods used for your H2Go subscription.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
        ),
        const SizedBox(height: 18),
        if (methods.isEmpty)
          const CustomerCard(
            child: Text(
              'No payment methods yet. Add an option so customers know how to pay.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
          )
        else
          for (final method in methods) ...[
            _methodCard(method),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _methodCard(PaymentMethod method) {
    return CustomerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                method.kind == PaymentKind.onDelivery
                    ? LucideIcons.coins
                    : LucideIcons.wallet,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  method.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    _editMethod(method);
                  } else if (action == 'delete') {
                    _deleteMethod(method);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit method')),
                  PopupMenuItem(value: 'delete', child: Text('Delete method')),
                ],
              ),
            ],
          ),
          Text(
            PaymentKind.label(method.kind),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if (method.accountName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Account name: ${method.accountName}'),
          ],
          if (method.accountNumber.isNotEmpty)
            Text('Account number: ${method.accountNumber}'),
          if (method.instructions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              method.instructions,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (method.qrUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            Image.network(
              method.qrUrl,
              height: 120,
              errorBuilder: (_, _, _) =>
                  const Text('Payment QR code could not be loaded.'),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(method.isActive ? 'Active' : 'Inactive'),
            subtitle: const Text('Active methods appear at customer checkout'),
            value: method.isActive,
            onChanged: (value) => _setActive(method, value),
          ),
        ],
      ),
    );
  }

  Widget _message(String message, {bool loading = false}) {
    return Center(
      child: loading
          ? const CircularProgressIndicator()
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message, textAlign: TextAlign.center),
            ),
    );
  }

  Future<void> _editMethod([PaymentMethod? method]) async {
    final updated = await showDialog<PaymentMethod>(
      context: context,
      builder: (_) => OwnerPaymentMethodFormDialog(method: method),
    );
    if (updated == null || !mounted) return;

    final success = await _service.saveMethod(updated);
    if (!mounted) return;
    _showResult(
      success,
      _service.errorMessage ?? 'Unable to save this payment method.',
      'Payment method saved.',
    );
  }

  Future<void> _setActive(PaymentMethod method, bool isActive) async {
    final success = await _service.setActive(method.id, isActive);
    if (!mounted) return;
    _showResult(
      success,
      _service.errorMessage ?? 'Unable to update this payment method.',
      isActive ? 'Payment method activated.' : 'Payment method deactivated.',
    );
  }

  Future<void> _deleteMethod(PaymentMethod method) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete payment method?'),
        content: Text('Delete "${method.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await _service.deleteMethod(method.id);
    if (!mounted) return;
    _showResult(
      success,
      _service.errorMessage ?? 'Unable to delete this payment method.',
      'Payment method deleted.',
    );
  }

  void _showResult(bool success, String error, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success ? message : error)),
    );
  }
}
