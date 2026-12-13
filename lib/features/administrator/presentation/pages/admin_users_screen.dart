import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';
import 'admin_user_details_screen.dart';
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    super.key,
    required this.users,
    required this.onUserUpdated,
    this.canManageAccounts = false,
  });

  final List<PlatformUser> users;
  final ValueChanged<PlatformUser> onUserUpdated;
  final bool canManageAccounts;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final users = widget.users
        .where(
          (user) =>
              user.name.toLowerCase().contains(_query.toLowerCase()) ||
              user.email.toLowerCase().contains(_query.toLowerCase()) ||
              user.role.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'User management',
              subtitle: '${widget.users.length} platform accounts',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
              child: TextField(
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search name, email, or role',
                  prefixIcon: Icon(LucideIcons.search),
                ),
              ),
            ),
            Expanded(
              child: users.isEmpty
                  ? const AdminManagementEmptyState(
                      icon: LucideIcons.usersRound,
                      title: 'No users found',
                      message: 'Try a different search term.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final user = users[index];
                        return _UserCard(
                          user: user,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AdminUserDetailsScreen(
                                user: user,
                                onUserUpdated: widget.onUserUpdated,
                                canManageAccounts: widget.canManageAccounts,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.onTap});

  final PlatformUser user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: const Color(0xFFF1EDFF),
            child: Text(
              user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF7758C5),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  '${user.email} · ${user.role}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          AdminStatusBadge(status: user.status),
        ],
      ),
    );
  }
}

