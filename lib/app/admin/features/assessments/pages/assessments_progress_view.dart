// Admin · assessment progress — case picker + Jalali dates (no raw clinical_case_id).

import 'package:assessments/assessments.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class AssessmentsProgressView extends ConsumerStatefulWidget {
  const AssessmentsProgressView({super.key});

  @override
  ConsumerState<AssessmentsProgressView> createState() =>
      _AssessmentsProgressViewState();
}

class _AssessmentsProgressViewState
    extends ConsumerState<AssessmentsProgressView> {
  bool _loading = false;
  bool _bootstrapping = true;
  String? _error;
  List<AssessmentResultData> _rows = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  List<TaxonomyOption> _pickedCase = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) return c.fullName;
    }
    return 'مراجع';
  }

  String _caseStatusFa(String s) {
    switch (s) {
      case 'open':
        return 'باز';
      case 'closed':
        return 'بسته';
      default:
        return s;
    }
  }

  List<TaxonomyOption> get _caseOptions => [
        for (final c in _cases)
          TaxonomyOption(
            value: c.id,
            label:
                '${c.code} · ${_clientName(c.primaryClientId)} · ${_caseStatusFa(c.status)}',
          ),
      ];

  Future<void> _bootstrap() async {
    if (!ref.read(canViewAssessmentResultsProvider)) {
      setState(() {
        _bootstrapping = false;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _bootstrapping = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      var cases = <ClinicalCaseData>[];
      try {
        if (ref.read(canViewClinicalCasesProvider)) {
          cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        cases = const [];
      }
      var clients = <ClientSummary>[];
      try {
        if (ref.read(canViewClientsProvider)) {
          clients = await ref.read(profilesRepositoryProvider).listClients(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        clients = const [];
      }
      if (!mounted) return;
      setState(() {
        _cases = cases;
        _clients = clients;
        _bootstrapping = false;
        if (cases.isNotEmpty) {
          final first = cases.first;
          _pickedCase = [
            TaxonomyOption(
              value: first.id,
              label:
                  '${first.code} · ${_clientName(first.primaryClientId)} · ${_caseStatusFa(first.status)}',
            ),
          ];
        }
      });
      if (_pickedCase.isNotEmpty) {
        await _load();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bootstrapping = false;
        _error = 'خطا در دریافت پرونده‌ها';
      });
    }
  }

  Future<void> _load() async {
    if (!ref.read(canViewAssessmentResultsProvider)) {
      setState(() {
        _rows = const [];
        _error = null;
      });
      return;
    }
    final caseId = _pickedCase.isEmpty
        ? null
        : int.tryParse('${_pickedCase.first.value}');
    if (caseId == null) {
      ToastService().showError(context, 'پرونده را انتخاب کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final rows = await ref.read(assessmentsRepositoryProvider).listResults(
            clinicalCaseId: caseId,
            centerId: centerId,
            regionId: regionId,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت تاریخچه';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewAssessmentResultsProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ نتایج را ندارید.')),
      );
    }
    final theme = Theme.of(context);
    final maxScore = _rows
        .map((e) => e.totalScore ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);

    return AdminPage(
      loading: _bootstrapping || _loading,
      error: _error ?? '',
      onRetry: _pickedCase.isEmpty ? _bootstrap : _load,
      empty: !_loading &&
          !_bootstrapping &&
          _error == null &&
          _rows.isEmpty &&
          _pickedCase.isNotEmpty,
      emptyTitle: AssessmentsStrings.noResults,
      emptySubtitle: 'برای این پرونده نتیجه‌ای ثبت نشده است',
      filter: AdminFilterBar(
        children: [
          Expanded(
            child: _caseOptions.isEmpty
                ? Text(
                    'پرونده‌ای برای انتخاب نیست',
                    style: adminSoftCellStyle(),
                  )
                : AdminOptionPicker(
                    label: 'پرونده / مراجع',
                    hint: 'انتخاب پرونده برای مشاهده پیشرفت',
                    searchHint: 'کد پرونده یا نام مراجع…',
                    multiple: false,
                    required: true,
                    icon: Icons.folder_open_outlined,
                    staticOptions: _caseOptions,
                    selected: _pickedCase,
                    onChanged: (v) async {
                      setState(() => _pickedCase = v);
                      if (v.isNotEmpty) await _load();
                    },
                  ),
          ),
          AdminButton(
            label: 'نمایش پیشرفت',
            icon: Icons.show_chart,
            onPressed: _load,
          ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: AssessmentsStrings.progressTitle,
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.show_chart,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'آخرین نمره',
          value: _rows.isEmpty
              ? '—'
              : '${_rows.first.totalScore ?? '—'}',
          icon: Icons.insights_outlined,
          tone: KpiTone.green,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_rows.isNotEmpty) ...[
            Text('نمودار پیشرفت نمرات', style: adminCellStyle(bold: true)),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final row in _rows.reversed)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Tooltip(
                            message:
                                '${row.instrumentName ?? 'ابزار'} · ${row.totalScore ?? '-'} · ${formBuilderJalaliDate(row.takenAt)}',
                            child: Container(
                              height: maxScore <= 0
                                  ? 4
                                  : 8 +
                                      100 *
                                          ((row.totalScore ?? 0) /
                                              (maxScore == 0 ? 1 : maxScore)),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_rows.length >= 2) ...[
              const SizedBox(height: 12),
              Text(
                'قبل: ${_rows.last.totalScore ?? '—'} (${formBuilderJalaliDate(_rows.last.takenAt)})'
                '  →  بعد: ${_rows.first.totalScore ?? '—'} (${formBuilderJalaliDate(_rows.first.takenAt)})',
                style: adminSoftCellStyle(),
              ),
            ],
            const SizedBox(height: 16),
          ],
          Expanded(
            child: AdminTableBox(
              minRowWidth: 800,
              page: 1,
              pages: 1,
              rangeText: _rows.isEmpty
                  ? '—'
                  : '۱–${CommerceFormat.qty(_rows.length)} از ${CommerceFormat.qty(_rows.length)}',
              onPage: (_) {},
              columns: const [
                AdminColumn('ابزار', flex: 3),
                AdminColumn(
                  'نمره',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
                AdminColumn('تاریخ اجرا', flex: 2),
              ],
              rows: [
                for (final row in _rows)
                  AdminRowData(
                    mobile: [
                      AdminMobileField(
                        'ابزار',
                        row.instrumentName ?? 'ابزار سنجش',
                      ),
                      AdminMobileField(
                        'نمره',
                        '${row.totalScore ?? '—'}',
                      ),
                      AdminMobileField(
                        'تاریخ',
                        formBuilderJalaliDate(row.takenAt),
                      ),
                    ],
                    cells: [
                      Text(
                        row.instrumentName ?? 'ابزار سنجش',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminCellStyle(bold: true),
                      ),
                      Text(
                        '${row.totalScore ?? '—'}',
                        textAlign: TextAlign.center,
                        style: adminCellStyle(bold: true),
                      ),
                      Text(
                        formBuilderJalaliDate(row.takenAt),
                        style: adminCellStyle(),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
