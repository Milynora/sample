import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/user_service.dart';
import '../../../administrator/presentation/pages/admin_shell.dart';
import '../../../customer/presentation/pages/customer_shell.dart';
import '../../../rider/presentation/pages/rider_shell.dart';
import '../../../station_owner/presentation/pages/owner_shell.dart';
import '../widgets/auth_widgets.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const LoginScreen();

    final auth = AuthService();
    return StreamBuilder<User?>(
      stream: auth.authChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return const _AuthProblemScreen(
            message: 'We could not verify your sign-in. Please try again.',
          );
        }
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) return const LoginScreen();
        if (!firebaseUser.emailVerified) {
          return _VerifyEmailScreen(email: firebaseUser.email ?? '');
        }

        return StreamBuilder<AppUser?>(
          stream: UserService().watchUser(firebaseUser.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.hasError) {
              return const _AuthProblemScreen(
                message: 'We could not load your account. Please try again.',
              );
            }
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            final user = userSnapshot.data;
            if (user == null) {
              return const _AuthProblemScreen(
                message: 'Your account setup is incomplete. Sign out and contact support.',
              );
            }

            return switch (user.role) {
              Roles.customer => CustomerShell(user: user),
              Roles.owner => StationOwnerShell(user: user),
              Roles.rider => RiderShell(user: user),
              Roles.superAdmin => AdminShell(user: user),
              _ => const _AuthProblemScreen(
                message: 'This account has an unsupported role. Please contact support.',
              ),
            };
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _VerifyEmailScreen extends StatefulWidget {
  const _VerifyEmailScreen({required this.email});

  final String email;

  @override
  State<_VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<_VerifyEmailScreen> {
  bool _isChecking = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showLogo: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const H2GoLogo(),
          const SizedBox(height: 32),
          const AuthTitle(
            title: 'Verify your email',
            subtitle: 'Confirm your email address to access your H2Go account.',
          ),
          const SizedBox(height: 12),
          Text(widget.email, style: Theme.of(context).textTheme.titleSmall),
          if (_message != null) ...[
            const SizedBox(height: 14),
            Text(_message!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isChecking ? null : _checkVerification,
            child: Text(_isChecking ? 'Checking…' : 'I’ve verified my email'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _isChecking ? null : _resendVerification,
            child: const Text('Resend verification email'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isChecking ? null : _signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkVerification() async {
    setState(() {
      _isChecking = true;
      _message = null;
    });
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;
      if (user?.emailVerified ?? false) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const AuthGate()),
          (_) => false,
        );
      } else {
        setState(() => _message = 'Your email is not verified yet.');
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(
        () => _message = error.message ?? 'Could not check verification.',
      );
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _resendVerification() async {
    setState(() {
      _isChecking = true;
      _message = null;
    });
    final service = AuthService();
    final sent = await service.sendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _isChecking = false;
      _message = sent
          ? 'A new verification email was sent.'
          : service.errorMessage ?? 'Could not send the verification email.';
    });
  }

  Future<void> _signOut() async {
    await AuthService().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

class _AuthProblemScreen extends StatelessWidget {
  const _AuthProblemScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showLogo: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const H2GoLogo(),
          const SizedBox(height: 30),
          const AuthTitle(
            title: 'Account unavailable',
            subtitle: 'We could not open this H2Go account.',
          ),
          const SizedBox(height: 12),
          Text(message),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              await AuthService().signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
