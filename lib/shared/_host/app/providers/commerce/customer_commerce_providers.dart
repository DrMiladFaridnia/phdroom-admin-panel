// lib/app/providers/commerce/customer_commerce_providers.dart
// Providerهای Commerce مشتری (§40): View → Provider → Service → Backend.
// بهینه‌سازی‌شده برای refresh محدود پس از عملیات مالی (§45) و
// ممنوعیت optimistic update برای wallet/subscription/payment (§46).

import 'package:flutter/foundation.dart';

import 'package:collection/collection.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_campaign_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_games_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_discount_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_wallet_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';

class FetchState {
  final bool loading;
  final String error;
  final String errorCode;
  final bool loaded;

  const FetchState({
    this.loading = false,
    this.error = '',
    this.errorCode = '',
    this.loaded = false,
  });

  FetchState copyWith({
    bool? loading,
    String? error,
    String? errorCode,
    bool? loaded,
  }) =>
      FetchState(
        loading: loading ?? this.loading,
        error: error ?? this.error,
        errorCode: errorCode ?? this.errorCode,
        loaded: loaded ?? this.loaded,
      );
}

CommerceFailure _failure(Object e) => CommerceFailure.from(e);

// ============================================================
// اشتراک من — /subscriptions/my + usage + features
// ============================================================
class SubscriptionProvider extends ChangeNotifier {
  SubscriptionProvider({CustomerSubscriptionService? service})
      : _service = service ?? CustomerSubscriptionService();

  /// Test-only factory: inject catalog+usage (+ subscriptions) directly to
  /// verify entitlement gates and the usage-details dialog.
  @visibleForTesting
  SubscriptionProvider.forTest({
    CustomerSubscriptionService? service,
    List<FeatureCatalogItem>? features,
    List<SubscriptionUsageGroupModel>? usageGroups,
    List<SubscriptionModel>? subscriptions,
  })  : _service = service ?? CustomerSubscriptionService(),
        _features = features ?? const [],
        _usageGroups = usageGroups ?? const [],
        _subscriptions = subscriptions ?? const [],
        _state = const FetchState(loaded: true);

  final CustomerSubscriptionService _service;

  FetchState _state = const FetchState();
  List<SubscriptionModel> _subscriptions = const [];
  List<FeatureCatalogItem> _features = const [];
  List<SubscriptionUsageGroupModel> _usageGroups = const [];

  FetchState get state => _state;
  List<SubscriptionModel> get subscriptions => _subscriptions;
  List<FeatureCatalogItem> get features => _features;
  List<SubscriptionUsageGroupModel> get usageGroups => _usageGroups;

  /// اشتراک اصلی فعال (غیر Add-on) — فعال‌ترین/بالاترین rank اولویت با سرور است؛
  /// اینجا فقط اولین نتیجه endpoint که selector بک‌اند مرتب کرده انتخاب می‌شود.
  SubscriptionModel? get primary {
    for (final s in _subscriptions) {
      if (s.parentSubscription == null && s.status.isNotEmpty) return s;
    }
    return _subscriptions.isEmpty ? null : _subscriptions.first;
  }

  List<SubscriptionModel> get addons {
    final primaryId = primary?.id;
    return _subscriptions
        .where((s) => s.id != primaryId && s.parentSubscription != null)
        .toList();
  }

  /// اشتراک‌های فعال به ترتیب اولویت: اشتراک اصلی، بعد افزونه‌هایش.
  /// (/subscriptions/my/ فقط اشتراک‌های مؤثر را برمی‌گرداند.)
  List<SubscriptionModel> get activeSubjects {
    final out = <SubscriptionModel>[];
    final p = primary;
    if (p != null) out.add(p);
    out.addAll(addons);
    return out;
  }

  /// usageهای اشتراک اصلی (feature_key → UsageModel)
  Map<String, UsageModel> get usageByFeature => usageForSubscription(primary?.id);

  /// usageهای یک اشتراک مشخص (اصلی یا افزونه) — از گروه خودش در
  /// GET /subscriptions/my/usage/؛ id نداشتن یا ناشناخته بودن = نقشه خالی.
  Map<String, UsageModel> usageForSubscription([int? subscriptionId]) {
    if (subscriptionId == null) return const {};
    final group = _usageGroups
        .where((g) => g.subscriptionId == subscriptionId)
        .firstOrNull;
    return {
      for (final u in group?.usages ?? const <UsageModel>[]) u.featureKey: u,
    };
  }

