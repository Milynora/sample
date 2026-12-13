import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/app_role.dart';
import '../../../customer/presentation/pages/customer_shell.dart';
import '../../../station_owner/presentation/pages/owner_shell.dart';
import '../../../rider/presentation/pages/rider_shell.dart';
import '../../../administrator/presentation/pages/admin_shell.dart';
import '../widgets/auth_widgets.dart';
import 'welcome_screen.dart';

class DemoAccessScreen extends StatelessWidget {
  const DemoAccessScreen({super.key, required this.role});

  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final isCustomer = role == AppRole.customer;
    final isOwner = role == AppRole.stationOwner;
    final isRider = role == AppRole.rider;
    final isAdmin = role == AppRole.administrator;
    return AuthPage(
      showLogo: false,
      top: const BackNavButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 38),
          Container(
            width: 82,
            height: 82,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: role.tint, shape: BoxShape.circle),
            child: Icon(role.icon, color: role.iconColor, size: 38),
          ),
          const SizedBox(height: 24),
          AuthTitle(
            title: isCustomer
                ? 'Welcome to H2Go'
                : isOwner
                ? 'Station owner workspace'
                : isRider
                ? 'Ready for your next delivery'
                : isAdmin
                ? 'H2Go platform administration'
                : 'You’re ready to continue',
            subtitle: isCustomer
                ? 'Explore nearby stations and order a refill for delivery.'
                : isOwner
                ? 'Manage your station, orders, and product listings.'
                : isRider
                ? 'Review assigned stops and keep customers updated.'
                : isAdmin
                ? 'Review stations, subscriptions, and platform activity.'
                : 'Your H2Go preview is set up for the ${role.label.toLowerCase()} experience.',
            center: true,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(
                  LucideIcons.construction,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(height: 10),
                Text(
                  isCustomer
                      ? 'Browse stations and place a demo order'
                      : isOwner
                      ? 'Review sales and manage station activity'
                      : isRider
                      ? 'View deliveries and update their status'
                      : isAdmin
                      ? 'Review requests and manage platform accounts'
                      : 'Role dashboard coming in the next build stage',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  isCustomer
                      ? 'Browse with sample station data. Orders stay on this device and no payment is processed.'
                      : isOwner
                      ? 'Station data is local preview data. No subscriptions or customer messages are processed.'
                      : isRider
                      ? 'Delivery data is sample-only. No customer contact or map navigation is connected.'
                      : isAdmin
                      ? 'Dashboard data is sample-only. Platform settings and approvals are not sent to a server.'
                      : 'Sign-in and registration are local previews. No account data was sent or saved.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              if (isCustomer || isOwner || isRider || isAdmin) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) {
                      if (isCustomer) return const CustomerShell();
                      if (isOwner) return const StationOwnerShell();
                      if (isRider) return const RiderShell();
                      return const AdminShell();
                    },
                  ),
                  (route) => false,
                );
              } else {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const WelcomeScreen(),
                  ),
                  (route) => route.isFirst,
                );
              }
            },
            child: Text(
              isCustomer
                  ? 'Explore H2Go'
                  : isOwner
                  ? 'Open owner dashboard'
                  : isRider
                  ? 'Open rider dashboard'
                  : isAdmin
                  ? 'Open admin dashboard'
                  : 'Back to welcome',
            ),
          ),
        ],
      ),
    );
  }
}
