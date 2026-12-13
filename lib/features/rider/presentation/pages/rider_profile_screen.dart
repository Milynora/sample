import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../model/app_user.dart';
import '../../../../services/auth_service.dart';
import '../../../../core/support_contact.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/rider_widgets.dart';

class RiderProfileScreen extends StatefulWidget {
  const RiderProfileScreen({
    super.key,
    this.user,
    this.completedDeliveries = 0,
  });

  final AppUser? user;
  final int completedDeliveries;

  @override
  State<RiderProfileScreen> createState() => _RiderProfileScreenState();
}

class _RiderProfileScreenState extends State<RiderProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            const RiderPageHeader(
              title: 'Rider profile',
              subtitle: 'Your delivery account',
            ),
            CustomerCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(
                      LucideIcons.userRound,
                      color: AppColors.primary,
                      size: 31,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user?.name ?? '—',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 4),
                        Text(
                          widget.user?.email ?? '—',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit rider profile',
                    onPressed: null,
                    icon: const Icon(LucideIcons.pencil),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const CustomerCard(
              child: Text(
                'Delivery availability is managed by your station account.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'This month',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _RiderProfileMetric(
                    value: '${widget.completedDeliveries}',
                    label: 'Deliveries',
                    icon: LucideIcons.bike,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _RiderProfileMetric(
                    value: '—',
                    label: 'Rating',
                    icon: LucideIcons.star,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _RiderProfileMetric(
                    value: '—',
                    label: 'Earnings',
                    icon: LucideIcons.coins,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Account',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            _RiderProfileAction(
              icon: LucideIcons.badge,
              title: 'Personal information',
              onTap: null,
            ),
            _RiderProfileAction(
              icon: LucideIcons.bike,
              title: 'Vehicle details',
              onTap: null,
            ),
            _RiderProfileAction(
              icon: LucideIcons.circleHelp,
              title: 'Help & support',
              onTap: () => showSupportContactDialog(context),
            ),
            OutlinedButton.icon(
              onPressed: widget.user == null ? null : () => _signOut(context),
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
    if (widget.user == null) {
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

class _RiderProfileMetric extends StatelessWidget {
  const _RiderProfileMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 19),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiderProfileAction extends StatelessWidget {
  const _RiderProfileAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(
        LucideIcons.chevronRight,
        color: AppColors.textSecondary,
      ),
    );
  }
}