  FeatureCatalogItem? feature(String code) =>
      _features.where((f) => f.code == code).firstOrNull;

  /// وضعیت یک کلید `module.feature` در زنجیرهٔ صاحب (متقاضی ← مرکز ← منطقه).
  /// کاتالوگ `/my/features/` خودش زنجیره را تجمیع کرده، پس مرجع اول است؛
  /// usage اشتراک اصلی فقط fallback است برای قابلیتِ بدون رکورد کاتالوگ.
  Entitlement capability(String featureKey) {
    final catalog = feature(featureKey);
    if (catalog != null) return Entitlement.fromCatalog(catalog);
    final u = usageByFeature[featureKey];
    if (u == null) return const Entitlement.notGranted();
    return Entitlement(
      granted: true,
      unlimited: u.isUnlimited,
      remaining: u.isUnlimited ? null : u.remaining?.toDouble(),
    );
  }

  /// snapshot ترکیبی برای دیالوگ جزئیات یک Feature (فیلدهای خام بک‌اند):
  /// granted/bonus/carry_over/used/reserved/remaining/reset date.
  ({UsageModel? usage, FeatureCatalogItem? catalog}) featureSnapshot(
          String featureKey) =>
      (usage: usageByFeature[featureKey], catalog: feature(featureKey));

  int? get smartSearchRemaining {
    final e = capability('matchmaking.smart_search');
    if (!e.granted || e.unlimited) return null; // نامحدود یا بدون رکورد
    return e.remaining?.round();
  }

  Future<void> load({bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.mySubscriptions(),
        _service.myFeatures(),
        _service.myUsage(),
      ]);
      _subscriptions = results[0] as List<SubscriptionModel>;
      _features = results[1] as List<FeatureCatalogItem>;
      _usageGroups = results[2] as List<SubscriptionUsageGroupModel>;
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);

  // ---------------- عملیات (بدون optimistic update) ----------------
  Future<({bool ok, String message, String code})> renew(int subscriptionId) async {
    if (_state.loading) return (ok: false, message: 'لطفاً صبر کنید', code: 'BUSY');
    try {
      await _service.renew(subscriptionId);
      await refresh();
      return (ok: true, message: 'اشتراک شما با موفقیت تمدید شد.', code: '');
    } on CommerceApiException catch (e) {
      return (ok: false, message: _failure(e).message, code: e.code);
    }
  }

  Future<({bool ok, String message, String code})> cancelAutoRenew(
      int subscriptionId, bool immediate) async {
    try {
      await _service.cancel(subscriptionId, immediate: immediate);
      await refresh();
      return (ok: true, message: 'اشتراک لغو شد.', code: '');
    } on CommerceApiException catch (e) {
      return (ok: false, message: _failure(e).message, code: e.code);
    }
  }
}

// ============================================================
// پلن‌ها — /subscriptions/plans (لیست + Addon)
// ============================================================
class PlansProvider extends ChangeNotifier {
  PlansProvider({CustomerSubscriptionService? service})
      : _service = service ?? CustomerSubscriptionService();

  final CustomerSubscriptionService _service;

  FetchState _state = const FetchState();
  List<PlanModel> _plans = const [];
  List<PlanModel> _addonPlans = const [];
  int _page = 1;
  int _totalPages = 1;

  FetchState get state => _state;
  List<PlanModel> get plans => _plans;
  List<PlanModel> get addonPlans => _addonPlans;
  int get page => _page;
  int get totalPages => _totalPages;

  PlanModel? planById(int id) => _plans.where((p) => p.id == id).firstOrNull;

