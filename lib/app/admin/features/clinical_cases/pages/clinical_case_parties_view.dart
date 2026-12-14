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

const _partyRoles = <(String, String)>[
  ('self', 'خود'),
  ('spouse', 'همسر'),
  ('parent', 'والد'),
  ('child', 'کودک'),
  ('family_member', 'عضو خانواده'),
];

const _fixedReason = 'treatment';

class ClinicalCasePartiesView extends ConsumerStatefulWidget {
  const ClinicalCasePartiesView({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<ClinicalCasePartiesView> createState() =>
      _ClinicalCasePartiesViewState();
}

class _ClinicalCasePartiesViewState
    extends ConsumerState<ClinicalCasePartiesView> {
  bool _loading = true;
  String? _error;
  List<CasePartyData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String _roleFa(CasePartyData m) {
    if (m.roleLabel.trim().isNotEmpty) return m.roleLabel.trim();
    for (final role in _partyRoles) {
      if (role.$1 == m.role) return role.$2;
    }
    return 'عضو پرونده';
  }

  String _who(CasePartyData m) {
    if (m.clientName.trim().isNotEmpty) return m.clientName.trim();
    if (m.managedPersonName.trim().isNotEmpty) {
      return m.managedPersonName.trim();
    }
    return 'عضو پرونده';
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
      final rows = await ref.read(clinicalCasesRepositoryProvider).listParties(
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
        _error = 'خطا در دریافت اعضای پرونده';
      });
    }
  }

  Future<({List<PersonLookup> clients, List<PersonLookup> managed})>
      _people() async {
    final repo = ref.read(clinicalCasesRepositoryProvider);
    if (repo is! ClinicalCasesApiRepository) {
      return (clients: const <PersonLookup>[], managed: const <PersonLookup>[]);
    }
    final (centerId, regionId) = _scope();
    return repo.listPeople(centerId: centerId, regionId: regionId);
  }

  Future<void> _openAdd() async {
    final people = await _people();
    if (!mounted) return;
    final clientOptions = [
      for (final c in people.clients)
        TaxonomyOption(value: 'c:${c.id}', label: c.fullName),
    ];
    final managedOptions = [
      for (final m in people.managed)
        TaxonomyOption(value: 'm:${m.id}', label: m.fullName),
    ];
    final roleOptions = [
      for (final role in _partyRoles)
        TaxonomyOption(value: role.$1, label: role.$2),
    ];
    var pickedPerson = <TaxonomyOption>[];
    var pickedRole = <TaxonomyOption>[roleOptions.first];
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'افزودن عضو پرونده',
      subtitle: 'مراجع یا فرد تحت سرپرستی و نقش را انتخاب کنید',
      icon: Icons.family_restroom_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          final options = [...clientOptions, ...managedOptions];
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (options.isEmpty)
                  Text(
                    'مراجع یا فرد تحت سرپرستی برای این مرکز نیست. ابتدا مراجع را در پروفایل‌ها ثبت کنید.',
                    style: adminSoftCellStyle(),
                  )
                else
                  AdminOptionPicker(
                    label: 'شخص',
                    hint: 'جستجو و انتخاب شخص',
                    searchHint: 'نام مراجع یا کودک…',
                    multiple: false,
                    required: true,
                    icon: Icons.person_search_outlined,
                    staticOptions: options,
                    selected: pickedPerson,
                    onChanged: (v) => setLocal(() => pickedPerson = v),
                  ),
                const SizedBox(height: 16),
                AdminOptionPicker(
                  label: 'نقش',
                  hint: 'انتخاب نقش',
                  searchHint: 'نقش…',
                  multiple: false,
                  required: true,
                  icon: Icons.diversity_3_outlined,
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
    final token = pickedPerson.isEmpty ? '' : '${pickedPerson.first.value}';
    final role = pickedRole.isEmpty ? '' : '${pickedRole.first.value}';
    if (token.isEmpty || role.isEmpty) {
      ToastService().showError(context, 'شخص و نقش را انتخاب کنید');
      return;
    }
    final body = <String, dynamic>{'role': role};
    if (token.startsWith('c:')) {
      body['client_id'] = int.tryParse(token.substring(2));
    } else if (token.startsWith('m:')) {
      body['managed_person_id'] = int.tryParse(token.substring(2));
    }
    if (body['client_id'] == null && body['managed_person_id'] == null) {
      ToastService().showError(context, 'انتخاب شخص نامعتبر است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalCasesRepositoryProvider).addParty(
            widget.caseId,
            body,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.partyAdded);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'افزودن عضو پرونده ناموفق بود');
    }
  }

  Future<void> _remove(int partyId) async {
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalCasesRepositoryProvider).removeParty(
            widget.caseId,
            partyId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.partyRemoved);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'حذف عضو پرونده ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageClinicalCasesProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت اعضای پرونده را ندارید.')),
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
            icon: Icons.person_add_alt_outlined,
            onPressed: _openAdd,
          ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.partiesTitle,
          value: '${_rows.where((e) => e.isActive).length}',
          icon: Icons.family_restroom_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: _rows.isEmpty
          ? Center(
              child: Text(
                'عضوی ثبت نشده. مراجع یا فرد تحت سرپرستی را اضافه کنید.',
                style: adminSoftCellStyle(),
              ),
            )
          : ListView.separated(
              itemCount: _rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = _rows[i];
                final treatLabel = m.treatable
                    ? 'قابل درمان'
                    : ClinicalCasesStrings.notTreatable;
                return ListTile(
                  title: Text(_who(m), style: adminCellStyle(bold: true)),
                  subtitle: Text(
                    '${_roleFa(m)} · ${m.isActive ? 'فعال' : 'حذف‌شده'} · $treatLabel',
                    style: adminSoftCellStyle(),
                  ),
                  trailing: m.isActive
                      ? IconButton(
                          tooltip: 'حذف',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => _remove(m.id),
                        )
                      : null,
                );
              },
            ),
    );
  }
}
