import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../../../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _submitted = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showLogo: false,
      top: const BackNavButton(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const H2GoLogo(),
            const SizedBox(height: 32),
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.lightBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.mailOpen,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            AuthTitle(
              title: _submitted ? 'You’re all set' : 'Forgot password?',
              subtitle: _submitted
                  ? 'If an account exists for this address, a password reset email has been sent.'
                  : 'Enter the email address linked to your H2Go account.',
            ),
            if (!_submitted) ...[
              const SizedBox(height: 24),
              AuthTextField(
                controller: _emailController,
                label: 'Email address',
                hint: 'you@example.com',
                icon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                validator: _validateEmail,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(_isSubmitting ? 'Sending…' : 'Continue'),
              ),
            ] else ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Check your inbox for the password reset link.',
                  style: const TextStyle(
                    color: AppColors.darkBlue,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to sign in'),
              ),
            ],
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (Firebase.apps.isEmpty) {
      setState(() {
        _errorMessage =
            'Password recovery is unavailable because Firebase is not configured.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final service = AuthService();
    final sent = await service.sendPasswordReset(_emailController.text.trim());
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _submitted = sent;
      _errorMessage = sent
          ? null
          : service.errorMessage ?? 'Could not send the reset email.';
    });
  }
}
