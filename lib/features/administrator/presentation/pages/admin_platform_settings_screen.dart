import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/platform_settings.dart';
import '../../../../services/cloudinary_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../widgets/admin_widgets.dart';

// Brand and support details shown across the whole app.
class AdminPlatformSettingsScreen extends StatefulWidget {
  const AdminPlatformSettingsScreen({super.key, required this.settings});

  final PlatformSettings settings;

  @override
  State<AdminPlatformSettingsScreen> createState() =>
      _AdminPlatformSettingsScreenState();
}

class _AdminPlatformSettingsScreenState
    extends State<AdminPlatformSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _cloudinary = CloudinaryService();
  final _service = PlatformSettingsService();
  late final _name = TextEditingController(text: widget.settings.name);
  late final _phone = TextEditingController(text: widget.settings.supportPhone);
  late final _email = TextEditingController(text: widget.settings.supportEmail);
  late String _logoUrl = widget.settings.logoUrl;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'Platform settings',
              subtitle: 'Brand and support details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    _section(
                      icon: LucideIcons.palette,
                      title: 'Brand',
                      children: [_logoPicker(), _field(_name, 'Platform name')],
                    ),
                    const SizedBox(height: 16),
                    _section(
                      icon: LucideIcons.headset,
                      title: 'Support contact',
                      note:
                          'Shown when customers, riders, and station owners tap H2Go support.',
                      children: [
                        _field(
                          _phone,
                          'Support phone',
                          keyboardType: TextInputType.phone,
                        ),
                        _field(
                          _email,
                          'Support email (optional)',
                          keyboardType: TextInputType.emailAddress,
                          required: false,
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isNotEmpty &&
                                !RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(email)) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required List<Widget> children,
    String? note,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIconBadge(icon: icon, size: 38),
              const SizedBox(width: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(
              note,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _logoPicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: _logoUrl.isEmpty
                ? const H2GoBrandMark(size: 80)
                : Image.network(
                    _logoUrl,
                    width: 80,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const H2GoBrandMark(size: 80),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _pickLogo,
              icon: const Icon(LucideIcons.upload, size: 18),
              label: Text(_logoUrl.isEmpty ? 'Upload logo' : 'Change logo'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
