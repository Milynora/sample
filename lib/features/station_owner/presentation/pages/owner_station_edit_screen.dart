import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/station.dart' as backend_station;
import '../../../../services/cloudinary_service.dart';
import '../../../../services/station_service.dart';
import '../../../../theme/app_colors.dart';
import '../widgets/owner_widgets.dart';

class OwnerStationEditScreen extends StatefulWidget {
  const OwnerStationEditScreen({super.key, this.station});

  final backend_station.Station? station;

  @override
  State<OwnerStationEditScreen> createState() => _OwnerStationEditScreenState();
}

class _OwnerStationEditScreenState extends State<OwnerStationEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _contact;
  late final TextEditingController _deliveryFee;
  final _imagePicker = ImagePicker();
  final _cloudinaryService = CloudinaryService();
  late final _stationService = StationService();
  String _logoUrl = '';
  bool _isUploadingLogo = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.station?.name ?? '',
    );
    _address = TextEditingController(
      text: widget.station?.address ?? '',
    );
    _contact = TextEditingController(text: widget.station?.contact ?? '');
    _deliveryFee = TextEditingController(
      text: widget.station?.deliveryFee.toStringAsFixed(0) ?? '0',
    );
    _logoUrl = widget.station?.logoUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _contact.dispose();
    _deliveryFee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Edit station profile',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    Text(
                      'Station logo',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          width: 112,
                          height: 112,
                          color: AppColors.lightBlue,
                          child: _logoUrl.isEmpty
                              ? const Icon(
                                  LucideIcons.store,
                                  color: AppColors.primary,
                                  size: 44,
                                )
                              : Image.network(
                                  _logoUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    LucideIcons.store,
                                    color: AppColors.primary,
                                    size: 44,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isUploadingLogo ? null : _pickStationLogo,
                      icon: _isUploadingLogo
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.images),
                      label: Text(
                        _isUploadingLogo
                            ? 'Uploading logo...'
                            : _logoUrl.isEmpty
                            ? 'Add station logo'
                            : 'Change station logo',
                      ),
                    ),
                    if (_logoUrl.isNotEmpty)
                      TextButton.icon(
                        onPressed: _isUploadingLogo
                            ? null
                            : () => setState(() => _logoUrl = ''),
                        icon: const Icon(LucideIcons.trash2, size: 17),
                        label: const Text('Remove logo'),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Station name',
                        prefixIcon: Icon(LucideIcons.store),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Business address',
                        prefixIcon: Icon(LucideIcons.mapPin),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contact,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact number',
                        hintText: '+63 917 555 0123',
                        prefixIcon: Icon(LucideIcons.phone),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _deliveryFee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Delivery fee (₱)',
                        prefixIcon: Icon(LucideIcons.bike),
                      ),
                      validator: (value) {
                        final fee = double.tryParse(value ?? '');
                        return fee == null || fee < 0
                            ? 'Enter a valid delivery fee'
                            : null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                onPressed: _isSaving || _isUploadingLogo ? null : _saveProfile,
                child: Text(
                  _isSaving
                      ? 'Saving...'
                      : _isUploadingLogo
                      ? 'Uploading logo...'
                      : 'Save profile',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) =>
      (value?.trim().isNotEmpty ?? false) ? null : 'This field is required';

  Future<void> _pickStationLogo() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (image == null || !mounted) return;
      setState(() => _isUploadingLogo = true);
      final logoUrl = await _cloudinaryService.uploadImage(
        image.path,
        folder: 'h2go/stations',
      );
      if (!mounted) return;
      setState(() => _isUploadingLogo = false);
      if (logoUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _cloudinaryService.errorMessage ?? 'Unable to upload the logo.',
            ),
          ),
        );
        return;
      }
      setState(() => _logoUrl = logoUrl);
    } on Exception {
      if (!mounted) return;
      setState(() => _isUploadingLogo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker.')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final station = widget.station;
    if (station == null || Firebase.apps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Station information is unavailable.')),
      );
      return;
    }
    if (Firebase.apps.isNotEmpty) {
      setState(() => _isSaving = true);
      final success = await _stationService.updateStation(
        station.id,
        name: _name.text.trim(),
        address: _address.text.trim(),
        contact: _contact.text.trim(),
        deliveryFee: double.parse(_deliveryFee.text.trim()),
        logoUrl: _logoUrl,
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _stationService.errorMessage ??
                  'Unable to save the station profile.',
            ),
          ),
        );
        return;
      }
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Station profile updated.',
        ),
      ),
    );
  }
}

