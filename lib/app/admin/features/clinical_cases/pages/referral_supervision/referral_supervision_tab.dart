import 'package:clinical_cases/clinical_cases.dart';
import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:referrals/referrals.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/referral_supervision/referral_supervision_providers.dart';

class ReferralSupervisionTab extends ConsumerWidget {
  const ReferralSupervisionTab({
    super.key,
    required this.caseId,
    required this.caseLabel,
  });

  final int caseId;
  final String caseLabel;

  Future<void> _createReferral(BuildContext context, WidgetRef ref) async {
    List<ProviderSummary> providers = const [];
    List<ClinicalCaseDocumentData> docs = const [];
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      providers = await ref.read(profilesRepositoryProvider).listProviders(
            centerId: centerId,
            regionId: regionId,
          );
    } catch (_) {}
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      docs = await ref.read(clinicalNotesRepositoryProvider).listDocuments(
            caseId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
    } catch (_) {}
    if (!context.mounted) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final created = await showAdminDialog<bool>(
      context,
      title: ReferralsStrings.create,
      subtitle: 'ارجاع برای همین پرونده ثبت می‌شود',
      icon: Icons.send_outlined,
      width: 640,
      height: 720,
      body: _CreateReferralBody(
        caseId: caseId,
        caseLabel: caseLabel,
        providers: providers,
        documents: docs,
        currentCenterId: center.centerId,
        currentCenterName: center.currentCenter?.name ?? 'مرکز جاری',
      ),
    );
    if (created == true) {
      ref.invalidate(caseReferralSupervisionProvider);
    }
  }

  Future<void> _assignSupervisor(BuildContext context, WidgetRef ref) async {
    List<ProviderSummary> providers = const [];
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      providers = await ref.read(profilesRepositoryProvider).listProviders(
            centerId: centerId,
            regionId: regionId,
          );
    } catch (_) {}
    if (!context.mounted) return;
    final ok = await showAdminDialog<bool>(
      context,
      title: ClinicalSupervisionStrings.assignTitle,
      subtitle: 'ناظر، دوره و فرکانس نظارت این پرونده',
      icon: Icons.supervisor_account_outlined,
      width: 560,
      height: 560,
      body: _AssignSupervisorBody(caseId: caseId, providers: providers),
    );
    if (ok == true) {
      ref.invalidate(caseReferralSupervisionProvider);
    }
  }

  Future<void> _supervisedCasesDialog(BuildContext context, WidgetRef ref) async {
    List<SupervisedCaseData> rows = const [];
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      rows = await ref.read(clinicalSupervisionRepositoryProvider).supervisedCases(
            centerId: centerId,
            regionId: regionId,
            reasonCode: 'supervision',
          );
    } catch (_) {}
    if (!context.mounted) return;
    await showAdminDialog<void>(
      context,
      title: ClinicalSupervisionStrings.casesTitle,
      subtitle: 'فهرست پرونده‌های تحت نظارت شما — بدون خروج از فضای کار',
      icon: Icons.folder_shared_outlined,
      width: 560,
      height: 480,
      body: rows.isEmpty
          ? Text(
              ClinicalSupervisionStrings.emptySubtitle,
              style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
            )
          : ListView(
              children: [
                for (final row in rows)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_open_outlined),
                    title: Text(
                      row.code.isEmpty ? 'پرونده' : row.code,
                      style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                    ),
                    subtitle: Text(
                      [
                        if (row.clientName.isNotEmpty) row.clientName,
                        if (row.statusLabel.isNotEmpty) row.statusLabel,
                      ].join(' · '),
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

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    ReferralData row, {
    required bool accept,
  }) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: accept ? ReferralsStrings.accept : ReferralsStrings.reject,
      subtitle: accept
          ? 'ارجاع «${row.displayClient}» پذیرفته شود؟'
          : 'ارجاع «${row.displayClient}» رد شود؟',
      icon: accept ? Icons.check_circle_outline : Icons.cancel_outlined,
      width: 520,
      height: 320,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مبدأ: ${row.displayOrigin}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text('مقصد: ${row.displayDestination}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text('علت: ${row.displayReason}', style: adminCellStyle()),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: accept ? ReferralsStrings.accept : ReferralsStrings.reject,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final repo = ref.read(referralsRepositoryProvider);
      if (accept) {
        await repo.accept(row.id, centerId: centerId, regionId: regionId);
      } else {
        await repo.reject(row.id, centerId: centerId, regionId: regionId);
      }
      if (!context.mounted) return;
      ToastService().showSuccess(
        context,
        accept ? 'ارجاع پذیرفته شد' : 'ارجاع رد شد',
      );
      ref.invalidate(caseReferralSupervisionProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'تصمیم ارجاع ناموفق بود');
    }
  }

  Future<void> _recordOutcome(
    BuildContext context,
    WidgetRef ref,
    ReferralData row,
  ) async {
    final ctrl = TextEditingController(text: row.outcomeSummary);
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ReferralsStrings.recordOutcome,
      subtitle: 'نتیجه نهایی ارجاع «${row.displayClient}»',
      icon: Icons.task_alt_outlined,
      width: 520,
      height: 380,
      body: KitTextField(
        controller: ctrl,
        label: 'خلاصه نتیجه',
        icon: Icons.notes_outlined,
        required: true,
        maxLines: 4,
        hint: 'مثلاً پذیرش در مرکز مقصد / پیگیری شد',
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: busy,
          label: ReferralsStrings.recordOutcome,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final text = ctrl.text.trim();
    ctrl.dispose();
    busy.dispose();
    if (ok != true || !context.mounted) return;
    if (text.isEmpty) {
      ToastService().showError(context, 'خلاصه نتیجه لازم است');
      return;
    }
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(referralsRepositoryProvider).recordOutcome(
            row.id,
            centerId: centerId,
            regionId: regionId,
            outcomeSummary: text,
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'نتیجه ارجاع ثبت شد');
      ref.invalidate(caseReferralSupervisionProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'ثبت نتیجه ناموفق بود');
    }
  }

  Future<void> _sendDraft(
    BuildContext context,
    WidgetRef ref,
    ReferralData row,
  ) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: ReferralsStrings.send,
      subtitle: 'ارجاع ارسال شود؟ ارسال نیازمند رضایت معتبر است.',
      icon: Icons.send_outlined,
      width: 480,
      height: 260,
      body: Text(
        'مقصد: ${row.displayDestination}\nعلت: ${row.displayReason}',
        style: adminCellStyle(),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: ReferralsStrings.send,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(referralsRepositoryProvider).send(
            row.id,
            centerId: centerId,
            regionId: regionId,
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'ارجاع ارسال شد');
      ref.invalidate(caseReferralSupervisionProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'ارسال ارجاع ناموفق بود (احتمالاً رضایت)');
    }
  }

  Future<void> _addSession(
    BuildContext context,
    WidgetRef ref,
    List<SupervisionAssignmentData> assignments,
  ) async {
    final active = assignments.where((a) => a.isActive).toList();
    if (active.isEmpty) {
      ToastService().showError(context, 'ابتدا ناظر فعال انتساب دهید');
      return;
    }
    final notesCtrl = TextEditingController();
    var confidential = true;
    var selected = active.first;
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ClinicalSupervisionStrings.sessionTitle,
      subtitle: 'جلسه و یادداشت نظارت (محرمانه مانند یادداشت پرونده)',
      icon: Icons.event_note_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KitFieldLabel('انتساب نظارت'),
              AdminDropdown<int>(
                value: selected.id,
                items: [
                  for (final a in active)
                    (
                      a.id,
                      a.supervisorName.trim().isEmpty
                          ? 'ناظر #${a.id}'
                          : a.supervisorName,
                    ),
                ],
                onChanged: (id) {
                  if (id == null) return;
                  setLocal(() {
                    selected = active.firstWhere((a) => a.id == id);
                  });
                },
              ),
              const SizedBox(height: 14),
              KitTextField(
                controller: notesCtrl,
                label: 'یادداشت جلسه',
                icon: Icons.notes_outlined,
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'محرمانه (فقط ناظر / تیم درمان)',
                  style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
                ),
                value: confidential,
                onChanged: (v) => setLocal(() => confidential = v),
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
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: busy,
          label: ClinicalSupervisionStrings.submitSession,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final notes = notesCtrl.text.trim();
    notesCtrl.dispose();
    busy.dispose();
    if (ok != true || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(clinicalSupervisionRepositoryProvider).createSession(
            centerId: centerId,
            regionId: regionId,
            body: {
              'assignment_id': selected.id,
              'held_at': DateTime.now().toUtc().toIso8601String(),
              'notes': notes,
              'confidential': confidential,
              'reason_code': 'supervision',
            },
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'جلسه نظارت ثبت شد');
      ref.invalidate(caseReferralSupervisionProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'ثبت جلسه ناموفق بود');
    }
  }

  Future<void> _addNote(
    BuildContext context,
    WidgetRef ref,
    List<SupervisionAssignmentData> assignments,
  ) async {
    final active = assignments.where((a) => a.isActive).toList();
    if (active.isEmpty) {
      ToastService().showError(context, 'ابتدا ناظر فعال انتساب دهید');
      return;
    }
    final commentCtrl = TextEditingController();
    var adherence = 3;
    var confidential = true;
    var selected = active.first;
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ClinicalSupervisionStrings.feedbackTitle,
      subtitle: 'یادداشت نظارت با قواعد محرمانگی',
      icon: Icons.rate_review_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KitFieldLabel('انتساب نظارت'),
              AdminDropdown<int>(
                value: selected.id,
                items: [
                  for (final a in active)
                    (
                      a.id,
                      a.supervisorName.trim().isEmpty
                          ? 'ناظر #${a.id}'
                          : a.supervisorName,
                    ),
                ],
                onChanged: (id) {
                  if (id == null) return;
                  setLocal(() {
                    selected = active.firstWhere((a) => a.id == id);
                  });
                },
              ),
              const SizedBox(height: 14),
              Text('میزان پایبندی', style: adminCellStyle(bold: true)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 1; i <= 5; i++)
                    ChoiceChip(
                      label: Text('$i'),
                      selected: adherence == i,
                      onSelected: (_) => setLocal(() => adherence = i),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              KitTextField(
                controller: commentCtrl,
                label: 'یادداشت بازخورد',
                icon: Icons.notes_outlined,
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'محرمانه',
                  style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
                ),
                value: confidential,
                onChanged: (v) => setLocal(() => confidential = v),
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
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: busy,
          label: ClinicalSupervisionStrings.submitFeedback,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final comment = commentCtrl.text.trim();
    commentCtrl.dispose();
    busy.dispose();
    if (ok != true || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(clinicalSupervisionRepositoryProvider).createFeedback(
            centerId: centerId,
            regionId: regionId,
            body: {
              'assignment_id': selected.id,
              'comment': comment,
              'reason_code': 'supervision',
              'confidential': confidential,
              'indicators': {'adherence': adherence},
            },
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'یادداشت نظارت ثبت شد');
      ref.invalidate(caseReferralSupervisionProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'ثبت یادداشت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canRefer = ref.watch(canManageReferralsProvider);
    final canReceive = ref.watch(canReceiveReferralsProvider);
    final canSupervise = ref.watch(canManageSupervisionProvider);
    final canViewSup = ref.watch(canViewSupervisionProvider);
    final key = caseWorkspaceKey(context, caseId: caseId);
    final async = ref.watch(caseReferralSupervisionProvider(key));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => tabEmpty(
        icon: Icons.share_outlined,
        title: 'بارگذاری ارجاع و نظارت ناموفق بود',
        subtitle: 'دوباره این زبانه را باز کنید.',
      ),
      data: (snap) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sectionShell(
            context,
            title: 'ارجاع‌ها',
            subtitle: 'ورودی و خروجی همین پرونده؛ از/به مشاور یا مرکز',
            trailing: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canRefer)
                  gatedActionButton(
                    allowed: canRefer,
                    label: ReferralsStrings.create,
                    icon: Icons.add_rounded,
                    onPressed: () => _createReferral(context, ref),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _referralGroup(
                  title: ReferralsStrings.outgoing,
                  empty: 'ارجاع خروجی ثبت نشده است.',
                  rows: snap.outgoing,
                  canRefer: canRefer,
                  canReceive: false,
                  onSend: (r) => _sendDraft(context, ref, r),
                  onOutcome: (r) => _recordOutcome(context, ref, r),
                ),
                const SizedBox(height: 14),
                _referralGroup(
                  title: ReferralsStrings.incoming,
                  empty: 'ارجاع ورودی برای این پرونده نیست.',
                  rows: snap.incoming,
                  canRefer: canRefer,
                  canReceive: canReceive,
                  onAccept: (r) => _decide(context, ref, r, accept: true),
                  onReject: (r) => _decide(context, ref, r, accept: false),
                  onOutcome: (r) => _recordOutcome(context, ref, r),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          sectionShell(
            context,
            title: 'نظارت بالینی',
            subtitle: 'انتساب ناظر، جلسات و یادداشت‌های محرمانه',
            trailing: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canSupervise)
                  gatedActionButton(
                    allowed: canSupervise,
                    label: ClinicalSupervisionStrings.assignTitle,
                    icon: Icons.person_add_alt_1_outlined,
                    onPressed: () => _assignSupervisor(context, ref),
                  ),
                if (canViewSup)
                  gatedActionButton(
                    allowed: canViewSup,
                    label: ClinicalSupervisionStrings.casesTitle,
                    icon: Icons.folder_shared_outlined,
                    onPressed: () => _supervisedCasesDialog(context, ref),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snap.assignments.isEmpty)
                  Text(
                    ClinicalSupervisionStrings.emptyTitle,
                    style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                  )
                else
                  Column(
                    children: [
                      for (final s in snap.assignments) _assignmentTile(s),
                    ],
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'جلسات و یادداشت‌ها',
                      style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
                    ),
                    const Spacer(),
                    if (canViewSup) ...[
                      TextButton(
                        onPressed: () => _addSession(context, ref, snap.assignments),
                        child: const Text('جلسه'),
                      ),
                      TextButton(
                        onPressed: () => _addNote(context, ref, snap.assignments),
                        child: const Text('یادداشت'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (snap.sessions.isEmpty && snap.notes.isEmpty)
                  Text(
                    'جلسه‌ای یا یادداشت نظارتی ثبت نشده است.',
                    style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                  )
                else ...[
                  for (final s in snap.sessions)
                    _sessionTile(s),
                  for (final n in snap.notes)
                    _noteTile(n),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _referralGroup({
  required String title,
  required String empty,
  required List<ReferralData> rows,
  required bool canRefer,
  required bool canReceive,
  void Function(ReferralData)? onSend,
  void Function(ReferralData)? onAccept,
  void Function(ReferralData)? onReject,
  void Function(ReferralData)? onOutcome,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink)),
      const SizedBox(height: 8),
      if (rows.isEmpty)
        Text(empty, style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted))
      else
        Column(
          children: [
            for (final r in rows)
              _referralCard(
                r,
                canRefer: canRefer,
                canReceive: canReceive,
                onSend: onSend,
                onAccept: onAccept,
                onReject: onReject,
                onOutcome: onOutcome,
              ),
          ],
        ),
    ],
  );
}

Widget _referralCard(
  ReferralData r, {
  required bool canRefer,
  required bool canReceive,
  void Function(ReferralData)? onSend,
  void Function(ReferralData)? onAccept,
  void Function(ReferralData)? onReject,
  void Function(ReferralData)? onOutcome,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFA),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                r.displayReason,
                style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
              ),
            ),
            workspacePill(
              ReferralsStrings.statusLabel(r.status),
              r.isAccepted || r.isCompleted
                  ? AdminTokens.green
                  : r.isRejected
                      ? AdminTokens.red
                      : AdminTokens.blue,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'از ${r.displayOrigin} ← به ${r.displayDestination}',
          style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
        ),
        const SizedBox(height: 4),
        Text(
          [
            'فوریت: ${r.displayUrgency}',
            formBuilderJalaliDate(r.sentAt ?? r.createdAt),
            if (r.decidedAt != null && r.decidedAt!.isNotEmpty)
              'تصمیم: ${formBuilderJalaliDate(r.decidedAt)}',
            if (r.outcomeAt != null && r.outcomeAt!.isNotEmpty)
              'نتیجه: ${formBuilderJalaliDate(r.outcomeAt)}',
            if (r.attachmentIds.isNotEmpty) '${r.attachmentIds.length} پیوست',
          ].join(' · '),
          style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
        ),
        if (r.outcomeSummary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            r.outcomeSummary,
            style: AdminText.ts(12, FontWeight.w500, AdminTokens.ink),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 4,
          children: [
            if (r.isDraft && canRefer && onSend != null)
              TextButton(onPressed: () => onSend(r), child: Text(ReferralsStrings.send)),
            if (r.isSent && canReceive && onAccept != null)
              TextButton(
                onPressed: () => onAccept(r),
                child: Text(ReferralsStrings.accept),
              ),
            if (r.isSent && canReceive && onReject != null)
              TextButton(
                onPressed: () => onReject(r),
                child: Text(ReferralsStrings.reject),
              ),
            if (r.isAccepted && canRefer && onOutcome != null)
              TextButton(
                onPressed: () => onOutcome(r),
                child: Text(ReferralsStrings.recordOutcome),
              ),
          ],
        ),
      ],
    ),
  );
}

Widget _assignmentTile(SupervisionAssignmentData s) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFA),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: s.isActive ? AdminTokens.purplePale : AdminTokens.headerBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            s.isActive
                ? Icons.supervisor_account_outlined
                : Icons.person_off_outlined,
            color: s.isActive ? AdminTokens.purple : AdminTokens.muted,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.supervisorName.trim().isEmpty ? 'ناظر بالینی' : s.supervisorName,
                style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
              ),
              const SizedBox(height: 3),
              Text(
                '${s.isActive ? 'فعال' : 'غیرفعال'} · ${s.frequencyLabel} · '
                'از ${formBuilderJalaliDate(s.periodStart)}'
                '${s.periodEnd != null && s.periodEnd!.isNotEmpty ? ' تا ${formBuilderJalaliDate(s.periodEnd)}' : ''}',
                style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _sessionTile(SupervisionSessionData s) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFA),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'جلسه · ${formBuilderJalaliDate(s.heldAt)}',
              style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
            ),
            const Spacer(),
            if (s.confidential)
              workspacePill('محرمانه', AdminTokens.purple),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          s.notes.trim().isEmpty
              ? (s.confidential ? 'محتوای محرمانه' : '—')
              : s.notes,
          style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
        ),
      ],
    ),
  );
}

