// Admin · triage list + crisis acknowledge + run screening (Admin UI Kit).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:screening/screening.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class ScreeningTriageView extends ConsumerStatefulWidget {
  const ScreeningTriageView({super.key});

  @override
  ConsumerState<ScreeningTriageView> createState() =>
      _ScreeningTriageViewState();
}

class _ScreeningTriageViewState extends ConsumerState<ScreeningTriageView> {
  bool _loading = true;
  String? _error;
  List<ScreeningEpisodeData> _rows = const [];
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<FormDefinitionData> _forms = const [];
  String _filter = '';
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load() async {
    if (!ref.read(canViewScreeningProvider) &&
        !ref.read(canManageScreeningProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final repo = ref.read(screeningRepositoryProvider);
      final rows = await repo.listEpisodes(
        centerId: centerId,
        regionId: regionId,
        riskLevel: _filter.isEmpty ? null : _filter,
      );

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

      var providers = <ProviderSummary>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        providers = const [];
      }

      var forms = <FormDefinitionData>[];
      try {
        forms = await ref.read(formBuilderRepositoryProvider).listForms(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        forms = const [];
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _clients = clients;
        _providers = providers;
        _forms = forms;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت فهرست تریاژ';
      });
    }
  }

  String _riskFa(String r) {
    switch (r) {
      case 'low':
        return 'کم';
      case 'medium':
        return 'متوسط';
      case 'high':
        return 'زیاد';
      case 'crisis':
        return 'بحران';
      default:
        return r;
    }
  }

  (Color, Color) _riskColors(String r) {
    switch (r) {
      case 'low':
        return (AdminTokens.greenPale, AdminTokens.green);
      case 'medium':
        return (AdminTokens.orangePale, AdminTokens.orange);
      case 'high':
        return (AdminTokens.purplePale, AdminTokens.purple);
      case 'crisis':
        return (AdminTokens.redPale, AdminTokens.red);
      default:
        return (AdminTokens.border, AdminTokens.muted);
    }
  }

  String _clientName(int? clientId) {
    if (clientId == null || clientId <= 0) return 'مراجع نامشخص';
    for (final c in _clients) {
      if (c.clientId == clientId) return c.fullName;
    }
    return 'مراجع';
  }

  String _episodeClient(ScreeningEpisodeData row) {
    if (row.clientName.trim().isNotEmpty) return row.clientName.trim();
    return _clientName(row.clientId);
  }

  List<FormDefinitionData> get _publishedForms {
    final screening = _forms
        .where((f) => f.isActive && f.status == 'published' && f.purpose == 'screening')
        .toList();
    if (screening.isNotEmpty) return screening;
    return _forms
        .where((f) => f.isActive && f.status == 'published')
        .toList();
  }

  String _episodeStatusFa(ScreeningEpisodeData row) {
    if (row.isCrisis && !row.isAcknowledged) return 'در انتظار بررسی';
    if (row.isCrisis && row.isAcknowledged) return 'رسیدگی‌شده';
    return 'تکمیل‌شده';
  }

  String _triagePriorityFa(int priority) {
    if (priority >= 100) return 'بحران';
    if (priority >= 70) return 'بالا';
    if (priority >= 40) return 'متوسط';
    return 'عادی';
  }

  List<ScreeningEpisodeData> get _filtered {
    final q = _search.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((e) {
      final name = _episodeClient(e);
      final risk = _riskFa(e.riskLevel);
      return name.contains(q) ||
          risk.contains(q) ||
          '${e.score}'.contains(q) ||
          _episodeStatusFa(e).contains(q);
    }).toList();
  }

  int get _pendingReview =>
      _rows.where((e) => e.isCrisis && !e.isAcknowledged).length;

  int get _completed => _rows
      .where((e) => !e.isCrisis || e.isAcknowledged)
      .length;

  Future<void> _acknowledge(ScreeningEpisodeData row) async {
    if (!ref.read(canReceiveCrisisProvider)) {
      ToastService().showError(context, 'مجوز رسیدگی بحران ندارید');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(screeningRepositoryProvider).acknowledgeEpisode(
            row.id,
            centerId: centerId,
            regionId: regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ScreeningStrings.crisisAcknowledged);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت رسیدگی ناموفق بود');
    }
  }

