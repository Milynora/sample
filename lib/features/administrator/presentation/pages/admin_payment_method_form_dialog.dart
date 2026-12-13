import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants.dart';
import '../../../../model/payment_method.dart';
import '../../../../services/cloudinary_service.dart';
import 'admin_catalog_widgets.dart';

class AdminPaymentMethodFormDialog extends StatefulWidget {
  const AdminPaymentMethodFormDialog({super.key, this.method});

  final PaymentMethod? method;

  @override
  State<AdminPaymentMethodFormDialog> createState() =>
      _AdminPaymentMethodFormDialogState();
}

class _AdminPaymentMethodFormDialogState
    extends State<AdminPaymentMethodFormDialog> {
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
  String _qrUrl = '';
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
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
      scrollable: true,
      title: Text(
        widget.method == null ? 'Add payment method' : 'Edit payment method',
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _textField(_name, 'Method name', required: true),
              _textField(_accountName, 'Account name'),
              _textField(_accountNumber, 'Account number'),
              _textField(_instructions, 'Payment instructions', maxLines: 3),
              if (_qrUrl.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Image.network(
                    _qrUrl,
                    height: 120,
                    errorBuilder: (_, _, _) =>
                        const Text('Payment QR code could not be loaded.'),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickQr,
                icon: _isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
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
                onPressed: _isUploading ? null : _save,
                child: const Text('Save method'),
              ),
            ),
            SizedBox(
              height: 44,
              child: TextButton(
                onPressed: _isUploading
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
        ),
        validator: required
            ? (value) => (value?.trim().isNotEmpty ?? false)
                  ? null
                  : 'This field is required'
            : null,
      ),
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
        showCatalogResult(
          context,
          false,
          _cloudinaryService.errorMessage ?? 'Unable to upload the QR code.',
          '',
        );
        return;
      }
      setState(() => _qrUrl = url);
    } on Exception {
      if (!mounted) return;
      setState(() => _isUploading = false);
      showCatalogResult(context, false, 'Could not open the photo picker.', '');
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      PaymentMethod(
        id: widget.method?.id ?? '',
        name: _name.text.trim(),
        accountName: _accountName.text.trim(),
        accountNumber: _accountNumber.text.trim(),
        instructions: _instructions.text.trim(),
        qrUrl: _qrUrl,
        kind: PaymentKind.online,
        isActive: widget.method?.isActive ?? true,
      ),
    );
  }
}
