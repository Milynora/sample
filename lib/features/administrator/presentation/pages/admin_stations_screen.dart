import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';
import 'admin_station_details_screen.dart';
class AdminStationsScreen extends StatefulWidget {
  const AdminStationsScreen({
    super.key,
    required this.stations,
    required this.onStationUpdated,
  });

  final List<AdminStation> stations;
  final Future<bool> Function(AdminStation) onStationUpdated;

  @override
  State<AdminStationsScreen> createState() => _AdminStationsScreenState();
}

class _AdminStationsScreenState extends State<AdminStationsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final stations = widget.stations
        .where(
          (station) =>
              station.name.toLowerCase().contains(_query.toLowerCase()) ||
              station.owner.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'Station management',
              subtitle: '${widget.stations.length} registered stations',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
              child: TextField(
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search station or owner',
                  prefixIcon: Icon(LucideIcons.search),
                ),
              ),
            ),
            Expanded(
              child: stations.isEmpty
                  ? const AdminManagementEmptyState(
                      icon: LucideIcons.store,
                      title: 'No matching stations',
                      message: 'Try another station name or owner.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: stations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 11),
                      itemBuilder: (context, index) {
                        final station = stations[index];
                        return _StationCard(
                          station: station,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AdminStationDetailsScreen(
                                station: station,
                                onStationUpdated: widget.onStationUpdated,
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

class _StationCard extends StatelessWidget {
  const _StationCard({required this.station, required this.onTap});

  final AdminStation station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              LucideIcons.store,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  station.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${station.owner} · ${station.plan}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${station.ordersThisMonth} orders this month',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          AdminStatusBadge(status: station.status),
        ],
      ),
    );
  }
}

