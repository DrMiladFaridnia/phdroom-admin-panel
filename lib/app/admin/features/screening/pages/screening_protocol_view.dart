// Admin · crisis protocol settings (Admin UI Kit) — structured rule editor.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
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

class _SchemaQuestion {
  const _SchemaQuestion({
    required this.key,
    required this.label,
    required this.options,
  });

  final String key;
  final String label;
  final List<({String value, String label})> options;
}

class ScreeningProtocolView extends ConsumerStatefulWidget {
  const ScreeningProtocolView({super.key});

  @override
  ConsumerState<ScreeningProtocolView> createState() =>
      _ScreeningProtocolViewState();
}

class _ScreeningProtocolViewState extends ConsumerState<ScreeningProtocolView> {
  bool _loading = true;
  String? _error;
  List<CrisisProtocolData> _rows = const [];
  List<_SchemaQuestion> _questions = const [];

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
    if (!ref.read(canManageScreeningProvider)) {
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
      final rows = await ref.read(screeningRepositoryProvider).listProtocols(
            centerId: centerId,
            regionId: regionId,
          );
      var questions = <_SchemaQuestion>[];
      try {
        final forms = await ref.read(formBuilderRepositoryProvider).listForms(
              centerId: centerId,
              regionId: regionId,
            );
        final seen = <String>{};
        for (final form in forms.where((f) => f.isActive && f.status == 'published')) {
          final title = form.titleFa.trim().isEmpty ? 'فرم' : form.titleFa.trim();
          for (final field in FormSchemaCodec.rawFields(form.schema)) {
            final key = '${field['key'] ?? field['name'] ?? ''}'.trim();
            if (key.isEmpty || seen.contains(key)) continue;
            final type = '${field['type'] ?? ''}'.toLowerCase();
            if (type == 'section') continue;
            seen.add(key);
            final label = '${field['label'] ?? key}'.trim();
            final options = <({String value, String label})>[];
            final rawOptions = field['options'];
            if (rawOptions is List) {
              for (final o in rawOptions) {
                if (o is Map) {
                  final value = '${o['value'] ?? ''}'.trim();
                  if (value.isEmpty) continue;
                  final optLabel = '${o['label'] ?? value}'.trim();
                  options.add((value: value, label: optLabel.isEmpty ? value : optLabel));
                } else {
                  final value = '$o'.trim();
                  if (value.isNotEmpty) {
                    options.add((value: value, label: value));
                  }
                }
              }
            }
            questions.add(
              _SchemaQuestion(
                key: key,
                label: '$title · ${label.isEmpty ? 'سؤال' : label}',
                options: options,
              ),
            );
          }
        }
      } catch (_) {
        questions = const [];
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _questions = questions;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت پروتکل‌ها';
      });
    }
  }

  String _ruleKindFa(String kind) {
    switch (kind) {
      case 'score':
        return 'بر اساس نمره';
      case 'answer_key':
        return 'بر اساس پاسخ کلید';
      default:
        return kind;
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

  String _questionLabel(String key) {
    if (key.isEmpty) return 'سؤال';
    for (final q in _questions) {
      if (q.key == key) return q.label;
    }
    return 'سؤال';
  }

  String _optionLabel(String key, String value) {
    if (value.isEmpty) return 'پاسخ';
    for (final q in _questions) {
      if (q.key != key) continue;
      for (final o in q.options) {
        if (o.value == value) return o.label;
      }
    }
    return 'پاسخ';
  }

  String _ruleSummary(CrisisProtocolData row) {
    final rule = row.rule;
    final risk = _riskFa('${rule['risk_level'] ?? 'crisis'}');
    if (row.ruleKind == 'score') {
      final min = rule['min_score'] ?? rule['threshold'] ?? 0;
      return 'نمره ≥ $min → $risk';
    }
    if (row.ruleKind == 'answer_key') {
      final fieldKey = '${rule['field'] ?? rule['key'] ?? ''}';
      final equalsKey = '${rule['equals'] ?? rule['value'] ?? ''}';
      final field = _questionLabel(fieldKey);
      final equals = _optionLabel(fieldKey, equalsKey);
      return 'اگر «$field» = «$equals» → $risk';
    }
    return _ruleKindFa(row.ruleKind);
  }

  Future<void> _edit(CrisisProtocolData row) async {
    final nameCtrl = TextEditingController(text: row.name);
    var active = row.isActive;
    var ruleKind = row.ruleKind == 'answer_key' ? 'answer_key' : 'score';
    final minScoreCtrl = TextEditingController(
      text: '${row.rule['min_score'] ?? row.rule['threshold'] ?? ''}',
    );
    final fieldCtrl = TextEditingController(
      text: '${row.rule['field'] ?? row.rule['key'] ?? ''}',
    );
    final equalsCtrl = TextEditingController(
      text: '${row.rule['equals'] ?? row.rule['value'] ?? ''}',
    );
    final initialField = fieldCtrl.text.trim();
    var pickedQuestion = <TaxonomyOption>[
      for (final q in _questions)
        if (q.key == initialField) TaxonomyOption(value: q.key, label: q.label),
    ];
    if (pickedQuestion.length > 1) {
      pickedQuestion = [pickedQuestion.first];
    }
    var riskLevel = '${row.rule['risk_level'] ?? 'crisis'}';
    if (!const {'low', 'medium', 'high', 'crisis'}.contains(riskLevel)) {
      riskLevel = 'crisis';
    }

    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ScreeningStrings.protocolSettings,
      subtitle: 'قاعده بحران را بدون متن تشخیصی تنظیم کنید',
      icon: Icons.rule_folder_outlined,
      width: 640,
      height: 560,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: nameCtrl,
                  label: 'نام پروتکل',
                  hint: 'مثلاً هشدار نمره بالا',
                  icon: Icons.rule_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('نوع قاعده'),
                AdminDropdown<String>(
                  value: ruleKind,
                  items: const [
                    ('score', 'بر اساس نمره'),
                    ('answer_key', 'بر اساس پاسخ کلید'),
                  ],
                  onChanged: (v) => setLocal(() => ruleKind = v ?? 'score'),
                ),
                const SizedBox(height: 14),
                if (ruleKind == 'score')
                  KitTextField(
                    controller: minScoreCtrl,
                    label: 'حداقل نمره',
                    hint: 'مثلاً ۱۲',
                    icon: Icons.pin_outlined,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    required: true,
                  )
                else if (_questions.isEmpty) ...[
                  KitTextField(
                    controller: fieldCtrl,
                    label: 'سؤال',
                    hint: 'برچسب سؤال در فرم',
                    icon: Icons.help_outline,
                    required: true,
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: equalsCtrl,
                    label: 'پاسخ مورد انتظار',
                    hint: 'برچسب گزینه',
                    icon: Icons.check_circle_outline,
                    required: true,
                  ),
                ] else ...[
                  AdminOptionPicker(
                    label: 'سؤال',
                    hint: 'انتخاب سؤال از فرم منتشرشده',
                    searchHint: 'عنوان سؤال…',
                    multiple: false,
                    required: true,
                    icon: Icons.help_outline,
                    staticOptions: [
                      for (final q in _questions)
                        TaxonomyOption(value: q.key, label: q.label),
                    ],
                    selected: pickedQuestion,
                    onChanged: (v) => setLocal(() {
                      pickedQuestion = v;
                      fieldCtrl.text =
                          v.isEmpty ? '' : '${v.first.value}';
                      equalsCtrl.clear();
                    }),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      _SchemaQuestion? question;
                      if (pickedQuestion.isNotEmpty) {
                        final key = '${pickedQuestion.first.value}';
                        for (final q in _questions) {
                          if (q.key == key) question = q;
                        }
                      }
                      final options = question?.options ?? const [];
                      if (options.isEmpty) {
                        return KitTextField(
                          controller: equalsCtrl,
                          label: 'پاسخ مورد انتظار',
                          hint: 'مقدار پاسخ',
                          icon: Icons.check_circle_outline,
                          required: true,
                        );
                      }
                      var selected = <TaxonomyOption>[
                        for (final o in options)
                          if (o.value == equalsCtrl.text.trim())
                            TaxonomyOption(value: o.value, label: o.label),
                      ];
                      if (selected.length > 1) selected = [selected.first];
                      return AdminOptionPicker(
                        label: 'پاسخ مورد انتظار',
                        hint: 'انتخاب گزینه',
                        searchHint: 'گزینه…',
                        multiple: false,
                        required: true,
                        icon: Icons.check_circle_outline,
                        staticOptions: [
                          for (final o in options)
                            TaxonomyOption(value: o.value, label: o.label),
                        ],
                        selected: selected,
                        onChanged: (v) => setLocal(() {
                          equalsCtrl.text =
                              v.isEmpty ? '' : '${v.first.value}';
                        }),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 14),
                const KitFieldLabel('سطح خطر هدف'),
                AdminDropdown<String>(
                  value: riskLevel,
                  items: const [
                    ('low', 'کم'),
                    ('medium', 'متوسط'),
                    ('high', 'زیاد'),
                    ('crisis', 'بحران'),
                  ],
                  onChanged: (v) => setLocal(() => riskLevel = v ?? 'crisis'),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: DialogKit.inputFill,
                    borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                    border: Border.all(color: DialogKit.inputBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'فعال',
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DialogKit.labelDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'پروتکل در تریاژ اعمال شود',
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 12,
                                color: DialogKit.subtitle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      KitToggle(
                        value: active,
                        onChanged: (v) => setLocal(() => active = v),
                      ),
                    ],
                  ),
                ),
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
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;

    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      ToastService().showError(context, 'نام پروتکل الزامی است');
      return;
    }

    final Map<String, dynamic> rule;
    if (ruleKind == 'score') {
      final minScore = num.tryParse(minScoreCtrl.text.trim());
      if (minScore == null) {
        ToastService().showError(context, 'حداقل نمره نامعتبر است');
        return;
      }
      rule = {
        'min_score': minScore,
        'risk_level': riskLevel,
      };
    } else {
      final field = fieldCtrl.text.trim();
      final equals = equalsCtrl.text.trim();
      if (field.isEmpty || equals.isEmpty) {
        ToastService().showError(context, 'کلید سؤال و مقدار الزامی است');
        return;
      }
      rule = {
        'field': field,
        'equals': equals,
        'risk_level': riskLevel,
      };
    }

    try {
      final (centerId, regionId) = _scope();
      await ref.read(screeningRepositoryProvider).patchProtocol(
        row.id,
        {
          'name': name,
          'rule_kind': ruleKind,
          'rule': rule,
          'is_active': active,
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, ScreeningStrings.protocolUpdated);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ذخیره پروتکل ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canManageScreeningProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت ندارید')),
      );
    }

    final activeCount = _rows.where((e) => e.isActive).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _rows.isEmpty,
      emptyTitle: 'پروتکلی نیست',
      emptySubtitle: 'پروتکل بحران را برای این مرکز تعریف کنید',
      kpis: [
        AdminKpiData(
          label: 'پروتکل‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.rule_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(activeCount),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'غیرفعال',
          value: CommerceFormat.qty(_rows.length - activeCount),
          icon: Icons.pause_circle_outline,
          tone: KpiTone.orange,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 960,
        page: 1,
        pages: 1,
        rangeText: _rows.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(_rows.length)} از ${CommerceFormat.qty(_rows.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('نوع قاعده', flex: 2),
          AdminColumn('خلاصه قاعده', flex: 4),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in _rows)
            AdminRowData(
              onTap: () => _edit(row),
              mobile: [
                AdminMobileField('نام', row.name),
                AdminMobileField('قاعده', _ruleSummary(row)),
                AdminMobileField(
                  'وضعیت',
                  row.isActive ? 'فعال' : 'غیرفعال',
                ),
              ],
              cells: [
                Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(_ruleKindFa(row.ruleKind), style: adminCellStyle()),
                Text(
                  _ruleSummary(row),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: row.isActive ? 'ACTIVE' : 'INACTIVE',
                ),
                AdminRowActionIcon(
                  icon: Icons.edit_outlined,
                  tooltip: 'ویرایش',
                  onTap: () => _edit(row),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
