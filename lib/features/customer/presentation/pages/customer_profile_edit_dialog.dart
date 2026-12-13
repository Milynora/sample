import 'package:flutter/material.dart';

import '../../../../model/app_user.dart';

class CustomerProfileFormValue {
  const CustomerProfileFormValue({
    required this.name,
    required this.phone,
    required this.address,
    required this.landmark,
  });

  final String name;
  final String phone;
  final String address;
  final String landmark;
}

class CustomerProfileEditDialog extends StatefulWidget {
  const CustomerProfileEditDialog({super.key, required this.user});

  final AppUser user;

  @override
  State<CustomerProfileEditDialog> createState() =>
      _CustomerProfileEditDialogState();
}

class _CustomerProfileEditDialogState extends State<CustomerProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.user.name,
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.user.phone ?? '',
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.user.address ?? '',
  );
  late final TextEditingController _landmark = TextEditingController(
    text: widget.user.landmark ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _landmark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Edit profile'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Delivery address',
                  ),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _landmark,
                  decoration: const InputDecoration(
                    labelText: 'Landmark or delivery notes',
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(
              CustomerProfileFormValue(
                name: _name.text.trim(),
                phone: _phone.text.trim(),
                address: _address.text.trim(),
                landmark: _landmark.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  String? _requiredValidator(String? value) =>
      (value?.trim().isNotEmpty ?? false) ? null : 'This field is required';
}
