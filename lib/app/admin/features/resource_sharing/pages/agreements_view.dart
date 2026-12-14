import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:resource_sharing/resource_sharing.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

String _agreementJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) {
    // Date-only (YYYY-MM-DD)
    if (iso == null || iso.isEmpty) return '—';
    final parts = iso.split('-');
    if (parts.length >= 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2].split('T').first);
      if (y != null && m != null && d != null) {
        return CommerceFormat.date(DateTime(y, m, d));
      }
    }
    return iso;
  }
  return CommerceFormat.date(dt.toLocal());
}

String _agreementStatusFa(String status) {
  switch (status) {
    case 'draft':
      return 'پیش‌نویس';
    case 'active':
      return 'فعال';
    case 'expired':
      return 'منقضی';
    case 'cancelled':
      return 'لغو شده';
    default:
      return status.isEmpty ? '—' : status;
  }
}

(Color, Color) _agreementStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'draft':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'expired':
      return (AdminTokens.border, AdminTokens.muted);
    case 'cancelled':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class _AgreementStatusPill extends StatelessWidget {
  const _AgreementStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _agreementStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        _agreementStatusFa(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class AgreementsView extends ConsumerStatefulWidget {
  const AgreementsView({super.key});

  @override
  ConsumerState<AgreementsView> createState() => _AgreementsViewState();
}

class _AgreementsViewState extends ConsumerState<AgreementsView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<SharingAgreementData> _rows = const [];
  List<CenterModel> _centers = const [];
  List<ServiceData> _services = const [];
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
    if (!ref.read(canUseResourceSharingProvider) &&
        !ref.read(canManageResourceSharingProvider)) {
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
      final rows =
          await ref.read(resourceSharingRepositoryProvider).listAgreements(
                centerId: centerId,
                regionId: regionId,
              );

      var centers = <CenterModel>[];
      try {
        final res = await CloudService().getRegionCenters(
          regionId: regionId > 0 ? regionId : 34,
          centerId: centerId,
          regionContextId: regionId,
        );
        if (res['success'] == true && res['results'] is List) {
          centers = (res['results'] as List).whereType<CenterModel>().toList();
        }
      } catch (_) {
        centers = const [];
      }

      var services = <ServiceData>[];
      try {
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        services = const [];
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _centers = centers;
        _services = services;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت قراردادها';
      });
    }
  }

  String _centerName(int? id) {
    if (id == null || id <= 0) return 'مرکز';
    for (final c in _centers) {
      if (c.id == id && c.name.isNotEmpty) return c.name;
    }
    return 'مرکز';
  }

  String _resourceName(SharingAgreementData row) {
    if (row.resourceId != null) {
      for (final s in _services) {
        if (s.id == row.resourceId && s.name.isNotEmpty) return s.name;
      }
      return 'منبع اشتراکی';
    }
    if (row.poolKey.isNotEmpty) return row.poolKey;
    return 'منبع عمومی';
  }

  String _titleOf(SharingAgreementData row) {
    if (row.title.isNotEmpty) return row.title;
    return '${_centerName(row.hostCenterId)} ← ${_centerName(row.guestCenterId)}';
  }

  List<SharingAgreementData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        _titleOf(r),
        _centerName(r.hostCenterId),
        _centerName(r.guestCenterId),
        _resourceName(r),
        _agreementStatusFa(r.status),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    if (!ref.read(canManageResourceSharingProvider)) return;
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد قرارداد اشتراک',
      subtitle: 'مرکز مهمان، منبع و بازه اعتبار را مشخص کنید',
      icon: Icons.handshake_outlined,
      width: 640,
      height: 680,
      body: _CreateAgreementBody(
        centers: _centers,
        services: _services,
        hostCenterId: _scopeOrNull()?.$1 ?? -1,
      ),
    );
    if (ok == true) await _load(soft: true);
  }

  Future<void> _activate(SharingAgreementData row) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: ResourceSharingStrings.activate,
      subtitle: 'قرارداد «${_titleOf(row)}» فعال شود؟',
      icon: Icons.play_circle_outline,
      width: 480,
      height: 280,
      body: Text(
        'پس از فعال‌سازی، مرکز مهمان می‌تواند از ظرفیت اشتراکی استفاده کند.',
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
          label: ResourceSharingStrings.activate,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(resourceSharingRepositoryProvider).activateAgreement(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد فعال شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'فعال‌سازی ناموفق بود');
    }
  }

  Future<void> _review(SharingAgreementData row) async {
    await showAdminDialog<void>(
      context,
      title: 'بررسی قرارداد',
      subtitle: _titleOf(row),
      icon: Icons.description_outlined,
      width: 560,
      height: 420,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('میزبان: ${_centerName(row.hostCenterId)}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text('مهمان: ${_centerName(row.guestCenterId)}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text('منبع: ${_resourceName(row)}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text(
            'ظرفیت: ${CommerceFormat.qty(row.remainingUnits)} / ${CommerceFormat.qty(row.capacityUnits)}',
            style: adminCellStyle(),
          ),
          const SizedBox(height: 6),
          Text(
            'بازه: ${_agreementJalali(row.validFrom)} → ${_agreementJalali(row.validTo)}',
            style: adminCellStyle(),
          ),
          const SizedBox(height: 6),
          Text(
            'نرخ تسویه: ${CommerceFormat.money(num.tryParse(row.settlementRate) ?? 0)}',
            style: adminCellStyle(),
          ),
          const SizedBox(height: 10),
          _AgreementStatusPill(status: row.status),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        if (!row.isActive && ref.read(canManageResourceSharingProvider)) ...[
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: ValueNotifier(false),
            label: ResourceSharingStrings.activate,
            icon: Icons.check_rounded,
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              _activate(row);
            },
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canUse = ref.watch(canUseResourceSharingProvider);
    final canManage = ref.watch(canManageResourceSharingProvider);
    if (!canUse && !canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز اشتراک منابع را ندارید.')),
      );
    }

    final active = _rows.where((r) => r.isActive).length;
    final draft = _rows.where((r) => r.status == 'draft').length;
    final remaining = _rows.fold<int>(0, (sum, r) => sum + r.remainingUnits);

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل قراردادها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.handshake_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پیش‌نویس',
          value: CommerceFormat.qty(draft),
          icon: Icons.edit_note_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'ظرفیت باقی‌مانده',
          value: CommerceFormat.qty(remaining),
          icon: Icons.inventory_2_outlined,
          tone: KpiTone.purple,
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
                ('draft', 'پیش‌نویس'),
                ('active', 'فعال'),
                ('expired', 'منقضی'),
                ('cancelled', 'لغو شده'),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی عنوان، مرکز یا منبع…',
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
          if (canManage)
            AdminButton(
              label: 'قرارداد جدید',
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
      child: _table(canManage),
    );
  }

  Widget _table(bool canManage) {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? ResourceSharingStrings.emptySubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('عنوان', flex: 2),
        AdminColumn('مهمان', flex: 2),
        AdminColumn('منبع', flex: 2),
        AdminColumn('ظرفیت', flex: 2),
        AdminColumn('بازه', flex: 2),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('عنوان', _titleOf(r)),
              AdminMobileField('مهمان', _centerName(r.guestCenterId)),
              AdminMobileField('منبع', _resourceName(r)),
              AdminMobileField(
                'ظرفیت',
                '${CommerceFormat.qty(r.remainingUnits)} / ${CommerceFormat.qty(r.capacityUnits)}',
              ),
              AdminMobileField(
                'بازه',
                '${_agreementJalali(r.validFrom)} → ${_agreementJalali(r.validTo)}',
              ),
              AdminMobileField('وضعیت', _AgreementStatusPill(status: r.status)),
            ],
            cells: [
              Text(_titleOf(r), style: adminCellStyle(bold: true)),
              Text(_centerName(r.guestCenterId), style: adminCellStyle()),
              Text(_resourceName(r), style: adminCellStyle()),
              Text(
                '${CommerceFormat.qty(r.remainingUnits)} / ${CommerceFormat.qty(r.capacityUnits)}',
                style: adminCellStyle(),
              ),
              Text(
                '${_agreementJalali(r.validFrom)} → ${_agreementJalali(r.validTo)}',
                style: adminCellStyle(),
              ),
              _AgreementStatusPill(status: r.status),
              Wrap(
                spacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  AdminRowActionIcon(
                    icon: Icons.visibility_outlined,
                    tooltip: 'بررسی',
                    onTap: () => _review(r),
                  ),
                  if (!r.isActive && canManage)
                    AdminRowActionIcon(
                      icon: Icons.play_circle_outline,
                      tooltip: ResourceSharingStrings.activate,
                      onTap: () => _activate(r),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

class _CreateAgreementBody extends ConsumerStatefulWidget {
  const _CreateAgreementBody({
    required this.centers,
    required this.services,
    required this.hostCenterId,
  });

  final List<CenterModel> centers;
  final List<ServiceData> services;
  final int hostCenterId;

  @override
  ConsumerState<_CreateAgreementBody> createState() =>
      _CreateAgreementBodyState();
}

class _CreateAgreementBodyState extends ConsumerState<_CreateAgreementBody> {
  final _busy = ValueNotifier(false);
  final _titleCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController(text: '10');
  final _rateCtrl = TextEditingController(text: '0');
  List<TaxonomyOption> _guest = const [];
  List<TaxonomyOption> _resource = const [];
  DateTime? _from;
  DateTime? _to;
  bool _activate = false;
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    _titleCtrl.dispose();
    _capacityCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _guestOpts => [
        for (final c in widget.centers)
          if (c.id != widget.hostCenterId)
            TaxonomyOption(
              value: c.id,
              label: c.name.isEmpty ? 'مرکز' : c.name,
            ),
      ];

  List<TaxonomyOption> get _resourceOpts => [
        for (final s in widget.services)
          if (s.isActive)
            TaxonomyOption(
              value: s.id,
              label: s.name.isEmpty ? 'منبع' : s.name,
            ),
      ];

  Future<void> _pick({required bool from}) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: (from ? _from : _to) ?? DateTime.now(),
        includeTime: false,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final guestId =
        _guest.isEmpty ? null : int.tryParse('${_guest.first.value}');
    final resourceId =
        _resource.isEmpty ? null : int.tryParse('${_resource.first.value}');
    final capacity = int.tryParse(_capacityCtrl.text.trim());
    final rate = num.tryParse(_rateCtrl.text.trim());
    if (guestId == null || capacity == null || _from == null || _to == null) {
      setState(() => _error = 'مرکز مهمان، ظرفیت و بازه اعتبار لازم است');
      return;
    }
    if (!_to!.isAfter(_from!)) {
      setState(() => _error = 'پایان اعتبار باید بعد از شروع باشد');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      CenterModel? guest;
      for (final c in widget.centers) {
        if (c.id == guestId) {
          guest = c;
          break;
        }
      }
      final body = <String, dynamic>{
        'guest_center_id': guestId,
        'guest_region_id': guest?.regionId ?? center.regionId,
        'capacity_units': capacity,
        'valid_from':
            '${_from!.year.toString().padLeft(4, '0')}-${_from!.month.toString().padLeft(2, '0')}-${_from!.day.toString().padLeft(2, '0')}',
        'valid_to':
            '${_to!.year.toString().padLeft(4, '0')}-${_to!.month.toString().padLeft(2, '0')}-${_to!.day.toString().padLeft(2, '0')}',
        'settlement_rate': (rate ?? 0).round(),
        'activate': _activate,
      };
      if (resourceId != null) {
        body['resource_id'] = resourceId;
      }
      final title = _titleCtrl.text.trim();
      if (title.isNotEmpty) {
        body['title'] = title;
      }
      await ref.read(resourceSharingRepositoryProvider).createAgreement(
            centerId: center.centerId,
            regionId: center.regionId,
            body: body,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد ثبت شد');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () => _error = msg.isNotEmpty ? msg : 'ایجاد قرارداد ناموفق بود',
      );
    }
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: true),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: context.outlineVariant),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined,
                    size: 20, color: context.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value == null ? 'انتخاب تاریخ' : CommerceFormat.date(value),
                    style: adminCellStyle(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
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
                KitTextField(
                  controller: _titleCtrl,
                  label: 'عنوان قرارداد',
                  icon: Icons.handshake_outlined,
                  hint: 'اختیاری',
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مرکز مهمان',
                  hint: 'جستجو و انتخاب مرکز',
                  searchHint: 'نام مرکز…',
                  multiple: false,
                  required: true,
                  icon: Icons.apartment_outlined,
                  staticOptions: _guestOpts,
                  selected: _guest,
                  onChanged: (v) => setState(() => _guest = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'منبع / خدمت',
                  hint: 'اختیاری — منبع مشخص',
                  searchHint: 'نام منبع…',
                  multiple: false,
                  icon: Icons.inventory_2_outlined,
                  staticOptions: _resourceOpts,
                  selected: _resource,
                  onChanged: (v) => setState(() => _resource = v),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: KitTextField(
                        controller: _capacityCtrl,
                        label: 'ظرفیت (واحد)',
                        icon: Icons.inventory_2_outlined,
                        required: true,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: KitTextField(
                        controller: _rateCtrl,
                        label: 'نرخ تسویه',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _dateField('از تاریخ', _from, () => _pick(from: true)),
                const SizedBox(height: 14),
                _dateField('تا تاریخ', _to, () => _pick(from: false)),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('فعال‌سازی پس از ثبت'),
                  value: _activate,
                  onChanged: (v) => setState(() => _activate = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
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
              label: 'ثبت قرارداد',
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
