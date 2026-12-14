// lib/app/pages/customer/shop_admin/discounts_admin_view.dart
//
// «مدیریت تخفیف‌ها» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// Create/Edit با دیالوگ مشترک؛ جزئیات Drawer؛ تکرار با prefill (endpoint
// duplicate ندارد)؛ غیرفعال‌سازی confirm. صفحهٔ جدا برای کوپن نیست (§27).

import 'dart:async';

import 'package:billing/billing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/billing_host.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/discounts_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/billing_payment_rules_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_issuance.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_targeting.dart';

String _billingScopeLabel(DiscountCodeInfo d) {
  switch (d.scopeType) {
    case 'any':
      return 'همه';
    case 'client_plan':
      return d.scopeIds.isEmpty
          ? 'همه پلن‌های مراجع'
          : 'پلن مراجع (${d.scopeIds.length})';
    case 'service':
      if (d.scopeIds.isNotEmpty) return 'خدمت (${d.scopeIds.length})';
      if (d.scopeRef.isEmpty) return 'همه خدمات';
      return 'خدمت:${d.scopeRef}';
    case 'package':
      return d.scopeRef.isEmpty ? 'بسته' : 'بسته:${d.scopeRef}';
    default:
      return d.scopeRef.isEmpty ? d.scopeType : '${d.scopeType}:${d.scopeRef}';
  }
}

enum DiscountStatus { active, inactive, expired }

class _Discount {
  const _Discount({
    required this.index,
    required this.title,
    required this.code,
    required this.percent,
    required this.value,
    required this.target,
    required this.limit,
    required this.start,
    required this.end,
    required this.auto,
    required this.combinable,
    required this.status,
    this.id = 0,
    this.isBilling = false,
  });

  final int index;
  final String title;
  final String code;
  final bool percent;
  final String value;
  final String target;
  final String limit;
  final String start;
  final String end;
  final bool auto;
  final bool combinable;
  final DiscountStatus status;
  final int id;
  final bool isBilling;

  factory _Discount.fromApi(
    api.DiscountModel d,
    int index,
    api.TargetKindsModel kinds,
  ) => _Discount(
    index: index,
    title: d.title,
    code: d.code.isEmpty ? (d.isAutomatic ? 'خودکار' : '—') : d.code,
    percent: d.discountType == 'PERCENT',
    value: d.discountType == 'PERCENT'
        ? '${CommerceFormat.qty(d.value)}٪'
        : CommerceFormat.money(d.value.toInt(), withUnit: false),
    target: describeTarget(d, kinds),
    limit: d.usageLimit == null ? '∞' : CommerceFormat.qty(d.usageLimit),
    start: CommerceFormat.date(d.startsAt),
    end: CommerceFormat.date(d.endsAt),
    auto: d.isAutomatic,
    combinable: d.isStackable,
    // باگ ۴۶ — منقضی‌شده را فقط به‌خاطر is_active «فعال» نشان نده
    status: () {
      if (!d.isActive) return DiscountStatus.inactive;
      final ends = d.endsAt;
      if (ends != null && ends.isBefore(DateTime.now())) {
        return DiscountStatus.expired;
      }
      return DiscountStatus.active;
    }(),
    id: d.id,
  );

  factory _Discount.fromBilling(DiscountCodeInfo d, int index) => _Discount(
        index: index,
        title: 'کد تننت · ${d.code}',
        code: d.code,
        percent: d.kind == 'percent',
        value: d.kind == 'percent'
            ? '${d.value}٪'
            : CommerceFormat.money(int.tryParse(d.value) ?? 0, withUnit: false),
        target: _billingScopeLabel(d),
        limit: d.maxUses == null
            ? '∞'
            : '${d.usedCount}/${CommerceFormat.qty(d.maxUses)}',
        start: '—',
        end: '—',
        auto: false,
        combinable: false,
        status: d.isActive ? DiscountStatus.active : DiscountStatus.inactive,
        id: d.id,
        isBilling: true,
      );
}

class DiscountsAdminView extends ConsumerStatefulWidget {
  const DiscountsAdminView({super.key});

  @override
  ConsumerState<DiscountsAdminView> createState() => _DiscountsAdminViewState();
}

