import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/screening/pages/screening_triage_view.dart';
import 'package:smart_admin_app/app/admin/features/waitlist/pages/center_waitlist_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_today_board_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_ui.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_workspace_view.dart';

/// Dedicated mobile app shell for reception — not a shrunk desktop layout.
class ReceptionDeskMobileView extends ConsumerStatefulWidget {
  const ReceptionDeskMobileView({
    super.key,
    this.initialTab,
  });

  final String? initialTab;

  @override
  ConsumerState<ReceptionDeskMobileView> createState() =>
      _ReceptionDeskMobileViewState();
}

class _ReceptionDeskMobileViewState
    extends ConsumerState<ReceptionDeskMobileView> {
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
  void didUpdateWidget(covariant ReceptionDeskMobileView oldWidget) {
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

  void _selectTab(int index, {bool syncUrl = true}) {
    if (_tab == index) return;
    setState(() => _tab = index);
    if (syncUrl && mounted) {
      context.go(
        '/desk/reception?tab=${ReceptionWorkspaceView.tabQuery(index)}',
      );
    }
  }

  void _onCancelOffers(List<WaitlistEntryData> offered) {
    _handoff.value = ReceptionWaitlistHandoff(offered: offered);
    _selectTab(1);
  }

  void _onWaitlistConverted() {
    _handoff.value = const ReceptionWaitlistHandoff();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: ReceptionUi.pageWash()),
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
                          gradient: ReceptionUi.heroWash(),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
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
                              DeskStrings.receptionTitle,
                              style: AdminText.ts(
                                18,
                                FontWeight.w900,
                                ReceptionUi.ink,
                              ),
                            ),
                            Text(
                              switch (_tab) {
                                1 => DeskStrings.waitlistTab,
                                2 => DeskStrings.triageTab,
                                _ => DeskStrings.todayTab,
                              },
                              style: AdminText.ts(
                                12,
                                FontWeight.w600,
                                AdminTokens.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<ReceptionWaitlistHandoff>(
                    valueListenable: _handoff,
                    builder: (context, handoff, _) {
                      return IndexedStack(
                        index: _tab,
                        sizing: StackFit.expand,
                        children: [
                          ReceptionTodayBoardView(
                            compact: true,
                            onOfferedCandidates: _onCancelOffers,
                          ),
                          CenterWaitlistView(
                            highlightOffered: handoff.offered.isEmpty
                                ? null
                                : handoff.offered,
                            onConverted: _onWaitlistConverted,
                          ),
                          const ScreeningTriageView(),
                        ],
                      );
                    },
                  ),
                ),
                ReceptionBottomNav(
                  index: _tab,
                  onChanged: _selectTab,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
