import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/platform_settings.dart';
import '../../../../services/cloudinary_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';

class AdminPlatformSettingsDialog extends StatefulWidget {
  const AdminPlatformSettingsDialog({super.key, required this.settings});

  final PlatformSettings settings;

  @override
  State<AdminPlatformSettingsDialog> createState() =>
      _AdminPlatformSettingsDialogState();
}

class _AdminPlatformSettingsDialogState
    extends State<AdminPlatformSettingsDialog> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _cloudinary = CloudinaryService();
  final _service = PlatformSettingsService();
  late final _name = TextEditingController(text: widget.settings.name);
  late final _phone = TextEditingController(text: widget.settings.supportPhone);
  late final _email = TextEditingController(text: widget.settings.supportEmail);
  late final _deliveryFee = TextEditingController(
    text: widget.settings.defaultDeliveryFee.toStringAsFixed(2),
  );
  late String _logoUrl = widget.settings.logoUrl;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _deliveryFee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: const Text('Platform settings'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_name, 'Platform name', required: true),
              const SizedBox(height: 2),
              const Text(
                'Logo',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _logoUrl.isEmpty
                        ? const H2GoBrandMark(size: 58)
                        : Image.network(
                            _logoUrl,
                            width: 58,
                            height: 58,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                const H2GoBrandMark(size: 58),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _pickLogo,
                      icon: const Icon(LucideIcons.upload, size: 18),
                      label: const Text('Choose logo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _field(_phone, 'Support phone', required: true),
              _field(
                _email,
                'Support email (optional)',
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isNotEmpty &&
                      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              _field(
                _deliveryFee,
                'Default station delivery fee (PHP)',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final fee = double.tryParse(value?.trim() ?? '');
                  if (fee == null || fee < 0) return 'Enter zero or more';
                  return null;
                },
              ),
              const Text(
                'Used as the starting fee when a new station owner registers. They can change it before submitting.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save settings'),
              ),
            ),
            SizedBox(
              height: 44,
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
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
    bool required = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label),
        validator:
            validator ??
            (required
                ? (value) => value?.trim().isNotEmpty == true
                      ? null
                      : 'This field is required'
                : null),
      ),
    );
  }

  Future<void> _pickLogo() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() => _busy = true);
      final uploaded = await _cloudinary.uploadImage(
        file.path,
        folder: 'h2go/platform',
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (uploaded == null) {
        _showMessage(_cloudinary.errorMessage ?? 'Unable to upload the logo.');
        return;
      }
      setState(() => _logoUrl = uploaded);
    } on Exception {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage('Could not open the photo library.');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final saved = await _service.saveSettings(
      PlatformSettings(
        name: _name.text.trim(),
        logoUrl: _logoUrl,
        supportPhone: _phone.text.trim(),
        supportEmail: _email.text.trim(),
        defaultDeliveryFee: double.parse(_deliveryFee.text.trim()),
        notifyNewRegistrations: widget.settings.notifyNewRegistrations,
        notifySubscriptionRequests: widget.settings.notifySubscriptionRequests,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!saved) {
      _showMessage(
        _service.errorMessage ?? 'Unable to save platform settings.',
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