  Future<void> load({
    bool force = false,
    int? toPage,
    String? audienceFilter,
    int? centerId,
    int? regionId,
  }) async {
    if (_state.loading) return;
    if (!force && _state.loaded && toPage == null) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      debugPrint('PlansProvider.load: loading plans with force=$force, toPage=$toPage, audienceFilter=$audienceFilter, centerId=$centerId, regionId=$regionId');
      final paged = await _service.listPlans(
        page: toPage ?? _page,
        audience: audienceFilter ?? 'CUSTOMER',
        centerId: centerId,
        regionId: regionId,
      );
      debugPrint('PlansProvider.load: received ${paged.results.length} plans');
      _plans = paged.results;
      _page = paged.currentPage;
      _totalPages = paged.totalPages;
      _state = const FetchState(loaded: true);
      debugPrint('PlansProvider.load: done - total plans=${_plans.length}');

      if (paged.results.isEmpty && audienceFilter != null) {
        debugPrint('PlansProvider.load: no results with audience=$audienceFilter, retrying without filter');
        final paged2 = await _service.listPlans(
          page: toPage ?? _page,
          centerId: centerId,
          regionId: regionId,
        );
        debugPrint('PlansProvider.load: received ${paged2.results.length} plans without filter');
        _plans = paged2.results;
        _page = paged2.currentPage;
        _totalPages = paged2.totalPages;
      }
    } catch (e) {
      debugPrint('PlansProvider.load: ERROR - $e');
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<PlanModel> planDetail(int id) => _service.planDetail(id);

  Future<void> loadAddonPlans({bool force = false}) async {
    if (!force && _addonPlans.isNotEmpty) return;
    try {
      final results = <PlanModel>[];
      var p = 1;
      while (p <= 5) {
        final page = await _service.listAddonPlans(page: p);
        results.addAll(page.results);
        if (!page.hasNext) break;
        p++;
      }
      _addonPlans = results
          .where((pl) => pl.isAddon && pl.isActive && !pl.isSold)
          .toList();
      notifyListeners();
    } catch (e) {
      // silent — dialog پیام اکشن را نشان می‌دهد
    }
  }

  /// Add-onهای سازگار با یک feature (فیلتر از روی items پلن — داده خام بک‌اند).
  List<PlanModel> addonPlansForFeature(String featureKey) => _addonPlans
      .where((p) => p.items.any((i) =>
          i.itemType == 'FEATURE' && i.featureKey == featureKey))
      .toList();
}

// ============================================================
// کیف‌پول — /wallet + /wallet/transactions (pagination سرور)
// ============================================================
class WalletProvider extends ChangeNotifier {
  WalletProvider({CustomerWalletService? service, this.targetLabel})
      : _service = service ?? CustomerWalletService();

  final CustomerWalletService _service;

  /// نام مقصد وقتی این provider کیف‌پولِ یک سازمان (مرکز/منطقه) را می‌خواند؛
  /// null یعنی کیف‌پول خودِ کاربر. دیالوگ شارژ همین را نشان می‌دهد و می‌داند
  /// که مسیرِ پرداخت سازمانی است، نه رسیدِ شارژ مشتری.
  final String? targetLabel;

  FetchState _state = const FetchState();
  WalletModel? _wallet;
  List<WalletTxModel> _transactions = const [];
  int _page = 1;
  int _totalPages = 1;
  bool _loadingMore = false;
  String _txFilter = 'ALL';

  FetchState get state => _state;
  WalletModel? get wallet => _wallet;
  List<WalletTxModel> get transactions => _transactions;
  int get page => _page;
  int get totalPages => _totalPages;
  bool get loadingMore => _loadingMore;
  int get availableBalance => _wallet?.availableBalance ?? 0;
  String get txFilter => _txFilter;

  /// فیلتر تراکنش‌ها سمت سرور (§43) — صفحه‌بندی را با کوئری جدید ریست می‌کند.
  set txFilter(String value) {
    if (_txFilter == value) return;
    _txFilter = value;
    refresh();
  }

  ({String? type, String? category}) get _txQuery {
    switch (_txFilter) {
      case 'CREDIT':
        return (type: 'CREDIT', category: null);
      case 'DEBIT':
        return (type: 'DEBIT', category: null);
      case 'REWARD':
        return (type: null, category: 'BONUS,CAMPAIGN_REWARD,LUCKY_WHEEL_REWARD');
      case 'REFUND':
        return (type: null, category: 'REFUND,CASHBACK');
      default:
        return (type: null, category: null);
    }
  }

  Future<Paged<WalletTxModel>> _fetchTx({int page = 1}) {
    final q = _txQuery;
    return _service.transactions(page: page, type: q.type, category: q.category);
  }

  Future<void> load({bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      final wallet = await _service.myWallet();
      final txns = await _fetchTx();
      _wallet = wallet;
      _transactions = txns.results;
      _page = txns.currentPage;
      _totalPages = txns.totalPages;
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final txns = await _fetchTx(page: _page + 1);
      _transactions = [..._transactions, ...txns.results];
      _page = txns.currentPage;
      _totalPages = txns.totalPages;
    } catch (_) {
      // حفظ لیست فعلی؛ خطای صفحه‌بندی بی‌صداست
    }
    _loadingMore = false;
    notifyListeners();
  }

