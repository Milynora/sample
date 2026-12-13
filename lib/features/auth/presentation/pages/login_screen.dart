import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../../../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import 'auth_gate.dart';
import 'choose_role_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isGoogleSubmitting = false;
  bool _showResendVerification = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showLogo: false,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const H2GoLogo(),
            const SizedBox(height: 28),
            AuthTitle(
              title: 'Welcome back!',
              subtitle: 'Sign in to continue to your H2Go account.',
            ),
            const SizedBox(height: 22),
            AuthTextField(
              controller: _emailController,
              label: 'Email address',
              hint: 'you@example.com',
              icon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _passwordController,
              label: 'Password',
              hint: 'Password',
              icon: LucideIcons.lockKeyhole,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Enter your password'
                  : null,
              suffix: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shape: const CircleBorder(),
                  side: BorderSide.none,
                ),
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? LucideIcons.eyeOff
                      : LucideIcons.eye,
                  size: 20,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ForgotPasswordScreen(),
                    ),
                  );
                },
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: 4),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: Text(_isSubmitting ? 'Signing in…' : 'Sign in'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'or continue with',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _signInWithGoogle,
              icon: _isGoogleSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Image.asset(
                      'assets/images/google_g_logo.png',
                      width: 18,
                      height: 18,
                    ),
              label: Text(
                _isGoogleSubmitting ? 'Signing in…' : 'Continue with Google',
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            ],
            if (_showResendVerification)
              TextButton(
                onPressed: _isSubmitting ? null : _resendVerification,
                child: const Text('Resend verification email'),
              ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'New to H2Go?',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChooseRoleScreen(),
                      ),
                    );
                  },
                  child: const Text('Create account'),
                ),
              ],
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (Firebase.apps.isEmpty) {
      setState(() {
        _errorMessage = 'Sign-in is unavailable because Firebase is not configured.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _showResendVerification = false;
    });
    final service = AuthService();
    final signedIn = await service.signInWithEmail(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    if (signedIn) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthGate()),
        (_) => false,
      );
      return;
    }
    setState(() {
      _isSubmitting = false;
      _errorMessage = service.errorMessage ?? 'Could not sign in.';
      _showResendVerification = service.errorCode == 'email-not-verified';
    });
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    if (Firebase.apps.isEmpty) {
      setState(() {
        _errorMessage = 'Google sign-in is unavailable because Firebase is not configured.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _isGoogleSubmitting = true;
      _errorMessage = null;
      _showResendVerification = false;
    });

    final service = AuthService();
    final signedIn = await service.signInWithGoogle();
    if (!mounted) return;
    if (signedIn) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthGate()),
        (_) => false,
      );
      return;
    }

    setState(() {
      _isSubmitting = false;
      _isGoogleSubmitting = false;
      _errorMessage = service.errorMessage;
    });
  }

  Future<void> _resendVerification() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final service = AuthService();
    final sent = await service.resendVerification(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _errorMessage = sent
          ? 'Verification email sent. Check your inbox.'
          : service.errorMessage ?? 'Could not send the verification email.';
      _showResendVerification =
          !sent && service.errorCode == 'email-not-verified';
    });
  }
}
