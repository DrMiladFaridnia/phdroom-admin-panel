import 'package:assessments/assessments.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/assessments/assessments_providers.dart';

String _publicFillUrl(
  String token, {
  String? subjectType,
  String? subjectId,
}) {
  final qp = <String, String>{};
  if (subjectType != null && subjectType.trim().isNotEmpty) {
    qp['subject_type'] = subjectType.trim();
  }
  if (subjectId != null && subjectId.trim().isNotEmpty) {
    qp['subject_id'] = subjectId.trim();
  }
  final path = Uri(
    path: '/form-builder/public/$token',
    queryParameters: qp.isEmpty ? null : qp,
  ).toString();
  final base = Uri.base;
  if (base.scheme == 'http' || base.scheme == 'https') {
    final origin = base.hasPort
        ? '${base.scheme}://${base.host}:${base.port}'
        : '${base.scheme}://${base.host}';
    return '$origin$path';
  }
  return path;
}

String _scoreSummary(FormResponseData row) {
  final total = row.totalScore;
  if (total != null) return 'نمره: $total';
  final scales = row.scoreScales;
  if (scales.isEmpty) return 'بدون نمره';
  final first = scales.entries.first;
  return '${first.key}: ${first.value}';
}

class AssessmentsTab extends ConsumerWidget {
  const AssessmentsTab({super.key, required this.caseId});

