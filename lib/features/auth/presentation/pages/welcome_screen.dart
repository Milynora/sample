import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../widgets/auth_widgets.dart';
import 'choose_role_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showLogo: false,
      top: const BackNavButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const H2GoLogo(),
          const SizedBox(height: 30),
          Text(
            'Your trusted water station in one app',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'Order purified water anytime, anywhere. Find a station that fits your day.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 24),
          const _WaterHero(),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () => _openRoles(context),
            child: const Text('Get started'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _openRoles(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text('I already have an account'),
          ),
        ],
      ),
    );
  }

  void _openRoles(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ChooseRoleScreen()),
    );
  }
}

class _WaterHero extends StatelessWidget {
  const _WaterHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 232,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDDF4F1), Color(0xFFAFE3DE)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: -100,
            left: -45,
            child: Container(
              width: 270,
              height: 190,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(120),
              ),
            ),
          ),
          Positioned(
            top: 24,
            left: 24,
            child: _Bubble(size: 16, opacity: 0.65),
          ),
          Positioned(
            right: 34,
            top: 52,
            child: _Bubble(size: 10, opacity: 0.8),
          ),
          Container(
            width: 120,
            height: 176,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.darkBlue.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 17,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                const SizedBox(height: 8),
                const Icon(
                  LucideIcons.droplet,
                  color: AppColors.primary,
                  size: 68,
                ),
                Text(
                  'PURE WATER',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.darkBlue,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 20,
            right: 18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.badgeCheck, color: AppColors.success, size: 17),
                  SizedBox(width: 6),
                  Text(
                    'Fresh, trusted, nearby',
                    style: TextStyle(
                      color: AppColors.darkBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