  /// فقط بعد از موفقیت سرور (topup/pay) — §46.
  Future<void> refresh() async {
    try {
      final wallet = await _service.myWallet();
      final txns = await _fetchTx();
      _wallet = wallet;
      _transactions = txns.results;
      _page = txns.currentPage;
      _totalPages = txns.totalPages;
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = _state.copyWith(error: f.message, errorCode: f.code);
    }
    notifyListeners();
  }

  /// شارژ از همان مقصدی که این provider می‌خواند — یک مسیر برای مشتری و
  /// سازمان (§51)؛ سفارش و درگاه را سرویس می‌سازد، UI هیچ مبلغی نمی‌دهد.
  Future<OrderPaymentResult> topup({
    required int amount,
    String? returnUrl,
  }) =>
      _service.topup(amount: amount, returnUrl: returnUrl);
}

// ============================================================
// سفارش‌ها — /orders/list (pagination + فیلتر status سرور)
// ============================================================
class OrdersProvider extends ChangeNotifier {
  OrdersProvider({CustomerOrderService? service})
      : _service = service ?? CustomerOrderService();

  final CustomerOrderService _service;

  FetchState _state = const FetchState();
  List<OrderModel> _orders = const [];
  int _page = 1;
  int _totalPages = 1;
  String _statusFilter = '';
  bool _loadingMore = false;

  FetchState get state => _state;
  List<OrderModel> get orders => _orders;
  int get page => _page;
  int get totalPages => _totalPages;
  String get statusFilter => _statusFilter;
  bool get loadingMore => _loadingMore;

  set statusFilter(String value) {
    if (_statusFilter == value) return;
    _statusFilter = value;
    load(force: true);
  }

  Future<void> load({bool force = false, int? toPage}) async {
    if (_state.loading) return;
    if (!force && _state.loaded && toPage == null) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      final paged = await _service.list(
        page: toPage ?? 1,
        status: _statusFilter.isEmpty ? null : _statusFilter,
      );
      _orders = paged.results;
      _page = paged.currentPage;
      _totalPages = paged.totalPages;
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final paged = await _service.list(
        page: _page + 1,
        status: _statusFilter.isEmpty ? null : _statusFilter,
      );
      _orders = [..._orders, ...paged.results];
      _page = paged.currentPage;
      _totalPages = paged.totalPages;
    } catch (_) {}
    _loadingMore = false;
    notifyListeners();
  }

  Future<OrderModel> detail(int id) => _service.detail(id);

  Future<OrderModel> cancel(int id, {String? reason}) async {
    final order = await _service.cancel(id, reason: reason);
    // refresh محدود — فقط همین provider
    await load(force: true);
    return order;
  }

  Future<void> refresh() => load(force: true);
}

// ============================================================
// کوپن‌های من — /discounts/available (کوپن اختصاصی + کد عمومی)
// ============================================================
class MyCouponsProvider extends ChangeNotifier {
  MyCouponsProvider({CustomerDiscountService? service})
      : _service = service ?? CustomerDiscountService();

  final CustomerDiscountService _service;

  FetchState _state = const FetchState();
  List<DiscountModel> _coupons = const [];

  FetchState get state => _state;
  List<DiscountModel> get coupons => _coupons;

  /// کوپن‌هایی که به نام این خریدار صادر شده (کد اختصاصی، §10.13).
  List<DiscountModel> get mine => _coupons.where((d) => d.grantId != null).toList();

  /// کدهای عمومی که همین حالا قابل‌استفاده‌اند.
  List<DiscountModel> get publicCodes =>
      _coupons.where((d) => d.grantId == null && d.code.isNotEmpty).toList();

  /// تخفیف‌های خودکار (بی‌کد) که روی سبد این خریدار اعمال می‌شوند.
  List<DiscountModel> get automatic =>
      _coupons.where((d) => d.grantId == null && d.isAutomatic).toList();

  Future<void> load({bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      _coupons = await _service.availableDiscounts(includeAutomatic: true);
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);
}

// ============================================================
// کمپین‌ها — /campaigns/active
// ============================================================
class CampaignsProvider extends ChangeNotifier {
  CampaignsProvider({CustomerCampaignService? service})
      : _service = service ?? CustomerCampaignService();

  final CustomerCampaignService _service;

