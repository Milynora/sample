import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants.dart';
import '../../../../model/payment_method.dart' as backend_method;
import '../../../../theme/app_colors.dart';
import '../widgets/customer_widgets.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({
    super.key,
    required this.initialMethod,
    this.paymentMethods,
  });

  final String initialMethod;
  final List<backend_method.PaymentMethod>? paymentMethods;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialMethod;
    final methods = widget.paymentMethods;
    if (methods != null &&
        methods.isNotEmpty &&
        !methods.any((method) => method.name == _selected)) {
      _selected = methods.first.name;
    }
  }

  @override
  Widget build(BuildContext context) {
    final methods = widget.paymentMethods;
    final methodNames = methods?.map((method) => method.name).toList() ?? [];
    final methodsByName = {
      for (final method in methods ?? <backend_method.PaymentMethod>[])
        method.name: method,
    };
    final selectedBackendMethod = methodsByName[_selected];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Payment method',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const Text(
                    'Choose how you’d like to pay.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  RadioGroup<String>(
                    groupValue: _selected,
                    onChanged: (value) {
                      if (value != null) setState(() => _selected = value);
                    },
                    child: Column(
                      children: methodNames
                          .map(
                            (method) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: CustomerCard(
                                onTap: () => setState(() => _selected = method),
                                child: Row(
                                  children: [
                                    Icon(
                                      methodsByName[method]?.kind ==
                                                  PaymentKind.online ||
                                              method == 'GCash'
                                          ? LucideIcons.wallet
                                          : LucideIcons.coins,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        method,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Radio<String>(value: method),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  if (selectedBackendMethod != null) ...[
                    CustomerCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedBackendMethod.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (selectedBackendMethod.accountName.isNotEmpty)
                            Text(
                              'Account name: ${selectedBackendMethod.accountName}',
                            ),
                          if (selectedBackendMethod.accountNumber.isNotEmpty)
                            Text(
                              'Account number: ${selectedBackendMethod.accountNumber}',
                            ),
                          if (selectedBackendMethod.instructions.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                selectedBackendMethod.instructions,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          if (selectedBackendMethod.qrUrl.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: Image.network(
                                selectedBackendMethod.qrUrl,
                                height: 160,
                                errorBuilder: (_, _, _) => const Text(
                                  'Payment QR code could not be loaded.',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ] else if (methodNames.isEmpty)
                    const CustomerCard(
                      child: Text(
                        'Payment methods are configured by your station and can be selected at checkout.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                onPressed: methodNames.isEmpty
                    ? null
                    : () => Navigator.of(
                        context,
                      ).pop(selectedBackendMethod ?? _selected),
                child: const Text('Save payment method'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

