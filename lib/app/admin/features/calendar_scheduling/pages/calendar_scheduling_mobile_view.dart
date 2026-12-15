// تقویم — نسخهٔ اپ «دفتر زمان» با تب‌های عملیات
// با appChromeModeOf (<۹۰۰) در مرورگر هم همین فایل نمایش داده می‌شود.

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
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_suggestions_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/weekly_shift_grid_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/course_planning_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/workshops_training_tab.dart';

class CalendarSchedulingMobileView extends ConsumerStatefulWidget {
  const CalendarSchedulingMobileView({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  ConsumerState<CalendarSchedulingMobileView> createState() =>
      _CalendarSchedulingMobileViewState();
}

class _CalendarSchedulingMobileViewState
    extends ConsumerState<CalendarSchedulingMobileView> {
  late int _tab;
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

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, calendarOpsTabSpecs.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final resolved = resolveAndSyncCenterScope(context);
      if (resolved.$1 <= 0 && !_autoPickAttempted) {
        _autoPickAttempted = true;
        _pickCenter();
      }
    });
  }

  Widget _tabBody(CalendarOpsTabSpec tab) {
    return switch (tab.id) {
      CalendarOpsTabId.appointments => BranchCalendarStudioView(
          appLayout: true,
          sharedBranchId: _activeBranchId,
          hideInlineBranchPicker: true,
          onSharedBranchChanged: _onSharedBranch,
        ),
      CalendarOpsTabId.shifts => WeeklyShiftGridTab(branchId: _activeBranchId),
      CalendarOpsTabId.services => const Padding(
          padding: EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: ServiceCatalogManageView(embedded: true),
        ),
      CalendarOpsTabId.resources => Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: ResourcesManageView(
            embedded: true,
            branchId: _activeBranchId,
          ),
        ),
      CalendarOpsTabId.workshops => WorkshopsTrainingTab(
          appLayout: true,
          branchId: _activeBranchId,
        ),
      CalendarOpsTabId.suggestions =>
        PlanningSuggestionsTab(branchId: _activeBranchId),
      CalendarOpsTabId.coursePlanning =>
        CoursePlanningTab(branchId: _activeBranchId),
    };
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

  @override
  Widget build(BuildContext context) {
    final center = context.watch<CenterProvider>();
    final resolved = resolveAndSyncCenterScope(context);
    final hasCenter = resolved.$1 > 0 ||
        center.centerId > 0 ||
        (resolved.$1 == -1 && resolved.$2 > 0) ||
        (center.centerId == -1 && center.regionId > 0);
    final primary = context.primary;

    if (!hasCenter) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: StudioVisuals.canvas,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: StudioVisuals.brandWash(primary),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'دفتر زمان',
                        style: StudioVisuals.displayTitle(20, color: primary),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'مرکز یا موسسه را انتخاب کنید',
                        style: StudioVisuals.body(13),
                      ),
                      const SizedBox(height: 16),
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

    final visibleTabs = visibleCalendarOpsTabs(ref);
    if (visibleTabs.isEmpty) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: StudioVisuals.canvas,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: StudioVisuals.brandWash(primary),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 32,
                        color: primary.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'دسترسی ندارید',
                        style: StudioVisuals.displayTitle(18, color: primary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'برای هیچ‌کدام از بخش‌های تقویم، شیفت، خدمات، منابع یا کارگاه‌ها مجوزی ندارید.',
                        textAlign: TextAlign.center,
                        style: StudioVisuals.body(13),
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

    final mapped = calendarOpsTabIndexFor(visibleTabs, widget.initialTab);
    if (_tab >= visibleTabs.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _tab = mapped.clamp(0, visibleTabs.length - 1));
      });
    }

    final active = _tab.clamp(0, visibleTabs.length - 1);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: StudioVisuals.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _OpsBranchPicker(
                      value: _branchValue,
                      branches: _branches,
                      expand: true,
                      onChanged: (v) => setState(() => _branchValue = v),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < visibleTabs.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            _Seg(
                              label: visibleTabs[i].shortLabel,
                              active: active == i,
                              primary: primary,
                              onTap: () => setState(() => _tab = i),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AdminTokens.animMed,
                  child: KeyedSubtree(
                    key: ValueKey(visibleTabs[active].id),
                    child: _tabBody(visibleTabs[active]),
                  ),
                ),
              ),
            ],
          ),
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
    this.expand = false,
  });

  final int value;
  final List<BranchData> branches;
  final ValueChanged<int> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return AdminDropdown<int>(
      value: value,
      width: expand ? double.infinity : 220,
      items: [
        (studioAllBranches, 'همه شعب / آنلاین'),
        for (final b in branches)
          (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
      ],
      onChanged: (v) => onChanged(v ?? studioAllBranches),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({
    required this.label,
    required this.active,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: AdminTokens.animFast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? primary.withValues(alpha: 0.14) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? primary : StudioVisuals.line,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AdminText.ts(
            12.5,
            FontWeight.w800,
            active ? primary : StudioVisuals.muted,
          ),
        ),
      ),
    );
  }
}
