// Lifecycle menu and dialogs for one clinical case.
// Transitions follow the case state machine. Missing backend methods fall
// back to transition / addMember / revokeMember and surface a toast.

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/timeline/timeline_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class _StaffOpt {
  const _StaffOpt(this.id, this.name);
  final int id;
  final String name;
}

void publishCaseUpdate(
  WidgetRef ref,
  ClinicalCaseData row,
  ValueChanged<ClinicalCaseData> onUpdated,
) {
  onUpdated(row);
  ref.invalidate(caseTimelineProvider);
}

Future<List<_StaffOpt>> _loadStaff(BuildContext context, WidgetRef ref) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  try {
    final rows = await ref.read(clinicalCasesRepositoryProvider).listStaff(
          centerId: centerId,
          regionId: regionId,
        );
    if (rows.isNotEmpty) {
      return [for (final s in rows) _StaffOpt(s.userId, s.fullName)];
    }
  } catch (_) {}
  try {
    final providers = await ref.read(profilesRepositoryProvider).listProviders(
          centerId: centerId,
          regionId: regionId,
        );
    return [
      for (final person in providers)
        _StaffOpt(
          person.userProfileId ?? person.id,
          person.fullName.trim().isEmpty ? 'مشاور' : person.fullName.trim(),
        ),
    ];
  } catch (_) {
    return const [];
  }
}

String _composeNote(String reason, String note, Map<String, dynamic>? payload) {
  final lines = <String>[
    if (reason.trim().isNotEmpty) 'دلیل: ${reason.trim()}',
    if (note.trim().isNotEmpty) note.trim(),
  ];
  if (payload != null) {
    final until = payload['until'];
    final destType = payload['destination_type'];
    final destId = payload['destination_id'];
    final handover = payload['handover_note'];
    final summary = payload['closing_summary'];
    if (until != null && '$until'.trim().isNotEmpty) {
      lines.add('تا تاریخ: $until');
    }
    if (destType != null) {
      lines.add('مقصد: $destType ${destId ?? ''}'.trim());
    }
    if (handover != null && '$handover'.trim().isNotEmpty) {
      lines.add('یادداشت تحویل: $handover');
    }
    if (summary != null && '$summary'.trim().isNotEmpty) {
      lines.add('خلاصه اختتام: $summary');
    }
    if (payload['cancel_future_sessions'] == true) {
      lines.add('لغو جلسات آینده: بله');
    }
    if (payload.containsKey('leave_unpaid')) {
      lines.add(
        payload['leave_unpaid'] == true
            ? 'صورت‌حساب‌های پرداخت‌نشده بمانند'
            : 'صورت‌حساب‌های پرداخت‌نشده تسویه شوند',
      );
    }
  }
  return lines.join('\n');
}

Future<ClinicalCaseData> _transitionCase(
  BuildContext context,
  WidgetRef ref, {
  required int caseId,
  required String toStatus,
  required String reason,
  String note = '',
  Map<String, dynamic>? payload,
}) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  final repo = ref.read(clinicalCasesRepositoryProvider);
  final composed = _composeNote(reason, note, payload);
  final p = payload ?? const <String, dynamic>{};
  return repo.transition(
    caseId,
    toStatus,
    centerId: centerId,
    regionId: regionId,
    reasonCode: 'case_management',
    note: composed,
    holdUntil: p['hold_until']?.toString() ?? p['until']?.toString(),
    destinationType: p['destination_type']?.toString(),
    destinationId: p['destination_id'] is int
        ? p['destination_id'] as int
        : int.tryParse('${p['destination_id'] ?? ''}'),
    destinationLabel: p['destination_label']?.toString(),
    handoverNote: p['handover_note']?.toString(),
    closingSummary: p['closing_summary']?.toString(),
    cancelFutureSessions: p['cancel_future_sessions'] == true,
    leaveUnpaidOpen: p['leave_unpaid_open'] != false,
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: title,
    subtitle: message,
    icon: Icons.help_outline_rounded,
    width: 460,
    height: 280,
    body: const SizedBox.shrink(),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'تأیید',
        icon: Icons.check_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  busy.dispose();
  return ok == true;
}

