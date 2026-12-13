import 'package:flutter/material.dart';

import '../../../../model/plan.dart';

class AdminPlanFormDialog extends StatefulWidget {
  const AdminPlanFormDialog({super.key, this.plan});

  final Plan? plan;

  @override
  State<AdminPlanFormDialog> createState() => _AdminPlanFormDialogState();
}

class _AdminPlanFormDialogState extends State<AdminPlanFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.plan?.name ?? '',
  );
  late final TextEditingController _tier = TextEditingController(
    text: widget.plan?.tier ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.plan?.price.toStringAsFixed(0) ?? '',
  );
  late final TextEditingController _duration = TextEditingController(
    text: '${widget.plan?.durationDays ?? 30}',
  );
  late final TextEditingController _orderLimit = TextEditingController(
    text: '${widget.plan?.orderLimit ?? 0}',
  );
  late final TextEditingController _riderLimit = TextEditingController(
    text: '${widget.plan?.riderLimit ?? 0}',
  );
  late final TextEditingController _features = TextEditingController(
    text: widget.plan?.features.join('\n') ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    _tier.dispose();
    _price.dispose();
    _duration.dispose();
    _orderLimit.dispose();
    _riderLimit.dispose();
    _features.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.plan == null ? 'Add plan' : 'Edit plan'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_name, 'Plan name'),
              _field(_tier, 'Tier (optional)'),
              _field(_price, 'Price', decimal: true, mustBePositive: true),
              _field(
                _duration,
                'Duration (days)',
                integer: true,
                mustBePositive: true,
              ),
              _field(
                _orderLimit,
                'Order limit',
                integer: true,
                helperText: '0 = unlimited',
              ),
              _field(
                _riderLimit,
                'Rider limit',
                integer: true,
                helperText: '0 = unlimited',
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _features,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Features (one per line)',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save plan'),
              ),
            ),
            SizedBox(
              height: 44,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool integer = false,
    bool decimal = false,
    bool mustBePositive = false,
    String? helperText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: integer || decimal
            ? TextInputType.numberWithOptions(decimal: decimal)
            : TextInputType.text,
        decoration: InputDecoration(labelText: label, helperText: helperText),
        validator: (value) {
          if (!integer && !decimal) {
            return (value?.trim().isNotEmpty ?? false)
                ? null
                : 'This field is required';
          }
          final number = decimal
              ? double.tryParse(value ?? '')
              : int.tryParse(value ?? '')?.toDouble();
          if (number == null || number < 0 || (mustBePositive && number == 0)) {
            return 'Enter a valid value';
          }
          return null;
        },
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      Plan(
        id: widget.plan?.id ?? '',
        name: _name.text.trim(),
        tier: _tier.text.trim(),
        price: double.parse(_price.text.trim()),
        durationDays: int.parse(_duration.text.trim()),
        orderLimit: int.parse(_orderLimit.text.trim()),
        riderLimit: int.parse(_riderLimit.text.trim()),
        features: _features.text
            .split('\n')
            .map((feature) => feature.trim())
            .where((feature) => feature.isNotEmpty)
            .toList(),
        isActive: widget.plan?.isActive ?? true,
        sortOrder: widget.plan?.sortOrder ?? 0,
      ),
    );
  }
}
