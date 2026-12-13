import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/payment_method.dart';
import '../../../../services/payment_method_service.dart';
import '../../../../theme/app_colors.dart';
import '../widgets/admin_widgets.dart';
import 'admin_catalog_widgets.dart';
import 'admin_payment_method_form_dialog.dart';

class AdminPaymentMethodsTab extends StatefulWidget {
  const AdminPaymentMethodsTab({super.key});

  @override
  State<AdminPaymentMethodsTab> createState() => _AdminPaymentMethodsTabState();
}

class _AdminPaymentMethodsTabState extends State<AdminPaymentMethodsTab> {
  late final PaymentMethodService _service = PaymentMethodService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PaymentMethod>>(
      stream: _service.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminCatalogMessage(
            message: 'Unable to load payment methods.',
          );
        }
        if (!snapshot.hasData) {
          return const AdminCatalogMessage(loading: true);
        }
        final methods = snapshot.data!;
        return Scaffold(
          body: methods.isEmpty
              ? const AdminCatalogMessage(
                  message: 'No payment methods configured. Owners need one to submit subscription requests.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                  itemCount: methods.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final method = methods[index];
                    return AdminCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.wallet,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  method.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _editMethod(context, method);
                                  } else if (action == 'delete') {
                                    _deleteMethod(context, method);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit method'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete method'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (method.accountName.isNotEmpty)
                            Text('Account name: ${method.accountName}'),
                          if (method.accountNumber.isNotEmpty)
                            Text('Account number: ${method.accountNumber}'),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              method.isActive ? 'Active' : 'Inactive',
                            ),
                            value: method.isActive,
                            onChanged: (value) =>
                                _setMethodActive(context, method, value),
                          ),
                          if (method.qrUrl.isNotEmpty)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Image.network(
                                method.qrUrl,
                                height: 110,
                                errorBuilder: (_, _, _) => const Text(
                                  'Payment QR code could not be loaded.',
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editMethod(context),
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add method'),
          ),
        );
      },
    );
  }

  Future<void> _editMethod(
    BuildContext context, [
    PaymentMethod? method,
  ]) async {
    final updated = await showDialog<PaymentMethod>(
      context: context,
      builder: (_) => AdminPaymentMethodFormDialog(method: method),
    );
    if (updated == null || !context.mounted) return;
    final success = await _service.saveMethod(updated);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to save this payment method.',
      'Payment method saved.',
    );
  }

  Future<void> _setMethodActive(
    BuildContext context,
    PaymentMethod method,
    bool isActive,
  ) async {
    final success = await _service.setActive(method.id, isActive);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to update this payment method.',
      isActive ? 'Payment method activated.' : 'Payment method deactivated.',
    );
  }

  Future<void> _deleteMethod(BuildContext context, PaymentMethod method) async {
    final confirmed = await confirmCatalogDelete(context, method.name);
    if (!confirmed || !context.mounted) return;
    final success = await _service.deleteMethod(method.id);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to delete this payment method.',
      'Payment method deleted.',
    );
  }
}