  final int caseId;

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final key = caseWorkspaceKey(context, caseId: caseId);
    List<FormDefinitionData> forms;
    try {
      forms = await ref.read(caseAssessmentFormsProvider(key).future);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'بارگذاری فرم‌های آزمون ناموفق بود');
      return;
    }
    if (!context.mounted) return;
    if (forms.isEmpty) {
      ToastService().showError(
        context,
        'فرم منتشرشده با هدف «آزمون» در این مرکز نیست',
      );
      return;
    }

    FormDefinitionData? selected = forms.first;
    DateTime? dueAt;
    var sendViaAppLink = true;
    final busy = ValueNotifier(false);
    String? linkPreview;

    final ok = await showAdminDialog<bool>(
      context,
      title: FormBuilderStrings.assignAssessment,
      subtitle: 'فرم، مهلت و لینک اپ را برای این پرونده تنظیم کنید',
      icon: Icons.assignment_outlined,
      width: 560,
      height: 560,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('فرم آزمون', style: adminSoftCellStyle()),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: selected?.id,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final f in forms)
                      DropdownMenuItem(
                        value: f.id,
                        child: Text(f.titleFa, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) {
                    if (id == null) return;
                    setLocal(() {
                      selected = forms.firstWhere((f) => f.id == id);
                      linkPreview = null;
                    });
                  },
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    dueAt == null
                        ? 'مهلت تکمیل (اختیاری)'
                        : 'مهلت: ${formBuilderJalaliDate(dueAt!.toIso8601String())}',
                    style: adminCellStyle(),
                  ),
                  trailing: IconButton(
                    tooltip: 'انتخاب مهلت',
                    icon: const Icon(Icons.event_outlined),
                    onPressed: () async {
                      final picked = await showDialog<DateTime>(
                        context: ctx,
                        builder: (_) => JalaliDateTimePickerDialog(
                          initial: dueAt ?? DateTime.now().add(const Duration(days: 7)),
                          includeTime: false,
                        ),
                      );
                      if (picked == null) return;
                      setLocal(() => dueAt = picked);
                    },
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ارسال از طریق لینک اپ'),
                  subtitle: const Text(
                    'لینک عمومی فرم برای تکمیل توسط مراجع آماده می‌شود',
                  ),
                  value: sendViaAppLink,
                  onChanged: (v) => setLocal(() => sendViaAppLink = v),
                ),
                if (linkPreview != null && linkPreview!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText(linkPreview!, style: adminSoftCellStyle()),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'تخصیص',
          icon: Icons.send_outlined,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || selected == null || !context.mounted) return;

    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final repo = ref.read(formBuilderRepositoryProvider);
      String? shareUrl;
      if (sendViaAppLink) {
        final link = await repo.shareForm(
          selected!.id,
          centerId: centerId,
          regionId: regionId,
        );
        shareUrl = _publicFillUrl(
          link.shareToken,
          subjectType: 'clinical_case',
          subjectId: '$caseId',
        );
      }
      await repo.createResponse(
        {
          'form_id': selected!.id,
          'subject_type': 'clinical_case',
          'subject_id': '$caseId',
          'answers': <String, dynamic>{},
          'submit': false,
          if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (!context.mounted) return;
      if (shareUrl != null && shareUrl.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: shareUrl));
        if (!context.mounted) return;
        ToastService().showSuccess(
          context,
          'آزمون تخصیص شد و لینک اپ کپی شد',
        );
        await showAdminDialog<void>(
          context,
          title: 'لینک اپ',
          subtitle: selected!.titleFa,
          icon: Icons.link_rounded,
          width: 520,
          height: 320,
          body: SelectableText(shareUrl, style: adminCellStyle()),
          actions: [
            KitSecondaryButton(
              label: 'بستن',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(),
            ),
          ],
        );
      } else {
        ToastService().showSuccess(context, 'آزمون تخصیص شد');
      }
      ref.invalidate(caseAssessmentAssignmentsProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'تخصیص آزمون ناموفق بود');
    }
  }

  Future<void> _viewResult(
    BuildContext context,
    FormResponseData row,
  ) async {
    final scales = row.scoreScales;
    final bands = row.interpretationBands;
    final fields = FormSchemaCodec.decode(row.schema)
        .where((f) => f.type.isInput)
        .toList();
    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.viewResponseResult,
      subtitle: row.formTitleFa.isEmpty ? 'نتیجه آزمون' : row.formTitleFa,
      icon: Icons.visibility_outlined,
      width: 640,
      height: 640,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'وضعیت: ${row.assignmentProgressLabelFa}'
              '  ·  تاریخ: ${formBuilderJalaliDate(row.submittedAt ?? row.createdAt)}',
              style: adminSoftCellStyle(),
            ),
            if (row.dueAt != null && row.dueAt!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'مهلت: ${formBuilderJalaliDate(row.dueAt)}',
                style: adminSoftCellStyle(),
              ),
            ],
            const SizedBox(height: 14),
            Text('نمرات', style: adminCellStyle(bold: true)),
            const SizedBox(height: 6),
            Text(
              'نمره کل: ${row.totalScore ?? '—'}',
              style: adminCellStyle(),
            ),
            if (scales.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final e in scales.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${e.key}: ${e.value}', style: adminCellStyle()),
                ),
            ] else if (!row.hasScoringRules)
              Text(
                'این فرم قواعد نمره‌دهی ندارد.',
                style: adminSoftCellStyle(),
              ),
            if (bands.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('تفسیر', style: adminCellStyle(bold: true)),
              const SizedBox(height: 6),
              for (final e in bands.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        e.value.label.isEmpty
                            ? e.key
                            : '${e.key}: ${e.value.label}',
                        style: adminCellStyle(bold: true),
                      ),
                      if (e.value.text.isNotEmpty)
                        Text(e.value.text, style: adminSoftCellStyle()),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 14),
            Text('پاسخ‌ها', style: adminCellStyle(bold: true)),
            const SizedBox(height: 8),
            if (fields.isEmpty)
              Text('پاسخی ثبت نشده.', style: adminSoftCellStyle())
            else
              for (final field in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(field.label, style: adminSoftCellStyle()),
                      Text(
                        formBuilderAnswerDisplay(
                          field.toSchemaMap(),
                          row.answers[field.key],
                        ),
                        style: adminCellStyle(),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _showReportCard(
    BuildContext context,
    WidgetRef ref,
    List<FormResponseData> assignments,
  ) async {
    final key = caseWorkspaceKey(context, caseId: caseId);
    List<AssessmentResultData> legacy = const [];
    try {
      legacy = await ref.read(caseLegacyAssessmentResultsProvider(key).future);
    } catch (_) {}
    if (!context.mounted) return;

    final completed = assignments
        .where((r) => r.assignmentProgress == FormAssignmentProgress.completed)
        .toList()
      ..sort((a, b) {
        final aAt = a.submittedAt ?? a.createdAt ?? '';
        final bAt = b.submittedAt ?? b.createdAt ?? '';
        return aAt.compareTo(bAt);
      });

    final byScale = <String, List<({String when, double value, String title})>>{};
    for (final row in completed) {
      final when = formBuilderJalaliDate(row.submittedAt ?? row.createdAt);
      final title = row.formTitleFa.isEmpty ? 'آزمون' : row.formTitleFa;
      final total = row.totalScore;
      if (total != null) {
        byScale.putIfAbsent('نمره کل', () => []).add(
              (when: when, value: total, title: title),
            );
      }
      for (final e in row.scoreScales.entries) {
        byScale.putIfAbsent(e.key, () => []).add(
              (when: when, value: e.value, title: title),
            );
      }
    }
    for (final row in legacy) {
      final when = formBuilderJalaliDate(row.takenAt);
      final title = row.instrumentName ?? 'ابزار سنجش';
      final total = row.totalScore;
      if (total != null) {
        byScale.putIfAbsent('نمره کل', () => []).add(
              (when: when, value: total, title: title),
            );
      }
      for (final e in assessmentScoreScales(row.score).entries) {
        byScale.putIfAbsent(e.key, () => []).add(
              (when: when, value: e.value, title: title),
            );
      }
    }

    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.reportCard,
      subtitle: 'روند نمرات در طول زمان',
      icon: Icons.insights_outlined,
      width: 680,
      height: 640,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (byScale.isEmpty)
              Text(
                'هنوز نتیجهٔ تکمیل‌شده‌ای برای کارنامه نیست.',
                style: adminSoftCellStyle(),
              )
            else
              for (final entry in byScale.entries) ...[
                Text(entry.key, style: adminCellStyle(bold: true)),
                const SizedBox(height: 8),
                _TrendChart(points: entry.value),
                const SizedBox(height: 8),
                for (final p in entry.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${p.when} · ${p.title}: ${p.value}',
                      style: adminSoftCellStyle(),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canView = ref.watch(canViewFormResponsesProvider) ||
        ref.watch(canViewAssessmentResultsProvider);
    if (!canView) {
      return tabEmpty(
        icon: Icons.lock_outline,
        title: 'دسترسی ندارید',
        subtitle: 'مجوز مشاهده آزمون‌ها برای حساب شما فعال نیست.',
      );
    }
    final canAssign = ref.watch(canFillFormsProvider) ||
        ref.watch(canAdministerAssessmentsProvider);
    final key = caseWorkspaceKey(context, caseId: caseId);
    final async = ref.watch(caseAssessmentAssignmentsProvider(key));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => tabEmpty(
        icon: Icons.assessment_outlined,
        title: 'بارگذاری آزمون‌ها ناموفق بود',
        subtitle: 'دوباره این زبانه را باز کنید.',
      ),
      data: (rows) {
        final sorted = [...rows]
          ..sort((a, b) {
            final aAt = a.createdAt ?? '';
            final bAt = b.createdAt ?? '';
            return bAt.compareTo(aAt);
          });
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sectionShell(
              context,
              title: 'آزمون‌های تخصیص‌شده',
              subtitle: 'وضعیت، تاریخ و خلاصه نمره هر آزمون',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminButton(
                    label: FormBuilderStrings.reportCard,
                    kind: AdminButtonKind.ghost,
                    icon: Icons.insights_outlined,
                    onPressed: () => _showReportCard(context, ref, sorted),
                  ),
                  const SizedBox(width: 8),
                  gatedActionButton(
                    allowed: canAssign,
                    label: FormBuilderStrings.assignAssessment,
                    icon: Icons.add_rounded,
                    onPressed: () => _assign(context, ref),
                  ),
                ],
              ),
              child: sorted.isEmpty
                  ? Text(
                      'آزمونی برای این پرونده تخصیص نشده است.',
                      style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                    )
                  : Column(
                      children: [
                        for (final row in sorted)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: AdminTokens.surface(context, radius: 18),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AdminTokens.bluePale,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.quiz_outlined,
                                    color: AdminTokens.blue,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        row.formTitleFa.isEmpty
                                            ? 'آزمون'
                                            : row.formTitleFa,
                                        style: AdminText.ts(
                                          14,
                                          FontWeight.w800,
                                          AdminTokens.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          workspacePill(
                                            row.assignmentProgressLabelFa,
                                            assessmentProgressColor(
                                              row.assignmentProgress,
                                            ),
                                          ),
                                          Text(
                                            formBuilderJalaliDate(
                                              row.submittedAt ??
                                                  row.dueAt ??
                                                  row.createdAt,
                                            ),
                                            style: AdminText.ts(
                                              12,
                                              FontWeight.w500,
                                              AdminTokens.muted,
                                            ),
                                          ),
                                          Text(
                                            _scoreSummary(row),
                                            style: AdminText.ts(
                                              12,
                                              FontWeight.w600,
                                              AdminTokens.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                AdminButton(
                                  label: FormBuilderStrings.viewResponseResult,
                                  kind: AdminButtonKind.ghost,
                                  icon: Icons.visibility_outlined,
                                  onPressed: () => _viewResult(context, row),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points});

  final List<({String when, double value, String title})> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final maxV = points.map((e) => e.value).fold<double>(0, (a, b) => a > b ? a : b);
    return SizedBox(
      height: 110,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Tooltip(
                  message: '${p.title} · ${p.value} · ${p.when}',
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: maxV <= 0
                          ? 4
                          : 8 + 90 * (p.value / (maxV == 0 ? 1 : maxV)),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
