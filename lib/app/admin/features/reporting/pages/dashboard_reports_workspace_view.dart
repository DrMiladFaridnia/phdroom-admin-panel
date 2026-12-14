// Admin · داشبورد و گزارش‌ها (Taban unified)
// Tab 1: پیشخوان امروز · Tab 2: گزارش‌های مدیریتی
// Visual Admin UI Kit only — no raw data tables.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/indicators_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/reporting_ops_permissions.dart';

class DashboardReportsWorkspaceView extends ConsumerStatefulWidget {
  const DashboardReportsWorkspaceView({super.key, this.initialTab});

  /// `today` | `reports` or `0` | `1`.
  final String? initialTab;

  static int parseTab(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'reports':
      case 'report':
      case 'management':
      case '1':
        return 1;
      case 'today':
      case 'desk':
      case '0':
      default:
        return 0;
    }
  }

  static String tabQuery(int index) => index == 1 ? 'reports' : 'today';

  @override
  ConsumerState<DashboardReportsWorkspaceView> createState() =>
      _DashboardReportsWorkspaceViewState();
}

class _DashboardReportsWorkspaceViewState
    extends ConsumerState<DashboardReportsWorkspaceView> {
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = DashboardReportsWorkspaceView.parseTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant DashboardReportsWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = DashboardReportsWorkspaceView.parseTab(widget.initialTab);
    }
  }

  void _selectTabId(ReportingOpsTabId id) {
    final original = reportingOpsTabSpecs.indexWhere((t) => t.id == id);
    if (original < 0 || _tab == original) return;
    setState(() => _tab = original);
    if (!mounted) return;
    context.go(
      '/reporting/indicators?tab=${reportingOpsTabSpecs[original].query}',
    );
  }

  Widget _tabBody(ReportingOpsTabSpec tab) {
    return switch (tab.id) {
      ReportingOpsTabId.today => _todayBody(context),
      ReportingOpsTabId.reports => const IndicatorsView(embedded: true),
    };
  }

  Widget _todayBody(BuildContext context) {
    final centerId = p.Provider.of<CenterProvider>(context).centerId;
    if (isTabanCenter(centerId)) {
      return const TabanDashboardView(embedded: true);
    }
    return const CenterDeskDashboardResponsiveView(embedded: true);
  }

  Widget _noAccess() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(TabanDash.radiusXl),
              border: Border.all(color: TabanDash.line),
              boxShadow: TabanDash.softLift(),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: TabanDash.forest.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 14),
                Text(
                  'دسترسی ندارید',
                  style: AdminText.ts(18, FontWeight.w900, TabanDash.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  'برای پیشخوان امروز یا گزارش‌های مدیریتی مجوزی ندارید.',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleTabs = visibleReportingOpsTabs(ref);
    if (visibleTabs.isEmpty) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: TabanDash.pageWash()),
          child: _noAccess(),
        ),
      );
    }

    final prefer = reportingOpsTabIdForQuery(widget.initialTab);
    var visibleIndex = visibleTabs.indexWhere((t) => t.id == prefer);
    if (visibleIndex < 0) {
      final currentId = _tab >= 0 && _tab < reportingOpsTabSpecs.length
          ? reportingOpsTabSpecs[_tab].id
          : ReportingOpsTabId.today;
      visibleIndex = visibleTabs.indexWhere((t) => t.id == currentId);
      if (visibleIndex < 0) visibleIndex = 0;
    }
    final activeId = visibleTabs[visibleIndex].id;
    final activeOriginal = reportingOpsTabSpecs.indexWhere(
      (t) => t.id == activeId,
    );
    if (activeOriginal >= 0 && _tab != activeOriginal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tab != activeOriginal) setState(() => _tab = activeOriginal);
      });
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(TabanDash.radiusXl),
                  border: Border.all(color: TabanDash.line),
                  boxShadow: TabanDash.softLift(),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < visibleTabs.length; i++)
                      Expanded(
                        child: _TabChip(
                          label: visibleTabs[i].label,
                          icon: visibleTabs[i].icon,
                          selected: visibleIndex == i,
                          onTap: () => _selectTabId(visibleTabs[i].id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: visibleIndex,
                sizing: StackFit.expand,
                children: [for (final tab in visibleTabs) _tabBody(tab)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : TabanDash.muted;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TabanDash.radiusLg),
        child: AnimatedContainer(
          duration: TabanDash.anim,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? TabanDash.heroWash() : null,
            borderRadius: BorderRadius.circular(TabanDash.radiusLg),
            boxShadow: selected ? TabanDash.softLift(TabanDash.forest) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(label, style: AdminText.ts(13, FontWeight.w700, fg)),
            ],
          ),
        ),
      ),
    );
  }
}
