import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import 'auth_gate.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF6FAF9), Color(0xFFDDF4F1)],
              ),
            ),
          ),
          Positioned(
            top: -90,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 230,
            child: CustomPaint(painter: _WavePainter()),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  const Icon(
                    LucideIcons.droplet,
                    color: AppColors.primary,
                    size: 74,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'H2Go',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: AppColors.darkBlue,
                      fontSize: 42,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Refill. Order. Deliver.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(flex: 3),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AuthGate(),
                          ),
                        );
                      },
                      icon: const Icon(LucideIcons.arrowRight),
                      label: const Text('Get started'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Pure water, delivered with care',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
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

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final first = Path()
      ..moveTo(0, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.02,
        size.width * 0.53,
        size.height * 0.28,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.54,
        size.width,
        size.height * 0.22,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      first,
      Paint()..color = const Color(0xFFB5E8E3).withValues(alpha: 0.55),
    );

    final second = Path()
      ..moveTo(0, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.25,
        size.width * 0.58,
        size.height * 0.53,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.77,
        size.width,
        size.height * 0.47,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      second,
      Paint()..color = AppColors.primary.withValues(alpha: 0.82),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
