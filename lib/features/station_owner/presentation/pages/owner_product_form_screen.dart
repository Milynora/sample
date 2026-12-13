import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../services/cloudinary_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/domain/customer_models.dart';
import '../widgets/owner_widgets.dart';

class OwnerProductFormScreen extends StatefulWidget {
  const OwnerProductFormScreen({super.key, this.product});

  final WaterProduct? product;

  @override
  State<OwnerProductFormScreen> createState() => _OwnerProductFormScreenState();
}

class _OwnerProductFormScreenState extends State<OwnerProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _capacityController;
  late final TextEditingController _priceController;
  final _imagePicker = ImagePicker();
  final _cloudinaryService = CloudinaryService();
  String _imageUrl = '';
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _capacityController = TextEditingController(
      text: widget.product?.capacity ?? '',
    );
    _priceController = TextEditingController(
      text: widget.product?.price.toStringAsFixed(0) ?? '',
    );
    _imageUrl = widget.product?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: isEditing ? 'Edit product' : 'Add product',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    const Text(
                      'Product information',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Product name',
                        hintText: 'Purified water',
                        prefixIcon: Icon(LucideIcons.droplet),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _capacityController,
                      decoration: const InputDecoration(
                        labelText: 'Size or capacity',
                        hintText: '5 Gallon Refill',
                        prefixIcon: Icon(LucideIcons.ruler),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price (₱)',
                        hintText: '60',
                        prefixIcon: Icon(LucideIcons.coins),
                      ),
                      validator: (value) {
                        final price = double.tryParse(value ?? '');
                        if (price == null || price <= 0) {
                          return 'Enter a price greater than zero';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 160,
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          color: AppColors.lightBlue,
                          child: Image.network(
                            _imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _isUploading ? null : _pickProductImage,
                      icon: _isUploading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.images),
                      label: Text(
                        _isUploading
                            ? 'Uploading photo…'
                            : _imageUrl.isEmpty
                            ? 'Add product photo'
                            : 'Change product photo',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                onPressed: _save,
                child: Text(isEditing ? 'Save changes' : 'Add product'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) =>
      (value?.trim().isNotEmpty ?? false) ? null : 'This field is required';

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final product = WaterProduct(
      id: widget.product?.id ?? '',
      name: _nameController.text.trim(),
      capacity: _capacityController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      color: widget.product?.color ?? AppColors.aqua,
      imageUrl: _imageUrl,
      isAvailable: widget.product?.isAvailable ?? true,
    );
    Navigator.of(context).pop(product);
  }

  Future<void> _pickProductImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
      );
      if (image == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await _cloudinaryService.uploadImage(
        image.path,
        folder: 'h2go/products',
      );
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (url == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _cloudinaryService.errorMessage ?? 'Unable to upload this image.',
            ),
          ),
        );
        return;
      }
      setState(() => _imageUrl = url);
    } on Exception {
      if (!mounted) return;
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker.')),
      );
    }
  }
}

