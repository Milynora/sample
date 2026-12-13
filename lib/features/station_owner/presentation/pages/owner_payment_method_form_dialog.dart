import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants.dart';
import '../../../../model/payment_method.dart';
import '../../../../services/cloudinary_service.dart';

class OwnerPaymentMethodFormDialog extends StatefulWidget {
  const OwnerPaymentMethodFormDialog({super.key, this.method});

  final PaymentMethod? method;

  @override
  State<OwnerPaymentMethodFormDialog> createState() =>
      _OwnerPaymentMethodFormDialogState();
}

class _OwnerPaymentMethodFormDialogState
    extends State<OwnerPaymentMethodFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final _cloudinaryService = CloudinaryService();
  late final TextEditingController _name = TextEditingController(
    text: widget.method?.name ?? '',
  );
  late final TextEditingController _accountName = TextEditingController(
    text: widget.method?.accountName ?? '',
  );
  late final TextEditingController _accountNumber = TextEditingController(
    text: widget.method?.accountNumber ?? '',
  );
  late final TextEditingController _instructions = TextEditingController(
    text: widget.method?.instructions ?? '',
  );
  late String _kind;
  late String _qrUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.method?.kind ?? PaymentKind.online;
    _qrUrl = widget.method?.qrUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _accountName.dispose();
    _accountNumber.dispose();
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.method == null
            ? 'Add customer payment method'
            : 'Edit customer payment method',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Method name'),
                  validator: (value) => (value?.trim().isNotEmpty ?? false)
                      ? null
                      : 'Enter a payment method name',
                ),
                const SizedBox(height: 12),
                RadioGroup<String>(
                  groupValue: _kind,
                  onChanged: (value) {
                    if (value != null) setState(() => _kind = value);
                  },
                  child: const Column(
                    children: [
                      RadioListTile<String>(
                        value: PaymentKind.online,
                        title: Text('Online payment (QR / transfer)'),
                        contentPadding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      RadioListTile<String>(
                        value: PaymentKind.onDelivery,
                        title: Text('Cash on delivery'),
                        contentPadding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                if (_kind == PaymentKind.online) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _accountName,
                    decoration: const InputDecoration(
                      labelText: 'Account name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _accountNumber,
                    decoration: const InputDecoration(
                      labelText: 'Account number',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _instructions,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Instructions',
                    hintText: _kind == PaymentKind.online
                        ? 'Add payment steps or a note for customers'
                        : 'Optional note for customers',
                  ),
                ),
                if (_kind == PaymentKind.online) ...[
                  const SizedBox(height: 12),
                  if (_qrUrl.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Image.network(
                        _qrUrl,
                        height: 120,
                        errorBuilder: (_, _, _) =>
                            const Text('Payment QR code could not be loaded.'),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isUploading ? null : _pickQr,
                          icon: _isUploading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(LucideIcons.qrCode),
                          label: Text(
                            _isUploading
                                ? 'Uploading QR…'
                                : _qrUrl.isEmpty
                                ? 'Upload QR code'
                                : 'Change QR code',
                          ),
                        ),
                      ),
                      if (_qrUrl.isNotEmpty)
                        IconButton(
                          tooltip: 'Remove QR code',
                          onPressed: () => setState(() => _qrUrl = ''),
                          icon: const Icon(LucideIcons.trash2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'For online payments, provide an account number, QR code, or instructions.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isUploading ? null : _save,
          child: const Text('Save method'),
        ),
      ],
    );
  }

  Future<void> _pickQr() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await _cloudinaryService.uploadImage(
        image.path,
        folder: 'h2go/payment-methods',
      );
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (url == null) {
        _showMessage(
          _cloudinaryService.errorMessage ?? 'Unable to upload the QR code.',
        );
        return;
      }
      setState(() => _qrUrl = url);
    } on Exception {
      if (!mounted) return;
      setState(() => _isUploading = false);
      _showMessage('Could not open the photo picker.');
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_kind == PaymentKind.online &&
        _accountNumber.text.trim().isEmpty &&
        _instructions.text.trim().isEmpty &&
        _qrUrl.isEmpty) {
      _showMessage(
        'Add an account number, QR code, or payment instructions.',
      );
      return;
    }
    Navigator.of(context).pop(
      PaymentMethod(
        id: widget.method?.id ?? '',
        name: _name.text.trim(),
        accountName: _accountName.text.trim(),
        accountNumber: _accountNumber.text.trim(),
        instructions: _instructions.text.trim(),
        qrUrl: _qrUrl,
        kind: _kind,
        isActive: widget.method?.isActive ?? true,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
