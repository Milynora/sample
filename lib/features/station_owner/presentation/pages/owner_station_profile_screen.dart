import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/support_contact.dart';
import '../../../../model/app_user.dart';
import '../../../../model/station.dart' as backend_station;
import '../../../../services/auth_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/owner_models.dart';
import '../widgets/owner_widgets.dart';
import 'owner_station_edit_screen.dart';
import 'owner_station_settings_screen.dart';
import 'owner_payment_methods_screen.dart';
import 'owner_riders_screen.dart';
import 'owner_reports_screen.dart';
import 'owner_subscription_screen.dart';

class OwnerStationProfileScreen extends StatelessWidget {
  const OwnerStationProfileScreen({
    super.key,
    this.user,
    this.station,
    this.orders = const [],
  });

  final AppUser? user;
  final backend_station.Station? station;
  final List<OwnerOrder> orders;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            OwnerPageHeader(
              title: 'Station profile',
              horizontalPadding: 0,
              subtitle: station?.stationCode.isNotEmpty == true
                  ? 'Station code: ${station!.stationCode}'
                  : 'Manage your business details',
            ),
            CustomerCard(
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Container(
                      width: 58,
                      height: 58,
                      color: AppColors.lightBlue,
                      child: station?.logoUrl.isNotEmpty == true
                          ? Image.network(
                              station!.logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                LucideIcons.store,
                                color: AppColors.primary,
                                size: 30,
                              ),
                            )
                          : const Icon(
                              LucideIcons.store,
                              color: AppColors.primary,
                              size: 30,
                            ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          station?.name ?? 'Station information unavailable',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 4),
                        Text(
                          station == null
                              ? 'Station information unavailable'
                              : '${station!.status[0].toUpperCase()}${station!.status.substring(1)} · ${station!.planLabel}',
                          style: TextStyle(
                            color: AppColors.success,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.badgeCheck, color: AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Business',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _OwnerMenuTile(
              icon: LucideIcons.building2,
              title: 'Edit station profile',
              subtitle: 'Name, address, hours, and contact',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OwnerStationEditScreen(station: station),
                ),
              ),
            ),
            _OwnerMenuTile(
              icon: LucideIcons.settings,
              title: 'Station settings',
              subtitle: 'Station QR code, plan status',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OwnerStationSettingsScreen(station: station),
                ),
              ),
            ),
            _OwnerMenuTile(
              icon: LucideIcons.coins,
              title: 'Customer payment methods',
              subtitle: 'Set up how customers can pay at checkout',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OwnerPaymentMethodsScreen(station: station),
                ),
              ),
            ),
            _OwnerMenuTile(
              icon: LucideIcons.bike,
              title: 'Rider management',
              subtitle: 'Invite riders and track available slots',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OwnerRidersScreen(station: station),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Plan & reports',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _OwnerMenuTile(
              icon: LucideIcons.award,
              title: 'Subscription plan',
              subtitle: station?.validUntil == null
                  ? station?.planLabel ?? 'Plan details unavailable'
                  : '${station!.planLabel} · Valid until ${station!.validUntil!.month}/${station!.validUntil!.day}/${station!.validUntil!.year}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      OwnerSubscriptionScreen(user: user, station: station),
                ),
              ),
            ),
            _OwnerMenuTile(
              icon: LucideIcons.chartNoAxesCombined,
              title: 'Sales reports',
              subtitle: 'Review trends and performance',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OwnerReportsScreen(orders: orders),
                ),
              ),
            ),
            _OwnerMenuTile(
              icon: LucideIcons.circleHelp,
              title: 'H2Go support',
              subtitle: 'Subscription and app problems',
              onTap: () => showSupportContactDialog(context),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => _signOut(context),
              icon: const Icon(LucideIcons.logOut),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to manage your station.')),
      );
      return;
    }
    try {
      await AuthService().signOut();
    } on FirebaseAuthException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    }
  }
}

class _OwnerMenuTile extends StatelessWidget {
  const _OwnerMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: const Icon(LucideIcons.chevronRight),
    );
  }
}
