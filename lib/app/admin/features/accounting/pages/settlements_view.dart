import 'package:accounting/accounting.dart';
import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:organizations/organizations.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_format.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_print_templates.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/teaching_fees_panel.dart';

class SettlementsView extends ConsumerStatefulWidget {
  const SettlementsView({super.key});

  @override
  ConsumerState<SettlementsView> createState() => _SettlementsViewState();
}

class _SettlementsViewState extends ConsumerState<SettlementsView> {
  bool _loading = true;
  String? _error;
  int _tab = 0;

  List<SettlementData> _settlements = const [];
  List<InvoiceData> _invoices = const [];
  List<TrialBalanceRow> _trial = const [];
  List<ProviderSummary> _providers = const [];
  List<OrganizationData> _orgs = const [];

  String _centerName = '';
  String _centerLogo = '';

  final _txSearchCtrl = TextEditingController();
  String _txStatus = 'همه';
  String _txParty = 'همه';

  final _invSearchCtrl = TextEditingController();
  String _invStatus = 'همه';

  final _orgSearchCtrl = TextEditingController();
  String _orgStatus = 'همه';

  /// `0` = همه مشاوران
  int _counselorFilterId = 0;

  late int _jalaliYear;
  late int _jalaliMonth;

  @override
  void initState() {
    super.initState();
    final now = Jalali.now();
    _jalaliYear = now.year;
    _jalaliMonth = now.month;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _txSearchCtrl.dispose();
    _invSearchCtrl.dispose();
    _orgSearchCtrl.dispose();
    super.dispose();
  }

  (String, String) get _monthPeriodIso {
    final start = Jalali(_jalaliYear, _jalaliMonth, 1);
    final end = start.addMonths(1).addDays(-1);
    String iso(Jalali j) {
      final g = j.toDateTime();
      final y = g.year.toString().padLeft(4, '0');
      final m = g.month.toString().padLeft(2, '0');
      final d = g.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }

    return (iso(start), iso(end));
  }