  FetchState _state = const FetchState();
  List<CampaignModel> _campaigns = const [];

  FetchState get state => _state;
  List<CampaignModel> get campaigns => _campaigns;

  Future<void> load({bool force = false, int? centerId, int? regionId}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      _campaigns =
          await _service.activeCampaigns(centerId: centerId, regionId: regionId);
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);
}

// ============================================================
// گردونه شانس — /lucky-wheels/* + spin (نتیجه از سرور)
// ============================================================
class WheelProvider extends ChangeNotifier {
  WheelProvider({CustomerCampaignService? service})
      : _service = service ?? CustomerCampaignService();

  final CustomerCampaignService _service;

  FetchState _state = const FetchState();
  List<WheelModel> _wheels = const [];
  WheelModel? _activeWheel;
  SpinRemainingModel _remaining = const SpinRemainingModel();
  final List<SpinResultModel> _sessionResults = [];
  List<SpinModel> _history = const [];
  bool _historyLoading = false;

  /// کلید آخرین درخواستِ ناتمام. تکرار همان کلید در بک‌اند idempotent است.
  String? pendingSpinKey;

  FetchState get state => _state;
  List<WheelModel> get wheels => _wheels;
  WheelModel? get wheel => _activeWheel;
  SpinRemainingModel get remaining => _remaining;
  List<SpinResultModel> get sessionResults => List.unmodifiable(_sessionResults);
  List<SpinModel> get history => List.unmodifiable(_history);
  bool get historyLoading => _historyLoading;
  bool get canSpin =>
      _activeWheel != null &&
      (_remaining.remainingTotal > 0 || _remaining.remainingToday > 0);

