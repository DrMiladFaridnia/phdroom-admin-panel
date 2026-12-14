// Admin · clinical cases list — KPI + toolbar + table + modal (no raw intake_id).

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intake/intake.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class ClinicalCasesListView extends ConsumerStatefulWidget {
  const ClinicalCasesListView({super.key});

  @override
  ConsumerState<ClinicalCasesListView> createState() =>
      _ClinicalCasesListViewState();
}

class _ClinicalCasesListViewState extends ConsumerState<ClinicalCasesListView> {
  bool _loading = true;
  String? _error;
  List<ClinicalCaseData> _rows = const [];
  List<ClientSummary> _clients = const [];
  List<IntakeRequestData> _intakes = const [];
  String _statusFilter = 'همه';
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
    if (!ref.read(canViewClinicalCasesProvider)) {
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
      final rows = await ref.read(clinicalCasesRepositoryProvider).listCases(
            centerId: centerId,
            regionId: regionId,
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
      var intakes = <IntakeRequestData>[];
      try {
        if (ref.read(canViewIntakeProvider) ||
            ref.read(canManageIntakeProvider)) {
          intakes = await ref.read(intakeRepositoryProvider).listRequests(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        intakes = const [];
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _clients = clients;
        _intakes = intakes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت پرونده‌ها';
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

  String _statusFa(String s) {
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

  String _intakeStatusFa(String s) {
    switch (s) {
      case 'draft':
        return 'پیش‌نویس';
      case 'submitted':
        return 'ثبت‌شده';
      case 'assigned':
        return 'اختصاص‌یافته';
      case 'closed':
        return 'بسته';
      default:
        return s;
    }
  }

  List<ClinicalCaseData> get _filtered {
    return _rows.where((e) {
      if (_statusFilter != 'همه' && e.status != _statusFilter) return false;
      final q = _search.trim();
      if (q.isEmpty) return true;
      final name = _clientName(e.primaryClientId, fromCase: e.clientName);
      return e.code.contains(q) ||
          name.contains(q) ||
          _statusFa(e.status).contains(q);
    }).toList();
  }

  Future<void> _openFromIntakeDialog() async {
    final options = [
      for (final i in _intakes.where(
        (e) => e.status == 'submitted' || e.status == 'assigned',
      ))
        TaxonomyOption(
          value: i.id,
          label:
              '${_clientName(i.clientId ?? 0)} · ${_intakeStatusFa(i.status)}'
              ' · ${formBuilderJalaliDate(i.submittedAt)}',
        ),
    ];
    if (options.isEmpty) {
      ToastService().showError(
        context,
        'پذیرش ثبت‌شده‌ای برای باز کردن پرونده نیست',
      );
      return;
    }

    var picked = <TaxonomyOption>[];
    final ok = await showAdminDialog<bool>(
      context,
      title: 'باز کردن پرونده از پذیرش',
      subtitle: 'پذیرش ثبت‌شده را انتخاب کنید',
      icon: Icons.folder_open_outlined,
      width: 500,
      height: 380,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: AdminOptionPicker(
              label: 'پذیرش',
              hint: 'جستجو و انتخاب پذیرش',
              searchHint: 'نام مراجع…',
              multiple: false,
              required: true,
              icon: Icons.how_to_reg_outlined,
              staticOptions: options,
              selected: picked,
              onChanged: (v) => setLocal(() => picked = v),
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
          busy: ValueNotifier(false),
          label: 'باز کردن پرونده',
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    if (picked.isEmpty) {
      ToastService().showError(context, 'پذیرش را انتخاب کنید');
      return;
    }
    final intakeId = int.tryParse('${picked.first.value}');
    if (intakeId == null) return;
    try {
      final (centerId, regionId) = _scope();
      final row = await ref.read(clinicalCasesRepositoryProvider).openFromIntake(
            intakeId,
            centerId: centerId,
            regionId: regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        '${ClinicalCasesStrings.caseOpened}: ${row.code}',
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در ایجاد پرونده از پذیرش');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewClinicalCasesProvider);
    final canManage = ref.watch(canManageClinicalCasesProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ پرونده‌ها را ندارید.')),
      );
    }
    final rows = _filtered;
    final openCount = _rows.where((e) => e.isOpen).length;
    final closedCount = _rows.where((e) => e.isClosed).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'پرونده‌ای نیست',
      emptySubtitle: 'پرونده‌های مجاز برای شما در این مرکز خالی است',
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('open', 'باز'),
                ('closed', 'بسته'),
                ('on_hold', 'معلق'),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? 'همه'),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجو بر اساس کد پرونده یا نام مراجع…',
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (canManage)
            AdminButton(
              label: 'باز کردن از پذیرش',
              icon: Icons.add_rounded,
              onPressed: _openFromIntakeDialog,
            ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.listTitle,
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.folder_shared_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز',
          value: CommerceFormat.qty(openCount),
          icon: Icons.folder_open_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بسته',
          value: CommerceFormat.qty(closedCount),
          icon: Icons.folder_off_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 960,
        page: 1,
        pages: 1,
        rangeText: rows.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(rows.length)} از ${CommerceFormat.qty(rows.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('کد پرونده', flex: 2),
          AdminColumn('مراجع', flex: 3),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ باز شدن', flex: 2),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              onTap: () => context.go('/clinical-cases/${row.id}'),
              mobile: [
                AdminMobileField('کد', row.code),
                AdminMobileField(
                  'مراجع',
                  _clientName(row.primaryClientId, fromCase: row.clientName),
                ),
                AdminMobileField('وضعیت', _statusFa(row.status)),
                AdminMobileField(
                  'باز شدن',
                  formBuilderJalaliDate(row.openedAt),
                ),
              ],
              cells: [
                Text(row.code, style: adminCellStyle(bold: true)),
                Text(
                  _clientName(row.primaryClientId, fromCase: row.clientName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: row.isOpen
                      ? 'ACTIVE'
                      : row.isClosed
                          ? 'COMPLETED'
                          : 'PENDING',
                  label: _statusFa(row.status),
                ),
                Text(
                  formBuilderJalaliDate(row.openedAt),
                  style: adminCellStyle(),
                ),
                AdminRowActionIcon(
                  icon: Icons.chevron_left,
                  tooltip: 'جزئیات',
                  onTap: () => context.go('/clinical-cases/${row.id}'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
