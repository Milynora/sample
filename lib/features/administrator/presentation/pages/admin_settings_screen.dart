import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/support_contact.dart';
import '../../../../model/app_user.dart';
import '../../../../model/platform_settings.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/platform_settings_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../widgets/admin_widgets.dart';
import 'admin_catalog_screen.dart';
import 'admin_platform_settings_dialog.dart';
import 'admin_terms_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key, this.user});

  final AppUser? user;

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _platformSettingsService = PlatformSettingsService();

  @override
  Widget build(BuildContext context) {
    final name = widget.user?.name.trim() ?? '';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            AdminPageHeader(
              title: 'Admin settings',
              subtitle: 'Platform controls and preferences',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: initials.isEmpty
                              ? const Icon(
                                  LucideIcons.userRound,
                                  color: AppColors.primary,
                                  size: 25,
                                )
                              : Text(
                                  initials,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.user?.name ?? 'Account unavailable',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.user?.email ?? '—',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  const AdminSectionTitle(title: 'Platform'),
                  const SizedBox(height: 6),
                  StreamBuilder<PlatformSettings>(
                    stream: _platformSettingsService.watchSettings(),
                    builder: (context, snapshot) {
                      final settings =
                          snapshot.data ?? const PlatformSettings();
                      return _AdminSettingsTile(
                        onTap: widget.user == null
                            ? null
                            : () => _editPlatformSettings(settings),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox.square(
                            dimension: 52,
                            child: settings.logoUrl.isEmpty
                                ? const H2GoBrandMark(size: 52)
                                : Image.network(
                                    settings.logoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const H2GoBrandMark(size: 52),
                                  ),
                          ),
                        ),
                        title: settings.name,
                        subtitle: snapshot.hasError
                            ? 'Unable to load platform settings'
                            : 'Branding, support, and station defaults',
                      );
                    },
                  ),
                  _AdminSettingsTile(
                    icon: LucideIcons.award,
                    title: 'Plans & payments',
                    subtitle: 'Manage subscription plans and payment methods',
                    onTap: widget.user == null
                        ? null
                        : () => _openCatalog(context),
                  ),
                  _AdminSettingsTile(
                    icon: LucideIcons.fileText,
                    title: 'Terms and Conditions',
                    subtitle: 'Write what users agree to when they register',
                    onTap: widget.user == null
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AdminTermsScreen(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  const AdminSectionTitle(title: 'Notifications'),
                  const SizedBox(height: 6),
                  StreamBuilder<PlatformSettings>(
                    stream: _platformSettingsService.watchSettings(),
                    builder: (context, snapshot) {
                      final settings =
                          snapshot.data ?? const PlatformSettings();
                      if (snapshot.hasError) {
                        return const AdminCard(
                          child: Text(
                            'Unable to load notification preferences. Check your connection.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        );
                      }
                      return AdminCard(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                        child: Column(
                          children: [
                            SwitchListTile.adaptive(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              secondary: _SettingsIcon(
                                icon: LucideIcons.store,
                              ),
                              title: const Text('New station registrations'),
                              subtitle: const Text(
                                'Alert when a station needs review',
                              ),
                              value: settings.notifyNewRegistrations,
                              onChanged: (value) =>
                                  _saveNotificationPreferences(
                                    settings.copyWith(
                                      notifyNewRegistrations: value,
                                    ),
                                  ),
                            ),
                            const Divider(indent: 72, endIndent: 12),
                            SwitchListTile.adaptive(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              secondary: _SettingsIcon(
                                icon: LucideIcons.award,
                                color: AppColors.violet,
                              ),
                              title: const Text('Subscription requests'),
                              subtitle: const Text(
                                'Alert when an owner submits a plan payment',
                              ),
                              value: settings.notifySubscriptionRequests,
                              onChanged: (value) =>
                                  _saveNotificationPreferences(
                                    settings.copyWith(
                                      notifySubscriptionRequests: value,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const AdminSectionTitle(title: 'Support'),
                  StreamBuilder<PlatformSettings>(
                    stream: _platformSettingsService.watchSettings(),
                    builder: (context, snapshot) => _AdminSettingsTile(
                      icon: LucideIcons.circleHelp,
                      title: 'Help & support',
                      subtitle: (snapshot.data ?? const PlatformSettings())
                          .supportPhone,
                      onTap: () => showSupportContactDialog(context),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const AdminSectionTitle(title: 'About'),
                  const _AdminSettingsTile(
                    icon: LucideIcons.info,
                    title: 'App information',
                    subtitle: 'H2Go · Version 1.0.0 (Build 1)',
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: widget.user == null
                        ? null
                        : () => _signOut(context),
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
          ],
        ),
      ),
    );
  }

  void _openCatalog(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AdminCatalogScreen()));
  }

  Future<void> _editPlatformSettings(PlatformSettings settings) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AdminPlatformSettingsDialog(settings: settings),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Platform settings saved.')));
  }

  Future<void> _saveNotificationPreferences(PlatformSettings settings) async {
    final saved = await _platformSettingsService.saveNotificationPreferences(
      notifyNewRegistrations: settings.notifyNewRegistrations,
      notifySubscriptionRequests: settings.notifySubscriptionRequests,
    );
    if (!mounted || saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _platformSettingsService.errorMessage ??
              'Unable to save notification preferences.',
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    if (widget.user == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to access the admin tools.',
        ),
        actionsAlignment: MainAxisAlignment.end,
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Sign out'),
                ),
              ),
              SizedBox(
                height: 44,
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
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

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, this.color = AppColors.primary});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _AdminSettingsTile extends StatelessWidget {
  const _AdminSettingsTile({
    this.icon,
    this.leading,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Row(
            children: [
              leading ?? _SettingsIcon(icon: icon!),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(
                  LucideIcons.chevronRight,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
