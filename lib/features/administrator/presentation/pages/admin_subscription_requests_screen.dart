import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'admin_management_widgets.dart';
import 'admin_subscription_request_details_screen.dart';
class AdminSubscriptionRequestsScreen extends StatefulWidget {
  const AdminSubscriptionRequestsScreen({
    super.key,
    required this.requests,
    required this.onRequestUpdated,
  });

  final List<SubscriptionRequest> requests;
  final Future<bool> Function(SubscriptionRequest) onRequestUpdated;

  @override
  State<AdminSubscriptionRequestsScreen> createState() =>
      _AdminSubscriptionRequestsScreenState();
}

class _AdminSubscriptionRequestsScreenState
    extends State<AdminSubscriptionRequestsScreen> {
  String _filter = 'Pending';

  @override
  Widget build(BuildContext context) {
    const filters = ['All', 'Pending', 'Approved', 'Rejected'];
    final requests = widget.requests
        .where((request) => _filter == 'All' || request.status == _filter)
        .toList();
    final requestCounts = {
      for (final filter in filters)
        filter: filter == 'All'
            ? widget.requests.length
            : widget.requests.where((request) => request.status == filter).length,
    };

    return DefaultTabController(
      length: filters.length,
      initialIndex: filters.indexOf(_filter),
      child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AdminPageHeader(
              title: 'Subscription requests',
              subtitle: 'Review station plans and payments',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                onTap: (index) => setState(() => _filter = filters[index]),
                tabs: [
                  for (final filter in filters)
                    Tab(text: '$filter (${requestCounts[filter]})'),
                ],
              ),
            ),
            Expanded(
              child: requests.isEmpty
                  ? AdminManagementEmptyState(
                      icon: LucideIcons.award,
                      title: _filter == 'All'
                          ? 'No subscription requests yet'
                          : 'No ${_filter.toLowerCase()} requests',
                      message: _filter == 'Pending'
                          ? 'New subscription requests will appear here.'
                          : 'Choose another status to see its requests.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      itemCount: requests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 11),
                      itemBuilder: (context, index) {
                        final request = requests[index];
                        return _SubscriptionRequestCard(
                          request: request,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AdminSubscriptionRequestDetailsScreen(
                                    request: request,
                                    onRequestUpdated: widget.onRequestUpdated,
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
      ),
    );
  }
}

class _SubscriptionRequestCard extends StatelessWidget {
  const _SubscriptionRequestCard({required this.request, required this.onTap});

  final SubscriptionRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              LucideIcons.award,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.station,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${request.plan} · ${request.owner}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₱${request.amount.toStringAsFixed(0)} / month',
                  style: const TextStyle(
                    color: AppColors.darkBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          AdminStatusBadge(status: request.status),
        ],
      ),
    );
  }
}

