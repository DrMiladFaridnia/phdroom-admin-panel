// تب‌ها و اکشن‌های فضای `/desk/reception` — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:accounting/accounting.dart';
import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intake/intake.dart';
import 'package:screening/screening.dart';
import 'package:waitlist/waitlist.dart';

/// شناسهٔ پایدار تب‌های پذیرش (قبل از فیلتر مجوز).
enum ReceptionOpsTabId {
  today,
  waitlist,
  triage,
}

class ReceptionOpsTabSpec {
  const ReceptionOpsTabSpec({
    required this.id,
    required this.query,
    required this.label,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final ReceptionOpsTabId id;
  final String query;
  final String label;
  final IconData icon;

  /// هر کدام برای نمایش تب کافی است (view یا manage).
  final List<String> viewCodes;

  /// اکشن‌های mutating همان تب.
  final List<String> manageCodes;
}

/// سه تب پذیرش به‌ترتیب UI.
const receptionOpsTabSpecs = <ReceptionOpsTabSpec>[
  ReceptionOpsTabSpec(
    id: ReceptionOpsTabId.today,
    query: 'today',
    label: DeskStrings.todayTab,
    icon: Icons.today_outlined,
    viewCodes: [DeskActions.view, DeskActions.operate],
    manageCodes: [DeskActions.operate],
  ),
  ReceptionOpsTabSpec(
    id: ReceptionOpsTabId.waitlist,
    query: 'waitlist',
    label: DeskStrings.waitlistTab,
    icon: Icons.queue_outlined,
    viewCodes: [WaitlistActions.manage],
    manageCodes: [WaitlistActions.manage],
  ),
  ReceptionOpsTabSpec(
    id: ReceptionOpsTabId.triage,
    query: 'triage',
    label: DeskStrings.triageTab,
    icon: Icons.monitor_heart_outlined,
    viewCodes: [ScreeningActions.view, ScreeningActions.manage],
    manageCodes: [ScreeningActions.manage],
  ),
];

List<ReceptionOpsTabSpec> visibleReceptionOpsTabs(WidgetRef ref) {
  return [
    for (final tab in receptionOpsTabSpecs)
      if (ref.canAnyAction(tab.viewCodes)) tab,
  ];
}

ReceptionOpsTabId? receptionOpsTabIdForQuery(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'waitlist':
    case '1':
      return ReceptionOpsTabId.waitlist;
    case 'triage':
    case '2':
      return ReceptionOpsTabId.triage;
    case 'today':
    case '0':
    case '':
      return ReceptionOpsTabId.today;
    default:
      return ReceptionOpsTabId.today;
  }
}

int receptionOpsVisibleIndexFor(
  List<ReceptionOpsTabSpec> visible,
  String? raw,
) {
  if (visible.isEmpty) return 0;
  final id = receptionOpsTabIdForQuery(raw) ?? ReceptionOpsTabId.today;
  final i = visible.indexWhere((t) => t.id == id);
  return i < 0 ? 0 : i;
}

ReceptionOpsTabId receptionOpsTabIdAt(int originalIndex) {
  if (originalIndex < 0 || originalIndex >= receptionOpsTabSpecs.length) {
    return ReceptionOpsTabId.today;
  }
  return receptionOpsTabSpecs[originalIndex].id;
}

/// عملیات mutating بورد امروز (ورود / لغو / واک‌این).
bool canOperateReceptionDesk(WidgetRef ref) =>
    ref.canAction(DeskActions.operate);

/// پذیرش یک‌کلیکی (intake).
bool canRunReceptionIntake(WidgetRef ref) =>
    ref.canAnyAction(const [IntakeActions.manage, DeskActions.operate]);

/// تسویهٔ سریع پرداخت روی میز.
bool canSettleReceptionPayment(WidgetRef ref) =>
    ref.canAnyAction(const [DeskActions.operate, AccountingActions.settle]);
