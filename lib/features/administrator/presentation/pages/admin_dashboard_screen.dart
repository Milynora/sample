import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/format.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';
import '../../domain/admin_models.dart';
import '../../../../model/plan.dart';
import '../../../../services/plan_service.dart';
import '../widgets/admin_widgets.dart';
import 'admin_catalog_screen.dart';
import 'admin_platform_revenue_report_screen.dart';
import 'admin_subscription_request_details_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.stations,
    required this.requests,
    required this.onOpenTab,
    required this.onRequestUpdated,
  });

  final List<AdminStation> stations;
  final List<SubscriptionRequest> requests;
  final ValueChanged<int> onOpenTab;
  final Future<bool> Function(SubscriptionRequest) onRequestUpdated;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final PlanService _planService = PlanService();
  late final _activePlans = _planService.watchActive();

  @override
  Widget build(BuildContext context) {
    final pendingRequests = widget.requests
        .where((request) => request.status == 'Pending')
        .toList();
    final pendingStations = widget.stations
        .where((station) => station.status == 'Pending approval')
        .toList();
    final notificationCount = pendingRequests.length + pendingStations.length;
    final now = DateTime.now();
    final platformRevenue = widget.requests
        .where(
          (request) =>
              request.status == 'Approved' &&
              _isInCurrentMonth(request.reviewedAt, now),
        )
        .fold<double>(0, (total, request) => total + request.amount);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: AdminPageHeader(
                title: 'Platform overview',
                subtitle: 'Station and subscription oversight',
                trailing: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => _openNotifications(
                    context,
                    pendingStations,
                    pendingRequests,
                  ),
                  icon: Badge(
                    isLabelVisible: notificationCount > 0,
                    label: Text('$notificationCount'),
                    child: const Icon(LucideIcons.bell),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              sliver: SliverToBoxAdapter(
                child: _PlatformRevenueHero(
                  platformRevenue: platformRevenue,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AdminPlatformRevenueReportScreen(
                        requests: widget.requests,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              sliver: const SliverToBoxAdapter(
                child: AdminSectionTitle(title: 'Operations at a glance'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid.count(
                crossAxisCount: 3,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 0.86,
                children: [
                  _AdminStat(
                    icon: LucideIcons.store,
                    value: '${widget.stations.length}',
                    label: 'Stations',
                    tint: AppColors.primary,
                    onTap: () => widget.onOpenTab(1),
                  ),
                  _AdminStat(
                    icon: LucideIcons.award,
                    value: '${pendingRequests.length}',
                    label: 'Requests',
                    tint: AppColors.warning,
                    onTap: () => widget.onOpenTab(2),
                  ),
                  StreamBuilder<List<Plan>>(
                    stream: _activePlans,
                    builder: (context, snapshot) => _AdminStat(
                      icon: LucideIcons.badgeCheck,
                      value: snapshot.hasData
                          ? '${snapshot.data!.length}'
                          : '—',
                      label: 'Plans',
                      tint: AppColors.success,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AdminCatalogScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 14, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(
                      child: AdminSectionTitle(title: 'Subscription requests'),
                    ),
                    TextButton(
                      onPressed: () => widget.onOpenTab(2),
                      child: Text(
                        'See all${pendingRequests.isEmpty ? '' : ' (${pendingRequests.length})'}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              sliver: pendingRequests.isEmpty
                  ? SliverToBoxAdapter(
                      child: AppEmptyState(
                        icon: LucideIcons.award,
                        title: 'All requests are clear',
                        message: 'New subscription requests will appear here.',
                        color: AppColors.violet,
                      ),
                    )
                  : SliverList.separated(
                      itemCount: pendingRequests.take(2).length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _RequestSummaryCard(
                        request: pendingRequests[index],
                        onReview: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AdminSubscriptionRequestDetailsScreen(
                                  request: pendingRequests[index],
                                  onRequestUpdated: widget.onRequestUpdated,
                                ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openNotifications(
    BuildContext context,
    List<AdminStation> pendingStations,
    List<SubscriptionRequest> pendingRequests,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (pendingStations.isEmpty && pendingRequests.isEmpty)
              const AppEmptyState(
                icon: LucideIcons.bell,
                title: 'You’re all caught up',
                message: 'There are no pending items to review.',
              ),
            if (pendingStations.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(
                  icon: LucideIcons.store,
                  size: 42,
                ),
                title: const Text('Station registrations'),
                subtitle: Text(
                  '${pendingStations.length} station${pendingStations.length == 1 ? '' : 's'} need review',
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onOpenTab(1);
                },
              ),
            if (pendingRequests.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(
                  icon: LucideIcons.award,
                  color: AppColors.violet,
                  size: 42,
                ),
                title: const Text('Subscription requests'),
                subtitle: Text(
                  '${pendingRequests.length} request${pendingRequests.length == 1 ? '' : 's'} need review',
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onOpenTab(2);
                },
              ),
          ],
        ),
      ),
    );
  }
}

bool _isInCurrentMonth(DateTime? date, DateTime now) {
  if (date == null) return false;
  final localDate = date.toLocal();
  return localDate.year == now.year && localDate.month == now.month;
}

class _PlatformRevenueHero extends StatelessWidget {
  const _PlatformRevenueHero({
    required this.platformRevenue,
    required this.onTap,
  });

  final double platformRevenue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 168,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.23),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.darkBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: -5,
              child: Icon(
                LucideIcons.chartNoAxesColumn,
                size: 96,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'THIS MONTH\'S PLATFORM REVENUE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  peso(platformRevenue),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Colors.white, fontSize: 30),
                ),
                const Spacer(),
                const Text(
                  'From approved subscriptions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppMetricCard(
      icon: icon,
      value: value,
      label: label,
      color: tint,
      onTap: onTap,
    );
  }
}

class _RequestSummaryCard extends StatelessWidget {
  const _RequestSummaryCard({required this.request, required this.onReview});

  final SubscriptionRequest request;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onReview,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(LucideIcons.store, color: AppColors.primary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.station,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${request.plan} plan · ${request.owner}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: request.status),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  '₱${request.amount.toStringAsFixed(0)} / month',
                  style: const TextStyle(
                    color: AppColors.darkBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(onPressed: onReview, child: const Text('Review')),
            ],
          ),
        ],
      ),
    );
  }
}
