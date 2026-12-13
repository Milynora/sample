import 'package:flutter/material.dart';

import '../../domain/app_role.dart';
import '../widgets/auth_widgets.dart';
import 'registration_screen.dart';

class ChooseRoleScreen extends StatelessWidget {
  const ChooseRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roles = AppRole.values
        .where((role) => role != AppRole.administrator)
        .toList();

    return AuthPage(
      showLogo: false,
      top: const BackNavButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          const AuthTitle(
            title: 'Choose your role',
            subtitle: 'Select the experience that’s right for you.',
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final role in roles)
                    SizedBox(
                      width: cardWidth,
                      height: 176,
                      child: RoleCard(
                        role: role,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => RegistrationScreen(role: role),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
