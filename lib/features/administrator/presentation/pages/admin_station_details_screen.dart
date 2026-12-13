import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';
class AdminStationDetailsScreen extends StatefulWidget {
  const AdminStationDetailsScreen({
    super.key,
    required this.station,
    required this.onStationUpdated,
  });

  final AdminStation station;
  final Future<bool> Function(AdminStation) onStationUpdated;

  @override
  State<AdminStationDetailsScreen> createState() =>
      _AdminStationDetailsScreenState();
}

class _AdminStationDetailsScreenState extends State<AdminStationDetailsScreen> {
  late AdminStation _station;

  @override
  void initState() {
    super.initState();
    _station = widget.station;
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _station.status == 'Active';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'Station details',
              subtitle: _station.id,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  AdminCard(
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            LucideIcons.store,
                            color: AppColors.primary,
                            size: 29,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _station.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              AdminStatusBadge(status: _station.status),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  AdminDetailCard(
                    title: 'Business information',
                    rows: [
                      ('Station ID', _station.id),
                      ('Owner', _station.owner),
                      ('Address', _station.address),
                      ('Joined', _station.joinedAt),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminDetailCard(
                    title: 'Subscription & activity',
                    rows: [
                      ('Subscription plan', _station.plan),
                      ('Orders this month', '${_station.ordersThisMonth}'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminCard(
                    child: Row(
                      children: [
                        Icon(
                          isActive
                              ? LucideIcons.shieldCheck
                              : LucideIcons.circlePause,
                          color: isActive
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            isActive
                                ? 'Station is visible to customers'
                                : 'Station is not currently taking orders',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: OutlinedButton(
                onPressed: () async {
                  final updated = _station.copyWith(
                    status: isActive ? 'Suspended' : 'Active',
                  );
                  final success = await widget.onStationUpdated(updated);
                  if (!context.mounted || !success) return;
                  setState(() => _station = updated);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Station ${updated.status.toLowerCase()}'),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: isActive
                      ? AppColors.error
                      : AppColors.success,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  isActive ? 'Suspend station' : 'Reactivate station',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

