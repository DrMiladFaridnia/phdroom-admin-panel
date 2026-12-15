// تقویم، منابع، کارگاه‌ها و پیشنهاد چینش — فضای عملیات یکپارچه

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Provider;
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart'
    show kTabanCenterId, kTabanRegionId;
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/brand_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_selection_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/resources/pages/resources_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/service_catalog/pages/service_catalog_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/topbar/_topbar.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/branch_calendar_studio_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/course_planning_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_suggestions_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/weekly_shift_grid_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/workshops_training_tab.dart';

class CalendarSchedulingWorkspaceView extends ConsumerStatefulWidget {
  const CalendarSchedulingWorkspaceView({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  ConsumerState<CalendarSchedulingWorkspaceView> createState() =>
      _CalendarSchedulingWorkspaceViewState();
}

class _CalendarSchedulingWorkspaceViewState
    extends ConsumerState<CalendarSchedulingWorkspaceView>
    with SingleTickerProviderStateMixin {
  TabController? _tabs;
  int _tabLength = 0;
  bool _pickingCenter = false;
  bool _autoPickAttempted = false;
  bool _branchLoadQueued = false;
  int _branchReq = 0;
  int _branchValue = studioAllBranches;
  List<BranchData> _branches = const [];
  int? _branchesCenterId;
  int? _branchesRegionId;

  int? get _activeBranchId =>
      _branchValue == studioAllBranches ? null : _branchValue;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final resolved = resolveAndSyncCenterScope(context);
      // GHX-FIX1: institute (-1, region>0) is a valid scope — don't force center.
      final hasScope =
          resolved.$1 > 0 || (resolved.$1 == -1 && resolved.$2 > 0);
      if (!hasScope && !_autoPickAttempted) {
        _autoPickAttempted = true;
        _pickCenter();
      }
    });
  }

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  void _syncTabController(int length, {required int preferIndex}) {
    if (length <= 0) {
      _tabs?.dispose();
      _tabs = null;
      _tabLength = 0;
      return;
    }
    if (_tabs != null && _tabLength == length) return;
    final previous = _tabs?.index ?? preferIndex;
    _tabs?.dispose();
    _tabLength = length;
    _tabs = TabController(
      length: length,
      vsync: this,
      initialIndex: previous.clamp(0, length - 1),
    );
  }

  void _onSharedBranch(int? id) {
    setState(() => _branchValue = id ?? studioAllBranches);
  }

  void _queueBranchLoad(int centerId, int regionId) {
    if (centerId <= 0) return;
    if (_branchesCenterId == centerId && _branchesRegionId == regionId) {
      return;
    }
    if (_branchLoadQueued) return;
    _branchLoadQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _branchLoadQueued = false;
      if (!mounted) return;
      _loadBranches(centerId, regionId);
    });
  }

  Future<void> _loadBranches(int centerId, int regionId) async {
    if (centerId <= 0) return;
    if (_branchesCenterId == centerId && _branchesRegionId == regionId) {
      return;
    }
    _branchesCenterId = centerId;
    _branchesRegionId = regionId;
    final req = ++_branchReq;
    try {
      final rows = await ref.read(centersRepositoryProvider).listBranches(
            centerId: centerId,
            regionId: regionId,
          );
      if (!mounted || req != _branchReq) return;
      setState(() {
        _branches = [for (final b in rows) if (b.isActive) b];
        if (_branchValue != studioAllBranches &&
            !_branches.any((b) => b.id == _branchValue)) {
          _branchValue = studioAllBranches;
        }
      });
    } catch (_) {}
  }

  Future<void> _pickCenter() async {
    if (_pickingCenter) return;
    _pickingCenter = true;
    try {
      final selection = Provider.of<CenterSelectionProvider>(
        context,
        listen: false,
      );
      final center = Provider.of<CenterProvider>(context, listen: false);
      if (selection.options.isEmpty) {
        await selection.loadOptions(
          currentCenterId: center.centerId,
          currentRegionId: center.regionId,
        );
      }
      if (!mounted) return;
      await showCenterSelectionDialog(
        context,
        options: selection.options,
        current: selection.selectedOption,
        mandatory: false,
        onSelected: (option) async {
          final primaryFallback = context.primary;
          final (cid, rid) = centerRegionIdsFor(option);
          final result = await selection.selectOption(
            option: option,
            nextUrl: '/calendar-scheduling',
            centerId: cid,
            regionId: rid,
          );
          if (result['success'] != true || !mounted) return;
          Provider.of<CenterProvider>(context, listen: false).setCenter(
            centerId: cid,
            regionId: rid,
            token: result['token'],
          );
          applyOptionTheme(
            Provider.of<DynamicThemeProvider>(context, listen: false),
            primaryFallback,
            option,
          );
          applyOptionBrand(
            Provider.of<BrandProvider>(context, listen: false),
            option,
          );
          await Provider.of<SidebarMenuProvider>(context, listen: false)
              .loadMenus(centerId: cid, regionId: rid);
          if (mounted) setState(() {});
        },
      );
    } finally {
      _pickingCenter = false;
    }
  }

  Widget _tabBody(CalendarOpsTabSpec tab) {
    return switch (tab.id) {
      CalendarOpsTabId.appointments => BranchCalendarStudioView(
          sharedBranchId: _activeBranchId,
          hideInlineBranchPicker: true,
          onSharedBranchChanged: _onSharedBranch,
        ),
      CalendarOpsTabId.shifts => WeeklyShiftGridTab(branchId: _activeBranchId),
      CalendarOpsTabId.services => const Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: ServiceCatalogManageView(embedded: true),
        ),
      CalendarOpsTabId.resources => Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: ResourcesManageView(
            embedded: true,
            branchId: _activeBranchId,
          ),
        ),
      CalendarOpsTabId.workshops =>
        WorkshopsTrainingTab(branchId: _activeBranchId),
      CalendarOpsTabId.suggestions =>
        PlanningSuggestionsTab(branchId: _activeBranchId),
      CalendarOpsTabId.coursePlanning =>
        CoursePlanningTab(branchId: _activeBranchId),
    };
  }

  Widget _noAccess(Color primary) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: StudioVisuals.brandWash(primary),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: primary.withValues(alpha: 0.2)),
              boxShadow: StudioVisuals.shadowLift,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: primary.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 14),
                Text(
                  'دسترسی ندارید',
                  style: StudioVisuals.displayTitle(20, color: primary),
                ),
                const SizedBox(height: 10),
                Text(
                  'برای هیچ‌کدام از بخش‌های تقویم، شیفت، خدمات، منابع، کارگاه‌ها یا پیشنهاد چینش مجوزی ندارید.',
                  textAlign: TextAlign.center,
                  style: StudioVisuals.body(13),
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
    final center = context.watch<CenterProvider>();
    final resolved = resolveAndSyncCenterScope(context);
    final hasCenter = resolved.$1 > 0 ||
        center.centerId > 0 ||
        (resolved.$1 == -1 && resolved.$2 > 0) ||
        (center.centerId == -1 && center.regionId > 0);
    final primary = context.primary;
    final visibleTabs = visibleCalendarOpsTabs(ref);
    final preferIndex = calendarOpsTabIndexFor(visibleTabs, widget.initialTab);
    _syncTabController(visibleTabs.length, preferIndex: preferIndex);

    if (!hasCenter) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: StudioVisuals.canvas,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: StudioVisuals.brandWash(primary),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                    boxShadow: StudioVisuals.shadowLift,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'دفتر زمان',
                        style: StudioVisuals.displayTitle(22, color: primary),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'برای ورود به تقویم و کارگاه‌ها یک مرکز یا موسسه انتخاب کنید',
                        textAlign: TextAlign.center,
                        style: StudioVisuals.body(13),
                      ),
                      const SizedBox(height: 20),
                      AdminButton(
                        label: 'انتخاب مرکز / موسسه',
                        icon: Icons.swap_horiz_rounded,
                        onPressed: _pickCenter,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final cid = center.centerId > 0 ? center.centerId : resolved.$1;
    _queueBranchLoad(cid, center.regionId);

    if (center.centerId == kTabanCenterId && center.regionId <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final c = context.read<CenterProvider>();
        if (c.centerId == kTabanCenterId && c.regionId <= 0) {
          c.setCenter(centerId: kTabanCenterId, regionId: kTabanRegionId);
        }
      });
    }

    final tabs = _tabs;
    if (visibleTabs.isEmpty || tabs == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: StudioVisuals.canvas,
          body: _noAccess(primary),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: StudioVisuals.canvas,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  _OpsBranchPicker(
                    value: _branchValue,
                    branches: _branches,
                    onChanged: (v) => setState(() => _branchValue = v),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: tabs,
                      builder: (context, _) {
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var i = 0; i < visibleTabs.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                _OpsTabChip(
                                  label: visibleTabs[i].label,
                                  icon: visibleTabs[i].icon,
                                  active: tabs.index == i,
                                  primary: primary,
                                  onTap: () => tabs.animateTo(i),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: tabs,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final tab in visibleTabs) _tabBody(tab),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpsBranchPicker extends StatelessWidget {
  const _OpsBranchPicker({
    required this.value,
    required this.branches,
    required this.onChanged,
  });

  final int value;
  final List<BranchData> branches;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: AdminDropdown<int>(
        value: value,
        width: 220,
        items: [
          (studioAllBranches, 'همه شعب / آنلاین'),
          for (final b in branches)
            (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
        ],
        onChanged: (v) => onChanged(v ?? studioAllBranches),
      ),
    );
  }
}

class _OpsTabChip extends StatelessWidget {
  const _OpsTabChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: AdminTokens.animMed,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? primary.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? primary : StudioVisuals.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: active ? primary : StudioVisuals.muted),
              const SizedBox(width: 8),
              Text(
                label,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w800,
                  active ? primary : StudioVisuals.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
