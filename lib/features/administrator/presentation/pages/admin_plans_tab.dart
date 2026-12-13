import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/format.dart';
import '../../../../model/plan.dart';
import '../../../../services/plan_service.dart';
import '../../../../theme/app_colors.dart';
import '../widgets/admin_widgets.dart';
import 'admin_catalog_widgets.dart';
import 'admin_plan_form_dialog.dart';

class AdminPlansTab extends StatefulWidget {
  const AdminPlansTab({super.key});

  @override
  State<AdminPlansTab> createState() => _AdminPlansTabState();
}

class _AdminPlansTabState extends State<AdminPlansTab> {
  late final PlanService _service = PlanService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Plan>>(
      stream: _service.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminCatalogMessage(
            message: 'Unable to load subscription plans.',
          );
        }
        if (!snapshot.hasData) {
          return const AdminCatalogMessage(loading: true);
        }
        final plans = snapshot.data!;
        return Scaffold(
          body: plans.isEmpty
              ? const AdminCatalogMessage(
                  message: 'No plans yet. Add a plan to let owners subscribe.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                  itemCount: plans.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final plan = plans[index];
                    return AdminCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  plan.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Text(
                                peso(plan.price),
                                style: const TextStyle(
                                  color: AppColors.darkBlue,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _editPlan(context, plan);
                                  } else if (action == 'delete') {
                                    _deletePlan(context, plan);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit plan'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete plan'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '${plan.periodLabel} · ${plan.orderLimitText} · ${plan.riderLimitText}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          if (plan.features.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              plan.features.join(' · '),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              plan.isActive
                                  ? 'Available to owners'
                                  : 'Hidden from owners',
                            ),
                            value: plan.isActive,
                            onChanged: (value) =>
                                _setPlanActive(context, plan, value),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editPlan(context),
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add plan'),
          ),
        );
      },
    );
  }

  Future<void> _editPlan(BuildContext context, [Plan? plan]) async {
    final updated = await showDialog<Plan>(
      context: context,
      builder: (_) => AdminPlanFormDialog(plan: plan),
    );
    if (updated == null || !context.mounted) return;
    final success = await _service.savePlan(updated);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to save this plan.',
      'Plan saved.',
    );
  }

  Future<void> _setPlanActive(
    BuildContext context,
    Plan plan,
    bool isActive,
  ) async {
    final success = await _service.setActive(plan.id, isActive);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to update this plan.',
      isActive ? 'Plan activated.' : 'Plan hidden from owners.',
    );
  }

  Future<void> _deletePlan(BuildContext context, Plan plan) async {
    final confirmed = await confirmCatalogDelete(context, plan.name);
    if (!confirmed || !context.mounted) return;
    final success = await _service.deletePlan(plan.id);
    if (!context.mounted) return;
    showCatalogResult(
      context,
      success,
      _service.errorMessage ?? 'Unable to delete this plan.',
      'Plan deleted.',
    );
  }
}
