import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/app_user.dart';
import '../../../../model/platform_settings.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/customer_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../core/support_contact.dart';
import '../../../../theme/app_colors.dart';
import '../widgets/customer_widgets.dart';
import 'customer_address_screen.dart';
import 'customer_profile_edit_dialog.dart';
import 'customer_profile_widgets.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key, this.user, this.onProfileUpdated});

  final AppUser? user;
  final ValueChanged<AppUser>? onProfileUpdated;

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? '—';
    final email = user?.email ?? '—';
    final address = user?.address ?? '—';
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          children: [
            const CustomerHeader(title: 'My profile'),
            CustomerCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(
                      LucideIcons.userRound,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          email,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () => _editProfile(context),
                    icon: const Icon(LucideIcons.pencil),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeading(title: 'Account'),
            const SizedBox(height: 10),
            CustomerProfileAction(
              icon: LucideIcons.mapPin,
              title: 'Delivery addresses',
              subtitle: [
                address,
                if (user?.phone?.isNotEmpty == true) user!.phone!,
              ].join(' · '),
              onTap: () => _editAddress(context),
            ),
            CustomerProfileAction(
              icon: LucideIcons.creditCard,
              title: 'Payment options',
              subtitle: 'Choose a station’s options at checkout',
              onTap: () => _showPaymentOptionsInfo(context),
            ),
            CustomerProfileAction(
              icon: LucideIcons.bell,
              title: 'Notifications',
              subtitle: 'Push notifications are not configured',
              onTap: () => _showNotificationStatus(context),
            ),
            StreamBuilder<PlatformSettings>(
              stream: PlatformSettingsService().watchSettings(),
              builder: (context, snapshot) => CustomerProfileAction(
                icon: LucideIcons.circleHelp,
                title: 'Help & support',
                subtitle:
                    (snapshot.data ?? const PlatformSettings()).supportPhone,
                onTap: () => showSupportContactDialog(context),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _signOut(context),
              icon: const Icon(LucideIcons.logOut),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                foregroundColor: AppColors.error,
                side: const BorderSide(color: Color(0xFFF2CACA)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final currentUser = user;
    if (currentUser == null) {
      _showUnavailableMessage(context);
      return;
    }
    if (currentUser.stationId == null || currentUser.stationId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your profile is not linked to a station.'),
        ),
      );
      return;
    }
    final values = await showDialog<CustomerProfileFormValue>(
      context: context,
      builder: (_) => CustomerProfileEditDialog(user: currentUser),
    );
    if (values == null || !context.mounted) return;

    final service = CustomerService();
    final success = await service.updateProfile(
      currentUser,
      name: values.name,
      phone: values.phone,
      address: values.address,
      landmark: values.landmark,
    );
    if (!context.mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            service.errorMessage ?? 'Unable to update your profile.',
          ),
        ),
      );
      return;
    }
    onProfileUpdated?.call(
      AppUser(
        uid: currentUser.uid,
        name: values.name,
        email: currentUser.email,
        role: currentUser.role,
        stationId: currentUser.stationId,
        phone: values.phone,
        address: values.address,
        landmark: values.landmark,
      ),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated.')));
  }

  Future<void> _editAddress(BuildContext context) async {
    final currentUser = user;
    final address = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
            DeliveryAddressScreen(initialAddress: currentUser?.address ?? ''),
      ),
    );
    if (address == null || !context.mounted) return;
    if (currentUser == null) {
      _showUnavailableMessage(context);
      return;
    }
    if (currentUser.stationId == null || currentUser.stationId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your profile is not linked to a station.'),
        ),
      );
      return;
    }

    final service = CustomerService();
    final success = await service.updateProfile(
      currentUser,
      name: currentUser.name,
      phone: currentUser.phone ?? '',
      address: address,
      landmark: currentUser.landmark ?? '',
    );
    if (!context.mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            service.errorMessage ?? 'Unable to update your address.',
          ),
        ),
      );
      return;
    }
    onProfileUpdated?.call(
      AppUser(
        uid: currentUser.uid,
        name: currentUser.name,
        email: currentUser.email,
        role: currentUser.role,
        stationId: currentUser.stationId,
        phone: currentUser.phone,
        address: address,
        landmark: currentUser.landmark,
      ),
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Delivery address updated.')));
  }

  Future<void> _signOut(BuildContext context) async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to manage your account.')),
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

  void _showUnavailableMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This account action is unavailable right now.'),
      ),
    );
  }

  void _showNotificationStatus(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Push notifications are not configured yet. Order status is available in order tracking.',
        ),
      ),
    );
  }

  void _showPaymentOptionsInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment options'),
        content: const Text(
          'Payment methods are configured by each water station. Choose from that station’s active options during checkout.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
