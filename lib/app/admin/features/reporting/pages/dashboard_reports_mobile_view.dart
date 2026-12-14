// Mobile app shell for Taban «داشبورد و گزارش‌ها» — dedicated app chrome,
// not a responsive squeeze of the desktop workspace.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/dashboard_reports_workspace_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/indicators_view.dart';

class DashboardReportsMobileView extends StatefulWidget {
  const DashboardReportsMobileView({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<DashboardReportsMobileView> createState() =>
      _DashboardReportsMobileViewState();
}

class _DashboardReportsMobileViewState
    extends State<DashboardReportsMobileView> {
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = DashboardReportsWorkspaceView.parseTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant DashboardReportsMobileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = DashboardReportsWorkspaceView.parseTab(widget.initialTab);
    }
  }

  void _selectTab(int index) {
    if (_tab == index) return;
    setState(() => _tab = index);
    if (!mounted) return;
    context.go(
      '/reporting/indicators?tab=${DashboardReportsWorkspaceView.tabQuery(index)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final centerId = context.watch<CenterProvider>().centerId;
    final today = isTabanCenter(centerId)
        ? const TabanDashboardView(embedded: true)
        : const CenterDeskDashboardMobileView(showBottomChrome: false);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: TabanDash.heroWash(),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: TabanDash.softLift(TabanDash.forest),
                        ),
                        child: const Icon(
                          Icons.dashboard_customize_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'داشبورد و گزارش‌ها',
                              style: AdminText.ts(
                                17,
                                FontWeight.w900,
                                TabanDash.ink,
                              ),
                            ),
                            Text(
                              _tab == 1 ? 'گزارش‌های مدیریتی' : 'پیشخوان امروز',
                              style: AdminText.ts(
                                12,
                                FontWeight.w600,
                                TabanDash.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    sizing: StackFit.expand,
                    children: [today, const IndicatorsView(embedded: true)],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: TabanDash.line),
                      boxShadow: TabanDash.softLift(TabanDash.forest),
                    ),
                    child: Row(
                      children: [
                        _NavItem(
                          icon: Icons.today_rounded,
                          label: 'پیشخوان',
                          selected: _tab == 0,
                          onTap: () => _selectTab(0),
                        ),
                        _NavItem(
                          icon: Icons.insights_rounded,
                          label: 'گزارش‌ها',
                          selected: _tab == 1,
                          onTap: () => _selectTab(1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: TabanDash.anim,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: selected ? TabanDash.heroWash() : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : TabanDash.muted,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: AdminText.ts(
                    11.5,
                    FontWeight.w800,
                    selected ? Colors.white : TabanDash.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