class _DiscountsAdminViewState extends ConsumerState<DiscountsAdminView> {
  List<_Discount> _discounts = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  List<api.DiscountModel> _raw = const [];
  List<DiscountCodeInfo> _billingRaw = const [];
  api.TargetKindsModel _kinds = api.TargetKindsModel.empty;

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _fStatus = 'همه';
  String _fKind = 'همه';
  static const _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _load();
    _loadKinds();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _syncBillingScope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    syncBillingTenantFromCenter(
      centerId: center.centerId,
      regionId: center.regionId,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      _syncBillingScope();
      final res = await DiscountsAdminService().listDiscounts(page: _page);
      List<DiscountCodeInfo> billing = const [];
      try {
        billing = await ref.read(discountRepositoryProvider).listCodes();
      } catch (_) {
        // صفحه commerce را نشکن؛ کدهای تننت اختیاری‌اند.
      }
      if (!mounted) return;
      setState(() {
        _raw = res.results;
        _billingRaw = billing;
        _rebuild();
        _pages = res.totalPages;
        _total = res.count + billing.length;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// واژگان هدف از رجیستری بک‌اند می‌آید؛ نبودش جدول را نمی‌شکند.
  Future<void> _loadKinds() async {
    try {
      final kinds = await DiscountsAdminService().targetKinds();
      if (!mounted) return;
      setState(() {
        _kinds = kinds;
        _rebuild();
      });
    } on CommerceApiException {
      // هدف‌ها با کد خام نمایش داده می‌شوند.
    }
  }

  void _rebuild() {
    final commerce = [
      for (var i = 0; i < _raw.length; i++)
        _Discount.fromApi(_raw[i], i + 1, _kinds),
    ];
    final billing = [
      for (var i = 0; i < _billingRaw.length; i++)
        _Discount.fromBilling(_billingRaw[i], commerce.length + i + 1),
    ];
    _discounts = [...commerce, ...billing];
  }

  // بک‌اند admin/discounts فقط page می‌گیرد → فیلتر روی همین صفحه.
  List<_Discount> get _rows {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _discounts.where((d) {
      if (_fStatus == 'فعال' && d.status != DiscountStatus.active) {
        return false;
      }
      if (_fStatus == 'غیرفعال' &&
          d.status != DiscountStatus.inactive &&
          d.status != DiscountStatus.expired) {
        return false;
      }
      if (_fKind == 'کوپن' && d.auto) return false;
      if (_fKind == 'خودکار' && !d.auto) return false;
      if (q.isNotEmpty &&
          !d.title.toLowerCase().contains(q) &&
          !d.code.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() {}));
  }

  api.DiscountModel? _rawOf(_Discount d) {
    for (final x in _raw) {
      if (x.id == d.id) return x;
    }
    return null;
  }

  Future<void> _createOrEdit([api.DiscountModel? existing]) async {
    final ok = await showDiscountFormDialog(context, existing: existing);
    if (ok == true) await _load();
  }

  Future<void> _createOrEditBilling([DiscountCodeInfo? existing]) async {
    _syncBillingScope();
    final ok = await showBillingDiscountFormDialog(context, existing: existing);
    if (ok == true) await _load();
  }

  DiscountCodeInfo? _billingOf(_Discount d) {
    for (final x in _billingRaw) {
      if (x.id == d.id) return x;
    }
    return null;
  }

  Future<void> _duplicate(_Discount d) async {
    if (d.isBilling) return;
    final raw = _rawOf(d);
    if (raw == null) return;
    final ok = await showDiscountFormDialog(
      context,
      existing: raw,
      duplicate: true,
    );
    if (ok == true) await _load();
  }

  Future<void> _viewDetails(_Discount d) async {
    if (d.isBilling) {
      await _createOrEditBilling(_billingOf(d));
      return;
    }
    final raw = _rawOf(d);
    if (raw != null) await showDiscountDetailsDialog(context, raw);
  }

  /// صدور انبوه فقط روی کوپن (دارای کد) معنا دارد (§10.13).
  Future<void> _issueCoupons(_Discount d) async {
    if (d.isBilling) return;
    final raw = _rawOf(d);
    if (raw == null) return;
    await showCouponBatchDialog(context, discount: raw);
  }

  Future<void> _usages(_Discount d) async {
    if (d.isBilling) return;
    final raw = _rawOf(d);
    if (raw == null) return;
    await showDiscountUsagesDialog(context, raw);
  }

  Future<void> _deactivate(_Discount d) async {
    final r = await showAdminConfirm(
      context,
      title: d.isBilling ? 'حذف کد تننت' : 'غیرفعال کردن تخفیف',
      message: d.isBilling
          ? 'کد «${d.code}» حذف نرم شود؟'
          : 'تخفیف «${d.title}» غیرفعال شود؟ (حذف فیزیکی انجام نمی‌شود)',
      confirmLabel: d.isBilling ? 'حذف' : 'غیرفعال کن',
      danger: true,
      icon: Icons.power_settings_new_rounded,
    );
    if (!r.confirmed) return;
    try {
      if (d.isBilling) {
        _syncBillingScope();
        await ref.read(discountRepositoryProvider).deleteCode(d.id);
      } else {
        await DiscountsAdminService().deactivate(d.id);
      }
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'همه';
      _fKind = 'همه';
      _page = 1;
    });
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'تخفیفی یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل تخفیف‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.confirmation_number_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(
            _discounts.where((d) => d.status == DiscountStatus.active).length, // منقضی جداست (باگ ۴۶)
          ),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'کوپن',
          value: CommerceFormat.qty(_discounts.where((d) => !d.auto).length),
          icon: Icons.local_offer_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'خودکار',
          value: CommerceFormat.qty(_discounts.where((d) => d.auto).length),
          icon: Icons.bolt_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('غیرفعال', 'غیرفعال'),
              ],
              onChanged: (v) => setState(() => _fStatus = v ?? 'همه'),
            ),
          );
          final kind = SizedBox(
            width: 130,
            child: AdminDropdown<String>(
              value: _fKind,
              items: const [
                ('همه', 'همه انواع'),
                ('کوپن', 'کوپن'),
                ('خودکار', 'خودکار'),
              ],
              onChanged: (v) => setState(() => _fKind = v ?? 'همه'),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان یا کد تخفیف...',
            onChanged: _onSearchChanged,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final create = AdminButton(
            label: 'ایجاد تخفیف',
            onPressed: () => _createOrEdit(),
          );
          final createBilling = AdminButton(
            label: 'کد تننت',
            icon: Icons.add_card_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => _createOrEditBilling(),
          );
          final batches = AdminButton(
            label: 'رشته‌های صدور',
            icon: Icons.campaign_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => showCouponBatchesDialog(context),
          );
          final personCoupons = AdminButton(
            label: 'کوپن‌های یک نفر',
            icon: Icons.person_search_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => showPersonCouponsDialog(context),
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [
                    status,
                    kind,
                    search,
                    clear,
                    personCoupons,
                    batches,
                    createBilling,
                    create,
                  ]
                : [
                    status,
                    kind,
                    Expanded(child: search),
                    clear,
                    personCoupons,
                    batches,
                    createBilling,
                    create,
                  ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1480,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('عنوان تخفیف', flex: 3),
          AdminColumn('کد', flex: 2),
          AdminColumn('نوع', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn(
            'مقدار',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn(
            'سقف استفاده',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn(
            'عملیات',
            flex: 4,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final d in _rows)
            AdminRowData(
              onTap: () => _viewDetails(d),
              mobile: [
                AdminMobileField('عنوان', d.title),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: switch (d.status) {
                      DiscountStatus.active => 'ACTIVE',
                      DiscountStatus.expired => 'EXPIRED',
                      DiscountStatus.inactive => 'INACTIVE',
                    },
                  ),
                ),
                AdminMobileField(
                  'کد',
                  AdminLtrText(d.code, style: adminCellStyle()),
                ),
                AdminMobileField('مقدار', d.value),
                AdminMobileField('بازه', '${d.start} تا ${d.end}'),
                AdminMobileField('سقف استفاده', d.limit),
              ],
              cells: [
                Text(
                  d.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                AdminLtrText(
                  d.code,
                  style: adminCellStyle(bold: true, color: context.primary),
                ),
                Text(
                  d.percent ? 'درصدی' : 'مبلغ ثابت',
                  style: adminCellStyle(),
                ),
                Text(d.value, style: adminCellStyle(bold: true)),
                Text(d.limit, style: adminCellStyle()),
                Text(d.start, style: adminCellStyle()),
                Text(d.end, style: adminCellStyle()),
                CommerceStatusBadge(
                  status: switch (d.status) {
                    DiscountStatus.active => 'ACTIVE',
                    DiscountStatus.expired => 'EXPIRED',
                    DiscountStatus.inactive => 'INACTIVE',
                  },
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.eye,
                      tooltip: 'مشاهده',
                      onTap: () => _viewDetails(d),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.edit,
                      tooltip: 'ویرایش',
                      onTap: () => d.isBilling
                          ? _createOrEditBilling(_billingOf(d))
                          : _createOrEdit(_rawOf(d)),
                    ),
                    if (!d.isBilling) ...[
                      const SizedBox(width: 5),
                      AdminRowActionIcon(
                        icon: IconsaxPlusLinear.copy,
                        tooltip: 'تکرار',
                        onTap: () => _duplicate(d),
                      ),
                      const SizedBox(width: 5),
                      if (!d.auto) ...[
                        AdminRowActionIcon(
                          icon: Icons.campaign_outlined,
                          tooltip: 'صدور انبوه کوپن',
                          onTap: () => _issueCoupons(d),
                        ),
                        const SizedBox(width: 5),
                      ],
                      AdminRowActionIcon(
                        icon: Icons.history_rounded,
                        tooltip: 'سابقهٔ مصرف و بازگرداندن',
                        onTap: () => _usages(d),
                      ),
                    ],
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.toggle_off,
                      tooltip: d.isBilling ? 'حذف کد تننت' : 'غیرفعال کردن',
                      isDelete: true,
                      enabled: d.status == DiscountStatus.active,
                      onTap: d.status == DiscountStatus.active
                          ? () => _deactivate(d)
                          : null,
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
