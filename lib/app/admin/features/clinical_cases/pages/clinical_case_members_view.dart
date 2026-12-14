import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const _memberRoles = <(String, String)>[
  ('provider', 'ارائه‌دهنده'),
  ('intake_officer', 'مسئول پذیرش'),
  ('supervisor', 'ناظر'),
  ('clinical_supervisor', 'ناظر بالینی'),
  ('emergency', 'اضطراری'),
];

const _fixedReason = 'treatment';

class ClinicalCaseMembersView extends ConsumerStatefulWidget {
  const ClinicalCaseMembersView({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<ClinicalCaseMembersView> createState() =>
      _ClinicalCaseMembersViewState();
}

class _ClinicalCaseMembersViewState
    extends ConsumerState<ClinicalCaseMembersView> {
  bool _loading = true;
  String? _error;
  List<CaseMemberData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String _roleFa(CaseMemberData m) {
    if (m.roleLabel.trim().isNotEmpty) return m.roleLabel.trim();
    for (final role in _memberRoles) {
      if (role.$1 == m.roleInCase) return role.$2;
    }
    return 'عضو تیم';
  }

  String _who(CaseMemberData m) {
    if (m.userName.trim().isNotEmpty) return m.userName.trim();
    if (m.clientName.trim().isNotEmpty) return m.clientName.trim();
    return 'عضو تیم';
  }

  Future<void> _load() async {
    if (!ref.read(canManageClinicalCasesProvider)) {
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
      final rows = await ref.read(clinicalCasesRepositoryProvider).listMembers(
            widget.caseId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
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
        _error = 'خطا در دریافت تیم پرونده';
      });
    }
  }

  Future<List<StaffLookup>> _staff() async {
    final repo = ref.read(clinicalCasesRepositoryProvider);
    if (repo is! ClinicalCasesApiRepository) return const [];
    final (centerId, regionId) = _scope();
    return repo.listStaff(centerId: centerId, regionId: regionId);
  }

  Future<void> _openAdd() async {
    final staff = await _staff();
    if (!mounted) return;
    final options = [
      for (final s in staff)
        TaxonomyOption(value: s.userId, label: s.fullName),
    ];
    final roleOptions = [
      for (final role in _memberRoles)
        TaxonomyOption(value: role.$1, label: role.$2),
    ];
    var pickedStaff = <TaxonomyOption>[];
    var pickedRole = <TaxonomyOption>[
      roleOptions.first,
    ];
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'افزودن عضو تیم',
      subtitle: 'همکار و نقش را با نام انتخاب کنید',
      icon: Icons.group_add_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (options.isEmpty)
                  Text(
                    'همکاری برای این مرکز یافت نشد. ابتدا نقش مرکز را برای همکار ثبت کنید.',
                    style: adminSoftCellStyle(),
                  )
                else
                  AdminOptionPicker(
                    label: 'همکار',
                    hint: 'جستجو و انتخاب همکار',
                    searchHint: 'نام همکار…',
                    multiple: false,
                    required: true,
                    icon: Icons.badge_outlined,
                    staticOptions: options,
                    selected: pickedStaff,
                    onChanged: (v) => setLocal(() => pickedStaff = v),
                  ),
                const SizedBox(height: 16),
                AdminOptionPicker(
                  label: 'نقش در پرونده',
                  hint: 'انتخاب نقش',
                  searchHint: 'نقش…',
                  multiple: false,
                  required: true,
                  icon: Icons.work_outline,
                  staticOptions: roleOptions,
                  selected: pickedRole,
                  onChanged: (v) => setLocal(() => pickedRole = v),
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
          label: 'افزودن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;
    final userId = pickedStaff.isEmpty
        ? null
        : int.tryParse('${pickedStaff.first.value}');
    final role = pickedRole.isEmpty ? '' : '${pickedRole.first.value}';
    if (userId == null || role.isEmpty) {
      ToastService().showError(context, 'همکار و نقش را انتخاب کنید');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalCasesRepositoryProvider).addMember(
            widget.caseId,
            {'user_id': userId, 'role_in_case': role},
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.memberAdded);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'افزودن عضو ناموفق بود');
    }
  }

  Future<void> _revoke(int memberId) async {
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalCasesRepositoryProvider).revokeMember(
            widget.caseId,
            memberId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.memberRevoked);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'لغو عضویت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageClinicalCasesProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت تیم پرونده را ندارید.')),
      );
    }
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      filter: AdminFilterBar(
        children: [
          const Spacer(),
          AdminButton(
            label: 'افزودن عضو',
            icon: Icons.person_add_alt_1_outlined,
            onPressed: _openAdd,
          ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.teamTitle,
          value: '${_rows.where((e) => e.isActive).length}',
          icon: Icons.groups_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: _rows.isEmpty
          ? Center(
              child: Text(
                'تیمی ثبت نشده. با دکمه افزودن عضو، همکار را انتخاب کنید.',
                style: adminSoftCellStyle(),
              ),
            )
          : ListView.separated(
              itemCount: _rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = _rows[i];
                return ListTile(
                  title: Text(_who(m), style: adminCellStyle(bold: true)),
                  subtitle: Text(
                    '${_roleFa(m)} · ${m.isActive ? 'فعال' : 'لغو شده'}',
                    style: adminSoftCellStyle(),
                  ),
                  trailing: m.isActive
                      ? IconButton(
                          tooltip: 'لغو عضویت',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => _revoke(m.id),
                        )
                      : null,
                );
              },
            ),
    );
  }
}
