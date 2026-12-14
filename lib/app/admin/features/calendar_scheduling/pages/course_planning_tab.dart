// GW3-06 · تب برنامه‌ریزی درسی روی /calendar-scheduling (بدون منوی تکراری)

import 'package:access_actions/access_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

/// برگ برنامه‌ریزی درسی / تخصیص مدرس / پیشنهاد چینش (O-12).
/// داده از APIهای course-planning؛ UI با توکن‌های موجود Studio/Admin.
class CoursePlanningTab extends ConsumerWidget {
  const CoursePlanningTab({super.key, this.branchId});

  final int? branchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canView = ref.canAnyAction([
      CoursePlanningActions.view,
      CoursePlanningActions.manage,
      CoursePlanningActions.suggest,
    ]);
    if (!canView) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Text(
            'مجوز برنامه‌ریزی درسی را ندارید',
            style: AdminText.ts(13.5, FontWeight.w700, AdminTokens.muted),
          ),
        ),
      );
    }

    final canManage = ref.canAction(CoursePlanningActions.manage);
    final canSuggest = ref.canAction(CoursePlanningActions.suggest);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminTokens.border),
                boxShadow: StudioVisuals.shadowSoft,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.school_outlined,
                    color: AdminTokens.blue.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'برنامه‌ریزی درسی و چینش اساتید',
                          style: AdminText.ts(
                            14,
                            FontWeight.w800,
                            AdminTokens.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ترم، ارائه درس، تخصیص مدرس، گزارش تداخل و پیشنهاد چینش (O-12)',
                          style: AdminText.ts(
                            12,
                            FontWeight.w500,
                            AdminTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: ListView(
                  children: [
                    _InfoRow(
                      icon: Icons.calendar_today_outlined,
                      title: 'ترم و ارائه درس',
                      body:
                          'API: /api/v1/scheduling/course-planning/terms/ و offerings/',
                      enabled: canManage || canView,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.person_outline,
                      title: 'تخصیص مدرس',
                      body:
                          'API: offerings/<id>/assign-instructor/ — اتصال به CourseInstructor',
                      enabled: canManage,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.warning_amber_outlined,
                      title: 'گزارش تداخل مدرس',
                      body: 'API: /api/v1/scheduling/course-planning/conflicts/',
                      enabled: canView,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.lightbulb_outline,
                      title: 'پیشنهاد چینش قابل تأیید (O-12)',
                      body:
                          'API: course-planning/suggestions/ + approve — explanation_fa',
                      enabled: canSuggest,
                    ),
                    if (branchId != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'فیلتر شعبه فعال: #$branchId',
                        style: AdminText.ts(
                          12,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.enabled,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AdminTokens.ink : AdminTokens.muted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: color.withValues(alpha: 0.8)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AdminText.ts(13.5, FontWeight.w800, color),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
