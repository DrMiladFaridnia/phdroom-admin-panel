import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:referrals/referrals.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _referralJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

(Color, Color) _referralStatusColors(String status) {
  switch (status) {
    case 'draft':
      return (AdminTokens.border, AdminTokens.muted);
    case 'sent':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'accepted':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'rejected':
      return (AdminTokens.redPale, AdminTokens.red);
    case 'cancelled':
      return (AdminTokens.orangePale, AdminTokens.orange);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _referralStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        ReferralsStrings.statusLabel(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class ReferralTrackView extends ConsumerStatefulWidget {
  const ReferralTrackView({super.key});

  @override
  ConsumerState<ReferralTrackView> createState() => _ReferralTrackViewState();
}

class _ReferralTrackViewState extends ConsumerState<ReferralTrackView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<ReferralData> _rows = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ProviderSummary> _providers = const [];
  List<ClientSummary> _clients = const [];

  final _searchCtrl = TextEditingController();
  String _statusFilter = _all;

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

  (int, int)? _scopeOrNull() {
    if (!mounted) return null;
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canManageReferralsProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final (centerId, regionId) = scope;
      final rows = await ref.read(referralsRepositoryProvider).list(
            centerId: centerId,
            regionId: regionId,
          );

      var cases = <ClinicalCaseData>[];
      try {
        cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        cases = const [];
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

      var clients = <ClientSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        clients = const [];
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _cases = cases;
        _providers = providers;
        _clients = clients;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت ارجاع‌ها';
      });
    }
  }

  String _caseClientLabel(ClinicalCaseData c) {
    for (final client in _clients) {
      if (client.clientId == c.primaryClientId && client.fullName.isNotEmpty) {
        return client.fullName;
      }
    }
    return c.code.isNotEmpty ? c.code : 'مراجع';
  }

  List<ReferralData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        r.displayClient,
        r.displayOrigin,
        r.displayDestination,
        r.displayReason,
        ReferralsStrings.statusLabel(r.status),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    final ok = await showAdminDialog<bool>(
      context,
      title: ReferralsStrings.create,
      subtitle: 'پرونده، مشاور مقصد و علت ارجاع را مشخص کنید',
      icon: Icons.swap_horiz_outlined,
      width: 640,
      height: 620,
      body: _CreateReferralBody(
        cases: _cases,
        providers: _providers,
        caseLabel: _caseClientLabel,
      ),
    );
    if (ok == true) await _load(soft: true);
  }

  Future<void> _send(ReferralData row) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: ReferralsStrings.send,
      subtitle: 'ارجاع «${row.displayClient}» ارسال شود؟',
      icon: Icons.send_outlined,
      width: 480,
      height: 280,
      body: Text(
        'پس از ارسال، مقصد می‌تواند ارجاع را بپذیرد یا رد کند. ارسال نیازمند رضایت معتبر است.',
        style: adminCellStyle(),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: ReferralsStrings.send,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(referralsRepositoryProvider).send(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ارجاع ارسال شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ارسال ارجاع ناموفق بود (احتمالاً رضایت)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageReferralsProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت ارجاع را ندارید.')),
      );
    }

    final draft = _rows.where((r) => r.isDraft).length;
    final sent = _rows.where((r) => r.isSent).length;
    final accepted = _rows.where((r) => r.isAccepted).length;
    final rejected = _rows.where((r) => r.isRejected).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل ارجاع‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.swap_horiz_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: ReferralsStrings.statusDraft,
          value: CommerceFormat.qty(draft),
          icon: Icons.edit_note_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: ReferralsStrings.statusSent,
          value: CommerceFormat.qty(sent),
          icon: Icons.send_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'نتیجه‌شده',
          value: CommerceFormat.qty(accepted + rejected),
          icon: Icons.task_alt_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('draft', ReferralsStrings.statusDraft),
                ('sent', ReferralsStrings.statusSent),
                ('accepted', ReferralsStrings.statusAccepted),
                ('rejected', ReferralsStrings.statusRejected),
                ('cancelled', ReferralsStrings.statusCancelled),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی مراجع، مرکز، مشاور یا علت…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: ReferralsStrings.create,
            icon: Icons.add_rounded,
            onPressed: _openCreate,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _statusFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
        ],
      ),
      child: _table(),
    );
  }

  Widget _table() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? ReferralsStrings.emptySubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مراجع', flex: 2),
        AdminColumn('مبدأ', flex: 2),
        AdminColumn('مقصد', flex: 2),
        AdminColumn('علت ارجاع', flex: 2),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('تاریخ', flex: 2),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('مراجع', r.displayClient),
              AdminMobileField('مبدأ', r.displayOrigin),
              AdminMobileField('مقصد', r.displayDestination),
              AdminMobileField('علت ارجاع', r.displayReason),
              AdminMobileField('وضعیت', _StatusPill(status: r.status)),
              AdminMobileField(
                'تاریخ',
                _referralJalali(r.sentAt ?? r.createdAt),
              ),
            ],
            cells: [
              Text(r.displayClient, style: adminCellStyle(bold: true)),
              Text(r.displayOrigin, style: adminCellStyle()),
              Text(r.displayDestination, style: adminCellStyle()),
              Text(r.displayReason, style: adminCellStyle()),
              _StatusPill(status: r.status),
              Text(
                _referralJalali(r.sentAt ?? r.createdAt),
                style: adminCellStyle(),
              ),
              Wrap(
                spacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (r.isDraft)
                    AdminRowActionIcon(
                      icon: Icons.send_outlined,
                      tooltip: ReferralsStrings.send,
                      onTap: () => _send(r),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

class _CreateReferralBody extends ConsumerStatefulWidget {
  const _CreateReferralBody({
    required this.cases,
    required this.providers,
    required this.caseLabel,
  });

  final List<ClinicalCaseData> cases;
  final List<ProviderSummary> providers;
  final String Function(ClinicalCaseData) caseLabel;

  @override
  ConsumerState<_CreateReferralBody> createState() => _CreateReferralBodyState();
}

class _CreateReferralBodyState extends ConsumerState<_CreateReferralBody> {
  final _busy = ValueNotifier(false);
  final _reasonCtrl = TextEditingController();
  final _specialtyCtrl = TextEditingController();
  List<TaxonomyOption> _case = const [];
  List<TaxonomyOption> _provider = const [];
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    _reasonCtrl.dispose();
    _specialtyCtrl.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _caseOpts => [
        for (final c in widget.cases)
          if (c.isOpen)
            TaxonomyOption(
              value: c.id,
              label: widget.caseLabel(c),
            ),
      ];

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  Future<void> _submit() async {
    if (_busy.value) return;
    final caseId = _case.isEmpty ? null : int.tryParse('${_case.first.value}');
    final toProvider =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    if (caseId == null || toProvider == null) {
      setState(() => _error = 'پرونده و مشاور مقصد لازم است');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final payload = <String, dynamic>{
        if (_reasonCtrl.text.trim().isNotEmpty)
          'reason_summary': _reasonCtrl.text.trim(),
        if (_specialtyCtrl.text.trim().isNotEmpty)
          'specialty_needed': _specialtyCtrl.text.trim(),
      };
      await ref.read(referralsRepositoryProvider).create(
            centerId: center.centerId,
            regionId: center.regionId,
            body: {
              'case_id': caseId,
              'to_provider_id': toProvider,
              if (payload.isNotEmpty) 'payload': payload,
            },
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ارجاع پیش‌نویس شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'ایجاد ارجاع ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'پرونده / مراجع',
                  hint: 'جستجو و انتخاب پرونده',
                  searchHint: 'نام مراجع یا کد پرونده…',
                  multiple: false,
                  required: true,
                  icon: Icons.folder_shared_outlined,
                  staticOptions: _caseOpts,
                  selected: _case,
                  onChanged: (v) => setState(() => _case = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مشاور مقصد',
                  hint: 'جستجو و انتخاب مشاور',
                  searchHint: 'نام مشاور…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _reasonCtrl,
                  label: 'علت ارجاع',
                  icon: Icons.notes_outlined,
                  required: true,
                  maxLines: 3,
                  hint: 'خلاصه علت ارجاع را بنویسید',
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _specialtyCtrl,
                  label: 'تخصص مورد نیاز',
                  icon: Icons.medical_services_outlined,
                  hint: 'مثلاً روان‌پزشکی کودک',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const Spacer(),
            AdminPrimaryButton(
              busy: _busy,
              label: ReferralsStrings.create,
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