Widget _noteTile(SupervisionFeedbackData n) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFA),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'یادداشت · ${formBuilderJalaliDate(n.createdAt)}',
              style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
            ),
            const Spacer(),
            if (n.confidential)
              workspacePill('محرمانه', AdminTokens.purple),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          n.comment.trim().isEmpty
              ? (n.confidential ? 'محتوای محرمانه' : '—')
              : n.comment,
          style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
        ),
      ],
    ),
  );
}

class _CreateReferralBody extends ConsumerStatefulWidget {
  const _CreateReferralBody({
    required this.caseId,
    required this.caseLabel,
    required this.providers,
    required this.documents,
    required this.currentCenterId,
    required this.currentCenterName,
  });

  final int caseId;
  final String caseLabel;
  final List<ProviderSummary> providers;
  final List<ClinicalCaseDocumentData> documents;
  final int currentCenterId;
  final String currentCenterName;

  @override
  ConsumerState<_CreateReferralBody> createState() => _CreateReferralBodyState();
}

class _CreateReferralBodyState extends ConsumerState<_CreateReferralBody> {
  final _busy = ValueNotifier(false);
  final _reasonCtrl = TextEditingController();
  String _destType = 'counselor';
  String _urgency = 'medium';
  List<TaxonomyOption> _provider = const [];
  List<TaxonomyOption> _attachments = const [];
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  List<TaxonomyOption> get _docOpts => [
        for (final d in widget.documents)
          TaxonomyOption(
            value: d.id,
            label: d.title.isEmpty ? 'پیوست #${d.id}' : d.title,
          ),
      ];