Future<void> showEditClientDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required String clientName,
  required Future<void> Function() onReload,
}) async {
  if (!ref.read(canManageClientsProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return;
  }
  final nameCtrl = TextEditingController(
    text: clientName.trim().isEmpty ? row.clientName : clientName,
  );
  final phoneCtrl = TextEditingController(text: row.clientPhone);
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: 'ویرایش اطلاعات مراجع',
    subtitle: 'نام و تلفن در پروندهٔ مراجع ذخیره می‌شود',
    icon: Icons.person_outline,
    width: 500,
    height: 420,
    body: SingleChildScrollView(
      child: Column(
        children: [
          KitTextField(
            controller: nameCtrl,
            label: 'نام کامل',
            icon: Icons.badge_outlined,
            required: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: phoneCtrl,
            label: 'تلفن',
            icon: Icons.phone_outlined,
            ltr: true,
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        icon: Icons.check_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final name = nameCtrl.text.trim();
  final phone = phoneCtrl.text.trim();
  nameCtrl.dispose();
  phoneCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  if (name.isEmpty) {
    ToastService().showError(context, 'نام مراجع لازم است');
    return;
  }
  final (centerId, regionId) = caseWorkspaceScope(context);
  try {
    await ref.read(profilesRepositoryProvider).updateClient(
          row.primaryClientId,
          {'full_name': name, 'phone': phone},
          centerId: centerId,
          regionId: regionId,
        );
  } catch (_) {
    if (context.mounted) {
      ToastService().showError(context, 'ویرایش اطلاعات مراجع ناموفق بود');
    }
    return;
  }
  if (!context.mounted) return;
  ToastService().showSuccess(context, 'اطلاعات مراجع ذخیره شد');
  await onReload();
}

Future<void> showAssignCounselorDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  final allowed = ref.read(canAssignCounselorProvider);
  if (!allowed) {
    ToastService().showError(context, actionDeniedTooltip);
    return;
  }
  final staff = await _loadStaff(context, ref);
  if (!context.mounted) return;
  if (staff.isEmpty) {
    ToastService().showError(context, 'همکاری برای انتخاب پیدا نشد');
    return;
  }
  var userId = staff.first.id;
  final reasonCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: row.counselorName.trim().isEmpty ? 'تعیین مشاور' : 'تغییر مشاور',
    subtitle: 'دلیل تغییر الزامی است',
    icon: Icons.psychology_outlined,
    width: 520,
    height: 520,
    body: StatefulBuilder(
      builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitFieldLabel('مشاور'),
            AdminDropdown<int>(
              value: userId,
              items: [for (final s in staff) (s.id, s.name)],
              onChanged: (v) => setLocal(() => userId = v ?? userId),
            ),
            const SizedBox(height: 12),
            KitTextField(
              controller: reasonCtrl,
              label: 'دلیل',
              icon: Icons.notes_outlined,
              required: true,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            KitTextField(
              controller: noteCtrl,
              label: 'یادداشت (اختیاری)',
              icon: Icons.edit_note_outlined,
              maxLines: 3,
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت',
        icon: Icons.check_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final reason = reasonCtrl.text.trim();
  final note = noteCtrl.text.trim();
  reasonCtrl.dispose();
  noteCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  if (reason.isEmpty) {
    ToastService().showError(context, 'دلیل تعیین مشاور لازم است');
    return;
  }
  try {
    final updated = await _assignCounselor(
      context,
      ref,
      caseId: row.id,
      userId: userId,
      reason: reason,
      note: note,
    );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
    ToastService().showSuccess(context, 'مشاور پرونده ثبت شد');
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'تعیین مشاور ناموفق بود');
  }
}

Future<ClinicalCaseData> _assignCounselor(
  BuildContext context,
  WidgetRef ref, {
  required int caseId,
  required int userId,
  required String reason,
  required String note,
}) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  final repo = ref.read(clinicalCasesRepositoryProvider);
  try {
    return await repo.assignCounselor(
      caseId,
      userId: userId,
      reason: reason,
      note: note,
      centerId: centerId,
      regionId: regionId,
    );
  } catch (_) {
    // Fall through to member swap if dedicated endpoint fails.
  }
  final members = await repo.listMembers(
    caseId,
    centerId: centerId,
    regionId: regionId,
    reasonCode: clinicalCaseFixedReason,
  );
  for (final member in members) {
    if (member.isActive && member.roleInCase == 'provider') {
      await repo.revokeMember(
        caseId,
        member.id,
        centerId: centerId,
        regionId: regionId,
        reasonCode: clinicalCaseFixedReason,
      );
    }
  }
  await repo.addMember(
    caseId,
    {
      'user_id': userId,
      'role_in_case': 'provider',
      'reason': reason,
      if (note.isNotEmpty) 'note': note,
    },
    centerId: centerId,
    regionId: regionId,
    reasonCode: clinicalCaseFixedReason,
  );
  return repo.getCase(
    caseId,
    centerId: centerId,
    regionId: regionId,
    reasonCode: clinicalCaseFixedReason,
  );
}

Future<void> showSuspendCaseDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  final reasonCtrl = TextEditingController();
  final untilCtrl = TextEditingController();
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: 'تعلیق پرونده',
    subtitle: 'دلیل تعلیق را بنویسید',
    icon: Icons.pause_circle_outline,
    width: 500,
    height: 440,
    body: SingleChildScrollView(
      child: Column(
        children: [
          KitTextField(
            controller: reasonCtrl,
            label: 'دلیل',
            icon: Icons.notes_outlined,
            required: true,
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: untilCtrl,
            label: 'تا تاریخ (اختیاری)',
            hint: '1404/01/01',
            icon: Icons.event_outlined,
            ltr: true,
          ),
        ],
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'تعلیق',
        icon: Icons.pause_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final reason = reasonCtrl.text.trim();
  final until = untilCtrl.text.trim();
  reasonCtrl.dispose();
  untilCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  if (reason.isEmpty) {
    ToastService().showError(context, 'دلیل تعلیق لازم است');
    return;
  }
  try {
    final updated = await _transitionCase(
      context,
      ref,
      caseId: row.id,
      toStatus: 'on_hold',
      reason: reason,
      payload: {if (until.isNotEmpty) 'until': until},
    );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
    ToastService().showSuccess(context, ClinicalCasesStrings.statusUpdated);
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'تعلیق پرونده ناموفق بود');
  }
}

Future<void> showReopenCaseDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  final reasonCtrl = TextEditingController();
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: 'بازگشت به باز',
    subtitle: 'دلیل بازگشت پرونده به وضعیت باز',
    icon: Icons.lock_open_outlined,
    width: 500,
    height: 380,
    body: KitTextField(
      controller: reasonCtrl,
      label: 'دلیل',
      icon: Icons.notes_outlined,
      required: true,
      maxLines: 3,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'بازگشت به باز',
        icon: Icons.lock_open_outlined,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final reason = reasonCtrl.text.trim();
  reasonCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  if (reason.isEmpty) {
    ToastService().showError(context, 'دلیل لازم است');
    return;
  }
  try {
    final updated = await _transitionCase(
      context,
      ref,
      caseId: row.id,
      toStatus: 'open',
      reason: reason,
    );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
    ToastService().showSuccess(context, ClinicalCasesStrings.statusUpdated);
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'بازگشت پرونده ناموفق بود');
  }
}

Future<void> showTransferCaseDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  if (!ref.read(canTransferClinicalCasesProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return;
  }
  final staff = await _loadStaff(context, ref);
  if (!context.mounted) return;
  var destType = 'counselor';
  int? counselorId = staff.isEmpty ? null : staff.first.id;
  final destIdCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();
  final handoverCtrl = TextEditingController();
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: 'انتقال پرونده',
    subtitle: 'مقصد، دلیل و یادداشت تحویل',
    icon: Icons.swap_horiz_rounded,
    width: 540,
    height: 620,
    body: StatefulBuilder(
      builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitFieldLabel('نوع مقصد'),
            AdminDropdown<String>(
              value: destType,
              items: const [
                ('counselor', 'مشاور'),
                ('branch', 'شعبه'),
                ('center', 'مرکز'),
              ],
              onChanged: (v) => setLocal(() => destType = v ?? destType),
            ),
            const SizedBox(height: 12),
            if (destType == 'counselor')
              staff.isEmpty
                  ? Text(
                      'مشاوری برای انتخاب نیست. شناسه را در نوع دیگر وارد کنید.',
                      style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const KitFieldLabel('مشاور مقصد'),
                        AdminDropdown<int>(
                          value: counselorId,
                          items: [for (final s in staff) (s.id, s.name)],
                          onChanged: (v) =>
                              setLocal(() => counselorId = v ?? counselorId),
                        ),
                      ],
                    )
            else
              KitTextField(
                controller: destIdCtrl,
                label: destType == 'branch' ? 'شناسه شعبه' : 'شناسه مرکز',
                icon: Icons.tag_outlined,
                ltr: true,
                required: true,
                keyboardType: TextInputType.number,
              ),
            const SizedBox(height: 12),
            KitTextField(
              controller: reasonCtrl,
              label: 'دلیل',
              icon: Icons.notes_outlined,
              required: true,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            KitTextField(
              controller: handoverCtrl,
              label: 'یادداشت تحویل',
              icon: Icons.handshake_outlined,
              maxLines: 3,
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ادامه',
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final reason = reasonCtrl.text.trim();
  final handover = handoverCtrl.text.trim();
  final typedId = int.tryParse(destIdCtrl.text.trim());
  reasonCtrl.dispose();
  handoverCtrl.dispose();
  destIdCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  final destId = destType == 'counselor' ? counselorId : typedId;
  if (reason.isEmpty || destId == null) {
    ToastService().showError(context, 'مقصد و دلیل انتقال لازم است');
    return;
  }
  final confirmed = await _confirm(
    context,
    title: 'تأیید انتقال',
    message: 'پرونده به وضعیت منتقل‌شده می‌رود. ادامه می‌دهید؟',
  );
  if (!confirmed || !context.mounted) return;
  try {
    final updated = await _transitionCase(
      context,
      ref,
      caseId: row.id,
      toStatus: 'transferred',
      reason: reason,
      note: handover,
      payload: {
        'destination_type': destType,
        'destination_id': destId,
        if (handover.isNotEmpty) 'handover_note': handover,
      },
    );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
    ToastService().showSuccess(context, ClinicalCasesStrings.statusUpdated);
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'انتقال پرونده ناموفق بود');
  }
}

int _impactCount(dynamic value) {
  if (value is num) return value.toInt();
  if (value is List) return value.length;
  if (value is Map && value['count'] is num) {
    return (value['count'] as num).toInt();
  }
  return 0;
}

String _impactWarning(Map<String, dynamic>? impact) {
  if (impact == null || impact.isEmpty) return '';
  final future = _impactCount(
    impact['future_sessions'] ??
        impact['future_session_count'] ??
        impact['upcoming_sessions'],
  );
  final unpaid = _impactCount(
    impact['unpaid_invoices'] ??
        impact['unpaid_invoice_count'] ??
        impact['open_invoices'],
  );
  final parts = <String>[
    if (future > 0) '$future جلسه آینده',
    if (unpaid > 0) '$unpaid صورت‌حساب پرداخت‌نشده',
  ];
  if (parts.isEmpty) {
    final message = impact['warning'] ?? impact['message'];
    if (message != null && '$message'.trim().isNotEmpty) return '$message';
    return '';
  }
  return 'بستن پرونده روی ${parts.join(' و ')} اثر می‌گذارد.';
}

Future<Map<String, dynamic>?> _closeImpact(
  BuildContext context,
  WidgetRef ref,
  int caseId,
) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  try {
    final result = await ref.read(clinicalCasesRepositoryProvider).closeImpact(
          caseId,
          centerId: centerId,
          regionId: regionId,
        );
    return {
      'future_sessions_count': result.futureSessionsCount,
      'unpaid_invoices_count': result.unpaidInvoicesCount,
      'unpaid_amount': result.unpaidAmount,
      'future_sessions': result.futureSessions,
      'unpaid_invoices': result.unpaidInvoices,
    };
  } catch (_) {
    return null;
  }
}

Future<void> showCloseCaseDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  if (!ref.read(canCloseClinicalCasesProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return;
  }
  final impact = await _closeImpact(context, ref, row.id);
  if (!context.mounted) return;
  final warning = _impactWarning(impact);
  final reasonCtrl = TextEditingController();
  final summaryCtrl = TextEditingController();
  var cancelFuture = false;
  var leaveUnpaid = true;
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<bool>(
    context,
    title: 'بستن پرونده',
    subtitle: 'دلیل و خلاصهٔ اختتام',
    icon: Icons.lock_outline,
    width: 540,
    height: 620,
    body: StatefulBuilder(
      builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (warning.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Text(
                  warning,
                  style: AdminText.ts(12.5, FontWeight.w600, const Color(0xFF9A3412)),
                ),
              ),
            KitTextField(
              controller: reasonCtrl,
              label: 'دلیل بستن',
              icon: Icons.notes_outlined,
              required: true,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            KitTextField(
              controller: summaryCtrl,
              label: 'خلاصه اختتام',
              icon: Icons.summarize_outlined,
              maxLines: 4,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: cancelFuture,
              onChanged: (v) => setLocal(() => cancelFuture = v ?? false),
              title: const Text('لغو جلسات آینده'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: leaveUnpaid,
              onChanged: (v) => setLocal(() => leaveUnpaid = v ?? true),
              title: const Text('صورت‌حساب‌های پرداخت‌نشده بمانند'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'بستن پرونده',
        icon: Icons.lock_outline,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final reason = reasonCtrl.text.trim();
  final summary = summaryCtrl.text.trim();
  reasonCtrl.dispose();
  summaryCtrl.dispose();
  busy.dispose();
  if (ok != true || !context.mounted) return;
  if (reason.isEmpty) {
    ToastService().showError(context, 'دلیل بستن لازم است');
    return;
  }
  final confirmed = await _confirm(
    context,
    title: 'تأیید بستن',
    message: 'پس از بستن، گذار دیگری برای این وضعیت نیست. ادامه می‌دهید؟',
  );
  if (!confirmed || !context.mounted) return;
  try {
    final updated = await _transitionCase(
      context,
      ref,
      caseId: row.id,
      toStatus: 'closed',
      reason: reason,
      note: summary,
      payload: {
        if (summary.isNotEmpty) 'closing_summary': summary,
        'cancel_future_sessions': cancelFuture,
        'leave_unpaid': leaveUnpaid,
      },
    );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
    ToastService().showSuccess(context, ClinicalCasesStrings.statusUpdated);
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'بستن پرونده ناموفق بود');
  }
}

Future<void> showEditRiskDialog(
  BuildContext context,
  WidgetRef ref, {
  required ClinicalCaseData row,
  required ValueChanged<ClinicalCaseData> onUpdated,
}) async {
  if (!ref.read(canManageClinicalCasesProvider)) return;
  var risk = row.riskLevel;
  var priority = row.priority;
  final busy = ValueNotifier(false);
  final choice = await showAdminDialog<bool>(
    context,
    title: 'خطر و اولویت',
    subtitle: 'سطح خطر و اولویت پرونده',
    icon: Icons.priority_high_rounded,
    width: 500,
    height: 380,
    body: StatefulBuilder(
      builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitFieldLabel('سطح خطر'),
            AdminDropdown<String>(
              value: risk,
              items: const [
                ('low', 'کم'),
                ('medium', 'متوسط'),
                ('high', 'بالا'),
                ('crisis', 'بحرانی'),
              ],
              onChanged: (v) => setLocal(() => risk = v ?? risk),
            ),
            const SizedBox(height: 12),
            const KitFieldLabel('اولویت'),
            AdminDropdown<String>(
              value: priority,
              items: const [
                ('low', 'کم'),
                ('normal', 'عادی'),
                ('high', 'بالا'),
                ('urgent', 'فوری'),
              ],
              onChanged: (v) => setLocal(() => priority = v ?? priority),
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        icon: Icons.check_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  busy.dispose();
  if (choice != true || !context.mounted) return;
  try {
    final (centerId, regionId) = caseWorkspaceScope(context);
    final updated = await ref.read(clinicalCasesRepositoryProvider).patchCase(
          row.id,
          {'risk_level': risk, 'priority': priority},
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
    if (!context.mounted) return;
    publishCaseUpdate(ref, updated, onUpdated);
  } catch (_) {
    if (!context.mounted) return;
    ToastService().showError(context, 'به‌روزرسانی اولویت/خطر ناموفق بود');
  }
}

Future<void> showCaseTeamDialog(
  BuildContext context,
  WidgetRef ref, {
  required int caseId,
}) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  List<CaseMemberData> members = const [];
  try {
    members = await ref.read(clinicalCasesRepositoryProvider).listMembers(
          caseId,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
  } catch (_) {}
  if (!context.mounted) return;
  await showAdminDialog<void>(
    context,
    title: ClinicalCasesStrings.teamTitle,
    subtitle: 'اعضای تیم همین پرونده',
    icon: Icons.groups_outlined,
    width: 560,
    height: 520,
    body: members.isEmpty
        ? Text(
            'عضوی ثبت نشده است.',
            style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
          )
        : ListView(
            children: [
              for (final m in members.where((e) => e.isActive))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    m.userName.trim().isEmpty ? 'عضو تیم' : m.userName,
                    style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                  ),
                  subtitle: Text(
                    m.roleLabel.trim().isEmpty ? m.roleInCase : m.roleLabel,
                    style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                  ),
                ),
            ],
          ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

Future<void> showCasePartiesDialog(
  BuildContext context,
  WidgetRef ref, {
  required int caseId,
}) async {
  final (centerId, regionId) = caseWorkspaceScope(context);
  List<CasePartyData> parties = const [];
  try {
    parties = await ref.read(clinicalCasesRepositoryProvider).listParties(
          caseId,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
  } catch (_) {}
  if (!context.mounted) return;
  await showAdminDialog<void>(
    context,
    title: ClinicalCasesStrings.partiesTitle,
    subtitle: 'اعضای خانواده و زوج در همین پرونده',
    icon: Icons.people_outline,
    width: 560,
    height: 520,
    body: parties.isEmpty
        ? Text(
            'عضوی ثبت نشده است.',
            style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
          )
        : ListView(
            children: [
              for (final p in parties.where((e) => e.isActive))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    p.clientName.trim().isNotEmpty
                        ? p.clientName
                        : (p.managedPersonName.trim().isNotEmpty
                            ? p.managedPersonName
                            : 'عضو پرونده'),
                    style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                  ),
                  subtitle: Text(
                    p.roleLabel,
                    style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                  ),
                ),
            ],
          ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class CaseWorkspaceMenuButton extends ConsumerWidget {
  const CaseWorkspaceMenuButton({
    super.key,
    required this.row,
    required this.clientName,
    required this.embedded,
    required this.onUpdated,
    required this.onReload,
  });

  final ClinicalCaseData row;
  final String clientName;
  final bool embedded;
  final ValueChanged<ClinicalCaseData> onUpdated;
  final Future<void> Function() onReload;

  Future<void> _run(BuildContext context, WidgetRef ref, String action) async {
    switch (action) {
      case 'edit_client':
        await showEditClientDialog(
          context,
          ref,
          row: row,
          clientName: clientName,
          onReload: onReload,
        );
      case 'assign':
        await showAssignCounselorDialog(
          context,
          ref,
          row: row,
          onUpdated: onUpdated,
        );
      case 'on_hold':
        await showSuspendCaseDialog(
          context,
          ref,
          row: row,
          onUpdated: onUpdated,
        );
      case 'open':
        await showReopenCaseDialog(
          context,
          ref,
          row: row,
          onUpdated: onUpdated,
        );
      case 'transferred':
        await showTransferCaseDialog(
          context,
          ref,
          row: row,
          onUpdated: onUpdated,
        );
      case 'closed':
        await showCloseCaseDialog(
          context,
          ref,
          row: row,
          onUpdated: onUpdated,
        );
      case 'team':
        await showCaseTeamDialog(context, ref, caseId: row.id);
      case 'parties':
        await showCasePartiesDialog(context, ref, caseId: row.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canClients = ref.watch(canManageClientsProvider);
    final canAssign = ref.watch(canAssignCounselorProvider);
    final canManage = ref.watch(canManageClinicalCasesProvider);
    final canTransfer = ref.watch(canTransferClinicalCasesProvider);
    final canClose = ref.watch(canCloseClinicalCasesProvider);
    final allowed = transitionsForStatus(row.status);
    final items = <PopupMenuEntry<String>>[
      if (canClients)
        const PopupMenuItem(
          value: 'edit_client',
          child: Text('ویرایش اطلاعات مراجع'),
        ),
      if (canAssign)
        PopupMenuItem(
          value: 'assign',
          child: Text(
            row.counselorName.trim().isEmpty ? 'تعیین مشاور' : 'تغییر مشاور',
          ),
        ),
      if (canManage && allowed.contains('on_hold'))
        const PopupMenuItem(value: 'on_hold', child: Text('تعلیق')),
      if (canManage && allowed.contains('open'))
        const PopupMenuItem(value: 'open', child: Text('بازگشت به باز')),
      if (canTransfer && allowed.contains('transferred'))
        const PopupMenuItem(value: 'transferred', child: Text('انتقال')),
      if (canClose && allowed.contains('closed'))
        const PopupMenuItem(value: 'closed', child: Text('بستن پرونده')),
      if (!embedded && canManage) ...[
        const PopupMenuItem(value: 'team', child: Text('تیم پرونده')),
        const PopupMenuItem(value: 'parties', child: Text('اعضای پرونده')),
      ],
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'عملیات پرونده',
      onSelected: (value) => _run(context, ref, value),
      itemBuilder: (_) => items,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminTokens.border),
        ),
        child: const Icon(Icons.more_horiz_rounded, size: 20),
      ),
    );
  }
}
