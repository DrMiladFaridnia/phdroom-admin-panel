// Admin · فضای کار سه‌تب پذیرش (امروز / انتظار / تریاژ)

import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/screening/pages/screening_triage_view.dart';
import 'package:smart_admin_app/app/admin/features/waitlist/pages/center_waitlist_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_today_board_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_ui.dart';

/// Handoff after cancel-on-board: switch to waitlist and highlight offered rows.
class ReceptionWaitlistHandoff {
  const ReceptionWaitlistHandoff({this.offered = const []});

  final List<WaitlistEntryData> offered;
}

class ReceptionWorkspaceView extends ConsumerStatefulWidget {
  const ReceptionWorkspaceView({
    super.key,
    this.initialTab,
  });

  /// `today` | `waitlist` | `triage` or `0` | `1` | `2`.
  final String? initialTab;

  static int parseTab(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'waitlist':
      case '1':
        return 1;
      case 'triage':
      case '2':
        return 2;
      case 'today':
      case '0':
      default:
        return 0;
    }
  }

  static String tabQuery(int index) {
    switch (index) {
      case 1:
        return 'waitlist';
      case 2:
        return 'triage';
      default:
        return 'today';
    }
  }

  @override
  ConsumerState<ReceptionWorkspaceView> createState() =>
      _ReceptionWorkspaceViewState();
}

class _ReceptionWorkspaceViewState extends ConsumerState<ReceptionWorkspaceView> {
  late int _tab;
  final _handoff = ValueNotifier<ReceptionWaitlistHandoff>(
    const ReceptionWaitlistHandoff(),
  );

  @override
  void initState() {
    super.initState();
    _tab = ReceptionWorkspaceView.parseTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant ReceptionWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = ReceptionWorkspaceView.parseTab(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _handoff.dispose();
    super.dispose();
  }

  void _selectTabId(ReceptionOpsTabId id, {bool syncUrl = true}) {
    final original = receptionOpsTabSpecs.indexWhere((t) => t.id == id);
    if (original < 0 || _tab == original) return;
    setState(() => _tab = original);
    if (syncUrl && mounted) {
      final query = receptionOpsTabSpecs[original].query;
      context.go('/desk/reception?tab=$query');
    }
  }

  void _selectVisible(int visibleIndex, List<ReceptionOpsTabSpec> visible) {
    if (visibleIndex < 0 || visibleIndex >= visible.length) return;
    _selectTabId(visible[visibleIndex].id);
  }

  void _onCancelOffers(List<WaitlistEntryData> offered) {
    _handoff.value = ReceptionWaitlistHandoff(offered: offered);
    _selectTabId(ReceptionOpsTabId.waitlist);
  }

  void _onWaitlistConverted() {
    _handoff.value = const ReceptionWaitlistHandoff();
  }

  Widget _tabBody(ReceptionOpsTabSpec tab, ReceptionWaitlistHandoff handoff) {
    return switch (tab.id) {
      ReceptionOpsTabId.today => ReceptionTodayBoardView(
          onOfferedCandidates: _onCancelOffers,
        ),
      ReceptionOpsTabId.waitlist => CenterWaitlistView(
          highlightOffered: handoff.offered.isEmpty ? null : handoff.offered,
          onConverted: _onWaitlistConverted,
        ),
      ReceptionOpsTabId.triage => const ScreeningTriageView(),
    };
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
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ReceptionUi.line),
              boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: ReceptionUi.forest.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 14),
                Text(
                  'دسترسی ندارید',
                  style: AdminText.ts(18, FontWeight.w900, ReceptionUi.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  'برای هیچ‌کدام از بخش‌های پذیرش، صف انتظار یا تریاژ مجوزی ندارید.',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted),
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
    final visibleTabs = visibleReceptionOpsTabs(ref);
    if (visibleTabs.isEmpty) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: ReceptionUi.pageWash()),
          child: _noAccess(),
        ),
      );
    }

    final preferId =
        receptionOpsTabIdForQuery(widget.initialTab) ?? ReceptionOpsTabId.today;
    var visibleIndex = visibleTabs.indexWhere((t) => t.id == preferId);
    if (visibleIndex < 0) {
      final currentId = receptionOpsTabIdAt(_tab);
      visibleIndex = visibleTabs.indexWhere((t) => t.id == currentId);
      if (visibleIndex < 0) visibleIndex = 0;
    }
    final activeId = visibleTabs[visibleIndex].id;
    final activeOriginal =
        receptionOpsTabSpecs.indexWhere((t) => t.id == activeId);
    if (activeOriginal >= 0 && _tab != activeOriginal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tab != activeOriginal) setState(() => _tab = activeOriginal);
      });
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: ReceptionUi.pageWash()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: ReceptionUi.heroWash(),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DeskStrings.receptionTitle,
                              style: AdminText.ts(
                                20,
                                FontWeight.w900,
                                ReceptionUi.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'فرماندهی جریان مراجع · امروز / انتظار / تریاژ',
                              style: AdminText.ts(
                                12.5,
                                FontWeight.w600,
                                AdminTokens.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ReceptionSegmentedTabs(
                    index: visibleIndex,
                    labels: [for (final t in visibleTabs) t.label],
                    icons: [for (final t in visibleTabs) t.icon],
                    onChanged: (i) => _selectVisible(i, visibleTabs),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<ReceptionWaitlistHandoff>(
                valueListenable: _handoff,
                builder: (context, handoff, _) {
                  return IndexedStack(
                    index: visibleIndex,
                    sizing: StackFit.expand,
                    children: [
                      for (final tab in visibleTabs) _tabBody(tab, handoff),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