  Future<void> _submit({required bool sendAfter}) async {
    if (_busy.value) return;
    if (_reasonCtrl.text.trim().isEmpty) {
      setState(() => _error = 'علت ارجاع لازم است');
      return;
    }
    final toProvider =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    if (_destType == 'counselor' && toProvider == null) {
      setState(() => _error = 'مشاور مقصد لازم است');
      return;
    }
    if (_destType == 'center' && widget.currentCenterId <= 0) {
      setState(() => _error = 'مرکز مقصد مشخص نیست');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final created = await ref.read(referralsRepositoryProvider).create(
            centerId: centerId,
            regionId: regionId,
            body: {
              'case_id': widget.caseId,
              if (_destType == 'counselor' && toProvider != null)
                'to_provider_id': toProvider,
              'to_center_id': widget.currentCenterId,
              'attachment_ids': [
                for (final a in _attachments)
                  int.tryParse('${a.value}') ?? 0,
              ].where((id) => id > 0).toList(),
              'payload': {
                'destination_type': _destType,
                'reason_summary': _reasonCtrl.text.trim(),
                'urgency': _urgency,
              },
            },
          );
      if (sendAfter) {
        await ref.read(referralsRepositoryProvider).send(
              created.id,
              centerId: centerId,
              regionId: regionId,
            );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        sendAfter ? 'ارجاع ارسال شد' : 'ارجاع پیش‌نویس شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(
        () => _error = sendAfter
            ? 'ارسال ارجاع ناموفق بود (احتمالاً رضایت)'
            : 'ایجاد ارجاع ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'پرونده: ${widget.caseLabel}',
                  style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('نوع مقصد'),
                AdminDropdown<String>(
                  value: _destType,
                  items: const [
                    ('counselor', 'مشاور'),
                    ('center', 'مرکز'),
                  ],
                  onChanged: (v) => setState(() {
                    _destType = v ?? 'counselor';
                    if (_destType == 'center') _provider = const [];
                  }),
                ),
                const SizedBox(height: 14),
                if (_destType == 'counselor')
                  AdminOptionPicker(
                    label: 'مشاور مقصد',
                    hint: 'جستجو و انتخاب مشاور',
                    searchHint: 'نام مشاور…',
                    multiple: false,
                    required: true,
                    icon: Icons.person_outline,
                    staticOptions: _providerOpts,
                    selected: _provider,
                    onChanged: (v) => setState(() => _provider = v),
                  )
                else
                  Text(
                    'مرکز مقصد: ${widget.currentCenterName}',
                    style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
                  ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _reasonCtrl,
                  label: 'علت ارجاع',
                  icon: Icons.notes_outlined,
                  required: true,
                  maxLines: 3,
                  hint: 'خلاصه علت ارجاع را بنویسید',
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('فوریت'),
                AdminDropdown<String>(
                  value: _urgency,
                  items: const [
                    ('low', 'عادی'),
                    ('medium', 'متوسط'),
                    ('high', 'فوری'),
                  ],
                  onChanged: (v) => setState(() => _urgency = v ?? 'medium'),
                ),
                const SizedBox(height: 14),
                if (_docOpts.isNotEmpty)
                  AdminOptionPicker(
                    label: 'پیوست‌ها',
                    hint: 'انتخاب از مدارک پرونده',
                    searchHint: 'عنوان مدرک…',
                    multiple: true,
                    required: false,
                    icon: Icons.attach_file_outlined,
                    staticOptions: _docOpts,
                    selected: _attachments,
                    onChanged: (v) => setState(() => _attachments = v),
                  )
                else
                  Text(
                    'پیوست قابل انتخابی در مدارک پرونده نیست.',
                    style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const Spacer(),
            KitSecondaryButton(
              label: 'پیش‌نویس',
              onPressed: () => _submit(sendAfter: false),
            ),
            const SizedBox(width: 8),
            AdminPrimaryButton(
              busy: _busy,
              label: ReferralsStrings.create,
              icon: Icons.check_rounded,
              onPressed: () => _submit(sendAfter: true),
            ),
          ],
        ),
      ],
    );
  }
}

