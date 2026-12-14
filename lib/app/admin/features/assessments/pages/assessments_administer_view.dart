// Admin · administer assessment — path_wizard-style runner (no raw JSON/IDs).

import 'package:assessments/assessments.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessment_schema_ui.dart';

class AssessmentsAdministerView extends ConsumerStatefulWidget {
  const AssessmentsAdministerView({super.key});

  @override
  ConsumerState<AssessmentsAdministerView> createState() =>
      _AssessmentsAdministerViewState();
}

class _AssessmentsAdministerViewState
    extends ConsumerState<AssessmentsAdministerView> {
  bool _loading = true;
  String? _error;
  List<AssessmentInstrumentData> _instruments = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];

  List<TaxonomyOption> _pickedCase = const [];
  List<TaxonomyOption> _pickedInstrument = const [];
  int _step = 0;
  final Map<String, dynamic> _answers = {};
  AssessmentResultData? _lastResult;
  String _message = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load() async {
    if (!ref.read(canAdministerAssessmentsProvider)) {
      setState(() {
        _loading = false;
        _instruments = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final instruments =
          await ref.read(assessmentsRepositoryProvider).listInstruments(
                centerId: centerId,
                regionId: regionId,
              );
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
      final active = instruments.where((e) => e.isActive).toList();
      setState(() {
        _instruments = active;
        _cases = cases;
        _clients = clients;
        if (_pickedInstrument.isEmpty && active.isNotEmpty) {
          _pickedInstrument = [
            TaxonomyOption(value: active.first.id, label: active.first.name),
          ];
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت ابزارها و پرونده‌ها';
      });
    }
  }

  String _clientName(int clientId, {String fromCase = ''}) {
    if (fromCase.trim().isNotEmpty) return fromCase.trim();
    for (final c in _clients) {
      if (c.clientId == clientId && c.fullName.trim().isNotEmpty) {
        return c.fullName.trim();
      }
    }
    return 'مراجع';
  }

  String _caseStatusFa(String s) {
    switch (s) {
      case 'open':
        return 'باز';
      case 'closed':
        return 'بسته';
      case 'on_hold':
        return 'معلق';
      default:
        return s;
    }
  }

  List<TaxonomyOption> get _caseOptions => [
        for (final c in _cases)
          TaxonomyOption(
            value: c.id,
            label:
                '${c.code} · ${_clientName(c.primaryClientId, fromCase: c.clientName)} · ${c.statusLabel.isNotEmpty ? c.statusLabel : _caseStatusFa(c.status)}',
          ),
      ];

  AssessmentInstrumentData? get _instrument {
    if (_pickedInstrument.isEmpty) return null;
    final id = int.tryParse('${_pickedInstrument.first.value}');
    if (id == null) return null;
    for (final i in _instruments) {
      if (i.id == id) return i;
    }
    return null;
  }

  List<TaxonomyOption> get _instrumentOptions => [
        for (final e in _instruments)
          TaxonomyOption(
            value: e.id,
            label: e.name.trim().isEmpty ? 'ابزار سنجش' : '${e.name} · نسخه ${e.version}',
          ),
      ];

  List<AssessmentQuestionSpec> get _questions {
    final inst = _instrument;
    if (inst == null) return const [];
    return assessmentQuestionsFromSchema(inst.scoringSchema);
  }

  void _onInstrumentChanged(List<TaxonomyOption> picked) {
    setState(() {
      _pickedInstrument = picked;
      _answers.clear();
      _step = 0;
      _lastResult = null;
      _message = '';
    });
  }

  Future<void> _submit() async {
    final caseId = _pickedCase.isEmpty
        ? null
        : int.tryParse('${_pickedCase.first.value}');
    final instrument = _instrument;
    if (caseId == null || instrument == null) {
      ToastService().showError(context, 'پرونده و ابزار سنجش را انتخاب کنید');
      return;
    }
    final questions = _questions;
    for (final q in questions) {
      if (!_answers.containsKey(q.key) ||
          _answers[q.key] == null ||
          '${_answers[q.key]}'.isEmpty) {
        ToastService().showError(context, 'لطفاً همه سؤال‌ها را پاسخ دهید');
        return;
      }
    }
    try {
      final (centerId, regionId) = _scope();
      final result = await ref.read(assessmentsRepositoryProvider).administer(
        {
          'clinical_case_id': caseId,
          'instrument_id': instrument.id,
          'answers': Map<String, dynamic>.from(_answers),
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      setState(() {
        _lastResult = result;
        _message = AssessmentsStrings.resultRecorded;
      });
      await _showResultDialog(result, instrument);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در ثبت نتیجه سنجش');
    }
  }

  Future<void> _showResultDialog(
    AssessmentResultData result,
    AssessmentInstrumentData instrument,
  ) async {
    final readable = assessmentReadableAnswers(
      instrument.scoringSchema,
      result.answers,
    );
    final busy = ValueNotifier(false);
    await showAdminDialog<void>(
      context,
      title: 'نتیجه سنجش',
      subtitle: instrument.name,
      icon: Icons.fact_check_outlined,
      width: 560,
      height: 520,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AssessmentScoreSummaryCard(
              totalScore: result.totalScore,
              instrumentName: instrument.name,
              answered: result.answers.length,
              totalQuestions: _questions.length,
            ),
            const SizedBox(height: 16),
            Text(
              'زمان ثبت: ${formBuilderJalaliDate(result.takenAt)}',
              style: adminCellStyle(),
            ),
            const SizedBox(height: 8),
            Text(
              'نمره نهایی: ${result.totalScore?.toStringAsFixed(1) ?? '—'}',
              style: adminCellStyle(bold: true),
            ),
            if (readable.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('پاسخ‌ها', style: adminCellStyle(bold: true)),
              const SizedBox(height: 8),
              for (final row in readable)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${row.question}: ${row.answer}',
                    style: adminCellStyle(),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        AdminPrimaryButton(
          busy: busy,
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    busy.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canAdmin = ref.watch(canAdministerAssessmentsProvider);
    if (!canAdmin) {
      return const Scaffold(
        body: Center(child: Text('مجوز اجرای آزمون را ندارید.')),
      );
    }

    final questions = _questions;
    final preview = _instrument == null
        ? null
        : assessmentPreviewTotal(_instrument!.scoringSchema, _answers);
    final answered =
        questions.where((q) => _answers[q.key] != null && '${_answers[q.key]}'.isNotEmpty).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: AssessmentsStrings.administerTitle,
          value: CommerceFormat.qty(_instruments.length),
          icon: Icons.play_circle_outline,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پرونده‌های قابل انتخاب',
          value: CommerceFormat.qty(_cases.length),
          icon: Icons.folder_shared_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'سؤال‌های ابزار',
          value: CommerceFormat.qty(questions.length),
          icon: Icons.help_outline,
          tone: KpiTone.orange,
        ),
      ],
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormBuilderWizardCard(
              title: 'اجرای سنجش',
              subtitle:
                  'پرونده و ابزار را انتخاب کنید، سپس سؤال‌ها را به فارسی پاسخ دهید',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_caseOptions.isEmpty)
                    Text(
                      'پرونده بالینی فعالی برای انتخاب نیست. ابتدا پرونده را باز کنید.',
                      style: adminSoftCellStyle(),
                    )
                  else
                    AdminOptionPicker(
                      label: 'پرونده / مراجع',
                      hint: 'جستجو و انتخاب پرونده',
                      searchHint: 'کد پرونده یا نام مراجع…',
                      multiple: false,
                      required: true,
                      icon: Icons.folder_open_outlined,
                      staticOptions: _caseOptions,
                      selected: _pickedCase,
                      onChanged: (v) => setState(() {
                        _pickedCase = v;
                        _lastResult = null;
                        _message = '';
                      }),
                    ),
                  const SizedBox(height: 14),
                  if (_instrumentOptions.isEmpty)
                    Text(
                      'ابزار سنجش فعالی نیست. از صفحه ابزارها یک پرسشنامه فارسی بسازید.',
                      style: adminSoftCellStyle(),
                    )
                  else
                    AdminOptionPicker(
                      label: 'ابزار سنجش',
                      hint: 'جستجو و انتخاب ابزار',
                      searchHint: 'نام ابزار…',
                      multiple: false,
                      required: true,
                      icon: Icons.quiz_outlined,
                      staticOptions: _instrumentOptions,
                      selected: _pickedInstrument,
                      onChanged: _onInstrumentChanged,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_instrument != null && questions.isEmpty)
              FormBuilderWizardCard(
                title: _instrument!.name,
                subtitle: 'برای این ابزار سؤالی تعریف نشده است',
                child: Text(
                  'از صفحه ابزارهای سنجش، سؤال‌ها را برای این ابزار اضافه کنید.',
                  style: adminSoftCellStyle(),
                ),
              )
            else if (_instrument != null)
              FormBuilderWizardCard(
                title: _instrument!.name,
                subtitle: 'سؤال‌ها را به‌ترتیب پاسخ دهید',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AssessmentScoreSummaryCard(
                      totalScore: preview,
                      instrumentName: _instrument!.name,
                      answered: answered,
                      totalQuestions: questions.length,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'سؤال ${_step + 1} از ${questions.length}',
                      style: adminCellStyle(bold: true),
                    ),
                    const SizedBox(height: 12),
                    AssessmentQuestionEditor(
                      question: questions[_step < 0
                          ? 0
                          : (_step >= questions.length
                              ? questions.length - 1
                              : _step)],
                      answers: _answers,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        KitSecondaryButton(
                          label: 'قبل',
                          onPressed: _step <= 0
                              ? null
                              : () => setState(() => _step -= 1),
                        ),
                        if (_step < questions.length - 1)
                          KitPrimaryButton(
                            label: 'بعد',
                            icon: Icons.arrow_back,
                            trailingIcon: true,
                            onPressed: () => setState(() => _step += 1),
                          )
                        else
                          KitPrimaryButton(
                            label: 'ثبت نتیجه سنجش',
                            icon: Icons.check_rounded,
                            onPressed: _submit,
                          ),
                      ],
                    ),
                    if (_message.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        _lastResult == null
                            ? _message
                            : '$_message · نمره ${_lastResult!.totalScore ?? '—'}',
                        style: adminCellStyle(bold: true),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
