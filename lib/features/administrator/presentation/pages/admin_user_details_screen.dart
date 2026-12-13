import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';

class AdminUserDetailsScreen extends StatefulWidget {
  const AdminUserDetailsScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    this.canManageAccounts = false,
  });

  final PlatformUser user;
  final ValueChanged<PlatformUser> onUserUpdated;
  final bool canManageAccounts;

  @override
  State<AdminUserDetailsScreen> createState() => _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState extends State<AdminUserDetailsScreen> {
  late PlatformUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _user.status == 'Active';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'User details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  AdminCard(
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFFF1EDFF),
                          child: Icon(
                            LucideIcons.userRound,
                            color: Color(0xFF7758C5),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _user.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _user.email,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  AdminDetailCard(
                    title: 'Account information',
                    rows: [
                      ('Role', _user.role),
                      ('Status', _user.status),
                      ('Joined', _user.joinedAt),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminCard(
                    child: Text(
                      widget.canManageAccounts
                          ? 'Account management is available.'
                          : 'Account suspension requires a trusted server-side administrator action and is not available in this client.',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: OutlinedButton(
                onPressed: widget.canManageAccounts
                    ? () {
                        final updated = _user.copyWith(
                          status: isActive ? 'Suspended' : 'Active',
                        );
                        widget.onUserUpdated(updated);
                        setState(() => _user = updated);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: isActive
                      ? AppColors.error
                      : AppColors.success,
                ),
                child: Text(
                  isActive ? 'Suspend account' : 'Reactivate account',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
