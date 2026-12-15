// GW5-04 · کارکنان + مرخصی + کسورات — Admin UI Kit / dialog_kit؛ بدون منوی تکراری.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_hr/ghadir_hr_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class HrEmployeesView extends StatefulWidget {
  const HrEmployeesView({super.key});

  @override
  State<HrEmployeesView> createState() => _HrEmployeesViewState();
}

class _HrEmployeesViewState extends State<HrEmployeesView> {
  final _service = GhadirHrService();
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _rows = const [];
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((row) {
      final hay =
          '${row['full_name'] ?? ''} ${row['employee_code'] ?? ''} ${row['job_title'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final rows = await _service.listEmployees(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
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

  Future<void> _createEmployee() async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت کارمند',
      subtitle: 'کد پرسنلی، نام و عنوان شغلی',
      icon: Icons.person_add_outlined,
      width: 660,
      height: 480,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitTextField(
              controller: codeCtrl,
              label: 'کد پرسنلی',
            ),
            const SizedBox(height: 14),
            KitTextField(
              controller: nameCtrl,
              label: 'نام کامل',
            ),
            const SizedBox(height: 14),
            KitTextField(
              controller: titleCtrl,
              label: 'عنوان شغلی',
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
          label: 'ثبت',
          onPressed: () async {
            if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) {
              return;
            }
            busy.value = true;
            try {
              final s = _scope;
              await _service.createEmployee(
                centerId: s.centerId,
                regionId: s.regionId,
                employeeCode: codeCtrl.text.trim(),
                fullName: nameCtrl.text.trim(),
                jobTitle: titleCtrl.text.trim(),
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

  Future<void> _showBalance(Map<String, dynamic> row) async {
    final id = int.tryParse('${row['id']}') ?? 0;
    final s = _scope;
    try {
      final bal = await _service.leaveBalance(
        employeeId: id,
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      await showAdminDialog<void>(
        context,
        title: 'مانده مرخصی · ${row['full_name']}',
        icon: Icons.event_available_outlined,
        width: 420,
        height: 320,
        body: Text(
          'سال ${bal['year']}\n'
          'سهمیه پایه: ${bal['annual_entitlement']} روز\n'
          'انتقال از سال قبل: ${bal['carry_in']} روز\n'
          'مصرف‌شده: ${bal['used_days']} روز\n'
          'مانده: ${bal['remaining_days']} روز',
        ),
        actions: [
          KitSecondaryButton(
            label: 'بستن',
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _createLeave(Map<String, dynamic> row) async {
    final id = int.tryParse('${row['id']}') ?? 0;
    final startCtrl = TextEditingController();
    final endCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '0');
    final certCtrl = TextEditingController();
    var leaveType = 'annual';
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت مرخصی · ${row['full_name']}',
      icon: Icons.beach_access_outlined,
      width: 660,
      height: 640,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminDropdown<String>(
                  value: leaveType,
                  items: const [
                    ('annual', 'استحقاقی'),
                    ('hourly', 'ساعتی'),
                    ('sick', 'استعلاجی'),
                  ],
                  onChanged: (v) => setLocal(() => leaveType = v ?? 'annual'),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: startCtrl,
                  label: 'از تاریخ (مثلاً ۱۴۰۴-۰۱-۰۱)',
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: endCtrl,
                  label: 'تا تاریخ',
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: hoursCtrl,
                  label: 'ساعات (ساعتی)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: certCtrl,
                  label: 'پیوند گواهی استعلاجی',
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
            busy.value = true;
            try {
              final s = _scope;
              await _service.createLeave(
                centerId: s.centerId,
                regionId: s.regionId,
                employeeId: id,
                startDate: startCtrl.text.trim(),
                endDate: endCtrl.text.trim(),
                leaveType: leaveType,
                hours: num.tryParse(hoursCtrl.text.trim()) ?? 0,
                certificateUrl: certCtrl.text.trim(),
              );
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pop(true);
              }
            } catch (e) {
              busy.value = false;
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pop(false);
              }
              if (mounted) setState(() => _error = e.toString());
              return;
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    if (ok == true) await _reload();
  }

  Future<void> _payrollTools() async {
    final yearCtrl = TextEditingController(text: '1404');
    final grossCtrl = TextEditingController(text: '10000000');
    final fromCtrl = TextEditingController(text: '0');
    final toCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '10');
    final busy = ValueNotifier<bool>(false);
    String result = '';
    await showAdminDialog<void>(
      context,
      title: 'کسورات و پلکان مالیات',
      subtitle: 'پلکان seed نمی‌شود؛ ادمین وارد می‌کند',
      icon: Icons.calculate_outlined,
      width: 560,
      height: 620,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: yearCtrl,
                  label: 'سال',
                ),
                const SizedBox(height: 8),
                KitTextField(
                  controller: grossCtrl,
                  label: 'ناخالص',
                ),
                const SizedBox(height: 8),
                KitTextField(
                  controller: fromCtrl,
                  label: 'از مبلغ',
                ),
                KitTextField(
                  controller: toCtrl,
                  label: 'تا مبلغ (خالی = بدون سقف)',
                ),
                KitTextField(
                  controller: rateCtrl,
                  label: 'نرخ %',
                ),
                if (result.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(result),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () async {
                        busy.value = true;
                        try {
                          final s = _scope;
                          final year = int.parse(yearCtrl.text.trim());
                          await _service.addTaxBracket(
                            year: year,
                            centerId: s.centerId,
                            regionId: s.regionId,
                            fromAmount: num.parse(fromCtrl.text.trim()),
                            toAmount: toCtrl.text.trim().isEmpty
                                ? null
                                : num.parse(toCtrl.text.trim()),
                            ratePercent: num.parse(rateCtrl.text.trim()),
                          );
                          setLocal(() => result = 'پلکان ثبت شد');
                        } catch (e) {
                          setLocal(() => result = e.toString());
                        } finally {
                          busy.value = false;
                        }
                      },
                      child: const Text('ثبت پلکان'),
                    ),
                    TextButton(
                      onPressed: () async {
                        busy.value = true;
                        try {
                          final s = _scope;
                          final data = await _service.previewDeductions(
                            centerId: s.centerId,
                            regionId: s.regionId,
                            gross: num.parse(grossCtrl.text.trim()),
                            year: int.parse(yearCtrl.text.trim()),
                          );
                          setLocal(
                            () => result =
                                'بیمه کارمند ${data['employee_insurance']} · '
                                'بیمه کارفرما ${data['employer_insurance']} · '
                                'مالیات ${data['tax']} · خالص ${data['net']}',
                          );
                        } catch (e) {
                          setLocal(() => result = e.toString());
                        } finally {
                          busy.value = false;
                        }
                      },
                      child: const Text('پیش‌نمایش کسورات'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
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
  Widget build(BuildContext context) {
    final rows = _filtered;
    final active = _rows
        .where((r) => '${r['employment_status']}' == 'active')
        .length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'کارمندی ثبت نشده',
      emptySubtitle: 'با «کارمند جدید» ثبت کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل کارکنان',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.groups_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'سایر',
          value: CommerceFormat.qty(_rows.length - active),
          icon: Icons.person_off_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'نمایش فیلتر',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس نام یا کد…',
            width: narrow ? 280 : null,
            onChanged: (_) => setState(() {}),
          );
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              _reload();
            },
          );
          final payroll = AdminButton(
            label: 'کسورات / مالیات',
            icon: Icons.calculate_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _payrollTools,
          );
          final create = AdminButton(
            label: 'کارمند جدید',
            icon: Icons.add_rounded,
            onPressed: _createEmployee,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, reset, payroll, create]
                : [Expanded(child: search), reset, payroll, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 960,
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('کد', flex: 2),
          AdminColumn('عنوان شغلی', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('نام', '${row['full_name'] ?? ''}'),
                AdminMobileField('کد', '${row['employee_code'] ?? ''}'),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['employment_status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['full_name'] ?? ''}',
                  style: adminCellStyle(bold: true),
                ),
                Text('${row['employee_code'] ?? ''}', style: adminCellStyle()),
                Text('${row['job_title'] ?? '—'}', style: adminCellStyle()),
                Text(
                  ghadirStatusFa('${row['employment_status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.event_available_outlined,
                      tooltip: 'مانده',
                      onTap: () => _showBalance(row),
                    ),
                    const SizedBox(width: 6),
                    AdminRowActionIcon(
                      icon: Icons.beach_access_outlined,
                      tooltip: 'مرخصی',
                      onTap: () => _createLeave(row),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