  Future<void> load({bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      final wheels = await _service.activeWheels();
      _wheels = wheels;
      _activeWheel = wheels.isEmpty ? null : wheels.first;
      if (_activeWheel != null) {
        _activeWheel =
            await _service.wheelDetail(_activeWheel!.id);
        await loadRemaining();
      }
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state = FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  /// سهمیه + شانس‌های اهداشده موتور کمپین (قبل از اولین چرخش).
  Future<void> loadRemaining() async {
    final w = _activeWheel;
    if (w == null) return;
    try {
      _remaining = await _service.wheelRemaining(w.id);
    } catch (_) {
      // best-effort؛ بعد از چرخش، remaining از پاسخ spin اصلاح می‌شود
    }
    notifyListeners();
  }

  /// تاریخچهٔ چرخش‌های همین گردونه. خالی بودن دادهٔ جعلی نمی‌سازد.
  Future<void> loadHistory() async {
    final w = _activeWheel;
    if (w == null) {
      _history = const [];
      notifyListeners();
      return;
    }
    _historyLoading = true;
    notifyListeners();
    try {
      final page = await _service.mySpins(wheelId: w.id);
      _history = page.results;
    } catch (_) {
      // تاریخچه best-effort است؛ چرخش به آن وابسته نیست.
    }
    _historyLoading = false;
    notifyListeners();
  }

  bool _keepSpinKey(String code) =>
      code == 'NETWORK_TIMEOUT' ||
      code == 'NETWORK_UNREACHABLE' ||
      code == 'SERVER_ERROR';

  /// spin — نتیجه فقط از سرور (§27).
  /// اگر کلید ناتمام مانده باشد همان کلید دوباره فرستاده می‌شود تا شانس دوبار مصرف نشود.
  Future<({bool ok, SpinResultModel? result, String message, String code})> spin() async {
    final w = _activeWheel;
    if (w == null) {
      return (ok: false, result: null, message: 'گردونه‌ای فعال نیست.', code: 'WHEEL_NOT_ACTIVE');
    }
    final key = pendingSpinKey ??
        'wheel-${w.id}-${DateTime.now().millisecondsSinceEpoch}-${DateTime.now().microsecondsSinceEpoch % 99999}';
    pendingSpinKey = key;
    try {
      final result = await _service.spin(wheelId: w.id, idempotencyKey: key);
      pendingSpinKey = null;
      _remaining = result.remaining;
      _sessionResults.insert(0, result);
      notifyListeners();
      return (ok: true, result: result, message: '', code: '');
    } on CommerceApiException catch (e) {
      if (!_keepSpinKey(e.code)) pendingSpinKey = null;
      final f = _failure(e);
      return (ok: false, result: null, message: f.message, code: e.code);
    }
  }

  Future<void> refresh() => load(force: true);
}

// ============================================================
// ویترین کمپین‌ها — /campaigns/showcase
// ============================================================
class CampaignShowcaseProvider extends ChangeNotifier {
  CampaignShowcaseProvider({CustomerCampaignService? service})
      : _service = service ?? CustomerCampaignService();

  final CustomerCampaignService _service;

  FetchState _state = const FetchState();
  CampaignShowcaseModel _showcase = const CampaignShowcaseModel();

  FetchState get state => _state;
  CampaignShowcaseModel get showcase => _showcase;

  Future<void> load({bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      _showcase = await _service.showcase();
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state =
          FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);
}

// ============================================================
// چالش مأموریتی — /campaigns/challenges/<id>
// ============================================================
class ChallengeProvider extends ChangeNotifier {
  ChallengeProvider({CustomerCampaignService? service})
      : _service = service ?? CustomerCampaignService();

  final CustomerCampaignService _service;

  FetchState _state = const FetchState();
  ChallengeStateModel _challenge = const ChallengeStateModel();
  bool _claiming = false;

  FetchState get state => _state;
  ChallengeStateModel get challenge => _challenge;
  bool get claiming => _claiming;
  List<ChallengeStageState> get stages => _challenge.stages;
  ChallengeSummaryModel get summary => _challenge.summary;

  Future<void> load(int campaignId, {bool force = false}) async {
    if (_state.loading) return;
    if (!force && _state.loaded && _challenge.campaignId == campaignId) return;
    _state = _state.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      _challenge = await _service.challengeState(campaignId);
      _state = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _state =
          FetchState(error: f.message, errorCode: f.code, loaded: _state.loaded);
    }
    notifyListeners();
  }

  /// دریافت جایزه؛ order=null یعنی همهٔ مراحل قابل دریافت. سرور مرجع است.
  Future<({bool ok, String message})> claim(int campaignId, {int? order}) async {
    if (_claiming) return (ok: false, message: 'در حال دریافت…');
    _claiming = true;
    notifyListeners();
    try {
      _challenge = await _service.claimStage(campaignId, order: order);
      _claiming = false;
      notifyListeners();
      return (ok: true, message: 'جایزهٔ شما ثبت شد.');
    } catch (e) {
      final f = _failure(e);
      _claiming = false;
      notifyListeners();
      return (ok: false, message: f.message);
    }
  }

  Future<void> refresh(int campaignId) => load(campaignId, force: true);
}

// ============================================================
// میدان بازی — /games/*  (نتیجه فقط از سرور)
// ============================================================
class GamesProvider extends ChangeNotifier {
  GamesProvider({CustomerGamesService? service})
      : _service = service ?? CustomerGamesService();

  final CustomerGamesService _service;

  FetchState _hub = const FetchState();
  FetchState _detail = const FetchState();
  List<GameModel> _games = const [];
  List<GamePlayLogModel> _history = const [];
  List<LeaderboardEntryModel> _leaderboard = const [];
  GameModel? _active;
  GameRemainingModel _remaining = const GameRemainingModel();
  BoardStateModel? _board;
  DailyClaimModel? _daily;
  bool _playing = false;
  bool _claiming = false;
  int? _leaderboardCampaignId;

  FetchState get hub => _hub;
  FetchState get detail => _detail;
  List<GameModel> get games => _games;
  List<GamePlayLogModel> get history => _history;
  List<LeaderboardEntryModel> get leaderboard => _leaderboard;
  GameModel? get active => _active;
  GameRemainingModel get remaining => _remaining;
  BoardStateModel? get board => _board;
  DailyClaimModel? get daily => _daily;
  bool get playing => _playing;
  bool get claiming => _claiming;
  int? get leaderboardCampaignId => _leaderboardCampaignId;

  String playKey(int gameId) =>
      'game-$gameId-${DateTime.now().millisecondsSinceEpoch}-${DateTime.now().microsecondsSinceEpoch % 99999}';

  Future<void> loadHub({bool force = false}) async {
    if (_hub.loading) return;
    if (!force && _hub.loaded) return;
    _hub = _hub.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      _games = await _service.active();
      try {
        _history = await _service.myPlays();
      } catch (_) {
        _history = const [];
      }
      _hub = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _hub = FetchState(error: f.message, errorCode: f.code, loaded: _hub.loaded);
    }
    notifyListeners();
  }

  Future<void> loadLeaderboard(int campaignId) async {
    _leaderboardCampaignId = campaignId;
    try {
      _leaderboard = await _service.leaderboard(campaignId);
    } catch (_) {
      _leaderboard = const [];
    }
    notifyListeners();
  }

  Future<({bool ok, String message, DailyClaimModel? claim})> claimDaily({
    int? campaignId,
  }) async {
    if (_claiming) return (ok: false, message: 'در حال ثبت…', claim: _daily);
    _claiming = true;
    notifyListeners();
    try {
      _daily = await _service.claimDaily(campaignId: campaignId);
      _claiming = false;
      notifyListeners();
      final msg = _daily!.alreadyClaimed
          ? 'جایزه امروز را قبلاً گرفته‌اید.'
          : 'جایزه امروز ثبت شد.';
      return (ok: true, message: msg, claim: _daily);
    } catch (e) {
      final f = _failure(e);
      _claiming = false;
      notifyListeners();
      return (ok: false, message: f.message, claim: null);
    }
  }

  Future<void> open(int id, {bool force = false}) async {
    if (_detail.loading && _active?.id == id) return;
    if (!force && _detail.loaded && _active?.id == id) return;
    _detail = _detail.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      final game = await _service.detail(id);
      _active = game;
      _remaining = game.remaining ?? const GameRemainingModel();
      _board = game.board;
      if (game.gameType == GameTypes.dice && _board == null) {
        try {
          _board = await _service.board(id);
        } catch (_) {}
      }
      _detail = const FetchState(loaded: true);
    } catch (e) {
      final f = _failure(e);
      _detail = FetchState(
        error: f.message,
        errorCode: f.code,
        loaded: _detail.loaded && _active?.id == id,
      );
    }
    notifyListeners();
  }