class _AssignSupervisorBody extends ConsumerStatefulWidget {
  const _AssignSupervisorBody({
    required this.caseId,
    required this.providers,
  });

  final int caseId;
  final List<ProviderSummary> providers;

  @override
  ConsumerState<_AssignSupervisorBody> createState() =>
      _AssignSupervisorBodyState();
}

class _AssignSupervisorBodyState extends ConsumerState<_AssignSupervisorBody> {
  final _busy = ValueNotifier(false);
  List<TaxonomyOption> _supervisor = const [];
  String _frequency = 'as_needed';
  DateTime _start = DateTime.now();
  DateTime? _end;
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _opts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start.add(const Duration(days: 90)),
      firstDate: _start,
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _end = picked);
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final providerId =
        _supervisor.isEmpty ? null : int.tryParse('${_supervisor.first.value}');
    if (providerId == null) {
      setState(() => _error = 'ناظر لازم است');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(clinicalSupervisionRepositoryProvider).createAssignment(
            centerId: centerId,
            regionId: regionId,
            body: {
              'supervisor_provider_id': providerId,
              'case_id': widget.caseId,
              'period_start': _ymd(_start),
              if (_end != null) 'period_end': _ymd(_end!),
              'frequency': _frequency,
              'reason_code': 'supervision',
            },
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ناظر انتساب شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'انتساب ناظر ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'ناظر',
                  hint: 'انتخاب مشاور ناظر',
                  searchHint: 'نام ناظر…',
                  multiple: false,
                  required: true,
                  icon: Icons.supervisor_account_outlined,
                  staticOptions: _opts,
                  selected: _supervisor,
                  onChanged: (v) => setState(() => _supervisor = v),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('فرکانس'),
                AdminDropdown<String>(
                  value: _frequency,
                  items: const [
                    ('weekly', 'هفتگی'),
                    ('biweekly', 'دو هفته یک‌بار'),
                    ('monthly', 'ماهانه'),
                    ('as_needed', 'برحسب نیاز'),
                  ],
                  onChanged: (v) => setState(() => _frequency = v ?? 'as_needed'),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'شروع دوره: ${formBuilderJalaliDate(_ymd(_start))}',
                    style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
                  ),
                  trailing: TextButton(
                    onPressed: _pickStart,
                    child: const Text('انتخاب'),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _end == null
                        ? 'پایان دوره: نامحدود'
                        : 'پایان دوره: ${formBuilderJalaliDate(_ymd(_end!))}',
                    style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
                  ),
                  trailing: TextButton(
                    onPressed: _pickEnd,
                    child: const Text('انتخاب'),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const Spacer(),
            AdminPrimaryButton(
              busy: _busy,
              label: 'ثبت انتساب',
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