  String get _monthPeriodLabel {
    const months = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];
    return '${months[_jalaliMonth - 1]} $_jalaliYear';
  }

  String _centerTitle() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final name = center.currentCenter?.name.trim() ?? '';
    return name.isEmpty ? 'مرکز جاری' : name;
  }

  Future<void> _pickIsoInto(
    TextEditingController ctrl,
    void Function(void Function()) setLocal,
  ) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: DateTime.tryParse(ctrl.text.trim()),
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    final y = picked.year.toString().padLeft(4, '0');
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    setLocal(() => ctrl.text = '$y-$m-$d');
  }

  Widget _jalaliDateTile({
    required String label,
    required TextEditingController ctrl,
    required IconData icon,
    required VoidCallback onPick,
  }) {
    final raw = ctrl.text.trim();
    final shown = raw.isEmpty ? 'انتخاب تاریخ' : accountingDate(raw);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label),
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: DialogKit.title.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, size: 20, color: DialogKit.title),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shown,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: DialogKit.labelDark,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: DialogKit.muted,
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _load() async {
    if (!ref.read(canViewAccountingProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _settlements = const [];
        _invoices = const [];
        _trial = const [];
        _providers = const [];
        _orgs = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(accountingRepositoryProvider);
      final settlementsF = repo.listSettlements(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final invoicesF = repo.listInvoices(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final trialF = repo.trialBalance(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final providersF = ref.read(profilesRepositoryProvider).listProviders(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      final meF = ref.read(centersRepositoryProvider).getMe(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      final orgsF = ref.read(organizationsRepositoryProvider).listOrganizations(
            centerId: center.centerId,
            regionId: center.regionId,
          );

      final settlements = await settlementsF;
      final invoices = await invoicesF;
      final trial = await trialF;
      List<ProviderSummary> providers = const [];
      try {
        providers = await providersF;
      } catch (_) {}
      List<OrganizationData> orgs = const [];
      try {
        orgs = await orgsF;
      } catch (_) {}
      var centerName = '';
      var centerLogo = '';
      try {
        final me = await meF;
        centerName = me.cloudCenterName;
        centerLogo = me.logo;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _settlements = settlements;
        _invoices = invoices;
        _trial = trial;
        _providers = providers;
        _orgs = orgs;
        _centerName = centerName;
        _centerLogo = centerLogo;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت داده‌های مالی';
      });
    }
  }

  num get _providerShareBalance {
    for (final row in _trial) {
      if (row.accountCode.toUpperCase() == 'PROVIDER_SHARE') {
        return accountingAmount(row.balance).abs();
      }
    }
    return 0;
  }

  num get _serviceRevenueBalance {
    for (final row in _trial) {
      if (row.accountCode.toUpperCase() == 'SERVICE_REVENUE') {
        return accountingAmount(row.balance).abs();
      }
    }
    return 0;
  }

  num get _settlementsTotal =>
      _settlements.fold<num>(0, (s, e) => s + accountingAmount(e.amount));

  num get _issuedUnpaidTotal => _settlements
      .where((e) => e.isIssued)
      .fold<num>(0, (s, e) => s + accountingAmount(e.amount));

  num get _draftInvoicesTotal => _invoices
      .where((e) => e.isDraft)
      .fold<num>(0, (s, e) => s + accountingAmount(e.amount));

  double _commissionPct(ProviderSummary provider) {
    final raw = provider.commissionPercent;
    if (raw != null && raw > 0 && raw <= 100) return raw.toDouble();
    return 50;
  }

  num _providerGross(ProviderSummary provider) {
    final fee = provider.sessionFee;
    if (fee != null && fee > 0) return fee;
    final n = _providers.isEmpty ? 1 : _providers.length;
    final pool = _providerShareBalance > 0
        ? _providerShareBalance
        : _serviceRevenueBalance;
    if (pool > 0) return pool / n;
    return 0;
  }

  num _counselorShare(ProviderSummary provider) =>
      _providerGross(provider) * _commissionPct(provider) / 100;

  num _centerShare(ProviderSummary provider) =>
      _providerGross(provider) - _counselorShare(provider);

  String _period(SettlementData row) =>
      '${accountingDate(row.periodStart)} تا ${accountingDate(row.periodEnd)}';

  String _providerName(int partyId) {
    for (final p in _providers) {
      if (p.id == partyId) return p.fullName;
    }
    return 'طرف حساب #$partyId';
  }

  List<_DebtorRow> get _debtorRows {
    final q = _txSearchCtrl.text.trim();
    final rows = <_DebtorRow>[];
    for (final s in _settlements) {
      if (!(s.isIssued || s.isDraft)) continue;
      if (s.status == 'paid' || s.status == 'cancelled' || s.status == 'canceled') {
        continue;
      }
      if (_txStatus != 'همه' && s.status != _txStatus) continue;
      if (_txParty != 'همه' && accountingPartyFa(s.partyType) != _txParty) {
        continue;
      }
      final hay = [
        accountingPartyFa(s.partyType),
        accountingStatusFa(s.status),
        accountingMoney(s.amount),
        _period(s),
        'تسویه',
      ].join(' ');
      if (q.isNotEmpty && !hay.contains(q)) continue;
      rows.add(_DebtorRow.settlement(s));
    }
    for (final inv in _invoices.where((e) => e.isDraft)) {
      if (_txStatus != 'همه' && inv.status != _txStatus) continue;
      if (_txParty != 'همه' && accountingPartyFa(inv.partyType) != _txParty) {
        continue;
      }
      final number = inv.number.trim().isEmpty ? '—' : inv.number;
      final hay = [
        number,
        accountingPartyFa(inv.partyType),
        accountingStatusFa(inv.status),
        accountingMoney(inv.amount),
        'فاکتور',
      ].join(' ');
      if (q.isNotEmpty && !hay.contains(q)) continue;
      rows.add(_DebtorRow.invoice(inv));
    }
    return rows;
  }

  List<InvoiceData> get _filteredInvoices {
    final q = _invSearchCtrl.text.trim();
    return _invoices.where((row) {
      if (_invStatus != 'همه' && row.status != _invStatus) return false;
      if (q.isEmpty) return true;
      final number = row.number.trim().isEmpty ? '—' : row.number;
      final hay = [
        number,
        accountingPartyFa(row.partyType),
        accountingStatusFa(row.status),
        accountingMoney(row.amount),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  List<OrganizationData> get _filteredOrgs {
    final q = _orgSearchCtrl.text.trim();
    return _orgs.where((o) {
      if (_orgStatus == 'active' && !o.isActive) return false;
      if (_orgStatus == 'inactive' && o.isActive) return false;
      if (q.isEmpty) return true;
      return o.name.contains(q) || o.nationalId.contains(q);
    }).toList();
  }

  List<ProviderSummary> get _filteredProviders {
    if (_counselorFilterId <= 0) return _providers;
    return _providers.where((e) => e.id == _counselorFilterId).toList();
  }

  Future<void> _createSettlementDialog() async {
    final partyTypeCtrl = ValueNotifier<String>('provider');
    final startCtrl = TextEditingController(text: _monthPeriodIso.$1);
    final endCtrl = TextEditingController(text: _monthPeriodIso.$2);
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    var selectedProviderId = _providers.isNotEmpty ? _providers.first.id : 0;

    Future<void> submit() async {
      if (busy.value) return;
      final centerNow = p.Provider.of<CenterProvider>(context, listen: false);
      final partyId = partyTypeCtrl.value == 'center'
          ? centerNow.centerId
          : selectedProviderId;
      if (partyId <= 0) {
        ToastService().showError(context, 'طرف حساب را انتخاب کنید');
        return;
      }
      final start = startCtrl.text.trim();
      final end = endCtrl.text.trim();
      if (start.isEmpty || end.isEmpty) {
        ToastService().showError(context, 'بازه دوره را وارد کنید');
        return;
      }
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final amountText = amountCtrl.text.trim();
        await ref.read(accountingRepositoryProvider).createSettlement(
          centerId: center.centerId,
          regionId: center.regionId,
          body: {
            'party_type': partyTypeCtrl.value,
            'party_id': partyId,
            'period_start': start,
            'period_end': end,
            if (amountText.isNotEmpty) 'amount': amountText,
            if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
          },
        );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        ToastService().showSuccess(context, 'تسویه ثبت شد');
        await _load();
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'ثبت تسویه ناموفق بود');
      }
    }

    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد تسویه',
      subtitle: 'طرف حساب و دوره مالی',
      icon: Icons.payments_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminFieldHeader('نوع طرف حساب'),
          ValueListenableBuilder<String>(
            valueListenable: partyTypeCtrl,
            builder: (_, v, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminChoiceGroup(
                  value: v == 'center' ? 1 : 0,
                  onSelected: (i) =>
                      partyTypeCtrl.value = i == 1 ? 'center' : 'provider',
                  options: const [
                    AdminChoice(
                      label: 'مشاور / متخصص',
                      description: 'تسویه سهم مشاور',
                      icon: Icons.badge_outlined,
                    ),
                    AdminChoice(
                      label: 'مرکز',
                      description: 'تسویه با همین مرکز',
                      icon: Icons.apartment_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (v == 'provider')
                  _providers.isEmpty
                      ? Text(
                          'مشاوری در این مرکز ثبت نشده',
                          style: adminCellStyle(color: AdminTokens.muted),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const KitFieldLabel('مشاور'),
                            AdminDropdown<int>(
                              value: selectedProviderId,
                              items: [
                                for (final pvd in _providers)
                                  (
                                    pvd.id,
                                    pvd.fullName.trim().isEmpty
                                        ? 'مشاور'
                                        : pvd.fullName.trim(),
                                  ),
                              ],
                              onChanged: (id) => setLocal(
                                () => selectedProviderId =
                                    id ?? selectedProviderId,
                              ),
                            ),
                          ],
                        )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const KitFieldLabel('مرکز'),
                      Container(
                        height: DialogKit.inputHeight,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            DialogKit.fieldRadius,
                          ),
                          border: Border.all(color: DialogKit.inputBorder),
                        ),
                        child: Text(
                          _centerTitle(),
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: DialogKit.labelDark,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _jalaliDateTile(
            label: 'شروع دوره',
            ctrl: startCtrl,
            icon: Icons.event_outlined,
            onPick: () => _pickIsoInto(startCtrl, setLocal),
          ),
          const SizedBox(height: 12),
          _jalaliDateTile(
            label: 'پایان دوره',
            ctrl: endCtrl,
            icon: Icons.event_available_outlined,
            onPick: () => _pickIsoInto(endCtrl, setLocal),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: amountCtrl,
            label: 'مبلغ (اختیاری)',
            icon: Icons.payments_outlined,
            ltr: true,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: notesCtrl,
            label: 'یادداشت',
            icon: Icons.notes_outlined,
          ),
        ],
        ),
      ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(busy: busy, label: 'ثبت تسویه', onPressed: submit),
      ],
    );
    partyTypeCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    amountCtrl.dispose();
    notesCtrl.dispose();
    busy.dispose();
    if (ok == true) return;
  }

  Future<void> _createInvoiceDialog() async {
    final partyTypeCtrl = ValueNotifier<String>('center');
    final amountCtrl = TextEditingController();
    final numberCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    var selectedPartyId = _orgs.isNotEmpty
        ? _orgs.first.id
        : (_providers.isNotEmpty ? _providers.first.id : 0);

    Future<void> submit() async {
      if (busy.value) return;
      final partyId = selectedPartyId;
      if (partyId <= 0) {
        ToastService().showError(context, 'طرف حساب را انتخاب کنید');
        return;
      }
      final amount = amountCtrl.text.trim();
      if (amount.isEmpty) {
        ToastService().showError(context, 'مبلغ الزامی است');
        return;
      }
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final notes = notesCtrl.text.trim();
        await ref.read(accountingRepositoryProvider).createInvoice(
          centerId: center.centerId,
          regionId: center.regionId,
          body: {
            'party_type': partyTypeCtrl.value,
            'party_id': partyId,
            'amount': amount,
            if (numberCtrl.text.trim().isNotEmpty)
              'number': numberCtrl.text.trim(),
            if (notes.isNotEmpty) 'notes': notes,
          },
        );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        ToastService().showSuccess(context, 'صورتحساب ثبت شد');
        await _load();
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'ثبت صورتحساب ناموفق بود');
      }
    }

    await showAdminDialog<bool>(
      context,
      title: 'صورتحساب سازمان طرف قرارداد',
      subtitle: 'طرف حساب از نوع مرکز/سازمان قراردادی',
      icon: Icons.description_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminFieldHeader('نوع طرف حساب'),
          ValueListenableBuilder<String>(
            valueListenable: partyTypeCtrl,
            builder: (_, v, _) {
              final orgs = v != 'provider';
              final empty = orgs ? _orgs.isEmpty : _providers.isEmpty;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminChoiceGroup(
                    value: v == 'provider' ? 1 : 0,
                    onSelected: (i) {
                      final next = i == 1 ? 'provider' : 'center';
                      selectedPartyId = next == 'provider'
                          ? (_providers.isNotEmpty ? _providers.first.id : 0)
                          : (_orgs.isNotEmpty ? _orgs.first.id : 0);
                      partyTypeCtrl.value = next;
                      setLocal(() {});
                    },
                    options: const [
                      AdminChoice(
                        label: 'سازمان طرف قرارداد',
                        description: 'صورتحساب روی قرارداد سازمان',
                        icon: Icons.business_outlined,
                      ),
                      AdminChoice(
                        label: 'مشاور',
                        description: 'صورتحساب سهم مشاور',
                        icon: Icons.badge_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (empty)
                    Text(
                      orgs
                          ? 'سازمان طرف قراردادی ثبت نشده'
                          : 'مشاوری در این مرکز ثبت نشده',
                      style: adminCellStyle(color: AdminTokens.muted),
                    )
                  else if (orgs)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const KitFieldLabel('سازمان'),
                        AdminDropdown<int>(
                          value: selectedPartyId,
                          items: [
                            for (final org in _orgs)
                              (
                                org.id,
                                org.name.trim().isEmpty
                                    ? 'سازمان'
                                    : org.name.trim(),
                              ),
                          ],
                          onChanged: (id) => setLocal(
                            () => selectedPartyId = id ?? selectedPartyId,
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const KitFieldLabel('مشاور'),
                        AdminDropdown<int>(
                          value: selectedPartyId,
                          items: [
                            for (final pvd in _providers)
                              (
                                pvd.id,
                                pvd.fullName.trim().isEmpty
                                    ? 'مشاور'
                                    : pvd.fullName.trim(),
                              ),
                          ],
                          onChanged: (id) => setLocal(
                            () => selectedPartyId = id ?? selectedPartyId,
                          ),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: amountCtrl,
            label: 'مبلغ',
            icon: Icons.payments_outlined,
            ltr: true,
            keyboardType: TextInputType.number,
            required: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: numberCtrl,
            label: 'شماره صورتحساب (اختیاری)',
            icon: Icons.tag_outlined,
            ltr: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: notesCtrl,
            label: 'یادداشت',
            icon: Icons.notes_outlined,
          ),
        ],
        ),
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
          label: 'ثبت صورتحساب',
          onPressed: submit,
        ),
      ],
    );
    partyTypeCtrl.dispose();
    amountCtrl.dispose();
    numberCtrl.dispose();
    notesCtrl.dispose();
    busy.dispose();
  }

  Future<void> _issueSettlement(SettlementData row) async {
    final result = await showAdminConfirm(
      context,
      title: 'صدور تسویه',
      message:
          'تسویه ${accountingPartyFa(row.partyType)} '
          'برای دوره ${_period(row)} '
          'به مبلغ ${accountingMoney(row.amount)} صادر شود؟',
      confirmLabel: AccountingStrings.issue,
      icon: Icons.send_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(accountingRepositoryProvider).issueSettlement(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تسویه صادر شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'صدور تسویه ناموفق بود');
    }
  }

  Future<void> _showPaymentLinkDialog(PaymentLinkData link) async {
    await showAdminDialog<void>(
      context,
      title: 'لینک پرداخت',
      subtitle: 'کپی لینک یا متن پیامک',
      icon: Icons.link_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('مبلغ', style: adminCellStyle(color: AdminTokens.muted)),
            const SizedBox(height: 4),
            Text(accountingMoney(link.amount), style: adminCellStyle(bold: true)),
            const SizedBox(height: 14),
            Text('آدرس پرداخت', style: adminCellStyle(color: AdminTokens.muted)),
            const SizedBox(height: 4),
            SelectableText(link.paymentUrl, style: adminCellStyle()),
            const SizedBox(height: 14),
            Text('متن پیامک', style: adminCellStyle(color: AdminTokens.muted)),
            const SizedBox(height: 4),
            SelectableText(link.smsBody, style: adminCellStyle()),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'کپی لینک',
          icon: Icons.copy_outlined,
          width: 130,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link.paymentUrl));
            if (!mounted) return;
            ToastService().showSuccess(context, 'لینک کپی شد');
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'کپی پیامک',
          icon: Icons.copy_all_outlined,
          width: 140,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link.smsBody));
            if (!mounted) return;
            ToastService().showSuccess(context, 'متن پیامک کپی شد');
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _createPaymentLink({
    required String amount,
    String partyName = '',
    int? settlementId,
    int? invoiceId,
  }) async {
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final busy = ValueNotifier(false);

    Future<void> submit() async {
      if (busy.value) return;
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final link = await ref.read(accountingRepositoryProvider).createPaymentLink(
          centerId: center.centerId,
          regionId: center.regionId,
          body: {
            'amount': amount,
            if (partyName.trim().isNotEmpty) 'party_name': partyName.trim(),
            'settlement_id': ?settlementId,
            'invoice_id': ?invoiceId,
            if (phoneCtrl.text.trim().isNotEmpty) 'phone': phoneCtrl.text.trim(),
            if (noteCtrl.text.trim().isNotEmpty) 'note': noteCtrl.text.trim(),
          },
        );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        await _showPaymentLinkDialog(link);
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'ایجاد لینک پرداخت ناموفق بود');
      }
    }

    await showAdminDialog<void>(
      context,
      title: 'لینک پرداخت',
      subtitle: 'مبلغ ${accountingMoney(amount)}',
      icon: Icons.link_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (partyName.trim().isNotEmpty) ...[
            Text(partyName, style: adminCellStyle(bold: true)),
            const SizedBox(height: 12),
          ],
          KitTextField(
            controller: phoneCtrl,
            label: 'شماره موبایل (اختیاری)',
            icon: Icons.phone_outlined,
            ltr: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: noteCtrl,
            label: 'یادداشت (اختیاری)',
            icon: Icons.notes_outlined,
          ),
        ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ایجاد لینک',
          onPressed: submit,
        ),
      ],
    );
    phoneCtrl.dispose();
    noteCtrl.dispose();
    busy.dispose();
  }

  Future<void> _openStatementPanel(ProviderSummary provider) async {
    final (start, end) = _monthPeriodIso;
    final deductionsCtrl = TextEditingController(text: '0');
    final busy = ValueNotifier(false);
    CounselorSettlementStatement? statement;
    String? loadError;

    Future<void> refreshStatement() async {
      busy.value = true;
      loadError = null;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        statement = await ref
            .read(accountingRepositoryProvider)
            .fetchSettlementStatement(
              centerId: center.centerId,
              regionId: center.regionId,
              providerId: provider.id,
              periodStart: start,
              periodEnd: end,
              deductions: deductionsCtrl.text.trim().isEmpty
                  ? '0'
                  : deductionsCtrl.text.trim(),
            );
      } catch (_) {
        loadError = 'دریافت فیش تسویه ناموفق بود';
        statement = null;
      } finally {
        busy.value = false;
      }
    }

    await refreshStatement();
    if (!mounted) {
      deductionsCtrl.dispose();
      busy.dispose();
      return;
    }

    Future<void> Function()? recalc;
    await showAdminDialog<void>(
      context,
      title: statement?.readyLabel ?? 'فیش تسویه آماده',
      subtitle: '${provider.fullName} · $_monthPeriodLabel',
      icon: Icons.receipt_long_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          recalc = () async {
            await refreshStatement();
            setLocal(() {});
          };
          final st = statement;
          return SingleChildScrollView(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KitTextField(
                controller: deductionsCtrl,
                label: 'کسورات',
                icon: Icons.remove_circle_outline,
                ltr: true,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              if (loadError != null)
                Text(loadError!, style: adminCellStyle(color: AdminTokens.red))
              else if (st == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                AccountingDetailRows(
                  rows: [
                    ('تعداد جلسات', '${st.totals.sessionCount}'),
                    ('جمع ناخالص', accountingMoney(st.totals.gross)),
                    ('سهم مشاور', accountingMoney(st.totals.counselorShareTotal)),
                    ('سهم مرکز', accountingMoney(st.totals.centerShareTotal)),
                    ('کسورات', accountingMoney(st.totals.deductions)),
                    ('خالص قابل پرداخت', accountingMoney(st.totals.netPayable)),
                  ],
                ),
                const SizedBox(height: 10),
                Text('جلسات', style: adminCellStyle(bold: true)),
                const SizedBox(height: 6),
                if (st.sessions.isEmpty)
                  Text('جلسه‌ای در این دوره نیست', style: adminCellStyle(color: AdminTokens.muted))
                else
                  SizedBox(
                    height: 180,
                    child: ListView.separated(
                      itemCount: st.sessions.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final s = st.sessions[i];
                        final mode = s.shareMode == 'fixed' ? 'ثابت' : '${s.shareRate}٪';
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  accountingDate(s.startAt),
                                  style: adminCellStyle(),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(mode, style: adminCellStyle()),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  accountingMoney(s.counselorShare),
                                  style: adminCellStyle(),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'محاسبه',
          icon: Icons.refresh_rounded,
          onPressed: () => recalc?.call(),
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'چاپ فیش',
          icon: Icons.print_outlined,
          width: 130,
          onPressed: () async {
            final st = statement;
            if (st == null) return;
            Navigator.of(context, rootNavigator: true).pop();
            await _printSettlementFromStatement(provider, st);
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت تسویه',
          icon: Icons.bolt_outlined,
          onPressed: () async {
            final st = statement;
            if (st == null || busy.value) return;
            busy.value = true;
            try {
              final center =
                  p.Provider.of<CenterProvider>(context, listen: false);
              final repo = ref.read(accountingRepositoryProvider);
              final created = await repo.createSettlement(
                centerId: center.centerId,
                regionId: center.regionId,
                body: {
                  'party_type': 'provider',
                  'party_id': provider.id,
                  'period_start': start,
                  'period_end': end,
                  'amount': st.totals.netPayable,
                  'notes':
                      'فیش تسویه · $_monthPeriodLabel · کسورات ${st.totals.deductions}',
                },
              );
              if (created.isDraft) {
                await repo.issueSettlement(
                  created.id,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              }
              if (!mounted) return;
              Navigator.of(context, rootNavigator: true).pop();
              ToastService().showSuccess(context, 'تسویه ثبت و صادر شد');
              await _load();
            } catch (_) {
              busy.value = false;
              if (!mounted) return;
              ToastService().showError(context, 'ثبت تسویه ناموفق بود');
            }
          },
        ),
      ],
    );
    deductionsCtrl.dispose();
    busy.dispose();
  }

  Future<void> _oneClickProviderSettlement(ProviderSummary provider) async {
    await _openStatementPanel(provider);
  }

  Future<void> _issueInvoice(InvoiceData row) async {
    final number = row.number.trim().isEmpty ? '—' : row.number;
    final result = await showAdminConfirm(
      context,
      title: 'صدور صورتحساب',
      message:
          'صورتحساب «$number» برای ${accountingPartyFa(row.partyType)} '
          'به مبلغ ${accountingMoney(row.amount)} صادر شود؟',
      confirmLabel: AccountingStrings.issue,
      icon: Icons.send_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(accountingRepositoryProvider).issueInvoice(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'صورتحساب صادر شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'صدور صورتحساب ناموفق بود');
    }
  }

  Future<void> _voidInvoice(InvoiceData row) async {
    final number = row.number.trim().isEmpty ? 'این صورتحساب' : '«${row.number}»';
    final result = await showAdminConfirm(
      context,
      title: 'ابطال صورتحساب',
      message: '$number باطل شود؟',
      confirmLabel: AccountingStrings.voidInvoice,
      danger: true,
      icon: Icons.block,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(accountingRepositoryProvider).voidInvoice(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'صورتحساب باطل شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ابطال صورتحساب ناموفق بود');
    }
  }

  Future<void> _printSettlementFromStatement(
    ProviderSummary provider,
    CounselorSettlementStatement st,
  ) async {
    final sessionLines = <(String, String)>[
      for (final s in st.sessions)
        (
          accountingDate(s.startAt),
          '${accountingMoney(s.counselorShare)} · ${s.shareMode == 'fixed' ? 'ثابت' : '${s.shareRate}٪'}',
        ),
    ];
    final bytes = await AccountingPrintTemplates.monthlyCounselorSettlementSheet(
      centerName: _centerName,
      logoUrl: _centerLogo,
      counselorName: st.providerName.isEmpty ? provider.fullName : st.providerName,
      periodLabel: _monthPeriodLabel,
      counselorShareLabel: accountingMoney(st.totals.counselorShareTotal),
      centerShareLabel: accountingMoney(st.totals.centerShareTotal),
      totalLabel: accountingMoney(st.totals.gross),
      commissionPercentLabel: '${_commissionPct(provider).toStringAsFixed(0)}٪',
      deductionsLabel: accountingMoney(st.totals.deductions),
      netPayableLabel: accountingMoney(st.totals.netPayable),
      sessionLines: sessionLines,
    );
    if (!mounted) return;
    await AccountingPrintTemplates.savePdf(
      bytes,
      'settlement-${provider.id}-$_jalaliYear-$_jalaliMonth.pdf',
      context: context,
    );
  }

  Future<void> _printSettlementSheet(ProviderSummary provider) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final (start, end) = _monthPeriodIso;
      final st = await ref.read(accountingRepositoryProvider).fetchSettlementStatement(
            centerId: center.centerId,
            regionId: center.regionId,
            providerId: provider.id,
            periodStart: start,
            periodEnd: end,
          );
      if (!mounted) return;
      await _printSettlementFromStatement(provider, st);
    } catch (_) {
      final bytes = await AccountingPrintTemplates.monthlyCounselorSettlementSheet(
        centerName: _centerName,
        logoUrl: _centerLogo,
        counselorName: provider.fullName,
        periodLabel: _monthPeriodLabel,
        counselorShareLabel: CommerceFormat.money(_counselorShare(provider)),
        centerShareLabel: CommerceFormat.money(_centerShare(provider)),
        totalLabel: CommerceFormat.money(_providerGross(provider)),
        commissionPercentLabel: '${_commissionPct(provider).toStringAsFixed(0)}٪',
      );
      if (!mounted) return;
      await AccountingPrintTemplates.savePdf(
        bytes,
        'settlement-${provider.id}-$_jalaliYear-$_jalaliMonth.pdf',
        context: context,
      );
    }
  }

  Future<void> _printPaymentReceipt(SettlementData row) async {
    final bytes = await AccountingPrintTemplates.clientPaymentReceipt(
      centerName: _centerName,
      logoUrl: _centerLogo,
      clientName: accountingPartyFa(row.partyType),
      amountLabel: accountingMoney(row.amount),
      trackingCode: 'STL-${row.id}',
      methodLabel: 'تسویه حسابداری',
      notes: _period(row),
    );
    if (!mounted) return;
    await AccountingPrintTemplates.savePdf(
      bytes,
      'payment-receipt-${row.id}.pdf',
      context: context,
    );
  }

  Future<void> _printAttendanceDialog() async {
    final clientCtrl = TextEditingController();
    final counselorCtrl = TextEditingController();
    final serviceCtrl = TextEditingController(text: 'جلسه مشاوره');
    final dateCtrl = TextEditingController(
      text: CommerceFormat.date(DateTime.now()),
    );
    final notesCtrl = TextEditingController();
    final busy = ValueNotifier(false);

    Future<void> submit() async {
      if (busy.value) return;
      if (clientCtrl.text.trim().isEmpty || counselorCtrl.text.trim().isEmpty) {
        ToastService().showError(context, 'نام مراجع و مشاور الزامی است');
        return;
      }
      busy.value = true;
      try {
        final bytes =
            await AccountingPrintTemplates.sessionAttendanceCertificate(
          centerName: _centerName,
          logoUrl: _centerLogo,
          clientName: clientCtrl.text.trim(),
          counselorName: counselorCtrl.text.trim(),
          serviceLabel: serviceCtrl.text.trim().isEmpty
              ? 'جلسه مشاوره'
              : serviceCtrl.text.trim(),
          sessionDateLabel: dateCtrl.text.trim(),
          notes: notesCtrl.text.trim(),
        );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        await AccountingPrintTemplates.savePdf(
          bytes,
          'attendance-certificate.pdf',
          context: context,
        );
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'چاپ گواهی حضور ناموفق بود');
      }
    }

    await showAdminDialog<void>(
      context,
      title: 'گواهی حضور',
      subtitle: 'اطلاعات جلسه را وارد کنید',
      icon: Icons.verified_user_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: clientCtrl,
            label: 'نام مراجع',
            icon: Icons.person_outline,
            required: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: counselorCtrl,
            label: 'نام مشاور',
            icon: Icons.badge_outlined,
            required: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: serviceCtrl,
            label: 'عنوان خدمت',
            icon: Icons.medical_services_outlined,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: dateCtrl,
            label: 'تاریخ جلسه',
            icon: Icons.event_outlined,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: notesCtrl,
            label: 'توضیحات',
            icon: Icons.notes_outlined,
          ),
        ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'چاپ گواهی',
          icon: Icons.print_outlined,
          onPressed: submit,
        ),
      ],
    );
    clientCtrl.dispose();
    counselorCtrl.dispose();
    serviceCtrl.dispose();
    dateCtrl.dispose();
    notesCtrl.dispose();
    busy.dispose();
  }

  Future<void> _settlementDetails(SettlementData row) async {
    await showAdminDialog<void>(
      context,
      title: 'جزئیات تسویه',
      subtitle: accountingPartyFa(row.partyType),
      icon: Icons.payments_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountingDetailRows(
            rows: [
              ('طرف حساب', accountingPartyFa(row.partyType)),
              ('مبلغ', accountingMoney(row.amount)),
              ('شروع دوره', accountingDate(row.periodStart)),
              ('پایان دوره', accountingDate(row.periodEnd)),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: accountingStatusBadge(row.status),
          ),
        ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'لینک پرداخت',
          icon: Icons.link_outlined,
          width: 140,
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _createPaymentLink(
              amount: row.amount,
              partyName: _providerName(row.partyId),
              settlementId: row.id,
            );
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'چاپ رسید',
          icon: Icons.print_outlined,
          width: 130,
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _printPaymentReceipt(row);
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _orgUpsertDialog({OrganizationData? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final nidCtrl = TextEditingController(text: existing?.nationalId ?? '');
    final orgPctCtrl = TextEditingController(
      text: '${existing?.orgCostPercent ?? 70}',
    );
    final empPctCtrl = TextEditingController(
      text: '${existing?.employeeCostPercent ?? 30}',
    );
    final capCtrl = TextEditingController(
      text: '${existing?.employeeSessionCap ?? 0}',
    );
    final active = ValueNotifier(existing?.isActive ?? true);
    final busy = ValueNotifier(false);
    final isEdit = existing != null;

    Future<void> submit() async {
      if (busy.value) return;
      final name = nameCtrl.text.trim();
      if (name.isEmpty) {
        ToastService().showError(context, 'نام سازمان الزامی است');
        return;
      }
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final repo = ref.read(organizationsRepositoryProvider);
        final body = {
          'name': name,
          'national_id': nidCtrl.text.trim(),
          'org_cost_percent': num.tryParse(orgPctCtrl.text.trim()) ?? 70,
          'employee_cost_percent': num.tryParse(empPctCtrl.text.trim()) ?? 30,
          'employee_session_cap': int.tryParse(capCtrl.text.trim()) ?? 0,
          'is_active': active.value,
        };
        if (isEdit) {
          await repo.updateOrganization(
            existing.id,
            centerId: center.centerId,
            regionId: center.regionId,
            body: body,
          );
        } else {
          await repo.createOrganization(
            centerId: center.centerId,
            regionId: center.regionId,
            body: body,
          );
        }
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        ToastService().showSuccess(
          context,
          isEdit ? 'سازمان به‌روزرسانی شد' : 'سازمان ثبت شد',
        );
        await _load();
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(
          context,
          isEdit ? 'ویرایش سازمان ناموفق بود' : 'ثبت سازمان ناموفق بود',
        );
      }
    }

    await showAdminDialog<bool>(
      context,
      title: isEdit ? 'ویرایش سازمان' : 'ثبت سازمان',
      subtitle: 'تقسیم هزینه و سقف جلسات کارمند',
      icon: Icons.apartment_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: nameCtrl,
            label: 'نام سازمان',
            icon: Icons.apartment_outlined,
            required: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: nidCtrl,
            label: 'شناسه ملی',
            icon: Icons.badge_outlined,
            ltr: true,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: orgPctCtrl,
            label: 'سهم سازمان (٪)',
            icon: Icons.percent,
            ltr: true,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: empPctCtrl,
            label: 'سهم کارمند (٪)',
            icon: Icons.percent,
            ltr: true,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: capCtrl,
            label: 'سقف جلسات کارمند',
            icon: Icons.event_available_outlined,
            ltr: true,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          ValueListenableBuilder<bool>(
            valueListenable: active,
            builder: (_, v, _) => Row(
              children: [
                KitToggle(value: v, onChanged: (nv) => active.value = nv),
                const SizedBox(width: 8),
                const Text(
                  'فعال',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: DialogKit.labelDark,
                  ),
                ),
              ],
            ),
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
          label: isEdit ? 'ذخیره' : 'ثبت',
          onPressed: submit,
        ),
      ],
    );
    nameCtrl.dispose();
    nidCtrl.dispose();
    orgPctCtrl.dispose();
    empPctCtrl.dispose();
    capCtrl.dispose();
    active.dispose();
    busy.dispose();
  }

  Future<void> _orgDetailDialog(OrganizationData org) async {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    List<OrgMemberData> members = const [];
    try {
      members = await ref.read(organizationsRepositoryProvider).listMembers(
            org.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
    } catch (_) {}
    if (!mounted) return;

    final relatedInvoices = _invoices
        .where((e) => e.partyType == 'center' && e.partyId == org.id)
        .toList();

    Future<void> Function()? reloadMembers;
    await showAdminDialog<void>(
      context,
      title: org.name.isEmpty ? 'سازمان' : org.name,
      subtitle: 'اعضا، صورتحساب ماهانه و فاکتورهای مرتبط',
      icon: Icons.apartment_outlined,
      width: 780,
      height: 660,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          reloadMembers = () async {
            try {
              members = await ref.read(organizationsRepositoryProvider).listMembers(
                    org.id,
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
            } catch (_) {}
            setLocal(() {});
          };
          return SingleChildScrollView(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountingDetailRows(
                rows: [
                  ('شناسه ملی', org.nationalId.trim().isEmpty ? '—' : org.nationalId),
                  (
                    'تقسیم هزینه',
                    '${org.orgCostPercent}٪ سازمان / ${org.employeeCostPercent}٪ کارمند',
                  ),
                  (
                    'سقف جلسات کارمند',
                    org.employeeSessionCap <= 0
                        ? 'بدون سقف'
                        : '${org.employeeSessionCap}',
                  ),
                  ('وضعیت', org.isActive ? 'فعال' : 'غیرفعال'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'اعضا (${members.length})',
                style: adminCellStyle(bold: true),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 140,
                child: members.isEmpty
                    ? Text(
                        'عضوی ثبت نشده',
                        style: adminCellStyle(color: AdminTokens.muted),
                      )
                    : ListView.separated(
                        itemCount: members.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final m = members[i];
                          final label = m.customerDisplay.trim().isEmpty
                              ? 'عضو'
                              : m.customerDisplay;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(label, style: adminCellStyle()),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                'فاکتورهای مرتبط (${relatedInvoices.length})',
                style: adminCellStyle(bold: true),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 100,
                child: relatedInvoices.isEmpty
                    ? Text(
                        'فاکتوری نیست',
                        style: adminCellStyle(color: AdminTokens.muted),
                      )
                    : ListView.separated(
                        itemCount: relatedInvoices.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final inv = relatedInvoices[i];
                          final numLabel =
                              inv.number.trim().isEmpty ? '—' : inv.number;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              '$numLabel · ${accountingMoney(inv.amount)} · ${accountingStatusFa(inv.status)}',
                              style: adminCellStyle(),
                            ),
                          );
                        },
                      ),
              ),
            ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'افزودن عضو',
          icon: Icons.person_add_alt_1,
          onPressed: () async {
            await _addOrgMember(org);
            await reloadMembers?.call();
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'واردات',
          icon: Icons.upload_file_outlined,
          onPressed: () async {
            await _importOrgMembers(org);
            await reloadMembers?.call();
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'صورتحساب ماهانه',
          icon: Icons.receipt_outlined,
          width: 160,
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _createOrgMonthlyInvoice(org);
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'ویرایش',
          icon: Icons.edit_outlined,
          width: 120,
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _orgUpsertDialog(existing: org);
          },
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _addOrgMember(OrganizationData org) async {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    List<ClientSummary> clients = const [];
    try {
      clients = await ref.read(profilesRepositoryProvider).listClients(
            centerId: center.centerId,
            regionId: center.regionId,
          );
    } catch (_) {}
    if (!mounted) return;
    final eligible = [
      for (final c in clients)
        if ((c.customerId ?? 0) > 0) c,
    ];
    var customerId = eligible.isEmpty ? 0 : eligible.first.customerId!;
    final busy = ValueNotifier(false);

    Future<void> submit() async {
      if (busy.value) return;
      if (customerId <= 0) {
        ToastService().showError(context, 'مراجع را انتخاب کنید');
        return;
      }
      busy.value = true;
      try {
        await ref.read(organizationsRepositoryProvider).addMember(
              org.id,
              centerId: center.centerId,
              regionId: center.regionId,
              body: {'customer_id': customerId},
            );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        ToastService().showSuccess(context, 'عضو افزوده شد');
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'افزودن عضو ناموفق بود');
      }
    }

    await showAdminDialog<bool>(
      context,
      title: 'افزودن عضو',
      subtitle: org.name,
      icon: Icons.person_add_alt_1,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
          child: eligible.isEmpty
              ? Text(
                  'مراجعی با حساب مشتری یافت نشد',
                  style: adminCellStyle(color: AdminTokens.muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const KitFieldLabel('مراجع'),
                    AdminDropdown<int>(
                      value: customerId,
                      items: [
                        for (final c in eligible)
                          (
                            c.customerId!,
                            c.fullName.trim().isEmpty
                                ? 'مراجع'
                                : c.fullName.trim(),
                          ),
                      ],
                      onChanged: (id) =>
                          setLocal(() => customerId = id ?? customerId),
                    ),
                  ],
                ),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(busy: busy, label: 'افزودن', onPressed: submit),
      ],
    );
    busy.dispose();
  }

  Future<void> _importOrgMembers(OrganizationData org) async {
    final rowsCtrl = TextEditingController();
    final busy = ValueNotifier(false);

    List<Map<String, dynamic>> parseRows(String raw) {
      final lines = raw
          .split(RegExp(r'\r?\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (lines.isEmpty) return const [];
      var start = 0;
      final head = lines.first.toLowerCase();
      if (head.contains('phone') || head.contains('تلفن')) start = 1;
      final out = <Map<String, dynamic>>[];
      for (var i = start; i < lines.length; i++) {
        final parts = lines[i]
            .split(RegExp(r'[,،]'))
            .map((e) => e.trim())
            .toList();
        if (parts.isEmpty) continue;
        out.add({
          'phone': parts.isNotEmpty ? parts[0] : '',
          'national_id': parts.length > 1 ? parts[1] : '',
          'first_name': parts.length > 2 ? parts[2] : '',
          'last_name': parts.length > 3 ? parts[3] : '',
        });
      }
      return out;
    }

    Future<void> submit() async {
      if (busy.value) return;
      final rows = parseRows(rowsCtrl.text);
      if (rows.isEmpty) {
        ToastService().showError(context, 'حداقل یک ردیف وارد کنید');
        return;
      }
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final result = await ref.read(organizationsRepositoryProvider).importMembers(
              org.id,
              centerId: center.centerId,
              regionId: center.regionId,
              rows: rows,
            );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        final created = result['created'] ?? 0;
        final skipped = result['skipped'] ?? 0;
        ToastService().showSuccess(
          context,
          'واردات انجام شد · ایجاد: $created · رد شده: $skipped',
        );
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'واردات اعضا ناموفق بود');
      }
    }

    await showAdminDialog<bool>(
      context,
      title: 'واردات اعضا',
      subtitle: 'هر خط: تلفن، کد ملی، نام، نام خانوادگی',
      icon: Icons.upload_file_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: KitTextField(
        controller: rowsCtrl,
        label: 'ردیف اعضا',
        icon: Icons.notes_outlined,
        maxLines: 8,
      ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(busy: busy, label: 'واردات', onPressed: submit),
      ],
    );
    rowsCtrl.dispose();
    busy.dispose();
  }

  Future<void> _createOrgMonthlyInvoice(OrganizationData org) async {
    final startCtrl = TextEditingController(text: _monthPeriodIso.$1);
    final endCtrl = TextEditingController(text: _monthPeriodIso.$2);
    final amountCtrl = TextEditingController();
    final busy = ValueNotifier(false);

    Future<void> submit() async {
      if (busy.value) return;
      final start = startCtrl.text.trim();
      final end = endCtrl.text.trim();
      if (start.isEmpty || end.isEmpty) {
        ToastService().showError(context, 'بازه دوره الزامی است');
        return;
      }
      busy.value = true;
      try {
        final center = p.Provider.of<CenterProvider>(context, listen: false);
        final amountText = amountCtrl.text.trim();
        final result =
            await ref.read(organizationsRepositoryProvider).createMonthlyInvoice(
                  org.id,
                  centerId: center.centerId,
                  regionId: center.regionId,
                  body: {
                    'period_start': start,
                    'period_end': end,
                    if (amountText.isNotEmpty) 'amount': amountText,
                  },
                );
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
        final amount = result['amount']?.toString() ?? amountText;
        ToastService().showSuccess(
          context,
          'صورتحساب ماهانه ثبت شد${amount.isEmpty ? '' : ' · ${accountingMoney(amount)}'}',
        );
        await _load();
        if (!mounted) return;
        final printOk = await showAdminConfirm(
          context,
          title: 'چاپ صورتحساب؟',
          message: 'آیا رسید پرداخت برای این صورتحساب چاپ شود؟',
          confirmLabel: 'چاپ',
          icon: Icons.print_outlined,
        );
        if (!printOk.confirmed || !mounted) return;
        final invId = (result['id'] as num?)?.toInt() ?? 0;
        final bytes = await AccountingPrintTemplates.clientPaymentReceipt(
          centerName: _centerName,
          logoUrl: _centerLogo,
          clientName: org.name,
          amountLabel: accountingMoney(amount),
          trackingCode: invId > 0 ? 'INV-$invId' : 'ORG-${org.id}',
          methodLabel: 'صورتحساب سازمانی',
          notes: '$start تا $end',
        );
        if (!mounted) return;
        await AccountingPrintTemplates.savePdf(
          bytes,
          'org-invoice-${org.id}.pdf',
          context: context,
        );
      } catch (_) {
        busy.value = false;
        if (!mounted) return;
        ToastService().showError(context, 'ثبت صورتحساب ماهانه ناموفق بود');
      }
    }

    await showAdminDialog<bool>(
      context,
      title: 'صورتحساب ماهانه',
      subtitle: org.name,
      icon: Icons.receipt_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _jalaliDateTile(
            label: 'شروع دوره',
            ctrl: startCtrl,
            icon: Icons.event_outlined,
            onPick: () => _pickIsoInto(startCtrl, setLocal),
          ),
          const SizedBox(height: 12),
          _jalaliDateTile(
            label: 'پایان دوره',
            ctrl: endCtrl,
            icon: Icons.event_available_outlined,
            onPick: () => _pickIsoInto(endCtrl, setLocal),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: amountCtrl,
            label: 'مبلغ (اختیاری — در غیر این صورت برآورد می‌شود)',
            icon: Icons.payments_outlined,
            ltr: true,
            keyboardType: TextInputType.number,
          ),
        ],
        ),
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
          label: 'ثبت صورتحساب',
          onPressed: submit,
        ),
      ],
    );
    startCtrl.dispose();
    endCtrl.dispose();
    amountCtrl.dispose();
    busy.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewAccountingProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده حسابداری را ندارید.')),
      );
    }

    final canSettle = ref.watch(canSettleAccountingProvider);
    final canManage = ref.watch(canManageAccountingProvider);
    final canManageOrg = ref.watch(canManageOrganizationsProvider);

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'درآمد خدمت',
          value: CommerceFormat.money(_serviceRevenueBalance),
          icon: Icons.trending_up_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'سهم مشاوران (تراز)',
          value: CommerceFormat.money(_providerShareBalance),
          icon: Icons.handshake_outlined,
          tone: KpiTone.teal,
        ),
        AdminKpiData(
          label: 'جمع تسویه‌ها',
          value: CommerceFormat.money(_settlementsTotal),
          icon: Icons.payments_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'بدهکار / پیش‌نویس',
          value: CommerceFormat.money(_issuedUnpaidTotal + _draftInvoicesTotal),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminChoiceGroup(
            value: _tab,
            onSelected: (i) => setState(() => _tab = i),
            options: const [
              AdminChoice(
                label: 'تراکنش‌ها و بدهکاران',
                description: 'تسویه و فاکتور باز',
                icon: Icons.receipt_long_outlined,
              ),
              AdminChoice(
                label: 'تسویه مشاوران',
                description: 'فیش و ثبت تسویه',
                icon: Icons.calculate_outlined,
              ),
              AdminChoice(
                label: 'سازمان‌های طرف قرارداد',
                description: 'اعضا و صورتحساب',
                icon: Icons.business_center_outlined,
              ),
              AdminChoice(
                label: 'حق‌التدریس',
                description: 'فیش مدرس (GW3-05)',
                icon: Icons.school_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_tab == 0) _txFilterBar(canSettle),
          if (_tab == 1) _commissionFilterBar(),
          if (_tab == 2) _orgFilterBar(canManageOrg, canManage),
        ],
      ),
      child: switch (_tab) {
        1 => _commissionTable(canSettle),
        2 => _orgsWorkspace(canManageOrg, canManage),
        3 => const TeachingFeesPanel(),
        _ => _debtorsTable(canSettle),
      },
    );
  }

  Widget _txFilterBar(bool canSettle) {
    return AdminFilterBar(
      narrow: true,
      children: [
        AdminSearchField(
          controller: _txSearchCtrl,
          hint: 'جستجوی طرف حساب یا مبلغ…',
          onChanged: (_) => setState(() {}),
          width: 220,
        ),
        SizedBox(
          width: 150,
          child: AdminDropdown<String>(
            value: _txParty,
            items: const [
              ('همه', 'همه طرف‌ها'),
              ('متخصص', 'متخصص'),
              ('سازمان', 'سازمان'),
              ('مراجع', 'مراجع'),
              ('مرکز', 'مرکز'),
            ],
            onChanged: (v) => setState(() => _txParty = v ?? 'همه'),
          ),
        ),
        SizedBox(
          width: 150,
          child: AdminDropdown<String>(
            value: _txStatus,
            items: const [
              ('همه', 'همه وضعیت‌ها'),
              ('draft', 'پیش‌نویس'),
              ('issued', 'صادر شده'),
            ],
            onChanged: (v) => setState(() => _txStatus = v ?? 'همه'),
          ),
        ),
        if (canSettle)
          AdminButton(
            label: 'تسویه جدید',
            icon: Icons.add_rounded,
            onPressed: _createSettlementDialog,
          ),
        AdminButton(
          label: 'گواهی حضور',
          icon: Icons.print_outlined,
          kind: AdminButtonKind.ghost,
          onPressed: _printAttendanceDialog,
        ),
      ],
    );
  }

  Widget _commissionFilterBar() {
    final years = List.generate(6, (i) => Jalali.now().year - 2 + i);
    return AdminFilterBar(
      narrow: true,
      children: [
        SizedBox(
          width: 120,
          child: AdminDropdown<int>(
            value: _jalaliYear,
            items: [for (final y in years) (y, '$y')],
            onChanged: (v) {
              if (v != null) setState(() => _jalaliYear = v);
            },
          ),
        ),
        SizedBox(
          width: 150,
          child: AdminDropdown<int>(
            value: _jalaliMonth,
            items: const [
              (1, 'فروردین'),
              (2, 'اردیبهشت'),
              (3, 'خرداد'),
              (4, 'تیر'),
              (5, 'مرداد'),
              (6, 'شهریور'),
              (7, 'مهر'),
              (8, 'آبان'),
              (9, 'آذر'),
              (10, 'دی'),
              (11, 'بهمن'),
              (12, 'اسفند'),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _jalaliMonth = v);
            },
          ),
        ),
        SizedBox(
          width: 200,
          child: AdminDropdown<int>(
            value: _counselorFilterId,
            items: [
              (0, 'همه مشاوران'),
              for (final p in _providers) (p.id, p.fullName),
            ],
            onChanged: (v) => setState(() => _counselorFilterId = v ?? 0),
          ),
        ),
        AdminButton(
          label: 'بازنشانی',
          icon: Icons.refresh_rounded,
          kind: AdminButtonKind.ghost,
          onPressed: _load,
        ),
      ],
    );
  }

  Widget _orgFilterBar(bool canManageOrg, bool canManage) {
    return AdminFilterBar(
      narrow: true,
      children: [
        AdminSearchField(
          controller: _orgSearchCtrl,
          hint: 'جستجوی نام یا شناسه ملی…',
          onChanged: (_) => setState(() {}),
          width: 220,
        ),
        SizedBox(
          width: 150,
          child: AdminDropdown<String>(
            value: _orgStatus,
            items: const [
              ('همه', 'همه وضعیت‌ها'),
              ('active', 'فعال'),
              ('inactive', 'غیرفعال'),
            ],
            onChanged: (v) => setState(() => _orgStatus = v ?? 'همه'),
          ),
        ),
        if (canManageOrg)
          AdminButton(
            label: 'سازمان جدید',
            icon: Icons.add_rounded,
            onPressed: () => _orgUpsertDialog(),
          ),
        if (canManage)
          AdminButton(
            label: 'صورتحساب دستی',
            icon: Icons.description_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _createInvoiceDialog,
          ),
        AdminButton(
          label: 'بازنشانی',
          icon: Icons.refresh_rounded,
          kind: AdminButtonKind.ghost,
          onPressed: _load,
        ),
      ],
    );
  }

  Widget _debtorsTable(bool canSettle) {
    final rows = _debtorRows;
    if (!_loading && _error == null && rows.isEmpty) {
      return const Center(child: Text('بدهکار یا پیش‌نویسی یافت نشد'));
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('نوع', flex: 2),
        AdminColumn('طرف حساب', flex: 2),
        AdminColumn('جزئیات', flex: 3),
        AdminColumn('مبلغ', flex: 2),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn(
          'عملیات',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
      ],
      rows: [
        for (final row in rows)
          if (row.settlement != null)
            AdminRowData(
              onTap: () => _settlementDetails(row.settlement!),
              mobile: [
                AdminMobileField('نوع', 'تسویه'),
                AdminMobileField(
                  'طرف حساب',
                  accountingPartyFa(row.settlement!.partyType),
                ),
                AdminMobileField('جزئیات', _period(row.settlement!)),
                AdminMobileField(
                  'مبلغ',
                  accountingMoney(row.settlement!.amount),
                ),
                AdminMobileField(
                  'وضعیت',
                  accountingStatusBadge(row.settlement!.status),
                ),
              ],
              cells: [
                Text('تسویه', style: adminCellStyle(bold: true)),
                Text(
                  accountingPartyFa(row.settlement!.partyType),
                  style: adminCellStyle(),
                ),
                Text(_period(row.settlement!), style: adminCellStyle()),
                Text(
                  accountingMoney(row.settlement!.amount),
                  style: adminCellStyle(),
                ),
                accountingStatusBadge(row.settlement!.status),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'جزئیات',
                      onTap: () => _settlementDetails(row.settlement!),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.link_outlined,
                      tooltip: 'لینک پرداخت',
                      onTap: () => _createPaymentLink(
                        amount: row.settlement!.amount,
                        partyName: _providerName(row.settlement!.partyId),
                        settlementId: row.settlement!.id,
                      ),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.print_outlined,
                      tooltip: 'چاپ رسید',
                      onTap: () => _printPaymentReceipt(row.settlement!),
                    ),
                    if (row.settlement!.isDraft && canSettle)
                      AdminRowActionIcon(
                        icon: Icons.send_outlined,
                        tooltip: AccountingStrings.issue,
                        onTap: () => _issueSettlement(row.settlement!),
                      ),
                  ],
                ),
              ],
            )
          else if (row.invoice != null)
            AdminRowData(
              mobile: [
                AdminMobileField('نوع', 'فاکتور پیش‌نویس'),
                AdminMobileField(
                  'طرف حساب',
                  accountingPartyFa(row.invoice!.partyType),
                ),
                AdminMobileField(
                  'جزئیات',
                  row.invoice!.number.trim().isEmpty
                      ? '—'
                      : row.invoice!.number,
                ),
                AdminMobileField(
                  'مبلغ',
                  accountingMoney(row.invoice!.amount),
                ),
                AdminMobileField(
                  'وضعیت',
                  accountingStatusBadge(row.invoice!.status),
                ),
              ],
              cells: [
                Text('فاکتور پیش‌نویس', style: adminCellStyle(bold: true)),
                Text(
                  accountingPartyFa(row.invoice!.partyType),
                  style: adminCellStyle(),
                ),
                Text(
                  row.invoice!.number.trim().isEmpty
                      ? '—'
                      : row.invoice!.number,
                  style: adminCellStyle(),
                ),
                Text(
                  accountingMoney(row.invoice!.amount),
                  style: adminCellStyle(),
                ),
                accountingStatusBadge(row.invoice!.status),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.link_outlined,
                      tooltip: 'لینک پرداخت',
                      onTap: () => _createPaymentLink(
                        amount: row.invoice!.amount,
                        partyName: accountingPartyFa(row.invoice!.partyType),
                        invoiceId: row.invoice!.id,
                      ),
                    ),
                  ],
                ),
              ],
            ),
      ],
    );
  }

  Widget _commissionTable(bool canSettle) {
    final providers = _filteredProviders;
    if (!_loading && _error == null && providers.isEmpty) {
      return const Center(child: Text('مشاوری یافت نشد'));
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مشاور', flex: 3),
        AdminColumn('سهم مشاور', flex: 2),
        AdminColumn('سهم مرکز', flex: 2),
        AdminColumn('درصد', flex: 1),
        AdminColumn('مبنای دوره', flex: 2),
        AdminColumn(
          'عملیات',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
      ],
      rows: [
        for (final provider in providers)
          AdminRowData(
            onTap: () => _openStatementPanel(provider),
            mobile: [
              AdminMobileField('مشاور', provider.fullName),
              AdminMobileField(
                'سهم مشاور',
                CommerceFormat.money(_counselorShare(provider)),
              ),
              AdminMobileField(
                'سهم مرکز',
                CommerceFormat.money(_centerShare(provider)),
              ),
              AdminMobileField(
                'درصد',
                '${_commissionPct(provider).toStringAsFixed(0)}٪',
              ),
            ],
            cells: [
              Text(provider.fullName, style: adminCellStyle(bold: true)),
              Text(
                CommerceFormat.money(_counselorShare(provider)),
                style: adminCellStyle(),
              ),
              Text(
                CommerceFormat.money(_centerShare(provider)),
                style: adminCellStyle(),
              ),
              Text(
                '${_commissionPct(provider).toStringAsFixed(0)}٪',
                style: adminCellStyle(),
              ),
              Text(
                CommerceFormat.money(_providerGross(provider)),
                style: adminCellStyle(),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminRowActionIcon(
                    icon: Icons.receipt_long_outlined,
                    tooltip: 'فیش تسویه آماده',
                    onTap: () => _openStatementPanel(provider),
                  ),
                  AdminRowActionIcon(
                    icon: Icons.print_outlined,
                    tooltip: 'چاپ برگه تسویه',
                    onTap: () => _printSettlementSheet(provider),
                  ),
                  if (canSettle)
                    AdminRowActionIcon(
                      icon: Icons.bolt_outlined,
                      tooltip: 'ثبت تسویه',
                      onTap: () => _oneClickProviderSettlement(provider),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _orgsWorkspace(bool canManageOrg, bool canManage) {
    final orgs = _filteredOrgs;
    final invoices = _filteredInvoices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('سازمان‌ها', style: adminCellStyle(bold: true)),
        const SizedBox(height: 8),
        if (!_loading && _error == null && orgs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('سازمانی یافت نشد')),
          )
        else
          AdminTableBox(
            columns: const [
              AdminColumn('نام', flex: 3),
              AdminColumn('شناسه ملی', flex: 2),
              AdminColumn('تقسیم هزینه', flex: 2),
              AdminColumn('سقف جلسات', flex: 2),
              AdminColumn('وضعیت', flex: 1),
              AdminColumn(
                'عملیات',
                flex: 2,
                alignment: AlignmentDirectional.center,
              ),
            ],
            rows: [
              for (final org in orgs)
                AdminRowData(
                  onTap: () => _orgDetailDialog(org),
                  mobile: [
                    AdminMobileField(
                      'نام',
                      org.name.isEmpty ? 'سازمان' : org.name,
                    ),
                    AdminMobileField(
                      'شناسه ملی',
                      org.nationalId.trim().isEmpty ? '—' : org.nationalId,
                    ),
                    AdminMobileField(
                      'تقسیم هزینه',
                      '${org.orgCostPercent}/${org.employeeCostPercent}',
                    ),
                  ],
                  cells: [
                    Text(
                      org.name.isEmpty ? 'سازمان' : org.name,
                      style: adminCellStyle(bold: true),
                    ),
                    AdminLtrText(
                      org.nationalId.trim().isEmpty ? '—' : org.nationalId,
                    ),
                    Text(
                      '${org.orgCostPercent}٪ / ${org.employeeCostPercent}٪',
                      style: adminCellStyle(),
                    ),
                    Text(
                      org.employeeSessionCap <= 0
                          ? '—'
                          : '${org.employeeSessionCap}',
                      style: adminCellStyle(),
                    ),
                    CommerceStatusBadge(
                      status: org.isActive ? 'ACTIVE' : 'INACTIVE',
                      label: org.isActive ? 'فعال' : 'غیرفعال',
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AdminRowActionIcon(
                          icon: Icons.visibility_outlined,
                          tooltip: 'جزئیات',
                          onTap: () => _orgDetailDialog(org),
                        ),
                        if (canManageOrg)
                          AdminRowActionIcon(
                            icon: Icons.edit_outlined,
                            tooltip: 'ویرایش',
                            onTap: () => _orgUpsertDialog(existing: org),
                          ),
                        if (canManageOrg)
                          AdminRowActionIcon(
                            icon: Icons.receipt_outlined,
                            tooltip: 'صورتحساب ماهانه',
                            onTap: () => _createOrgMonthlyInvoice(org),
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text('فاکتورهای داخلی', style: adminCellStyle(bold: true)),
            const Spacer(),
            SizedBox(
              width: 160,
              child: AdminDropdown<String>(
                value: _invStatus,
                items: const [
                  ('همه', 'همه وضعیت‌ها'),
                  ('draft', 'پیش‌نویس'),
                  ('issued', 'صادر شده'),
                  ('void', 'باطل'),
                ],
                onChanged: (v) => setState(() => _invStatus = v ?? 'همه'),
              ),
            ),
            const SizedBox(width: 8),
            AdminSearchField(
              controller: _invSearchCtrl,
              hint: 'جستجوی فاکتور…',
              onChanged: (_) => setState(() {}),
              width: 180,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!_loading && _error == null && invoices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: Text('صورتحسابی یافت نشد')),
          )
        else
          AdminTableBox(
            columns: const [
              AdminColumn('شماره', flex: 2),
              AdminColumn('طرف حساب', flex: 2),
              AdminColumn('مبلغ', flex: 2),
              AdminColumn('وضعیت', flex: 2),
              AdminColumn(
                'عملیات',
                flex: 2,
                alignment: AlignmentDirectional.center,
              ),
            ],
            rows: [
              for (final row in invoices)
                AdminRowData(
                  mobile: [
                    AdminMobileField(
                      'شماره',
                      row.number.trim().isEmpty ? '—' : row.number,
                    ),
                    AdminMobileField(
                      'طرف حساب',
                      accountingPartyFa(row.partyType),
                    ),
                    AdminMobileField('مبلغ', accountingMoney(row.amount)),
                    AdminMobileField(
                      'وضعیت',
                      accountingStatusBadge(row.status),
                    ),
                  ],
                  cells: [
                    Text(
                      row.number.trim().isEmpty ? '—' : row.number,
                      style: adminCellStyle(bold: true),
                    ),
                    Text(
                      accountingPartyFa(row.partyType),
                      style: adminCellStyle(),
                    ),
                    Text(accountingMoney(row.amount), style: adminCellStyle()),
                    accountingStatusBadge(row.status),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (canManage && row.isDraft)
                          AdminRowActionIcon(
                            icon: Icons.send_outlined,
                            tooltip: AccountingStrings.issue,
                            onTap: () => _issueInvoice(row),
                          ),
                        if (canManage && row.isIssued)
                          AdminRowActionIcon(
                            icon: Icons.block,
                            tooltip: AccountingStrings.voidInvoice,
                            isDelete: true,
                            onTap: () => _voidInvoice(row),
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

class _DebtorRow {
  const _DebtorRow._({this.settlement, this.invoice});

  factory _DebtorRow.settlement(SettlementData s) =>
      _DebtorRow._(settlement: s);

  factory _DebtorRow.invoice(InvoiceData i) => _DebtorRow._(invoice: i);

  final SettlementData? settlement;
  final InvoiceData? invoice;
}