  /// منوی مشتری بدون gid: اولین بازی فعال همان نوع را باز می‌کند.
  Future<int?> openFirstOfType(String gameType, {bool force = false}) async {
    _detail = _detail.copyWith(loading: true, error: '', errorCode: '');
    notifyListeners();
    try {
      if (force || !_hub.loaded) {
        await loadHub(force: force);
      }
      final match = _games.where((g) => g.gameType == gameType).toList();
      if (match.isEmpty) {
        _active = null;
        _detail = const FetchState(
          error: 'بازی فعالی از این نوع در دسترس نیست.',
          errorCode: 'GAME_NOT_FOUND',
          loaded: true,
        );
        notifyListeners();
        return null;
      }
      final id = match.first.id;
      await open(id, force: true);
      return id;
    } catch (e) {
      final f = _failure(e);
      _detail = FetchState(error: f.message, errorCode: f.code, loaded: true);
      notifyListeners();
      return null;
    }
  }

  Future<({bool ok, GamePlayResultModel? result, String message, String code})>
      play(int gameId, {Map<String, dynamic>? action}) async {
    if (_playing) {
      return (ok: false, result: null, message: 'بازی قبلی هنوز تمام نشده.', code: 'BUSY');
    }
    _playing = true;
    notifyListeners();
    try {
      final result = await _service.play(
        gameId: gameId,
        idempotencyKey: playKey(gameId),
        action: action,
      );
      _remaining = result.remaining;
      if (_active?.id == gameId && result.outcome.toIndex != null) {
        final b = _board;
        if (b != null) {
          _board = BoardStateModel(
            position: result.outcome.toIndex!,
            laps: result.outcome.laps ?? b.laps,
            points: result.outcome.points ?? b.points,
            multiplier: result.outcome.multiplier ?? b.multiplier,
            pendingRolls: result.outcome.pendingRolls ?? b.pendingRolls,
            cellCount: result.outcome.cellCount ?? b.cellCount,
            cellsPerSide: result.outcome.cellsPerSide ?? b.cellsPerSide,
            cells: b.cells,
          );
        }
      }
      _playing = false;
      notifyListeners();
      return (ok: true, result: result, message: '', code: '');
    } catch (e) {
      final f = _failure(e);
      _playing = false;
      notifyListeners();
      return (ok: false, result: null, message: f.message, code: f.code);
    }
  }

  Future<FlowStateModel> flow(int campaignId) => _service.flowState(campaignId);

  Future<FlowStateModel> advance(
    int campaignId, {
    String action = 'next',
    Map<String, dynamic>? payload,
  }) =>
      _service.advanceFlow(campaignId, action: action, payload: payload);
}
