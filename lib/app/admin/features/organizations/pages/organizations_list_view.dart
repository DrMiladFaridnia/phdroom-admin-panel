import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:organizations/organizations.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class OrganizationsListView extends ConsumerStatefulWidget {
  const OrganizationsListView({super.key});

  @override
  ConsumerState<OrganizationsListView> createState() =>
      _OrganizationsListViewState();
}

class _OrganizationsListViewState extends ConsumerState<OrganizationsListView> {
  bool _loading = true;
  String? _error;
  List<OrganizationData> _rows = const [];
  final _searchCtrl = TextEditingController();
  String _status = 'همه';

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
    if (!ref.read(canViewOrgAggregateProvider) &&
        !ref.read(canManageOrganizationsProvider)) {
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
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows =
          await ref.read(organizationsRepositoryProvider).listOrganizations(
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
        _error = 'خطا در دریافت سازمان‌ها';
      });
    }
  }

  List<OrganizationData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((o) {
      if (_status == 'active' && !o.isActive) return false;
      if (_status == 'inactive' && o.isActive) return false;
      if (q.isEmpty) return true;
      return o.name.contains(q) || o.nationalId.contains(q);
    }).toList();
  }

  String _nid(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '—';
    return t.toPersianNumber;
  }

  Future<void> _openDetails(OrganizationData org) async {
    await showAdminDialog<void>(
      context,
      title: org.name.isEmpty ? 'سازمان' : org.name,
      subtitle: 'شناسه ملی و وضعیت، بدون شناسه داخلی',
      icon: Icons.apartment_outlined,
      width: 500,
      height: 380,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('شناسه ملی', style: adminCellStyle(color: AdminTokens.muted)),
          const SizedBox(height: 6),
          AdminLtrText(_nid(org.nationalId), style: adminCellStyle(bold: true)),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CommerceStatusBadge(
              status: org.isActive ? 'ACTIVE' : 'INACTIVE',
              label: org.isActive ? 'فعال' : 'غیرفعال',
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
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'قراردادها',
          icon: Icons.description_outlined,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            context.push('/organizations/contracts');
          },
        ),
      ],
    );
  }

  Future<void> _openCreate() async {
    final formKey = GlobalKey<_OrgCreateFormState>();
    final busy = ValueNotifier<bool>(false);
    final draft = await showAdminDialog<_OrgCreateDraft>(
      context,
      title: 'ثبت سازمان',
      subtitle: 'نام و شناسه ملی سازمان را وارد کنید',
      icon: Icons.apartment_outlined,
      width: 620,
      height: 600,
      body: _OrgCreateForm(key: formKey, busy: busy),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    if (draft == null || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(organizationsRepositoryProvider).createOrganization(
            centerId: center.centerId,
            regionId: center.regionId,
            body: {
              'name': draft.name,
              'national_id': draft.nationalId,
              'is_active': true,
            },
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'سازمان ثبت شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در ثبت سازمان');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewOrgAggregateProvider) ||
        ref.watch(canManageOrganizationsProvider);
    final canManage = ref.watch(canManageOrganizationsProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده سازمان‌ها را ندارید.')),
      );
    }
    final rows = _filtered;
    final active = _rows.where((e) => e.isActive).length;
    final inactive = _rows.length - active;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: OrganizationsStrings.emptyTitle,
      emptySubtitle: OrganizationsStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: 'کل',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.apartment_outlined,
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
          value: CommerceFormat.qty(inactive),
          icon: Icons.pause_circle_outline,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('active', 'فعال'),
                ('inactive', 'غیرفعال'),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'همه'),
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام یا شناسه ملی…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          if (canManage)
            AdminButton(
              label: 'سازمان جدید',
              icon: Icons.add_rounded,
              onPressed: _openCreate,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _status = 'همه');
              _load();
            },
          ),
        ],
      ),
      child: AdminTableBox(
        minRowWidth: 900,
        columns: const [
          AdminColumn('نام', flex: 4),
          AdminColumn('شناسه ملی', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final org in rows)
            AdminRowData(
              onTap: () => _openDetails(org),
              mobile: [
                AdminMobileField('نام', org.name.isEmpty ? 'سازمان' : org.name),
                AdminMobileField('شناسه ملی', _nid(org.nationalId)),
                AdminMobileField('وضعیت', org.isActive ? 'فعال' : 'غیرفعال'),
              ],
              cells: [
                Text(
                  org.name.isEmpty ? 'سازمان' : org.name,
                  style: adminCellStyle(bold: true),
                ),
                AdminLtrText(_nid(org.nationalId)),
                CommerceStatusBadge(
                  status: org.isActive ? 'ACTIVE' : 'INACTIVE',
                  label: org.isActive ? 'فعال' : 'غیرفعال',
                ),
                AdminRowActions(
                  actions: [
                    AdminRowAction(
                      label: 'مشاهده',
                      icon: Icons.visibility_outlined,
                      onTap: () => _openDetails(org),
                    ),
                    AdminRowAction(
                      label: OrganizationsStrings.contractsTitle,
                      icon: Icons.description_outlined,
                      onTap: () => context.push('/organizations/contracts'),
                    ),
                    AdminRowAction(
                      label: OrganizationsStrings.reportsTitle,
                      icon: Icons.assessment_outlined,
                      onTap: () => context.push('/organizations/reports'),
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

class _OrgCreateDraft {
  const _OrgCreateDraft({required this.name, required this.nationalId});

  final String name;
  final String nationalId;
}

class _OrgCreateForm extends StatefulWidget {
  const _OrgCreateForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  State<_OrgCreateForm> createState() => _OrgCreateFormState();
}

class _OrgCreateFormState extends State<_OrgCreateForm> {
  final _nameCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  String? _nameErr;
  String? _nidErr;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nidCtrl.dispose();
    super.dispose();
  }

  void submit() {
    if (widget.busy.value) return;
    final name = _nameCtrl.text.trim();
    final nationalId = _nidCtrl.text.trim();
    String? nameErr;
    String? nidErr;
    if (name.isEmpty) nameErr = 'نام سازمان الزامی است';
    if (nationalId.isNotEmpty &&
        nationalId.replaceAll(RegExp(r'\D'), '').length < 10) {
      nidErr = 'شناسه ملی معتبر نیست';
    }
    if (nameErr != null || nidErr != null) {
      setState(() {
        _nameErr = nameErr;
        _nidErr = nidErr;
      });
      if (nameErr != null) {
        ToastService().showError(context, nameErr);
      }
      return;
    }
    widget.busy.value = true;
    Navigator.of(context, rootNavigator: true).pop(
      _OrgCreateDraft(name: name, nationalId: nationalId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: _nameCtrl,
          label: 'نام سازمان',
          icon: Icons.apartment_outlined,
          required: true,
          hint: 'مثلاً شرکت همراه',
          errorText: _nameErr,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _nidCtrl,
          label: 'شناسه ملی',
          icon: Icons.badge_outlined,
          ltr: true,
          hint: 'شناسه ملی شخص حقوقی',
          errorText: _nidErr,
          onChanged: (_) {
            if (_nidErr != null) setState(() => _nidErr = null);
          },
        ),
      ],
      ),
    );
  }
}
