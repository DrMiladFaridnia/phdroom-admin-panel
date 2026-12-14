// lib/app/pages/customer/subscription_admin/region_entitlements_view.dart
//
// «دسترسی منطقه» — کنترل‌های سه‌گانهٔ سطح منطقه که بک‌اند فاز ۴ ساخت:
//   ۱) وتوی ماژول‌ها: منطقه چه چیزهایی خریده و مرکز می‌تواند بالا بیاورد
//   ۲) استخر سهمیه: خرید منطقه + تخصیص آن به مراکز (Σ تخصیص ≤ خرید)
//   ۳) فضای هر مرکز در برابر سقف اشتراکش
// داده فقط از endpointهای واقعی api/v1/subscriptions/regions|centers می‌آید.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/app/models/commerce/region_entitlement_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/region_entitlement_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';

const int _bytesPerGb = 1024 * 1024 * 1024;

class RegionEntitlementsView extends StatefulWidget {
  const RegionEntitlementsView({super.key});

  @override
  State<RegionEntitlementsView> createState() => _RegionEntitlementsViewState();
}

class _RegionEntitlementsViewState extends State<RegionEntitlementsView>
    with SingleTickerProviderStateMixin {
  final SubscriptionAdminService _service = SubscriptionAdminService();
  final CloudService _cloud = CloudService();
  late final TabController _tabs;

  List<RegionModel> _regions = const [];
  List<CenterModel> _centers = const [];
  int? _regionId;

  RegionModulesBundle? _modules;
  List<RegionPoolModel> _pools = const [];
  final Map<int, CenterStorageModel> _storage = {};
  final Set<int> _storageBusy = {};
  final Map<int, String> _storageError = {};

  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)..addListener(_onTabChanged);
    _loadRegions();
  }

  @override
  void dispose() {
    _tabs
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabs.indexIsChanging) return;
    setState(() {});
    if (_tabs.index == 2 && _storage.isEmpty) _loadStorage();
  }

  int? get _region => _regionId;

  // ============================================================
  // 🔄 لود
  // ============================================================

  Future<void> _loadRegions() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final res = await _cloud.getRegions();
    if (!mounted) return;
    if (res['success'] != true) {
      setState(() {
        _loading = false;
        _error = '${res['error'] ?? 'دریافت موسسه‌ها ناموفق بود.'}';
      });
      return;
    }
    final rows = (res['results'] as List<RegionModel>?) ?? const [];
    final keep = rows.any((r) => r.id == _regionId);
    setState(() {
      _regions = rows;
      if (rows.isNotEmpty && !keep) _regionId = rows.first.id;
      if (rows.isEmpty) _regionId = null;
      _loading = false;
    });
    await _loadRegion();
  }

  Future<void> _loadRegion() async {
    final rid = _region;
    if (rid == null) {
      setState(() {
        _modules = null;
        _pools = const [];
        _centers = const [];
        _storage.clear();
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final bundle = await _service.listRegionModules(rid);
      final pools = await _service.listRegionPools(rid);
      final centers = await _centersOf(rid);
      if (!mounted) return;
      setState(() {
        _modules = bundle;
        _pools = pools;
        _centers = centers;
        _storage.clear();
        _storageError.clear();
        _loading = false;
      });
      _loadStorage();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<List<CenterModel>> _centersOf(int rid) async {
    final res = await _cloud.getRegionCenters(regionId: rid);
    if (res['success'] != true) return const [];
    return (res['results'] as List<CenterModel>?)?.toList() ?? const [];
  }

  /// گزارش فضا تک‌مرکزی است؛ برای فهرست، یکی‌یکی خوانده می‌شود تا ردیف
  /// ناموفق بقیه را نشکند.
  Future<void> _loadStorage({List<CenterModel>? targets}) async {
    final list = targets ?? _centers;
    if (list.isEmpty) return;
    setState(() => _storageBusy.addAll(list.map((c) => c.id)));
    for (final c in list) {
      try {
        final model = await _service.centerStorage(c.id);
        if (!mounted) return;
        setState(() {
          _storage[c.id] = model;
          _storageError.remove(c.id);
          _storageBusy.remove(c.id);
        });
      } on CommerceApiException catch (e) {
        if (!mounted) return;
        setState(() {
          _storageError[c.id] = e.message;
          _storageBusy.remove(c.id);
        });
      }
    }
  }

  // ============================================================
  // ✍️ عملیات
  // ============================================================

  Future<void> _toggleModule(RegionModuleModel m) async {
    final rid = _region;
    if (rid == null) return;
    final turnOn = !m.usable;
    try {
      // انقضای موجود دست‌نخورده می‌ماند؛ endpoint هر بار کل سطر را می‌نویسد.
      await _service.setRegionModule(
        rid,
        module: m.moduleId,
        isActive: turnOn,
        expireDate: m.expireDate,
      );
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(
        context,
        turnOn ? 'ماژول برای موسسه خریداری شد.' : 'خرید موسسه بسته شد.',
      );
      await _loadRegion();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _editExpiry(RegionModuleModel m) async {
    final result = await showRegionModuleExpiryDialog(context, module: m);
    final rid = _region;
    if (result == null || !result.changed || rid == null) return;
    try {
      await _service.setRegionModule(
        rid,
        module: m.moduleId,
        isActive: m.isPurchased,
        expireDate: result.date,
      );
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(context, 'تاریخ انقضا ثبت شد.');
      await _loadRegion();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _showPool(RegionPoolModel pool) async {
    await showRegionPoolDetailsDialog(
      context,
      pool: pool,
      centers: _centers,
      onChanged: _loadRegion,
    );
  }

  Future<void> _allocate(RegionPoolModel pool) async {
    final ok = await showRegionAllocationDialog(
      context,
      pool: pool,
      centers: _centers,
    );
    if (ok == true) await _loadRegion();
  }

  // ============================================================
  // 🧱 صفحه
  // ============================================================

  List<AdminKpiData>? _kpis() {
    final bundle = _modules;
    if (bundle == null) return null;
    final allocated = _pools.fold<double>(0, (s, p) => s + p.allocated);
    return [
      AdminKpiData(
        label: 'ماژول‌های فعال موسسه',
        value: CommerceFormat.qty(bundle.purchasedCount),
        icon: Icons.apps_rounded,
        note: 'از ${CommerceFormat.qty(bundle.modules.length)} ماژول',
      ),
      AdminKpiData(
        label: 'خرید منقضی‌شده',
        value: CommerceFormat.qty(bundle.expiredCount),
        icon: Icons.event_busy_outlined,
        tone: KpiTone.red,
      ),
      AdminKpiData(
        label: 'استخرهای سهمیه',
        value: CommerceFormat.qty(_pools.length),
        icon: Icons.water_drop_outlined,
        tone: KpiTone.purple,
        note: 'تخصیص‌یافته: ${CommerceFormat.qty(allocated)}',
      ),
      AdminKpiData(
        label: 'مراکز موسسه',
        value: CommerceFormat.qty(_centers.length),
        icon: Icons.apartment_outlined,
        tone: KpiTone.teal,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _modules;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _region == null ? _loadRegions : _loadRegion,
      empty: !_loading && _error.isEmpty && _region == null,
      emptyTitle: 'موسسه‌ای برای نمایش وجود ندارد',
      emptySubtitle: 'ابتدا موسسه‌ای در سیستم تعریف کنید',
      kpis: _kpis(),
      // تب‌ها در اسلات filter می‌مانند تا در حالت خالی هم قابل تغییر باشند
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            children: [
              SizedBox(
                width: 260,
                child: AdminDropdown<int>(
                  value: _regionId,
                  items: [for (final r in _regions) (r.id, r.name)],
                  onChanged: (v) {
                    setState(() => _regionId = v);
                    _loadRegion();
                  },
                ),
              ),
              AdminButton(
                label: 'نوسازی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _region == null ? _loadRegions : _loadRegion,
              ),
              if (bundle != null && bundle.regionName.isNotEmpty)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: Text(
                      'موسسهٔ انتخابی: ${bundle.regionName}',
                      overflow: TextOverflow.ellipsis,
                      style: adminSoftCellStyle(),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: AdminTokens.box(),
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              labelColor: AdminTokens.blue,
              unselectedLabelColor: AdminTokens.muted,
              indicatorColor: AdminTokens.blue,
              indicatorWeight: 2.6,
              labelStyle: AdminText.ts(
                AdminText.field,
                FontWeight.w700,
                AdminTokens.ink,
              ),
              unselectedLabelStyle: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                AdminTokens.ink,
              ),
              tabs: const [
                Tab(height: 46, child: Text('ماژول‌های موسسه')),
                Tab(height: 46, child: Text('استخر سهمیه')),
                Tab(height: 46, child: Text('فضای مراکز')),
              ],
            ),
          ),
        ],
      ),
      child: TabBarView(
        controller: _tabs,
        children: [_modulesTab(), _poolsTab(), _storageTab()],
      ),
    );
  }

  // ------------------------------------------------------------
  // تب ۱ — وتوی ماژول‌ها
  // ------------------------------------------------------------

  Widget _modulesTab() {
    final rows = _modules?.modules ?? const <RegionModuleModel>[];
    if (rows.isEmpty) {
      return const Center(
        child: AdminEmptyState(
        title: 'ماژول فعالی نمایش داده نمی‌شود',
          subtitle: 'ماژول‌ها را از بخش ابری تعریف کنید',
        ),
      );
    }
    return AdminTableBox(
      minRowWidth: 1020,
      columns: const [
        AdminColumn('ماژول', flex: 3),
        AdminColumn('کد', flex: 2),
        AdminColumn('نوع', flex: 1),
        AdminColumn(
          'خرید موسسه',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn('انقضا', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final m in rows)
          AdminRowData(
            onTap: () => _editExpiry(m),
            // برای کارت موبایل: لیبلِ «ویرایش انقضا» باعث می‌شود پیِلِ
            // ویرایش بنشیند و پیِلِ گمراه‌کنندهٔ «مشاهده» حذف شود.
            actions: [
              AdminRowAction(
                label: m.usable ? 'بستن خرید موسسه' : 'خرید ماژول',
                icon: m.usable
                    ? IconsaxPlusLinear.lock
                    : IconsaxPlusLinear.security_safe,
                onTap: () => _toggleModule(m),
              ),
              AdminRowAction(
                label: 'ویرایش انقضا',
                icon: IconsaxPlusLinear.calendar,
                onTap: () => _editExpiry(m),
              ),
            ],
            mobile: [
              AdminMobileField('ماژول', m.name),
              // بج در فیلدِ دوم → سرِ کارت؛ نوع و انقضا سطرهای سر، کد در نوار.
              AdminMobileField('خرید موسسه', _moduleBadge(m)),
              AdminMobileField(
                'نوع',
                m.moduleType.isEmpty ? '—' : m.moduleType,
              ),
              AdminMobileField('انقضا', _expiryText(m)),
              AdminMobileField(
                'کد',
                AdminLtrText(m.codeName, style: adminCellStyle()),
              ),
            ],
            cells: [
              Text(
                m.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
              AdminLtrText(
                m.codeName,
                style: adminCellStyle(color: AdminTokens.blue, bold: true),
              ),
              Text(
                m.moduleType.isEmpty ? '—' : m.moduleType,
                style: adminCellStyle(),
              ),
              _moduleBadge(m),
              Text(_expiryText(m), style: adminCellStyle()),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminRowActionIcon(
                    icon: m.usable
                        ? IconsaxPlusLinear.lock
                        : IconsaxPlusLinear.security_safe,
                    tooltip: m.usable
                        ? 'بستن خرید موسسهٔ این ماژول'
                        : 'خرید ماژول برای موسسه',
                    onTap: () => _toggleModule(m),
                  ),
                  const SizedBox(width: 5),
                  AdminRowActionIcon(
                    icon: IconsaxPlusLinear.calendar,
                    tooltip: 'تاریخ انقضا',
                    onTap: () => _editExpiry(m),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _moduleBadge(RegionModuleModel m) {
    if (m.isExpired) {
      return const SaBadge(
        label: 'منقضی',
        color: AdminTokens.red,
        bg: AdminTokens.redPale,
      );
    }
    if (m.isPurchased) {
      return const SaBadge(
        label: 'خریداری‌شده',
        color: AdminTokens.green,
        bg: AdminTokens.greenPale,
      );
    }
    return const SaBadge(
      label: 'خریداری‌نشده',
      color: AdminTokens.muted,
      bg: AdminTokens.bluePale,
    );
  }

  String _expiryText(RegionModuleModel m) {
    final d = m.expireDate;
    if (d == null) return m.isPurchased ? 'بدون انقضا' : '—';
    return CommerceFormat.date(d);
  }

  // ------------------------------------------------------------
  // تب ۲ — استخر سهمیه
  // ------------------------------------------------------------

  Widget _poolsTab() {
    if (_pools.isEmpty) {
      return const Center(
        child: AdminEmptyState(
        title: 'موسسه هنوز استخر سهمیه‌ای ندارد',
          subtitle:
              'استخر وقتی ساخته می‌شود که اشتراک موسسه یک قابلیت '
              'سهمیه‌دار بفروشد',
        ),
      );
    }
    return AdminTableBox(
      minRowWidth: 1080,
      columns: const [
        AdminColumn('قابلیت', flex: 4),
        AdminColumn(
          'خرید موسسه',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn(
          'تخصیص‌یافته',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn(
          'تخصیص‌نیافته',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn(
          'مراکز سهمیه‌دار',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final p in _pools)
          AdminRowData(
            onTap: () => _showPool(p),
            mobile: [
              AdminMobileField(
                'قابلیت',
                AdminLtrText(p.feature, style: adminCellStyle()),
              ),
              AdminMobileField('خرید موسسه', _purchasedText(p)),
              AdminMobileField('تخصیص‌یافته', CommerceFormat.qty(p.allocated)),
              AdminMobileField('تخصیص‌نیافته', _unallocatedText(p)),
            ],
            cells: [
              AdminLtrText(
                p.feature,
                style: adminCellStyle(color: AdminTokens.blue, bold: true),
              ),
              Text(_purchasedText(p), style: adminCellStyle()),
              Text(CommerceFormat.qty(p.allocated), style: adminCellStyle()),
              Text(
                _unallocatedText(p),
                style: adminCellStyle(
                  color: p.unlimited
                      ? AdminTokens.muted
                      : (p.unallocated ?? 0) > 0
                      ? AdminTokens.green
                      : AdminTokens.red,
                  bold: true,
                ),
              ),
              Text(
                CommerceFormat.qty(p.centers.length),
                style: adminCellStyle(),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminRowActionIcon(
                    icon: IconsaxPlusLinear.eye,
                    tooltip: 'جزئیات استخر',
                    onTap: () => _showPool(p),
                  ),
                  const SizedBox(width: 5),
                  AdminRowActionIcon(
                    icon: IconsaxPlusLinear.tick_circle,
                    tooltip: 'تخصیص به مرکز',
                    onTap: () => _allocate(p),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  String _purchasedText(RegionPoolModel p) =>
      p.unlimited ? 'نامحدود' : CommerceFormat.qty(p.purchased);

  String _unallocatedText(RegionPoolModel p) =>
      p.unlimited ? '∞' : CommerceFormat.qty(p.unallocated);

  // ------------------------------------------------------------
  // تب ۳ — فضای مراکز
  // ------------------------------------------------------------

  Widget _storageTab() {
    if (_centers.isEmpty) {
      return const Center(
        child: AdminEmptyState(
        title: 'این موسسه مرکزی ندارد',
          subtitle: 'برای سنجش فضا، ابتدا مرکزی به موسسه ببندید',
        ),
      );
    }
    return AdminTableBox(
      minRowWidth: 1180,
      columns: const [
        AdminColumn('مرکز', flex: 3),
        AdminColumn('فایل‌ها', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn(
          'داده‌های ثبت‌شده',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn('کل مصرف', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn(
          'سقف اشتراک',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn(
          'باقی‌مانده',
          flex: 2,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [for (final c in _centers) _storageRow(c)],
    );
  }

  AdminRowData _storageRow(CenterModel c) {
    final model = _storage[c.id];
    final busy = _storageBusy.contains(c.id);
    final error = _storageError[c.id];
    return AdminRowData(
      mobile: [
        // همان ستون‌های دسکتاپ: بجِ وضعیت در سر، مصرف/سقف سطرهای سر،
        // فایل/رکورد/باقی‌مانده در نوارِ سه‌ستونه.
        AdminMobileField('مرکز', c.name.isEmpty ? 'مرکز ${c.id}' : c.name),
        AdminMobileField('وضعیت', _storageBadge(model, error)),
        AdminMobileField('کل مصرف', _gbText(model?.usedBytes)),
        AdminMobileField('سقف', model == null ? '—' : _quotaText(model)),
        AdminMobileField('فایل‌ها', _gbText(model?.filesBytes)),
        AdminMobileField('رکوردها', _gbText(model?.recordBytes)),
        AdminMobileField(
          'باقی‌مانده',
          model == null ? '—' : _gbText(model.remainingBytes),
        ),
      ],
      cells: [
        Text(
          c.name.isEmpty ? 'مرکز ${c.id}' : c.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: adminCellStyle(bold: true),
        ),
        Text(_gbText(model?.filesBytes), style: adminCellStyle()),
        Text(_gbText(model?.recordBytes), style: adminCellStyle()),
        Text(_gbText(model?.usedBytes), style: adminCellStyle(bold: true)),
        Text(model == null ? '—' : _quotaText(model), style: adminCellStyle()),
        Text(
          model == null ? '—' : _gbText(model.remainingBytes),
          style: adminCellStyle(),
        ),
        busy
            ? const Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _storageBadge(model, error),
        AdminRowActionIcon(
          icon: IconsaxPlusLinear.refresh,
          tooltip: 'سنجش دوباره',
          onTap: () => _loadStorage(targets: [c]),
        ),
      ],
    );
  }

  Widget _storageBadge(CenterStorageModel? model, String? error) {
    if (error != null) {
      return Text(
        error,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: adminCellStyle(color: AdminTokens.red),
      );
    }
    if (model == null) return Text('—', style: adminCellStyle());
    if (!model.metered) {
      return const SaBadge(
        label: 'بدون سقف',
        color: AdminTokens.muted,
        bg: AdminTokens.bluePale,
      );
    }
    final ratio = model.usedRatio ?? 0;
    if (!model.withinQuota) {
      return const SaBadge(
        label: 'بیش از سقف',
        color: AdminTokens.red,
        bg: AdminTokens.redPale,
      );
    }
    if (ratio >= 0.85) {
      return SaBadge(
        label: 'نزدیک سقف (${_percent(ratio)})',
        color: AdminTokens.orange,
        bg: AdminTokens.orangePale,
      );
    }
    return SaBadge(
      label: 'در سقف (${_percent(ratio)})',
      color: AdminTokens.green,
      bg: AdminTokens.greenPale,
    );
  }

  String _quotaText(CenterStorageModel model) {
    final quota = model.quotaBytes;
    return quota == null ? 'کنترل نمی‌شود' : _gbText(quota);
  }

  String _gbText(int? bytes) => bytes == null
      ? '—'
      : '${NumberHelper.toPersian((bytes / _bytesPerGb).toStringAsFixed(1))} گیگ';

  String _percent(double ratio) =>
      '${NumberHelper.toPersian((ratio * 100).round())}٪';
}
