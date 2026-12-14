import 'package:center_plans/center_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules.dart';

/// Read-only module catalog for counseling-center SaaS plans.
class CenterPlanModulesCatalogView extends ConsumerWidget {
  const CenterPlanModulesCatalogView({super.key});

  IconData _groupIcon(String name) {
    switch (name) {
      case 'desk':
        return Icons.desk_outlined;
      case 'clinical':
        return Icons.medical_services_outlined;
      case 'comms':
        return Icons.forum_outlined;
      case 'finance':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.tune_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canManage = ref.watch(canManageCenterPlansProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت پلن مرکز را ندارید.')),
      );
    }

    return AdminPage(
      kpis: [
        AdminKpiData(
          label: 'ماژول‌های قابل انتخاب',
          value: CommerceFormat.qty(centerPlanModuleTotalCount()),
          icon: Icons.extension_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'گروه‌های کارکردی',
          value: CommerceFormat.qty(kCenterPlanModuleGroups.length),
          icon: Icons.category_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'سقف‌های پلن',
          value: '۴',
          icon: Icons.speed_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          Expanded(
            child: Text(
              'کاتالوگ فقط‌خواندنی ماژول‌های تابان — فعال‌سازی از تب «پلن‌ها» انجام می‌شود.',
              style: adminCellStyle(),
            ),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          for (final group in kCenterPlanModuleGroups)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: context.cardBackground,
                borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
                border: Border.all(
                  color: context.outlineVariant.withValues(alpha: 0.75),
                ),
                boxShadow: AdminTokens.softShadow(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AdminTokens.bluePale,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _groupIcon(group.iconName),
                          size: 18,
                          color: AdminTokens.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          group.titleFa,
                          style: AdminText.ts(
                            15,
                            FontWeight.w800,
                            context.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '${CommerceFormat.qty(group.modules.length)} ماژول',
                        style: AdminText.ts(
                          12,
                          FontWeight.w700,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in group.modules)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTokens.headerBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminTokens.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.labelFa,
                                style: AdminText.ts(
                                  13,
                                  FontWeight.w800,
                                  context.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                m.code,
                                style: AdminText.ts(
                                  11,
                                  FontWeight.w600,
                                  AdminTokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