  Future<void> _assignTriage(ScreeningEpisodeData row) async {
    if (!ref.read(canManageScreeningProvider)) {
      ToastService().showError(context, 'مجوز تریاژ ندارید');
      return;
    }

    var priority = row.triagePriority;
    if (priority != 0 &&
        priority != 40 &&
        priority != 70 &&
        priority != 100) {
      if (priority >= 100) {
        priority = 100;
      } else if (priority >= 70) {
        priority = 70;
      } else if (priority >= 40) {
        priority = 40;
      } else {
        priority = 0;
      }
    }
    var risk = row.riskLevel;
    if (risk != 'low' &&
        risk != 'medium' &&
        risk != 'high' &&
        risk != 'crisis') {
      risk = 'low';
    }
    var counselor = <TaxonomyOption>[];
    final counselorOpts = [
      for (final p in _providers)
        TaxonomyOption(
          value: p.id,
          label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
        ),
    ];
    final busy = ValueNotifier(false);

    final ok = await showAdminDialog<bool>(
      context,
      title: ScreeningStrings.assignTriage,
      subtitle: _episodeClient(row),
      icon: Icons.assignment_ind_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const KitFieldLabel('اولویت تریاژ', required: true),
                      AdminDropdown<int>(
                        value: priority,
                        items: const [
                          (0, 'عادی'),
                          (40, 'متوسط'),
                          (70, 'بالا'),
                          (100, 'بحران'),
                        ],
                        onChanged: (v) =>
                            setLocal(() => priority = v ?? 0),
                      ),
                      const SizedBox(height: 14),
                      const KitFieldLabel('سطح خطر', required: true),
                      AdminDropdown<String>(
                        value: risk,
                        items: const [
                          ('low', 'کم'),
                          ('medium', 'متوسط'),
                          ('high', 'زیاد'),
                          ('crisis', 'بحران'),
                        ],
                        onChanged: (v) =>
                            setLocal(() => risk = v ?? 'low'),
                      ),
                      const SizedBox(height: 14),
                      if (counselorOpts.isEmpty)
                        Text(
                          'مشاوری برای ارجاع ثبت نشده است.',
                          style: adminSoftCellStyle(),
                        )
                      else
                        AdminOptionPicker(
                          label: 'مشاور',
                          hint: 'جستجو و انتخاب مشاور',
                          searchHint: 'نام مشاور…',
                          multiple: false,
                          required: false,
                          icon: Icons.person_outline,
                          staticOptions: counselorOpts,
                          selected: counselor,
                          onChanged: (v) => setLocal(() => counselor = v),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  KitSecondaryButton(
                    label: 'انصراف',
                    onPressed: () => Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pop(false),
                  ),
                  const SizedBox(width: 10),
                  AdminPrimaryButton(
                    busy: busy,
                    label: 'ثبت تریاژ',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pop(true),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    busy.dispose();
    if (ok != true || !mounted) return;

    try {
      final (centerId, regionId) = _scope();
      final toProviderId = counselor.isEmpty
          ? null
          : int.tryParse('${counselor.first.value}');
      await ref.read(screeningRepositoryProvider).assignTriage(
            row.id,
            centerId: centerId,
            regionId: regionId,
            triagePriority: priority,
            riskLevel: risk,
            toProviderId: toProviderId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تریاژ ثبت شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت تریاژ ناموفق بود');
    }
  }

  Widget _riskBadge(String risk) {
    final (bg, fg) = _riskColors(risk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        _riskFa(risk),
        style: AdminText.ts(AdminText.caption, FontWeight.w700, fg),
      ),
    );
  }

  Future<void> _showDetail(ScreeningEpisodeData row) async {
    final canCrisis = ref.read(canReceiveCrisisProvider);
    await showAdminDialog<void>(
      context,
      title: 'جزئیات تریاژ',
      subtitle: _episodeClient(row),
      icon: Icons.monitor_heart_outlined,
      width: 560,
      height: 420,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _detailRow('مراجع', _episodeClient(row)),
          if (row.formTitle.trim().isNotEmpty)
            _detailRow('فرم', row.formTitle.trim()),
          _detailRow('سطح خطر', _riskFa(row.riskLevel)),
          _detailRow('نمره', CommerceFormat.qty(row.score)),
          _detailRow('اولویت تریاژ', _triagePriorityFa(row.triagePriority)),
          _detailRow('وضعیت', _episodeStatusFa(row)),
          if (row.crisisAlertedAt != null && row.crisisAlertedAt!.isNotEmpty)
            _detailRow(
              'زمان هشدار بحران',
              formBuilderJalaliDate(row.crisisAlertedAt),
            ),
          if (row.isAcknowledged)
            _detailRow(
              'زمان رسیدگی',
              formBuilderJalaliDate(row.acknowledgedAt),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('بستن'),
        ),
        if (row.isCrisis && !row.isAcknowledged && canCrisis)
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(context, rootNavigator: true).pop();
              await _acknowledge(row);
            },
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('ثبت رسیدگی'),
          ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: adminSoftCellStyle()),
          ),
          Expanded(
            child: Text(value, style: adminCellStyle(bold: true)),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _inputFields(FormDefinitionData? form) {
    if (form == null) return const [];
    return [
      for (final field in FormSchemaCodec.rawFields(form.schema))
        if ('${field['type'] ?? ''}'.toLowerCase() != 'section' &&
            '${field['key'] ?? field['name'] ?? ''}'.isNotEmpty)
          field,
    ];
  }

  bool _fieldAnswered(Map<String, dynamic> field, Map<String, dynamic> answers) {
    final key = '${field['key'] ?? field['name'] ?? ''}';
    if (field['required'] != true) return true;
    final value = answers[key];
    if (value == null) return false;
    if (value is String && value.trim().isEmpty) return false;
    if (value is List && value.isEmpty) return false;
    return true;
  }

  Future<void> _runScreening() async {
    if (!ref.read(canManageScreeningProvider)) {
      ToastService().showError(context, 'مجوز ثبت ندارید');
      return;
    }

    final clientOptions = [
      for (final c in _clients)
        if (c.fullName.trim().isNotEmpty)
          TaxonomyOption(value: c.clientId, label: c.fullName),
    ];
    final forms = _publishedForms;
    final onlyFallback = forms.isNotEmpty &&
        forms.every((f) => f.purpose != 'screening');
    final formOptions = [
      for (final f in forms)
        TaxonomyOption(
          value: f.id,
          label: f.titleFa.trim().isEmpty ? 'فرم غربالگری' : f.titleFa.trim(),
        ),
    ];

    var step = 0;
    var questionIndex = 0;
    var pickedClient = <TaxonomyOption>[];
    var pickedForm = <TaxonomyOption>[];
    final answers = <String, dynamic>{};
    final busy = ValueNotifier(false);

    final ok = await showAdminDialog<bool>(
      context,
      title: ScreeningStrings.runScreening,
      subtitle: 'مراجع و فرم منتشرشده را انتخاب کنید و سؤال‌ها را پاسخ دهید',
      icon: Icons.health_and_safety_outlined,
      width: 680,
      height: 640,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          FormDefinitionData? form;
          if (pickedForm.isNotEmpty) {
            final id = int.tryParse('${pickedForm.first.value}');
            for (final f in forms) {
              if (f.id == id) form = f;
            }
          }
          final fields = _inputFields(form);
          if (questionIndex >= fields.length && fields.isNotEmpty) {
            questionIndex = fields.length - 1;
          }

          Widget nav({
            required bool canBack,
            required String nextLabel,
            required VoidCallback? onNext,
          }) {
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (canBack)
                    KitSecondaryButton(
                      label: 'قبل',
                      onPressed: () => setLocal(() {
                        if (step == 1 && questionIndex > 0) {
                          questionIndex -= 1;
                        } else {
                          step = 0;
                          questionIndex = 0;
                        }
                      }),
                    ),
                  AdminPrimaryButton(
                    busy: busy,
                    label: nextLabel,
                    enabled: onNext != null,
                    onPressed: onNext,
                  ),
                ],
              ),
            );
          }

          if (step == 0) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (clientOptions.isEmpty)
                    Text(
                      'مراجعی برای انتخاب نیست. ابتدا مراجع را در پروفایل‌ها ثبت کنید، سپس غربالگری را از همین‌جا ادامه دهید.',
                      style: adminSoftCellStyle(),
                    )
                  else
                    AdminOptionPicker(
                      label: 'مراجع',
                      hint: 'جستجو و انتخاب مراجع',
                      searchHint: 'نام مراجع…',
                      multiple: false,
                      required: true,
                      icon: Icons.person_search_outlined,
                      staticOptions: clientOptions,
                      selected: pickedClient,
                      onChanged: (v) => setLocal(() => pickedClient = v),
                    ),
                  const SizedBox(height: 16),
                  if (formOptions.isEmpty)
                    Text(
                      'فرم غربالگری منتشرشده‌ای نیست. در فرم‌ساز یک فرم با کاربرد غربالگری بسازید و منتشر کنید؛ بعد از انتشار، همین دکمه سؤال‌ها را نشان می‌دهد.',
                      style: adminSoftCellStyle(),
                    )
                  else ...[
                    if (onlyFallback)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'فرم با کاربرد غربالگری منتشر نشده؛ فرم‌های منتشرشده دیگر قابل انتخاب‌اند.',
                          style: adminSoftCellStyle(),
                        ),
                      ),
                    AdminOptionPicker(
                      label: 'فرم غربالگری',
                      hint: 'جستجو و انتخاب فرم منتشرشده',
                      searchHint: 'عنوان فرم…',
                      multiple: false,
                      required: true,
                      icon: Icons.assignment_outlined,
                      staticOptions: formOptions,
                      selected: pickedForm,
                      onChanged: (v) => setLocal(() {
                        pickedForm = v;
                        answers.clear();
                        questionIndex = 0;
                      }),
                    ),
                  ],
                  nav(
                    canBack: false,
                    nextLabel: 'ادامه',
                    onNext: pickedClient.isEmpty || pickedForm.isEmpty
                        ? null
                        : () => setLocal(() {
                              step = 1;
                              questionIndex = 0;
                            }),
                  ),
                ],
              ),
            );
          }

          if (fields.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'این فرم سؤال ورودی ندارد. غربالگری با همین انتخاب ثبت می‌شود.',
                  style: adminSoftCellStyle(),
                ),
                nav(
                  canBack: true,
                  nextLabel: 'ثبت غربالگری',
                  onNext: () =>
                      Navigator.of(context, rootNavigator: true).pop(true),
                ),
              ],
            );
          }

          final field = fields[questionIndex];
          final last = questionIndex >= fields.length - 1;
          return SingleChildScrollView(
            child: FormBuilderWizardCard(
              title: form?.titleFa.trim().isEmpty ?? true
                  ? 'سؤال‌های غربالگری'
                  : form!.titleFa,
              subtitle: 'سؤال ${questionIndex + 1} از ${fields.length}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormBuilderFieldEditor(
                    field: field,
                    answers: answers,
                    onChanged: () => setLocal(() {}),
                  ),
                  nav(
                    canBack: true,
                    nextLabel: last ? 'ثبت غربالگری' : 'بعد',
                    onNext: () {
                      if (!_fieldAnswered(field, answers)) {
                        ToastService().showError(
                          context,
                          'این سؤال را پاسخ دهید',
                        );
                        return;
                      }
                      if (!last) {
                        setLocal(() => questionIndex += 1);
                        return;
                      }
                      Navigator.of(context, rootNavigator: true).pop(true);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;

    final clientId = pickedClient.isEmpty
        ? null
        : int.tryParse('${pickedClient.first.value}');
    final formId = pickedForm.isEmpty
        ? null
        : int.tryParse('${pickedForm.first.value}');
    if (clientId == null || formId == null) {
      ToastService().showError(context, 'مراجع و فرم را انتخاب کنید');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      final response =
          await ref.read(formBuilderRepositoryProvider).createResponse(
        {
          'form_id': formId,
          'subject_type': 'client',
          'subject_id': '$clientId',
          'answers': Map<String, dynamic>.from(answers),
          'submit': true,
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (response.id <= 0) {
        if (!mounted) return;
        ToastService().showError(context, 'ثبت پاسخ فرم ناموفق بود');
        return;
      }
      await ref.read(screeningRepositoryProvider).createEpisode(
        {
          'client_id': clientId,
          'form_response_id': response.id,
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, ScreeningStrings.episodeCreated);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت غربالگری ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewScreeningProvider);
    final canManage = ref.watch(canManageScreeningProvider);
    final canCrisis = ref.watch(canReceiveCrisisProvider);

    if (!canView && !canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده ندارید')),
      );
    }

    final rows = _filtered;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'اپیزودی نیست',
      emptySubtitle: 'غربالگری جدید ثبت کنید یا فیلتر را تغییر دهید',
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: 'همه',
            icon: Icons.list_alt_outlined,
            kind: _filter.isEmpty
                ? AdminButtonKind.primary
                : AdminButtonKind.ghost,
            onPressed: () {
              setState(() => _filter = '');
              _load();
            },
          ),
          AdminButton(
            label: ScreeningStrings.crisisAlert,
            icon: Icons.warning_amber_outlined,
            kind: _filter == 'crisis'
                ? AdminButtonKind.primary
                : AdminButtonKind.ghost,
            onPressed: () {
              setState(() => _filter = 'crisis');
              _load();
            },
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجو بر اساس مراجع، خطر یا وضعیت…',
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (canManage)
            AdminButton(
              label: ScreeningStrings.runScreening,
              icon: Icons.add_rounded,
              onPressed: _runScreening,
            ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: 'اپیزودها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.monitor_heart_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'بحران',
          value: CommerceFormat.qty(_rows.where((e) => e.isCrisis).length),
          icon: Icons.warning_amber_rounded,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'در انتظار بررسی',
          value: CommerceFormat.qty(_pendingReview),
          icon: Icons.hourglass_empty_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'تکمیل‌شده',
          value: CommerceFormat.qty(_completed),
          icon: Icons.task_alt_rounded,
          tone: KpiTone.green,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 1100,
        page: 1,
        pages: 1,
        rangeText: rows.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(rows.length)} از ${CommerceFormat.qty(rows.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('مراجع', flex: 3),
          AdminColumn('سطح خطر', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('نمره', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('اولویت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              onTap: () => _showDetail(row),
              mobile: [
                AdminMobileField('مراجع', _episodeClient(row)),
                AdminMobileField('خطر', _riskBadge(row.riskLevel)),
                AdminMobileField('نمره', CommerceFormat.qty(row.score)),
                AdminMobileField('وضعیت', _episodeStatusFa(row)),
              ],
              cells: [
                Text(
                  _episodeClient(row),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Center(child: _riskBadge(row.riskLevel)),
                Text(
                  CommerceFormat.qty(row.score),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Text(
                  _triagePriorityFa(row.triagePriority),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(bold: true),
                ),
                Text(_episodeStatusFa(row), style: adminCellStyle()),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'جزئیات',
                      onTap: () => _showDetail(row),
                    ),
                    const SizedBox(width: 6),
                    if (canManage)
                      AdminRowActionIcon(
                        icon: Icons.assignment_ind_outlined,
                        tooltip: ScreeningStrings.assignTriage,
                        onTap: () => _assignTriage(row),
                      ),
                    if (row.isCrisis && !row.isAcknowledged && canCrisis) ...[
                      const SizedBox(width: 6),
                      AdminRowActionIcon(
                        icon: Icons.check_circle_outline,
                        tooltip: 'رسیدگی',
                        onTap: () => _acknowledge(row),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
