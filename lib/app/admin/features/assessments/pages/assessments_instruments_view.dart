// Admin · assessment instruments — structured create + AdminTableBox (no raw JSON).

import 'package:assessments/assessments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class AssessmentsInstrumentsView extends ConsumerStatefulWidget {
  const AssessmentsInstrumentsView({super.key});

  @override
  ConsumerState<AssessmentsInstrumentsView> createState() =>
      _AssessmentsInstrumentsViewState();
}

class _AssessmentsInstrumentsViewState
    extends ConsumerState<AssessmentsInstrumentsView> {
  bool _loading = true;
  String? _error;
  List<AssessmentInstrumentData> _rows = const [];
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

  Future<void> _load() async {
    if (!ref.read(canManageInstrumentsProvider) &&
        !ref.read(canAdministerAssessmentsProvider)) {
      setState(() {
        _loading = false;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(assessmentsRepositoryProvider).listInstruments(
            centerId: center.centerId,
            regionId: center.regionId,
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
        _error = 'خطا در دریافت ابزارها';
      });
    }
  }

  List<AssessmentInstrumentData> get _filtered {
    final q = _search.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((e) => e.name.contains(q)).toList();
  }

  int _questionCount(AssessmentInstrumentData row) {
    final q = row.scoringSchema['questions'];
    if (q is Map) return q.length;
    return 0;
  }

  String _dataClassFa(String v) {
    switch (v) {
      case 'clinical':
        return 'بالینی';
      case 'operational':
        return 'عملیاتی';
      default:
        return v;
    }
  }

  Future<void> _create() async {
    final nameCtrl = TextEditingController();
    final q1Ctrl = TextEditingController(
      text: 'طی دو هفته گذشته، چقدر احساس ناراحتی یا ناامیدی داشته‌اید؟',
    );
    final q2Ctrl = TextEditingController(
      text: 'طی دو هفته گذشته، چقدر در انجام کارهای روزمره مشکل داشته‌اید؟',
    );
    var optionStyle = 'likert4';

    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد ابزار سنجش',
      subtitle: 'نام و سؤال‌های فارسی را وارد کنید — بدون JSON خام',
      icon: Icons.assignment_outlined,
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
                  label: 'نام ابزار',
                  hint: 'مثلاً پرسشنامه خلق کوتاه',
                  icon: Icons.assignment_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use — controlled field needs value
                  value: optionStyle,
                  decoration: const InputDecoration(labelText: 'سبک پاسخ'),
                  items: const [
                    DropdownMenuItem(
                      value: 'likert4',
                      child: Text('لیکرت ۴ درجه‌ای (۰ تا ۳)'),
                    ),
                    DropdownMenuItem(
                      value: 'likert5',
                      child: Text('لیکرت ۵ درجه‌ای (۰ تا ۴)'),
                    ),
                    DropdownMenuItem(
                      value: 'yesno',
                      child: Text('بله / خیر'),
                    ),
                  ],
                  onChanged: (v) =>
                      setLocal(() => optionStyle = v ?? 'likert4'),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: q1Ctrl,
                  label: 'سؤال ۱',
                  hint: 'متن فارسی سؤال',
                  icon: Icons.help_outline,
                  maxLines: 2,
                  required: true,
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: q2Ctrl,
                  label: 'سؤال ۲ (اختیاری)',
                  hint: 'متن فارسی سؤال دوم',
                  icon: Icons.help_outline,
                  maxLines: 2,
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
          label: 'ایجاد ابزار',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;

    final name = nameCtrl.text.trim();
    final q1 = q1Ctrl.text.trim();
    final q2 = q2Ctrl.text.trim();
    if (name.isEmpty || q1.isEmpty) {
      ToastService().showError(context, 'نام ابزار و سؤال ۱ الزامی است');
      return;
    }

    Map<String, dynamic> options;
    Map<String, String> optionLabels;
    switch (optionStyle) {
      case 'likert5':
        options = {'0': 0, '1': 1, '2': 2, '3': 3, '4': 4};
        optionLabels = {
          '0': 'اصلاً',
          '1': 'کم',
          '2': 'متوسط',
          '3': 'زیاد',
          '4': 'خیلی زیاد',
        };
      case 'yesno':
        options = {'0': 0, '1': 1};
        optionLabels = {'0': 'خیر', '1': 'بله'};
      default:
        options = {'0': 0, '1': 1, '2': 2, '3': 3};
        optionLabels = {
          '0': 'هرگز / اصلاً',
          '1': 'چند روز',
          '2': 'بیش از نیمی از روزها',
          '3': 'تقریباً هر روز',
        };
    }

    final questions = <String, dynamic>{
      'q1': {
        'label': q1,
        'type': 'select',
        'options': options,
        'option_labels': optionLabels,
      },
    };
    final items = <String>['q1'];
    if (q2.isNotEmpty) {
      questions['q2'] = {
        'label': q2,
        'type': 'select',
        'options': options,
        'option_labels': optionLabels,
      };
      items.add('q2');
    }

    final schema = {
      'questions': questions,
      'scales': {
        'total': {
          'items': items,
          'method': 'sum',
        },
      },
    };

    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(assessmentsRepositoryProvider).createInstrument(
        {
          'name': name,
          'version': 1,
          'scoring_schema': schema,
          'data_class': 'clinical',
          // Inactive until منابع موردنیاز are completed on opted-in centers.
          'is_active': false,
          'delivery_modes': ['in_person'],
          'resource_requirements': <Map<String, dynamic>>[],
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, AssessmentsStrings.instrumentCreated);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در ایجاد ابزار');
    }
  }

  Future<void> _showDetail(AssessmentInstrumentData row) async {
    final q = row.scoringSchema['questions'];
    final labels = <String>[];
    if (q is Map) {
      var i = 0;
      for (final e in q.entries) {
        i += 1;
        final conf = e.value;
        if (conf is Map) {
          labels.add('${conf['label'] ?? conf['text'] ?? 'سؤال $i'}');
        } else {
          labels.add('سؤال $i');
        }
      }
    }
    await showAdminDialog<void>(
      context,
      title: row.name,
      subtitle: 'نسخه ${row.version} · ${_dataClassFa(row.dataClass)}',
      icon: Icons.assignment_outlined,
      width: 560,
      height: 480,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              row.isActive ? 'وضعیت: فعال' : 'وضعیت: غیرفعال',
              style: adminCellStyle(bold: true),
            ),
            const SizedBox(height: 12),
            Text('سؤال‌ها', style: adminCellStyle(bold: true)),
            const SizedBox(height: 8),
            if (labels.isEmpty)
              Text('سؤالی تعریف نشده', style: adminSoftCellStyle())
            else
              for (var i = 0; i < labels.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${i + 1}. ${labels[i]}',
                    style: adminCellStyle(),
                  ),
                ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageInstrumentsProvider);
    final canSee = canManage || ref.watch(canAdministerAssessmentsProvider);
    if (!canSee) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ ابزارها را ندارید.')),
      );
    }
    final rows = _filtered;
    final active = _rows.where((e) => e.isActive).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: AssessmentsStrings.noInstruments,
      emptySubtitle: 'ابزار سنجش برای این مرکز تعریف نشده است',
      filter: AdminFilterBar(
        children: [
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجو بر اساس نام ابزار…',
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (canManage)
            AdminButton(
              label: 'ایجاد ابزار',
              icon: Icons.add_rounded,
              onPressed: _create,
            ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: AssessmentsStrings.instrumentsTitle,
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.assignment_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'غیرفعال',
          value: CommerceFormat.qty(_rows.length - active),
          icon: Icons.pause_circle_outline,
          tone: KpiTone.orange,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 900,
        page: 1,
        pages: 1,
        rangeText: rows.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(rows.length)} از ${CommerceFormat.qty(rows.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('نام ابزار', flex: 3),
          AdminColumn('نسخه', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('سؤال‌ها', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('طبقه', flex: 2),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              onTap: () => _showDetail(row),
              mobile: [
                AdminMobileField('نام', row.name),
                AdminMobileField('نسخه', '${row.version}'),
                AdminMobileField('سؤال‌ها', '${_questionCount(row)}'),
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
                Text(
                  CommerceFormat.qty(row.version),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(_questionCount(row)),
                  textAlign: TextAlign.center,
                  style: adminCellStyle(),
                ),
                Text(_dataClassFa(row.dataClass), style: adminCellStyle()),
                CommerceStatusBadge(
                  status: row.isActive ? 'ACTIVE' : 'INACTIVE',
                ),
                AdminRowActionIcon(
                  icon: Icons.visibility_outlined,
                  tooltip: 'جزئیات',
                  onTap: () => _showDetail(row),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
