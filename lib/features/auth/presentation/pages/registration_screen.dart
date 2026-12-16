import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../services/auth_service.dart';
import '../../../../services/onboarding_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/app_role.dart';
import '../widgets/auth_widgets.dart';
import 'auth_gate.dart';
import 'station_code_scanner_screen.dart';
import 'terms_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key, required this.role});

  final AppRole role;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _stationCodeController = TextEditingController();
  final _stationNameController = TextEditingController();
  final _stationAddressController = TextEditingController();
  final _stationContactController = TextEditingController();
  final _deliveryFeeController = TextEditingController(text: '0');
  final _riderInviteCodeController = TextEditingController();
  late final _termsLink = TapGestureRecognizer()..onTap = _openTerms;
  bool _acceptedTerms = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDefaultDeliveryFee();
  }

  @override
  void dispose() {
    _termsLink.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _landmarkController.dispose();
    _stationCodeController.dispose();
    _stationNameController.dispose();
    _stationAddressController.dispose();
    _stationContactController.dispose();
    _deliveryFeeController.dispose();
    _riderInviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaultDeliveryFee() async {
    if (widget.role != AppRole.stationOwner) return;
    final settings = await PlatformSettingsService().getSettings();
    if (!mounted || _deliveryFeeController.text.trim() != '0') return;
    _deliveryFeeController.text = settings.defaultDeliveryFee.toStringAsFixed(
      2,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == AppRole.administrator) {
      return AuthPage(
        showLogo: false,
        top: const BackNavButton(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const H2GoLogo(),
            const SizedBox(height: 28),
            const AuthTitle(
              title: 'Administrator accounts are managed by H2Go',
              subtitle: 'For platform security, administrators cannot register through the public app.',
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      );
    }

    return AuthPage(
      showLogo: false,
      top: const BackNavButton(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const H2GoLogo(),
            const SizedBox(height: 24),
            AuthTitle(
              title: 'Create your account',
              subtitle: 'A few details to get started with H2Go.',
            ),
            const SizedBox(height: 18),
            _RoleInfo(role: widget.role),
            const SizedBox(height: 18),
            AuthTextField(
              controller: _nameController,
              label: 'Full name',
              hint: 'Your name',
              icon: LucideIcons.userRound,
              textInputAction: TextInputAction.next,
              validator: (value) => (value?.trim().isNotEmpty ?? false)
                  ? null
                  : 'Enter your name',
            ),
            const SizedBox(height: 12),
            ..._roleSpecificFields(),
            AuthTextField(
              controller: _phoneController,
              label: 'Phone number',
              hint: '+63 9XX XXX XXXX',
              icon: LucideIcons.phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: _validateRequired('Enter your phone number'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _emailController,
              label: 'Email address',
              hint: 'you@example.com',
              icon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _passwordController,
              label: 'Password',
              hint: 'At least 8 characters',
              icon: LucideIcons.lockKeyhole,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Enter a password';
                if (value.length < 8) return 'Use at least 8 characters';
                return null;
              },
              suffix: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 20,
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _acceptedTerms,
              onChanged: (value) {
                setState(() => _acceptedTerms = value ?? false);
              },
              title: Text.rich(
                TextSpan(
                  text: 'I agree to the ',
                  children: [
                    TextSpan(
                      text: 'Terms and Conditions',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: _termsLink,
                    ),
                  ],
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: Text(
                _isSubmitting ? 'Creating account…' : 'Create account',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  List<Widget> _roleSpecificFields() {
    switch (widget.role) {
      case AppRole.customer:
        return [
          AuthTextField(
            controller: _stationCodeController,
            label: 'Station code',
            hint: 'Enter the code from your water station',
            icon: LucideIcons.qrCode,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter a station code'),
            suffix: IconButton(
              tooltip: 'Scan station QR code',
              onPressed: _isSubmitting ? null : _scanStationCode,
              icon: const Icon(LucideIcons.qrCode),
            ),
          ),
          const SizedBox(height: 12),
          AuthTextField(
            controller: _addressController,
            label: 'Delivery address',
            hint: 'House number, street, city',
            icon: LucideIcons.mapPin,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter your delivery address'),
          ),
          const SizedBox(height: 12),
          AuthTextField(
            controller: _landmarkController,
            label: 'Landmark (optional)',
            hint: 'Nearby landmark',
            icon: LucideIcons.mapPin,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
        ];
      case AppRole.stationOwner:
        return [
          AuthTextField(
            controller: _stationNameController,
            label: 'Station name',
            hint: 'Your water refilling business',
            icon: LucideIcons.store,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter your station name'),
          ),
          const SizedBox(height: 12),
          AuthTextField(
            controller: _stationAddressController,
            label: 'Station address',
            hint: 'Street, city',
            icon: LucideIcons.mapPin,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter your station address'),
          ),
          const SizedBox(height: 12),
          AuthTextField(
            controller: _stationContactController,
            label: 'Station contact number',
            hint: 'Business contact',
            icon: LucideIcons.phoneCall,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter a station contact number'),
          ),
          const SizedBox(height: 12),
          AuthTextField(
            controller: _deliveryFeeController,
            label: 'Delivery fee (PHP)',
            hint: '0',
            icon: LucideIcons.coins,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            validator: _validateDeliveryFee,
          ),
          const SizedBox(height: 12),
        ];
      case AppRole.rider:
        return [
          AuthTextField(
            controller: _riderInviteCodeController,
            label: 'Rider invite code',
            hint: 'Code provided by your station owner',
            icon: LucideIcons.keyRound,
            textInputAction: TextInputAction.next,
            validator: _validateRequired('Enter your rider invite code'),
          ),
          const SizedBox(height: 12),
        ];
      case AppRole.administrator:
        return const [];
    }
  }

  String? Function(String?) _validateRequired(String message) {
    return (value) => (value?.trim().isNotEmpty ?? false) ? null : message;
  }

  String? _validateDeliveryFee(String? value) {
    final fee = double.tryParse(value?.trim() ?? '');
    if (fee == null || fee < 0) return 'Enter a valid delivery fee';
    return null;
  }

  void _openTerms() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TermsScreen()));
  }

  Future<void> _scanStationCode() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const StationCodeScannerScreen(),
      ),
    );
    if (code != null && mounted) {
      _stationCodeController.text = code.trim().toUpperCase();
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to continue.')),
      );
      return;
    }

    if (Firebase.apps.isEmpty) {
      setState(() {
        _errorMessage =
            'Registration is unavailable because Firebase is not configured.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final auth = AuthService();
    final registered = await auth.registerWithEmail(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    if (!registered) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = auth.errorMessage ?? 'Could not create your account.';
      });
      return;
    }

    final firebaseUser = auth.currentUser;
    if (firebaseUser == null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage =
            'Account created, but the signed-in user was unavailable.';
      });
      return;
    }

    final onboarding = OnboardingService();
    late final bool profileCreated;
    switch (widget.role) {
      case AppRole.customer:
        profileCreated = await onboarding.joinAsCustomer(
          user: firebaseUser,
          name: _nameController.text.trim(),
          stationCode: _stationCodeController.text.trim(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          landmark: _landmarkController.text.trim(),
        );
      case AppRole.stationOwner:
        profileCreated = await onboarding.registerStation(
          user: firebaseUser,
          name: _nameController.text.trim(),
          stationName: _stationNameController.text.trim(),
          address: _stationAddressController.text.trim(),
          contact: _stationContactController.text.trim(),
          deliveryFee: double.parse(_deliveryFeeController.text.trim()),
          phone: _phoneController.text.trim(),
        );
      case AppRole.rider:
        profileCreated = await onboarding.joinAsRider(
          user: firebaseUser,
          name: _nameController.text.trim(),
          inviteCode: _riderInviteCodeController.text.trim(),
        );
      case AppRole.administrator:
        profileCreated = false;
    }

    if (!mounted) return;
    if (!profileCreated) {
      final onboardingError =
          onboarding.errorMessage ??
          'Could not finish setting up your account.';
      final deleted = await auth.deleteCurrentUser();
      if (!deleted) await auth.signOut();
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = deleted
            ? onboardingError
            : '$onboardingError Your login was created but could not be removed; contact support before trying again.';
      });
      return;
    }

    await auth.sendVerificationEmail();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
      (_) => false,
    );
  }
}

class _RoleInfo extends StatelessWidget {
  const _RoleInfo({required this.role});

  final AppRole role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: role.tint,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(role.icon, color: role.iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Creating a ${role.label.toLowerCase()} account',
              style: TextStyle(
                color: role.iconColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
