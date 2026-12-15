// GW5-04 · کارانه = پایه × (امتیاز/۱۰۰) × ضریب — تأیید مدیر قبل از پرداخت.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_hr/ghadir_hr_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class HrBonusesView extends StatefulWidget {
  const HrBonusesView({super.key});

  @override
  State<HrBonusesView> createState() => _HrBonusesViewState();
}

class _HrBonusesViewState extends State<HrBonusesView> {
  final _service = GhadirHrService();
  List<Map<String, dynamic>> _rows = const [];
  List<Map<String, dynamic>> _employees = const [];
  bool _loading = true;
  String _error = '';

  ({int centerId, int regionId}) get _scope {
    final c = context.read<CenterProvider>();
    return (centerId: c.centerId, regionId: c.regionId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final rows = await _service.listBonuses(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      final emps = await _service.listEmployees(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _employees = emps;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    if (_employees.isEmpty) return;
    int? selectedId = int.tryParse('${_employees.first['id']}');
    final periodCtrl = TextEditingController();
    final baseCtrl = TextEditingController(text: '0');
    final scoreCtrl = TextEditingController(text: '100');
    final coefCtrl = TextEditingController(text: '1');
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت کارانه',
      subtitle: 'پایه × (امتیاز÷۱۰۰) × ضریب دوره',
      icon: Icons.insights_outlined,
      width: 660,
      height: 640,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminDropdown<int>(
                  value: selectedId,
                  items: [
                    for (final e in _employees)
                      (
                        int.tryParse('${e['id']}') ?? 0,
                        '${e['full_name']} (${e['employee_code']})',
                      ),
                  ],
                  onChanged: (v) => setLocal(() => selectedId = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: periodCtrl,
                  label: 'دوره',
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: baseCtrl,
                  label: 'مبلغ پایه',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: scoreCtrl,
                  label: 'امتیاز ۰–۱۰۰',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: coefCtrl,
                  label: 'ضریب دوره',
                  keyboardType: TextInputType.number,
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
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          onPressed: () async {
            if (selectedId == null || periodCtrl.text.trim().isEmpty) return;
            busy.value = true;
            try {
              final s = _scope;
              await _service.createBonus(
                centerId: s.centerId,
                regionId: s.regionId,
                employeeId: selectedId!,
                periodLabel: periodCtrl.text.trim(),
                baseAmount: num.tryParse(baseCtrl.text.trim()) ?? 0,
                performanceScore: num.tryParse(scoreCtrl.text.trim()) ?? 0,
                periodCoefficient: num.tryParse(coefCtrl.text.trim()) ?? 1,
              );
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pop(true);
              }
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    if (ok == true) await _reload();
  }

  Future<void> _setStatus(int id, String status) async {
    final s = _scope;
    try {
      await _service.setBonusStatus(
        id: id,
        centerId: s.centerId,
        regionId: s.regionId,
        status: status,
      );
      await _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  List<Widget> _actionsFor(Map<String, dynamic> row) {
    final id = int.tryParse('${row['id']}') ?? 0;
    final status = '${row['status'] ?? ''}';
    final buttons = <Widget>[];
    void add(String label, String next) {
      buttons.add(
        TextButton(
          onPressed: () => _setStatus(id, next),
          child: Text(label),
        ),
      );
    }

    switch (status) {
      case 'draft':
        add('تأیید مدیر', 'manager_approved');
        break;
      case 'manager_approved':
        add('پرداخت‌شده', 'paid');
        break;
    }
    return buttons;
  }

  @override
  Widget build(BuildContext context) {
    final paid = _rows.where((r) => '${r['status']}' == 'paid').length;
    final draft = _rows.where((r) => '${r['status']}' == 'draft').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'کارانه‌ای ثبت نشده',
      emptySubtitle: 'با «کارانه جدید» ثبت کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل کارانه‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.insights_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پیش‌نویس',
          value: CommerceFormat.qty(draft),
          icon: Icons.edit_note_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'پرداخت‌شده',
          value: CommerceFormat.qty(paid),
          icon: Icons.payments_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'کارکنان',
          value: CommerceFormat.qty(_employees.length),
          icon: Icons.groups_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _reload,
          );
          final create = AdminButton(
            label: 'کارانه جدید',
            icon: Icons.add_rounded,
            onPressed: _employees.isEmpty ? null : _create,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: [reset, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1000,
        columns: const [
          AdminColumn('کارمند', flex: 2),
          AdminColumn('دوره', flex: 2),
          AdminColumn('مبلغ', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in _rows)
            AdminRowData(
              mobile: [
                AdminMobileField('کارمند', '${row['employee_name'] ?? ''}'),
                AdminMobileField('دوره', '${row['period_label'] ?? ''}'),
                AdminMobileField(
                  'مبلغ',
                  '${row['computed_amount'] ?? 0}',
                ),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['employee_name'] ?? ''}',
                  style: adminCellStyle(bold: true),
                ),
                Text('${row['period_label'] ?? ''}', style: adminCellStyle()),
                Text(
                  'پایه ${row['base_amount'] ?? 0} · '
                  'امتیاز ${row['performance_score'] ?? 0} · '
                  'مبلغ ${row['computed_amount'] ?? 0}',
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ghadirStatusFa('${row['status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Wrap(children: _actionsFor(row)),
              ],
            ),
        ],
      ),
    );
  }
}
