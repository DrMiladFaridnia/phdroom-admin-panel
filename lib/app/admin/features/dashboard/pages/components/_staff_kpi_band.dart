// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_staff_kpi_band.dart
//
// ردیف کارت‌های آماری — رنگ‌ها از DashPalette تم داینامیک، بدون تکرار.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_twin_scroll.dart';

const Map<String, IconData> _kpiIcons = {
  'girls': Icons.woman_rounded,
  'boys': Icons.man_rounded,
  'successful_marriages': Icons.favorite_rounded,
  'active_requests': Icons.inbox_rounded,
  'active_introductions': Icons.handshake_rounded,
  'customers_total': Icons.groups_rounded,
  'active_cases': Icons.folder_shared_rounded,
  'sessions_month': Icons.event_note_rounded,
  'following_girls': Icons.favorite_border_rounded,
  'following_boys': Icons.person_search_rounded,
  'successful_introductions': Icons.verified_rounded,
  'actions_today': Icons.bolt_rounded,
  'my_cases': Icons.folder_open_rounded,
  'pending_evaluations': Icons.rate_review_rounded,
  'sessions_today': Icons.today_rounded,
  'sessions_upcoming': Icons.upcoming_rounded,
  'cases_need_action': Icons.priority_high_rounded,
  'cases_completed': Icons.task_alt_rounded,
  'registrations_today': Icons.person_add_alt_1_rounded,
  'incomplete_registrations': Icons.pending_actions_rounded,
  'sessions_need_scheduling': Icons.schedule_send_rounded,
  'sessions_cancelled_today': Icons.event_busy_rounded,
};

const List<IconData> _fallbackIcons = [
  Icons.auto_graph_rounded,
  Icons.groups_rounded,
  Icons.volunteer_activism_rounded,
  Icons.article_rounded,
  Icons.people_alt_rounded,
];

class StaffKpiBand extends StatelessWidget {
  const StaffKpiBand({super.key, required this.defs});

  final List<DashboardWidgetDef> defs;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final persona = DashPersona.resolve(context, provider.context);
    final pal = DashPalette.of(context);
    final tiles = <KpiItem>[
      for (final def in defs)
        ...(provider.slot(def.key).as<List<KpiItem>>() ?? const <KpiItem>[]),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();

    final shown = tiles.take(5).toList();
    final used = <int>{};

    return DashPanel(
      accent: persona.accent,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.auto_graph_rounded,
            title: 'شاخص‌های ${persona.roleLabel}',
            subtitle: 'خلاصهٔ زنده از وضعیت امروز شما',
            accent: persona.accent,
            trailing: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: pal.wash(persona.accent, 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: pal.borderOf(persona.accent, 0.22),
                ),
              ),
              child: Text(
                '${shown.length} شاخص',
                style: AdminText.ts(11.5, FontWeight.w800, persona.accent),
              ),
            ),
          ),
          DashboardTwinScroll(
            itemCount: shown.length,
            itemHeight: 176,
            itemBuilder: (index) {
              final item = shown[index];
              var colorIndex = item.key.hashCode.abs() % pal.spectrum.length;
              while (used.contains(colorIndex) &&
                  used.length < pal.spectrum.length) {
                colorIndex = (colorIndex + 1) % pal.spectrum.length;
              }
              used.add(colorIndex);
              final accent = pal.tone(colorIndex);
              final icon = _kpiIcons[item.key] ??
                  _fallbackIcons[index % _fallbackIcons.length];
              return DashMetricCard(
                label: item.label,
                value: faNumber(item.value),
                icon: icon,
                accent: accent,
                changePercent: item.changePercent,
              );
            },
          ),
        ],
      ),
    );
  }
}
