// lib/app/models/commerce/commerce_models.dart
// مدل‌های دیتای Commerce â€” نگاشت مستقیم پاسخ‌های API بک‌اند (بدون محاسبه در UI).

export 'package:smart_admin_app/shared/_host/app/models/commerce/game_models.dart';

class Paged<T> {
  final List<T> results;
  final int count;
  final int totalPages;
  final int currentPage;
  final bool hasNext;
  final bool hasPrevious;

  const Paged({
    this.results = const [],
    this.count = 0,
    this.totalPages = 1,
    this.currentPage = 1,
    this.hasNext = false,
    this.hasPrevious = false,
  });

  static Paged<R> fromJson<R>(
    dynamic data,
    R Function(Map<String, dynamic>) mapper,
  ) {
    // پاسخ واقعی: {success, data: {results, ...}} → data را باز می‌کنیم
    if (data is Map<String, dynamic> &&
        !data.containsKey('results') &&
        data.containsKey('data') &&
        data['data'] is Map<String, dynamic>) {
      data = data['data'];
    }
    if (data is Map<String, dynamic> && data.containsKey('results')) {
      return Paged<R>(
        results: (data['results'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(mapper)
            .toList(),
        count: (data['count'] as num?)?.toInt() ?? 0,
        totalPages: (data['total_pages'] as num?)?.toInt() ?? 1,
        currentPage: (data['current_page'] as num?)?.toInt() ?? 1,
        hasNext: data['has_next'] == true,
        hasPrevious: data['has_previous'] == true,
      );
    }
    final list = data is List ? data : <dynamic>[];
    final rows = list.whereType<Map<String, dynamic>>().map(mapper).toList();
    return Paged<R>(results: rows, count: rows.length, totalPages: 1);
  }
}

class _P {
  static String s(dynamic v) => v?.toString() ?? '';
  static int? i(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ??
        (double.tryParse(v.toString())?.round());
  }

  static int i0(dynamic v) => i(v) ?? 0;
  static double? d(dynamic v) =>
      v == null ? null : double.tryParse(v.toString());
  static bool b(dynamic v) => v == true;
  static Map<String, dynamic> m(dynamic v) => v is Map
      ? <String, dynamic>{
          for (final entry in v.entries) entry.key.toString(): entry.value,
        }
      : const {};
  static List<Map<String, dynamic>> l(dynamic v) => v is List
      ? v.whereType<Map>().map(m).toList()
      : const [];
  static List<String> ss(dynamic v) =>
      (v as List? ?? []).map((e) => e?.toString() ?? '').toList();
  static DateTime? dt(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString());

  /// مبالغ API ممکن است رشته یا عدد باشند â€” همیشه int (تومان) برگردانده می‌شود.
  static int parseMoney(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ??
        (double.tryParse(v.toString())?.round() ?? 0);
  }
}

// ============================================================
// Plans / Features
// ============================================================
class PlanItemModel {
  final int? id;
  final String itemType;
  final int? moduleId;
  final int? featureId;
  final String moduleCode;
  final String moduleTitle;
  final String featureKey;
  final String featureTitle;
  final String? resourceType;
  final int? resourceId;
  final String resourceTitle;
  final double? valueNumber;
  final bool? valueBoolean;

  /// مقدار متنی آیتم‌های مجموعه‌محور (مثلاً نوع آزمون).
  final String? valueText;
  final bool isUnlimited;
  final String resetType;
  final int? resetValue;

  /// فاصلهٔ بین دو مصرف، از خودِ قابلیت (`feature_min_interval_days`)؛ ۰ یعنی بدون فاصله.
  final int minIntervalDays;
  final bool carryOver;
  final String accessLifetime;
  final int consumptionPriority;
  final bool isActive;

  const PlanItemModel({
    this.id,
    required this.itemType,
    this.moduleId,
    this.featureId,
    this.moduleCode = '',
    this.moduleTitle = '',
    this.featureKey = '',
    this.featureTitle = '',
    this.resourceType,
    this.resourceId,
    this.resourceTitle = '',
    this.valueNumber,
    this.valueBoolean,
    this.valueText,
    this.isUnlimited = false,
    this.resetType = 'NONE',
    this.resetValue,
    this.minIntervalDays = 0,
    this.carryOver = false,
    this.accessLifetime = 'SUBSCRIPTION',
    this.consumptionPriority = 0,
    this.isActive = true,
  });

  factory PlanItemModel.fromJson(Map<String, dynamic> j) => PlanItemModel(
    id: _P.i(j['id']),
    itemType: _P.s(j['item_type']),
    moduleId: _P.i(j['module']),
    featureId: _P.i(j['feature']),
    moduleCode: _P.s(j['module_code']),
    moduleTitle: _P.s(j['module_title']),
    featureKey: _P.s(j['feature_key']),
    featureTitle: _P.s(j['feature_title']),
    resourceType: j['resource_type']?.toString(),
    resourceId: _P.i(j['resource_id']),
    resourceTitle: _P.s(j['resource_title']),
    valueNumber: _P.d(j['value_number']),
    valueBoolean: j['value_boolean'] is bool ? j['value_boolean'] : null,
    valueText: j['value_text']?.toString(),
    isUnlimited: _P.b(j['is_unlimited']),
    resetType: _P.s(j['reset_type']),
    resetValue: _P.i(j['reset_value']),
    minIntervalDays: _P.i0(j['feature_min_interval_days']),
    carryOver: _P.b(j['carry_over']),
    accessLifetime: _P.s(j['access_lifetime']),
    consumptionPriority: _P.i0(j['consumption_priority']),
    isActive: j['is_active'] == null ? true : _P.b(j['is_active']),
  );
}

class PlanModel {
  final int id;
  final String code;
  final String title;
  final String description;
  final String planType;
  final String audienceType;
  final int durationValue;
  final String durationUnit;
  final int price;
  final int originalPrice;
  final String currency;
  final int trialDays;
  final int graceDays;
  final bool renewable;

  /// آیا دارندهٔ این اشتراک می‌تواند تمدید خودکار را روشن کند؟
  final bool autoRenewAllowed;
  final bool upgradeAllowed;
  final int upgradeRank;
  final int? purchaseLimit;
  final bool isPublic;
  final bool isFeatured;
  final bool isActive;
  final bool isSold;

  /// دامنهٔ پلن؛ null یعنی سراسری. «هر مرکز و منطقه مال خودش را می‌بیند».
  final int? centerId;
  final int? regionId;
  final List<PlanItemModel> items;
  final Map<String, dynamic> compatibilityRules;
  final int activeSubscribers;
  final int totalSubscribers;
  final List<Map<String, dynamic>> recentSubscribers;

  const PlanModel({
    required this.id,
    required this.code,
    required this.title,
    this.description = '',
    this.planType = 'SUBSCRIPTION',
    this.audienceType = 'CUSTOMER',
    this.durationValue = 1,
    this.durationUnit = 'MONTH',
    this.price = 0,
    this.originalPrice = 0,
    this.currency = 'IRT',
    this.trialDays = 0,
    this.graceDays = 0,
    this.renewable = true,
    this.autoRenewAllowed = false,
    this.upgradeAllowed = true,
    this.upgradeRank = 0,
    this.purchaseLimit,
    this.isPublic = true,
    this.isFeatured = false,
    this.isActive = true,
    this.isSold = false,
    this.centerId,
    this.regionId,
    this.items = const [],
    this.compatibilityRules = const {},
    this.activeSubscribers = 0,
    this.totalSubscribers = 0,
    this.recentSubscribers = const [],
  });

  bool get isAddon => planType == 'ADDON';

  /// دامنهٔ پلن؛ null بودن center و region یعنی سراسری («هر مرکز و منطقه مال
  /// خودش را می‌بیند»).
  String get domainLabel {
    if (centerId != null) return 'مرکز $centerId';
    if (regionId != null) return 'موسسه $regionId';
    return 'سراسری';
  }

  int get featureCount => items.where((e) => e.itemType == 'FEATURE').length;
  int get moduleCount => items.where((e) => e.itemType == 'MODULE').length;
  int get contentCount =>
      items.where((e) => e.itemType == 'COURSE' || e.itemType == 'TEST').length;

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    // Normalize dynamic map keys before reading nested plan items and subscribers.
    final j = _P.m(json);
    return PlanModel(
      id: _P.i0(j['id']),
      code: _P.s(j['code']),
      title: _P.s(j['title']),
      description: _P.s(j['description']),
      planType: _P.s(j['plan_type']),
      audienceType: _P.s(j['audience_type']),
      durationValue: _P.i0(j['duration_value']),
      durationUnit: _P.s(j['duration_unit']),
      price: _P.parseMoney(j['price']),
      originalPrice: _P.parseMoney(j['original_price']),
      currency: _P.s(j['currency']),
      trialDays: _P.i0(j['trial_days']),
      graceDays: _P.i0(j['grace_days']),
      renewable: _P.b(j['renewable']),
      autoRenewAllowed: _P.b(j['auto_renew_allowed']),
      upgradeAllowed: _P.b(j['upgrade_allowed']),
      upgradeRank: _P.i0(j['upgrade_rank']),
      purchaseLimit: _P.i(j['purchase_limit']),
      centerId: _P.i(j['center_id']),
      regionId: _P.i(j['region_id']),
      isPublic: _P.b(j['is_public']),
      isFeatured: _P.b(j['is_featured']),
      isActive: _P.b(j['is_active']),
      isSold: _P.b(j['is_sold']),
      items: _P.l(j['items']).map(PlanItemModel.fromJson).toList(),
      activeSubscribers: _P.i0(j['active_subscribers']),
      totalSubscribers: _P.i0(j['total_subscribers']),
      recentSubscribers: _P.l(j['recent_subscribers']),
    );
  }
}

class FeatureModel {
  final int id;

  /// شناسهٔ CloudModule این قابلیت؛ روی ردیفی که سرور نمی‌دهد null می‌ماند.
  final int? moduleId;
  final String moduleCode;
  final String code;
  final String fullKey;
  final String title;
  final String description;

  /// کلید مصرفی که Service Layer صدا می‌زند (نه full_keyِ ساخته‌شده).
  final String usageKey;
  final String featureType;
  final String unit;
  final String scopeType;
  final String defaultResetType;
  final bool supportsUnlimited;
  final bool supportsAddon;

  /// اینکه ادمین می‌تواند سهمیهٔ این قابلیت را دستی تغییر بدهد یا نه.
  final bool supportsOverride;
  final bool isMetered;
  final bool isActive;

  /// «هر N روز یک بار» — صفر یعنی بدون فاصله.
  final int minIntervalDays;

  /// ترتیب نمایش در فهرست قابلیت‌های یک ماژول.
  final int sortOrder;

  /// فقط کاتالوگ فرم پلن این را می‌فرستد: False یعنی منطقهٔ بالادست این
  /// قابلیت را نخریده، پس مرکز نمی‌تواند آن را بفروشد.
  final bool selectable;

  /// دلیل فارسیِ غیرقابل‌انتخاب بودن؛ برای بقیهٔ endpointها خالی است.
  final String blockedReason;

  const FeatureModel({
    required this.id,
    this.moduleId,
    this.moduleCode = '',
    required this.code,
    this.fullKey = '',
    this.title = '',
    this.description = '',
    this.usageKey = '',
    this.featureType = 'QUOTA',
    this.unit = 'count',
    this.scopeType = 'CUSTOMER',
    this.defaultResetType = 'NONE',
    this.supportsUnlimited = true,
    this.supportsAddon = true,
    this.supportsOverride = true,
    this.isMetered = true,
    this.isActive = true,
    this.minIntervalDays = 0,
    this.sortOrder = 0,
    this.selectable = true,
    this.blockedReason = '',
  });

  factory FeatureModel.fromJson(Map<String, dynamic> j) => FeatureModel(
    id: _P.i0(j['id']),
    moduleId: _P.i(j['module']),
    moduleCode: _P.s(j['module_code']),
    code: _P.s(j['code']),
    fullKey: _P.s(j['full_key']),
    title: _P.s(j['title']),
    description: _P.s(j['description']),
    usageKey: _P.s(j['usage_key']),
    featureType: _P.s(j['feature_type']),
    unit: _P.s(j['unit']),
    scopeType: _P.s(j['scope_type']),
    defaultResetType: _P.s(j['default_reset_type']),
    supportsUnlimited: _P.b(j['supports_unlimited']),
    supportsAddon: _P.b(j['supports_addon']),
    supportsOverride: _P.b(j['supports_override']),
    isMetered: _P.b(j['is_metered']),
    isActive: _P.b(j['is_active']),
    minIntervalDays: _P.i0(j['min_interval_days']),
    sortOrder: _P.i0(j['sort_order']),
    selectable: j['selectable'] is bool ? j['selectable'] as bool : true,
    blockedReason: _P.s(j['blocked_reason']),
  );
}

// ============================================================
// Subscriptions / Usage
// ============================================================
class SubscriptionModel {
  final int id;
  final int plan;
  final String planCode;
  final String planTitle;
  final String planDescription;
  final String planAudience;
  final String ownerType;
  final int? ownerId;
  final String ownerName;
  final String ownerPhone;
  final String centerName;
  final String regionName;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? activatedAt;
  final DateTime? trialEndsAt;
  final DateTime? graceEndsAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool autoRenew;
  final bool cancelAtPeriodEnd;
  final int pricePaid;
  final int? remainingDays;
  final int? parentSubscription;
  final int? upgradedFrom;
  final int addonsCount;

  const SubscriptionModel({
    required this.id,
    required this.plan,
    this.planCode = '',
    this.planTitle = '',
    this.planDescription = '',
    this.planAudience = '',
    this.ownerType = '',
    this.ownerId,
    this.ownerName = '',
    this.ownerPhone = '',
    this.centerName = '',
    this.regionName = '',
    this.status = 'PENDING',
    this.startsAt,
    this.endsAt,
    this.activatedAt,
    this.trialEndsAt,
    this.graceEndsAt,
    this.createdAt,
    this.updatedAt,
    this.autoRenew = false,
    this.cancelAtPeriodEnd = false,
    this.pricePaid = 0,
    this.remainingDays,
    this.parentSubscription,
    this.upgradedFrom,
    this.addonsCount = 0,
  });

  bool get isUnlimitedPeriod => endsAt == null;

  factory SubscriptionModel.fromJson(Map<String, dynamic> j) =>
      SubscriptionModel(
        id: _P.i0(j['id']),
        plan: _P.i0(j['plan']),
        planCode: _P.s(j['plan_code']),
        planTitle: _P.s(j['plan_title']),
        planDescription: _P.s(j['plan_description']),
        planAudience: _P.s(j['plan_audience']),
        ownerType: _P.s(j['owner_type']),
        ownerId: _P.i(j['owner_id']),
        ownerName: _P.s(j['owner_name']),
        ownerPhone: _P.s(j['owner_phone']),
        centerName: _P.s(j['center_name']),
        regionName: _P.s(j['region_name']),
        status: _P.s(j['status']),
        startsAt: _P.dt(j['starts_at']),
        endsAt: _P.dt(j['ends_at']),
        activatedAt: _P.dt(j['activated_at']),
        trialEndsAt: _P.dt(j['trial_ends_at']),
        graceEndsAt: _P.dt(j['grace_ends_at']),
        createdAt: _P.dt(j['created_at']),
        updatedAt: _P.dt(j['updated_at']),
        autoRenew: _P.b(j['auto_renew']),
        cancelAtPeriodEnd: _P.b(j['cancel_at_period_end']),
        pricePaid: _P.parseMoney(j['price_paid']),
        remainingDays: _P.i(j['remaining_days']),
        parentSubscription: _P.i(j['parent_subscription']),
        upgradedFrom: _P.i(j['upgraded_from_subscription']),
        addonsCount: _P.i0(j['addons_count']),
      );
}

class UsageModel {
  final int id;
  final String featureKey;
  final String featureTitle;
  final String featureUnit;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final double granted;
  final double used;
  final double reserved;
  final double bonus;
  final double carryOver;
  final bool isUnlimited;
  final double totalGranted;
  final double? remaining;

  const UsageModel({
    required this.id,
    required this.featureKey,
    this.featureTitle = '',
    this.featureUnit = '',
    this.periodStart,
    this.periodEnd,
    this.granted = 0,
    this.used = 0,
    this.reserved = 0,
    this.bonus = 0,
    this.carryOver = 0,
    this.isUnlimited = false,
    this.totalGranted = 0,
    this.remaining,
  });

  factory UsageModel.fromJson(Map<String, dynamic> j) => UsageModel(
        id: _P.i0(j['id']),
        featureKey: _P.s(j['feature_key']),
        featureTitle: _P.s(j['feature_title']),
        featureUnit: _P.s(j['feature_unit']),
        periodStart: _P.dt(j['period_start']),
        periodEnd: _P.dt(j['period_end']),
        granted: _parseDouble(j['granted_amount']),
        used: _parseDouble(j['used_amount']),
        reserved: _parseDouble(j['reserved_amount']),
        bonus: _parseDouble(j['bonus_amount']),
        carryOver: _parseDouble(j['carry_over_amount']),
        isUnlimited: _P.b(j['is_unlimited']),
        totalGranted: _parseDouble(j['total_granted']),
        remaining: _parseDouble(j['remaining']),
      );

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    // اگر رشته بود (از API بک‌اند)
    try {
      return double.tryParse(v.toString()) ?? 0;
    } catch (e) {
      return 0;
    }
  }
}

class SubscriptionDetailModel {
  final SubscriptionModel subscription;
  final List<UsageModel> usages;
  final List<SubscriptionModel> addons;
  final SubscriptionModel? upgradeFrom;
  final List<SubscriptionModel> upgrades;
  final List<Map<String, dynamic>> orders;
  final List<TimelineStep> timeline;

  const SubscriptionDetailModel({
    required this.subscription,
    this.usages = const [],
    this.addons = const [],
    this.upgradeFrom,
    this.upgrades = const [],
    this.orders = const [],
    this.timeline = const [],
  });

  factory SubscriptionDetailModel.fromJson(Map<String, dynamic> j) =>
      SubscriptionDetailModel(
        subscription: SubscriptionModel.fromJson(_P.m(j['subscription'])),
        usages: _P.l(j['usages']).map(UsageModel.fromJson).toList(),
        addons: _P.l(j['addons']).map(SubscriptionModel.fromJson).toList(),
        upgradeFrom: j['upgrade_from'] is Map<String, dynamic>
            ? SubscriptionModel.fromJson(_P.m(j['upgrade_from']))
            : null,
        upgrades: _P.l(j['upgrades']).map(SubscriptionModel.fromJson).toList(),
        orders: _P.l(j['orders']),
        timeline: _P
            .l(j['timeline'])
            .map((e) => TimelineStep(_P.s(e['label']), _P.dt(e['at'])))
            .toList(),
      );
}

class TimelineStep {
  final String label;
  final DateTime? at;
  const TimelineStep(this.label, this.at);
}

/// گروه usage یک اشتراک — GET /subscriptions/my/usage/
class SubscriptionUsageGroupModel {
  final int subscriptionId;
  final int plan;
  final List<UsageModel> usages;

  const SubscriptionUsageGroupModel({
    required this.subscriptionId,
    this.plan = 0,
    this.usages = const [],
  });

  factory SubscriptionUsageGroupModel.fromJson(Map<String, dynamic> j) =>
      SubscriptionUsageGroupModel(
        subscriptionId: _P.i0(j['subscription_id']),
        plan: _P.i0(j['plan']),
        usages: _P.l(j['usages']).map(UsageModel.fromJson).toList(),
      );
}

// ============================================================
// User assets (کیف‌پول + اشتراک یکپارچه)
// ============================================================
class UserAssetWalletModel {
  final int id;
  final int balance;
  final int blockedAmount;
  final int availableBalance;
  final String status;
  final String currency;

  const UserAssetWalletModel({
    required this.id,
    this.balance = 0,
    this.blockedAmount = 0,
    this.availableBalance = 0,
    this.status = 'ACTIVE',
    this.currency = 'IRT',
  });

  factory UserAssetWalletModel.fromJson(Map<String, dynamic> j) =>
      UserAssetWalletModel(
        id: _P.i0(j['id']),
        balance: _P.parseMoney(j['balance']),
        blockedAmount: _P.parseMoney(j['blocked_amount']),
        availableBalance: _P.parseMoney(j['available_balance']),
        status: _P.s(j['status']),
        currency: _P.s(j['currency']).isEmpty ? 'IRT' : _P.s(j['currency']),
      );
}

class UserAssetSubscriptionModel {
  final int id;
  final String planTitle;
  final String planCode;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;

  const UserAssetSubscriptionModel({
    required this.id,
    this.planTitle = '',
    this.planCode = '',
    this.status = '',
    this.startsAt,
    this.endsAt,
  });

  factory UserAssetSubscriptionModel.fromJson(Map<String, dynamic> j) =>
      UserAssetSubscriptionModel(
        id: _P.i0(j['id']),
        planTitle: _P.s(j['plan_title']),
        planCode: _P.s(j['plan_code']),
        status: _P.s(j['status']),
        startsAt: _P.dt(j['starts_at']),
        endsAt: _P.dt(j['ends_at']),
      );
}

class UserAssetModel {
  final String ownerType;
  final int ownerId;
  final String ownerName;
  final UserAssetWalletModel? wallet;
  final UserAssetSubscriptionModel? subscription;

  const UserAssetModel({
    required this.ownerType,
    required this.ownerId,
    this.ownerName = '',
    this.wallet,
    this.subscription,
  });

  factory UserAssetModel.fromJson(Map<String, dynamic> j) {
    final w = j['wallet'];
    final s = j['subscription'];
    return UserAssetModel(
      ownerType: _P.s(j['owner_type']),
      ownerId: _P.i0(j['owner_id']),
      ownerName: _P.s(j['owner_name']),
      wallet: w is Map<String, dynamic>
          ? UserAssetWalletModel.fromJson(w)
          : null,
      subscription: s is Map<String, dynamic>
          ? UserAssetSubscriptionModel.fromJson(s)
          : null,
    );
  }
}

// ============================================================
// Wallet
// ============================================================
class WalletModel {
  final int id;
  final String ownerType;
  final int? ownerId;
  final String ownerLabel;
  final int balance;
  final int blockedAmount;
  final int availableBalance;
  final String currency;
  final String status;
  final int? centerId;
  final int? regionId;
  final DateTime? lastTransactionAt;

  const WalletModel({
    required this.id,
    this.ownerType = '',
    this.ownerId,
    this.ownerLabel = '',
    this.balance = 0,
    this.blockedAmount = 0,
    this.availableBalance = 0,
    this.currency = 'IRT',
    this.status = 'ACTIVE',
    this.centerId,
    this.regionId,
    this.lastTransactionAt,
  });

  factory WalletModel.fromJson(Map<String, dynamic> j) => WalletModel(
    id: _P.i0(j['id']),
    ownerType: _P.s(j['owner_type']),
    ownerId: _P.i(j['owner_id']),
    ownerLabel: _P.s(j['owner_label']),
    balance: _P.parseMoney(j['balance']),
    blockedAmount: _P.parseMoney(j['blocked_amount']),
    availableBalance: _P.parseMoney(j['available_balance']),
    currency: _P.s(j['currency']),
    status: _P.s(j['status']),
    centerId: _P.i(j['center_id']),
    regionId: _P.i(j['region_id']),
    lastTransactionAt: _P.dt(j['last_transaction_at']),
  );
}

class WalletTxModel {
  final int id;
  final int wallet;
  final String transactionType;
  final String category;
  final int amount;
  final int balanceBefore;
  final int balanceAfter;
  final String referenceType;
  final int? referenceId;
  final String status;
  final String description;
  final DateTime? createdAt;

  const WalletTxModel({
    required this.id,
    required this.wallet,
    this.transactionType = '',
    this.category = '',
    this.amount = 0,
    this.balanceBefore = 0,
    this.balanceAfter = 0,
    this.referenceType = '',
    this.referenceId,
    this.status = '',
    this.description = '',
    this.createdAt,
  });

  factory WalletTxModel.fromJson(Map<String, dynamic> j) => WalletTxModel(
    id: _P.i0(j['id']),
    wallet: _P.i0(j['wallet_id'] ?? j['wallet']),
    transactionType: _P.s(j['transaction_type']),
    category: _P.s(j['category']),
    amount: _P.parseMoney(j['amount']),
    balanceBefore: _P.parseMoney(j['balance_before']),
    balanceAfter: _P.parseMoney(j['balance_after']),
    referenceType: _P.s(j['reference_type']),
    referenceId: _P.i(j['reference_id']),
    status: _P.s(j['status']),
    description: _P.s(j['description']),
    createdAt: _P.dt(j['created_at']),
  );
}

// ============================================================
// دامنهٔ «من و سازمان» — پاسخ GET /wallet/admin/scope/
// جمع‌ها و فهرست دامنه‌ها را فقط بک‌اند می‌سازد (§52؛ UI تصمیمی نمی‌گیرد).
// ============================================================
class WalletScopeAggregate {
  final int walletCount;
  final int balance;
  final int blockedAmount;
  final int availableBalance;

  const WalletScopeAggregate({
    this.walletCount = 0,
    this.balance = 0,
    this.blockedAmount = 0,
    this.availableBalance = 0,
  });

  factory WalletScopeAggregate.fromJson(Map<String, dynamic> j) =>
      WalletScopeAggregate(
        walletCount: _P.i0(j['wallet_count']),
        balance: _P.parseMoney(j['balance']),
        blockedAmount: _P.parseMoney(j['blocked_amount']),
        availableBalance: _P.parseMoney(j['available_balance']),
      );
}

/// یک ردیف مرکز زیرِ دامنهٔ منطقه.
class WalletScopeMember {
  final int walletId;
  final int? centerId;
  final String centerName;
  final int balance;
  final int blockedAmount;
  final int availableBalance;
  final String status;

  const WalletScopeMember({
    required this.walletId,
    this.centerId,
    this.centerName = '',
    this.balance = 0,
    this.blockedAmount = 0,
    this.availableBalance = 0,
    this.status = 'ACTIVE',
  });

  factory WalletScopeMember.fromJson(Map<String, dynamic> j) =>
      WalletScopeMember(
        walletId: _P.i0(j['wallet_id']),
        centerId: _P.i(j['center_id']),
        centerName: _P.s(j['center_name']),
        balance: _P.parseMoney(j['balance']),
        blockedAmount: _P.parseMoney(j['blocked_amount']),
        availableBalance: _P.parseMoney(j['available_balance']),
        status: _P.s(j['status']),
      );
}

/// یک دامنهٔ قابل‌فتح: me | center | region.
class WalletScopeTarget {
  final String kind;
  final int? id;
  final String label;

  /// تعدیل دستی فقط با «مدیریت کل»؛ بقیه موجودی را با شارژ افزایش می‌دهند (§52).
  final bool canAdjust;

  const WalletScopeTarget({
    required this.kind,
    this.id,
    this.label = '',
    this.canAdjust = false,
  });

  factory WalletScopeTarget.fromJson(Map<String, dynamic> j) =>
      WalletScopeTarget(
        kind: _P.s(j['kind']),
        id: _P.i(j['id']),
        label: _P.s(j['label']),
        canAdjust: j['can_adjust'] == true,
      );
}

class WalletScopeModel {
  final String mode;
  final bool adjustable;
  final WalletModel? wallet;
  final int? regionId;
  final String regionName;
  final WalletScopeAggregate? aggregate;
  final List<WalletScopeMember> members;
  final List<WalletScopeTarget> targets;

  const WalletScopeModel({
    this.mode = 'me',
    this.adjustable = false,
    this.wallet,
    this.regionId,
    this.regionName = '',
    this.aggregate,
    this.members = const [],
    this.targets = const [],
  });

  factory WalletScopeModel.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(Object? raw, T Function(Map<String, dynamic>) parse) =>
        raw is List
        ? raw
              .whereType<Map>()
              .map((e) => parse(Map<String, dynamic>.from(e)))
              .toList()
        : const [];
    final wallet = j['wallet'];
    final agg = j['aggregate'];
    return WalletScopeModel(
      mode: _P.s(j['mode']),
      adjustable: j['adjustable'] == true,
      wallet: wallet is Map
          ? WalletModel.fromJson(Map<String, dynamic>.from(wallet))
          : null,
      regionId: _P.i(j['region_id']),
      regionName: _P.s(j['region_name']),
      aggregate: agg is Map
          ? WalletScopeAggregate.fromJson(Map<String, dynamic>.from(agg))
          : null,
      members: list(j['members'], WalletScopeMember.fromJson),
      targets: list(j['targets'], WalletScopeTarget.fromJson),
    );
  }
}

// ============================================================
// Orders
// ============================================================
class OrderItemModel {
  final int id;
  final String itemType;
  final int referenceId;
  final String title;
  final int quantity;
  final int unitPrice;
  final int discountAmount;
  final int finalPrice;

  const OrderItemModel({
    required this.id,
    required this.itemType,
    this.referenceId = 0,
    this.title = '',
    this.quantity = 1,
    this.unitPrice = 0,
    this.discountAmount = 0,
    this.finalPrice = 0,
  });

  String get typeLabel => switch (itemType) {
    'COURSE' => 'دوره آموزشی',
    'TEST' => 'آزمون شخصیت',
    'SUBSCRIPTION' => 'اشتراک',
    'ADDON' => 'افزودنی',
    'WALLET_TOPUP' => 'شارژ کیف پول',
    'SERVICE' => 'خدمت',
    _ => itemType,
  };

  factory OrderItemModel.fromJson(Map<String, dynamic> j) => OrderItemModel(
    id: _P.i0(j['id']),
    itemType: _P.s(j['item_type']),
    referenceId: _P.i0(j['reference_id']),
    title: _P.s(j['title']),
    quantity: _P.i0(j['quantity']),
    unitPrice: _P.parseMoney(j['unit_price']),
    discountAmount: _P.parseMoney(j['discount_amount']),
    finalPrice: _P.parseMoney(j['final_price']),
  );
}

class OrderModel {
  final int id;
  final String orderNumber;
  final String status;
  final int subtotal;
  final int discountAmount;
  final int walletAmount;
  final int taxAmount;
  final int feeAmount;
  final int totalAmount;
  final int payableAmount;
  final int paidAmount;
  final int refundedAmount;
  final String currency;
  final DateTime? expiresAt;
  final DateTime? paidAt;
  final DateTime? cancelledAt;
  final String notes;
  final DateTime? createdAt;
  final List<OrderItemModel> items;
  final String opsKind;
  final bool retryable;
  final String fulfillmentError;
  final String buyerName;
  final String buyerType;
  final int? buyerId;
  final int? paymentId;
  final String trackingCode;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.status = 'PENDING',
    this.subtotal = 0,
    this.discountAmount = 0,
    this.walletAmount = 0,
    this.taxAmount = 0,
    this.feeAmount = 0,
    this.totalAmount = 0,
    this.payableAmount = 0,
    this.paidAmount = 0,
    this.refundedAmount = 0,
    this.currency = 'IRT',
    this.expiresAt,
    this.paidAt,
    this.cancelledAt,
    this.notes = '',
    this.createdAt,
    this.items = const [],
    this.opsKind = '',
    this.retryable = false,
    this.fulfillmentError = '',
    this.buyerName = '—',
    this.buyerType = '',
    this.buyerId,
    this.paymentId,
    this.trackingCode = '',
  });

  bool get isPaid =>
      status == 'PAID' ||
      status == 'PARTIALLY_REFUNDED' ||
      status == 'REFUNDED';
  bool get openStatus => status == 'PENDING' || status == 'AWAITING_PAYMENT';
  bool get cancellable => openStatus;

  /// عنوان خوانا برای کارت/دیالوگ — نه کد ORD.
  String get displayTitle {
    if (items.isEmpty) return 'سفارش';
    final first = items.first;
    final name = first.title.trim().isNotEmpty ? first.title.trim() : first.typeLabel;
    if (items.length == 1) return name;
    return '$name و ${items.length - 1} مورد دیگر';
  }

  /// خط جزئیات اقلام زیر عنوان (نوع · تعداد / فهرست کوتاه).
  String get displayDetails {
    if (items.isEmpty) return '';
    if (items.length == 1) {
      final i = items.first;
      return '${i.typeLabel} · تعداد ${i.quantity}';
    }
    return items
        .map((i) => i.title.trim().isNotEmpty ? i.title.trim() : i.typeLabel)
        .join('، ');
  }

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
    id: _P.i0(j['id']),
    orderNumber: _P.s(j['order_number']),
    status: _P.s(j['status']),
    subtotal: _P.parseMoney(j['subtotal']),
    discountAmount: _P.parseMoney(j['discount_amount']),
    walletAmount: _P.parseMoney(j['wallet_amount']),
    taxAmount: _P.parseMoney(j['tax_amount']),
    feeAmount: _P.parseMoney(j['fee_amount']),
    totalAmount: _P.parseMoney(j['total_amount']),
    payableAmount: _P.parseMoney(j['payable_amount']),
    paidAmount: _P.parseMoney(j['paid_amount']),
    refundedAmount: _P.parseMoney(j['refunded_amount']),
    currency: _P.s(j['currency']),
    expiresAt: _P.dt(j['expires_at']),
    paidAt: _P.dt(j['paid_at']),
    cancelledAt: _P.dt(j['cancelled_at']),
    notes: _P.s(j['notes']),
    createdAt: _P.dt(j['created_at']),
    items: _P.l(j['items']).map(OrderItemModel.fromJson).toList(),
    opsKind: _P.s(j['ops_kind']),
    retryable: _P.b(j['retryable']),
    fulfillmentError: _P.s(j['fulfillment_error']),
    buyerName: _P.s(_P.m(j['buyer'])['name']).isEmpty
        ? '—'
        : _P.s(_P.m(j['buyer'])['name']),
    buyerType: _P.s(_P.m(j['buyer'])['type']),
    buyerId: _P.i(_P.m(j['buyer'])['id']),
    paymentId: _P.i(j['payment_id']),
    trackingCode: _P.s(j['tracking_code']),
  );
}

/// بارگذاری کامل سفارش ادمین — `GET /orders/admin/<id>/`
class OrderDetailModel {
  final OrderModel order;
  final Map<String, dynamic> buyerDetail;
  final List<PaymentModel> payments;
  final List<RefundModel> refunds;
  final List<TimelineStep> timeline;
  final bool canCancel;

  const OrderDetailModel({
    required this.order,
    this.buyerDetail = const {},
    this.payments = const [],
    this.refunds = const [],
    this.timeline = const [],
    this.canCancel = false,
  });

  factory OrderDetailModel.fromJson(Map<String, dynamic> j) => OrderDetailModel(
    order: OrderModel.fromJson(j),
    buyerDetail: _P.m(j['buyer_detail']),
    payments: _P.l(j['payments']).map(PaymentModel.fromJson).toList(),
    refunds: _P.l(j['refunds']).map(RefundModel.fromJson).toList(),
    timeline: _P
        .l(j['timeline'])
        .map((e) => TimelineStep(_P.s(e['label']), _P.dt(e['at'])))
        .toList(),
    canCancel: _P.b(j['can_cancel']),
  );
}

// ============================================================
// Payments / Refunds
// ============================================================
class PaymentModel {
  final int id;
  final int order;
  final String orderNumber;
  final String orderTitle;
  final String customerName;
  final String paymentType;
  final String gateway;
  final int amount;
  final String status;
  final String transactionId;
  final String gatewayTransactionId;
  final String trackingCode;
  final DateTime? verifiedAt;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final String failureCode;
  final String failureReason;
  final Map<String, dynamic> requestPayload;
  final Map<String, dynamic> responsePayload;
  final Map<String, dynamic> metadata;
  final List<RefundModel> refunds;
  final String fulfillmentStatus;

  const PaymentModel({
    required this.id,
    required this.order,
    this.orderNumber = '',
    this.orderTitle = '',
    this.customerName = '',
    this.paymentType = 'GATEWAY',
    this.gateway = '',
    this.amount = 0,
    this.status = 'PENDING',
    this.transactionId = '',
    this.gatewayTransactionId = '',
    this.trackingCode = '',
    this.verifiedAt,
    this.paidAt,
    this.createdAt,
    this.failureCode = '',
    this.failureReason = '',
    this.requestPayload = const {},
    this.responsePayload = const {},
    this.metadata = const {},
    this.refunds = const [],
    this.fulfillmentStatus = '',
  });

  bool get canRetryVerification =>
      status == 'PENDING' || status == 'PROCESSING' || status == 'FAILED';

  /// زیرعنوان خوانا برای drawer/ویزارد — عنوان سفارش یا نام خریدار، نه کد فنی.
  String get displayLabel {
    final title = orderTitle.trim();
    final name = customerName.trim();
    if (title.isNotEmpty && name.isNotEmpty) return '$title — $name';
    if (title.isNotEmpty) return title;
    if (name.isNotEmpty) return name;
    final number = orderNumber.trim();
    if (number.isNotEmpty) return 'سفارش $number';
    return 'پرداخت #$id';
  }

  factory PaymentModel.fromJson(Map<String, dynamic> j) => PaymentModel(
    id: _P.i0(j['id']),
    order: _P.i0(j['order']),
    orderNumber: _P.s(j['order_number']),
    orderTitle: _P.s(j['order_title']),
    customerName: _P.s(j['customer_name']),
    paymentType: _P.s(j['payment_type']),
    gateway: _P.s(j['gateway']),
    amount: _P.parseMoney(j['amount']),
    status: _P.s(j['status']),
    transactionId: _P.s(j['transaction_id']),
    gatewayTransactionId: _P.s(j['gateway_transaction_id']),
    trackingCode: _P.s(j['tracking_code']),
    verifiedAt: _P.dt(j['verified_at']),
    paidAt: _P.dt(j['paid_at']),
    createdAt: _P.dt(j['created_at']),
    failureCode: _P.s(j['failure_code']),
    failureReason: _P.s(j['failure_reason']),
    requestPayload: _P.m(j['request_payload']),
    responsePayload: _P.m(j['response_payload']),
    metadata: _P.m(j['metadata']),
    refunds: _P.l(j['refunds']).map(RefundModel.fromJson).toList(),
    fulfillmentStatus: _P.s(_P.m(j['fulfillment'])['status']),
  );
}

class RefundModel {
  final int id;
  final int payment;
  final int order;
  final String orderNumber;
  final String paymentGateway;
  final int amount;
  final String destination;
  final String status;
  final String reason;
  final DateTime? requestedAt;
  final DateTime? completedAt;

  const RefundModel({
    required this.id,
    required this.payment,
    required this.order,
    this.orderNumber = '',
    this.paymentGateway = '',
    this.amount = 0,
    this.destination = 'WALLET',
    this.status = 'PENDING',
    this.reason = '',
    this.requestedAt,
    this.completedAt,
  });

  factory RefundModel.fromJson(Map<String, dynamic> j) => RefundModel(
    id: _P.i0(j['id']),
    payment: _P.i0(j['payment']),
    order: _P.i0(j['order']),
    orderNumber: _P.s(j['order_number']),
    paymentGateway: _P.s(j['payment_gateway']),
    amount: _P.parseMoney(j['amount']),
    destination: _P.s(j['destination']),
    status: _P.s(j['status']),
    reason: _P.s(j['reason']),
    requestedAt: _P.dt(j['requested_at']),
    completedAt: _P.dt(j['completed_at']),
  );
}

// ============================================================
// Discounts / Campaigns / Wheels
// ============================================================
class DiscountModel {
  final int id;
  final String title;
  final String code;
  final String discountType;
  final double value;
  final int maxAmount;
  final int minOrderAmount;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? usageLimit;
  final int? perCustomerLimit;
  final bool firstPurchaseOnly;
  final String targetType;
  final int? targetId;

  /// {'include': [{'kind': ..., 'ids': []}], 'exclude': [...]} — خالی = هدف کلاسیک
  final Map<String, dynamic> targetRule;

  /// اگر این ردیف کوپن اختصاصیِ خودِ کاربر باشد، شناسهٔ آن کوپن
  final int? grantId;
  final String audienceType;
  final int priority;
  final bool isStackable;
  final String stackGroup;
  final bool isAutomatic;
  final bool isActive;

  const DiscountModel({
    required this.id,
    this.title = '',
    this.code = '',
    this.discountType = 'PERCENT',
    this.value = 0,
    this.maxAmount = 0,
    this.minOrderAmount = 0,
    this.startsAt,
    this.endsAt,
    this.usageLimit,
    this.perCustomerLimit,
    this.firstPurchaseOnly = false,
    this.targetType = 'ALL',
    this.targetId,
    this.targetRule = const {},
    this.grantId,
    this.audienceType = 'ALL',
    this.priority = 0,
    this.isStackable = false,
    this.stackGroup = '',
    this.isAutomatic = false,
    this.isActive = true,
  });

  factory DiscountModel.fromJson(Map<String, dynamic> j) => DiscountModel(
    id: _P.i0(j['id']),
    title: _P.s(j['title']),
    code: _P.s(j['code']),
    discountType: _P.s(j['discount_type']),
    value: _P.d(j['value']) ?? 0,
    maxAmount: _P.parseMoney(j['max_amount']),
    minOrderAmount: _P.parseMoney(j['min_order_amount']),
    startsAt: _P.dt(j['starts_at']),
    endsAt: _P.dt(j['ends_at']),
    usageLimit: _P.i(j['usage_limit']),
    perCustomerLimit: _P.i(j['per_customer_limit']),
    firstPurchaseOnly: _P.b(j['first_purchase_only']),
    targetType: _P.s(j['target_type']),
    targetId: _P.i(j['target_id']),
    targetRule: j['target_rule'] is Map<String, dynamic>
        ? j['target_rule'] as Map<String, dynamic>
        : const {},
    grantId: _P.i(j['grant_id']),
    audienceType: _P.s(j['audience_type']),
    priority: _P.i0(j['priority']),
    isStackable: _P.b(j['is_stackable']),
    stackGroup: _P.s(j['stack_group']),
    isAutomatic: _P.b(j['is_automatic']),
    isActive: _P.b(j['is_active']),
  );
}

/// ظاهر کمپین/گردونه — آینهٔ طرح `campaigns/display.py` در بک‌اند.
///
/// قوانین هرگز اینجا ذخیره نمی‌شوند؛ آن‌ها از `rules` سرور خوانده می‌شوند.
class CampaignDisplayConfig {
  const CampaignDisplayConfig({
    this.color = '',
    this.badgeText = '',
    this.badgeIcon = '',
    this.ctaLabel = '',
    this.ctaTarget = ctaTargetCampaign,
    this.ctaUrl = '',
    this.heroHeading = '',
    this.heroCaption = '',
    this.ctaNote = '',
    this.shareText = '',
    this.shareEnabled = false,
  });

  static const ctaTargetCampaign = 'campaign';
  static const ctaTargetWheel = 'wheel';
  static const ctaTargetExternal = 'external';

  final String color;
  final String badgeText;
  final String badgeIcon;
  final String ctaLabel;
  final String ctaTarget;
  final String ctaUrl;
  final String heroHeading;
  final String heroCaption;
  final String ctaNote;
  final String shareText;
  final bool shareEnabled;

  factory CampaignDisplayConfig.fromConfig(Map<String, dynamic> cfg) {
    final badge = Map<String, dynamic>.from(
      cfg['badge'] is Map ? cfg['badge'] as Map : const {},
    );
    final cta = Map<String, dynamic>.from(
      cfg['cta'] is Map ? cfg['cta'] as Map : const {},
    );
    final target = _P.s(cta['target']);
    return CampaignDisplayConfig(
      color: _P.s(cfg['color']),
      badgeText: _P.s(badge['text']),
      badgeIcon: _P.s(badge['icon']),
      ctaLabel: _P.s(cta['label']),
      ctaTarget: target.isEmpty ? ctaTargetCampaign : target,
      ctaUrl: _P.s(cta['url']),
      heroHeading: _P.s(cfg['hero_heading']),
      heroCaption: _P.s(cfg['hero_caption']),
      ctaNote: _P.s(cfg['cta_note']),
      shareText: _P.s(cfg['share_text']),
      shareEnabled: _P.b(cfg['share_enabled']),
    );
  }

  Map<String, dynamic> toConfig() => {
    'color': color,
    'badge': {'text': badgeText, 'icon': badgeIcon},
    'cta': {'label': ctaLabel, 'target': ctaTarget, 'url': ctaUrl},
    'hero_heading': heroHeading,
    'hero_caption': heroCaption,
    'cta_note': ctaNote,
    'share_text': shareText,
    'share_enabled': shareEnabled,
  };
}

/// مرحلهٔ چالش مأموریتی — نگاشت `StageAdminSerializer`.
class ChallengeStageModel {
  final int id;
  final int campaign;
  final int order;
  final String title;
  final String description;
  final String missionType;
  final int targetValue;
  final String rewardKind;
  final int? rewardValue;
  final String mission;
  final String rewardPhrase;

  const ChallengeStageModel({
    required this.id,
    this.campaign = 0,
    this.order = 1,
    this.title = '',
    this.description = '',
    this.missionType = 'ANY_PURCHASE',
    this.targetValue = 1,
    this.rewardKind = 'WHEEL_CHANCE',
    this.rewardValue,
    this.mission = '',
    this.rewardPhrase = '',
  });

  factory ChallengeStageModel.fromJson(Map<String, dynamic> j) =>
      ChallengeStageModel(
        id: _P.i0(j['id']),
        campaign: _P.i0(j['campaign']),
        order: _P.i0(j['order']),
        title: _P.s(j['title']),
        description: _P.s(j['description']),
        missionType: _P.s(j['mission_type']),
        targetValue: _P.i0(j['target_value']),
        rewardKind: _P.s(j['reward_kind']),
        rewardValue: _P.i(j['reward_value']),
        mission: _P.s(j['mission']),
        rewardPhrase: _P.s(j['reward_phrase']),
      );

  Map<String, dynamic> toPayload() => {
    'order': order,
    'title': title,
    'description': description,
    'mission_type': missionType,
    'target_value': targetValue,
    'reward_kind': rewardKind,
    if (rewardKind == 'WHEEL_CHANCE')
      'reward_value': null
    else
      'reward_value': rewardValue,
  };
}

/// بلوک بودجهٔ کمپین/گردونه روی کیف‌پول مرکز یا منطقه — همان `budget` سرور.
class BudgetBlockModel {
  const BudgetBlockModel({
    this.owed = 0,
    this.held = 0,
    this.gap = 0,
    this.ownerType = '',
    this.ownerId,
    this.ownerName = '',
    this.ownerBalance,
    this.ownerAvailable,
  });

  /// مبلغی که باید همین حالا بلوک باشد (سقف − مصرف‌شده، یا مجموع ریسک قطعه‌ها).
  final int owed;
  final int held;
  final int gap;

  /// `center` / `region` / '' — صاحب پول را فقط سرور تعیین می‌کند.
  final String ownerType;
  final int? ownerId;
  final String ownerName;
  final int? ownerBalance;
  final int? ownerAvailable;

  static const empty = BudgetBlockModel();

  bool get hasOwner => ownerId != null;
  bool get covered => gap <= 0;
  String get ownerLabel => switch (ownerType) {
    'center' => 'مرکز',
    'region' => 'موسسه',
    _ => '',
  };

  factory BudgetBlockModel.fromJson(Map<String, dynamic> j) => BudgetBlockModel(
    owed: _P.parseMoney(j['budget_required']),
    held: _P.parseMoney(j['budget_held']),
    gap: _P.parseMoney(j['budget_gap']),
    ownerType: _P.s(j['funding_owner_type']),
    ownerId: _P.i(j['funding_owner_id']),
    ownerName: _P.s(j['funding_owner_name']),
    ownerBalance: j['owner_balance'] == null
        ? null
        : _P.parseMoney(j['owner_balance']),
    ownerAvailable: j['owner_available_balance'] == null
        ? null
        : _P.parseMoney(j['owner_available_balance']),
  );
}

class CampaignModel {
  final int id;
  final String code;
  final String title;
  final String description;
  final String campaignType;

  /// برچسب فارسی نوع کمپین — همان `get_campaign_type_display` سرور.
  final String typeLabel;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final Map<String, dynamic> conditions;
  final Map<String, dynamic> engineConfig;
  final int budgetLimit;
  final int spentAmount;

  /// بلوک بودجه روی کیف‌پول مرکز/منطقه — سرور آن را از دفتر کل می‌خواند.
  final BudgetBlockModel budget;

  /// دامنهٔ تأمین مالی؛ سرور فقط یکی را پر می‌کند و هر دو null یعنی عمومی.
  final int? center;
  final int? region;
  final int? usageLimit;
  final int? perCustomerLimit;
  final int priority;
  final String status;
  final CampaignDisplayConfig display;
  final String? bannerImage;
  final List<String> rules;
  final bool showInList;
  final bool isFeatured;
  final int showcaseOrder;

  /// روزهای باقی‌مانده — بک‌اند می‌شمارد تا ساعت دستگاه معتبر نباشد.
  final int? daysLeft;

  const CampaignModel({
    required this.id,
    this.code = '',
    this.title = '',
    this.description = '',
    this.campaignType = 'REWARD',
    this.typeLabel = '',
    this.startsAt,
    this.endsAt,
    this.conditions = const {},
    this.engineConfig = const {},
    this.budgetLimit = 0,
    this.spentAmount = 0,
    this.budget = const BudgetBlockModel(),
    this.center,
    this.region,
    this.usageLimit,
    this.perCustomerLimit,
    this.priority = 0,
    this.status = 'DRAFT',
    this.display = const CampaignDisplayConfig(),
    this.bannerImage,
    this.rules = const [],
    this.showInList = true,
    this.isFeatured = false,
    this.showcaseOrder = 0,
    this.daysLeft,
  });

  String get engineMode => _P.s(engineConfig['mode']);
  bool get hasEngine => engineMode == 'LADDER' || engineMode == 'PER_UNIT';
  List<dynamic> get engineTiers =>
      engineConfig['tiers'] is List ? engineConfig['tiers'] as List : const [];
  int get perUnitAmount => _P.i0(engineConfig['amount']);
  int? get perUnitMax => _P.i(engineConfig['max_grants']);
  List<dynamic> get perUnitGrants => engineConfig['grants'] is List
      ? engineConfig['grants'] as List
      : const [];

  factory CampaignModel.fromJson(Map<String, dynamic> j) => CampaignModel(
    id: _P.i0(j['id']),
    code: _P.s(j['code']),
    title: _P.s(j['title']),
    description: _P.s(j['description']),
    campaignType: _P.s(j['campaign_type']),
    typeLabel: _P.s(j['type_label']),
    startsAt: _P.dt(j['starts_at']),
    endsAt: _P.dt(j['ends_at']),
    conditions: _P.m(j['conditions']),
    engineConfig: _P.m(j['engine_config']),
    budgetLimit: _P.parseMoney(j['budget_limit']),
    spentAmount: _P.parseMoney(j['spent_amount']),
    budget: BudgetBlockModel.fromJson(_P.m(j['budget'])),
    center: _P.i(j['center']),
    region: _P.i(j['region']),
    usageLimit: _P.i(j['usage_limit']),
    perCustomerLimit: _P.i(j['per_customer_limit']),
    priority: _P.i0(j['priority']),
    status: _P.s(j['status']),
    display: CampaignDisplayConfig.fromConfig(_P.m(j['display_config'])),
    bannerImage: j['banner_image'] == null ? null : _P.s(j['banner_image']),
    rules: _P.ss(j['rules']),
    showInList: j['show_in_list'] == null ? true : _P.b(j['show_in_list']),
    isFeatured: _P.b(j['is_featured']),
    showcaseOrder: _P.i0(j['showcase_order']),
    daysLeft: _P.i(j['days_left']),
  );
}

/// پیشرفت واقعی مشتری در موتور کمپین — کلیدها بسته به حالت پر می‌شوند.
class CampaignProgressModel {
  const CampaignProgressModel({
    this.mode = '',
    this.creditedAmount = 0,
    this.ratio = 0,
    this.tierReached = 0,
    this.tierTotal = 0,
    this.nextThreshold,
    this.unitsEarned = 0,
    this.unitsGranted = 0,
    this.maxGrants,
    this.unitAmount,
  });

  final String mode;
  final int creditedAmount;

  /// ۰..۱ — نوار پیشرفت بدون محاسبهٔ سمت UI.
  final double ratio;
  final int tierReached;
  final int tierTotal;
  final int? nextThreshold;
  final int unitsEarned;
  final int unitsGranted;
  final int? maxGrants;
  final int? unitAmount;

  bool get hasEngine => mode == 'LADDER' || mode == 'PER_UNIT';
  bool get reachedCap =>
      mode == 'PER_UNIT' && maxGrants != null && unitsGranted >= maxGrants!;

  static const empty = CampaignProgressModel();

  factory CampaignProgressModel.fromJson(Map<String, dynamic> j) =>
      CampaignProgressModel(
        mode: _P.s(j['mode']),
        creditedAmount: _P.i0(j['credited_amount']),
        ratio: (j['ratio'] as num?)?.toDouble() ?? 0,
        tierReached: _P.i0(j['tier_reached']),
        tierTotal: _P.i0(j['tier_total']),
        nextThreshold: _P.i(j['next_threshold']),
        unitsEarned: _P.i0(j['units_earned']),
        unitsGranted: _P.i0(j['units_granted']),
        maxGrants: _P.i(j['max_grants']),
        unitAmount: _P.i(j['amount']),
      );
}

/// خلاصهٔ مراحل چالش — همان `summary` بک‌اند.
class ChallengeSummaryModel {
  const ChallengeSummaryModel({
    this.total = 0,
    this.completed = 0,
    this.granted = 0,
    this.claimable = 0,
    this.finished = false,
  });

  final int total;
  final int completed;
  final int granted;
  final int claimable;
  final bool finished;

  factory ChallengeSummaryModel.fromJson(Map<String, dynamic> j) =>
      ChallengeSummaryModel(
        total: _P.i0(j['total']),
        completed: _P.i0(j['completed']),
        granted: _P.i0(j['granted']),
        claimable: _P.i0(j['claimable']),
        finished: _P.b(j['finished']),
      );
}

/// مرحلهٔ چالش از دید مشتری: پیشرفت زنده + وضعیت دریافت.
class ChallengeStageState {
  const ChallengeStageState({
    this.id = 0,
    this.order = 1,
    this.title = '',
    this.description = '',
    this.missionType = '',
    this.mission = '',
    this.targetValue = 1,
    this.progressValue = 0,
    this.completed = false,
    this.unlocked = false,
    this.granted = false,
    this.claimable = false,
    this.rewardKind = '',
    this.rewardValue,
    this.rewardPhrase = '',
  });

  final int id;
  final int order;
  final String title;
  final String description;
  final String missionType;

  /// جملهٔ آمادهٔ نمایش تکلیف، از بک‌اند.
  final String mission;
  final int targetValue;
  final int progressValue;
  final bool completed;
  final bool unlocked;
  final bool granted;
  final bool claimable;
  final String rewardKind;
  final int? rewardValue;

  /// جملهٔ آمادهٔ نمایش جایزه، از بک‌اند.
  final String rewardPhrase;

  bool get wheelChance => rewardKind == 'WHEEL_CHANCE';
  double get ratio =>
      targetValue <= 0 ? 0 : (progressValue / targetValue).clamp(0.0, 1.0);

  factory ChallengeStageState.fromJson(Map<String, dynamic> j) {
    final reward = _P.m(j['reward']);
    final kind = reward.isEmpty ? _P.s(j['reward_kind']) : _P.s(reward['kind']);
    final target = _P.i0(j['target_value']);
    return ChallengeStageState(
      id: _P.i0(j['id']),
      order: _P.i0(j['order']),
      title: _P.s(j['title']),
      description: _P.s(j['description']),
      missionType: _P.s(j['mission_type']),
      mission: _P.s(j['mission']),
      targetValue: target == 0 ? 1 : target,
      progressValue: _P.i0(j['progress_value']),
      completed: _P.b(j['completed']),
      unlocked: j['unlocked'] == null ? true : _P.b(j['unlocked']),
      granted: _P.b(j['granted']),
      claimable: _P.b(j['claimable']),
      rewardKind: kind,
      rewardValue: reward.isEmpty
          ? _P.i(j['reward_value'])
          : _P.i(reward['value']),
      rewardPhrase: _P.s(j['reward_phrase']),
    );
  }
}

/// پاسخ `campaigns/challenges/<id>/` و `.../claim/`.
class ChallengeStateModel {
  const ChallengeStateModel({
    this.campaignId = 0,
    this.campaign,
    this.inviteCode = '',
    this.stages = const [],
    this.summary = const ChallengeSummaryModel(),
    this.awarded = const [],
  });

  final int campaignId;
  final CampaignModel? campaign;
  final String inviteCode;
  final List<ChallengeStageState> stages;
  final ChallengeSummaryModel summary;

  /// جوایز همین لحظهٔ دریافت‌شده (پاسخ claim).
  final List<Map<String, dynamic>> awarded;

  factory ChallengeStateModel.fromJson(Map<String, dynamic> j) {
    final c = j['campaign'];
    return ChallengeStateModel(
      campaignId: _P.i0(j['campaign_id']),
      campaign: c is Map
          ? CampaignModel.fromJson(Map<String, dynamic>.from(c))
          : null,
      inviteCode: _P.s(j['invite_code']),
      stages: _P
          .l(j['stages'])
          .whereType<Map<String, dynamic>>()
          .map(ChallengeStageState.fromJson)
          .toList(),
      summary: ChallengeSummaryModel.fromJson(_P.m(j['summary'])),
      awarded: _P.l(j['awarded']).whereType<Map<String, dynamic>>().toList(),
    );
  }
}

/// کد دعوت مشتری + تعداد پذیرفته‌شده‌ها.
class ChallengeInviteModel {
  const ChallengeInviteModel({this.code = '', this.accepted = 0});

  final String code;
  final int accepted;

  factory ChallengeInviteModel.fromJson(Map<String, dynamic> j) =>
      ChallengeInviteModel(
        code: _P.s(j['code']),
        accepted: _P.i0(j['accepted']),
      );
}

/// کارت کمپین در صفحهٔ کمپین‌ها.
class CampaignShowcaseCard {
  const CampaignShowcaseCard({
    required this.campaign,
    this.progress = CampaignProgressModel.empty,
    this.challenge,
  });

  final CampaignModel campaign;
  final CampaignProgressModel progress;
  final ChallengeSummaryModel? challenge;

  bool get isChallenge => (challenge?.total ?? 0) > 0;

  factory CampaignShowcaseCard.fromJson(Map<String, dynamic> j) {
    final ch = j['challenge'];
    return CampaignShowcaseCard(
      campaign: CampaignModel.fromJson(j),
      progress: CampaignProgressModel.fromJson(_P.m(j['progress'])),
      challenge: ch is Map
          ? ChallengeSummaryModel.fromJson(Map<String, dynamic>.from(ch))
          : null,
    );
  }
}

/// پاسخ `campaigns/showcase/` — شمارنده‌ها + کارت‌ها + گردونه‌های ویترین.
class CampaignShowcaseModel {
  const CampaignShowcaseModel({
    this.myCount = 0,
    this.activeCount = 0,
    this.receivableCount = 0,
    this.campaigns = const [],
    this.wheels = const [],
  });

  final int myCount;
  final int activeCount;
  final int receivableCount;
  final List<CampaignShowcaseCard> campaigns;
  final List<WheelModel> wheels;

  List<CampaignShowcaseCard> get featured =>
      campaigns.where((c) => c.campaign.isFeatured).toList();

  factory CampaignShowcaseModel.fromJson(Map<String, dynamic> j) {
    final counters = _P.m(j['counters']);
    return CampaignShowcaseModel(
      myCount: _P.i0(counters['my']),
      activeCount: _P.i0(counters['active']),
      receivableCount: _P.i0(counters['receivable']),
      campaigns: _P
          .l(j['campaigns'])
          .whereType<Map<String, dynamic>>()
          .map(CampaignShowcaseCard.fromJson)
          .toList(),
      wheels: _P
          .l(j['wheels'])
          .whereType<Map<String, dynamic>>()
          .map(WheelModel.fromJson)
          .toList(),
    );
  }
}

class SegmentModel {
  final int id;
  final String title;
  final String color;
  final String icon;
  final String rewardType;

  /// زیرنویس فارسی جایزه — از سرور (نوع + مبلغ واقعی).
  final String rewardDisplay;
  final int? rewardValue;
  final int? rewardReferenceId;
  final int weight;
  final int? maxWins;
  final int currentWins;
  final int? dailyMaxWins;
  final bool isGuaranteed;
  final bool isActive;

  /// ترتیب نمایش قطعه — همان `sort_order` بک‌اند.
  final int sortOrder;

  /// مبلغی که همین قطعه روی کیف‌پول مرکز/منطقه قفل می‌کند — صفر برای جایزهٔ غیرریالی.
  final int exposure;

  const SegmentModel({
    required this.id,
    this.title = '',
    this.color = '',
    this.icon = '',
    this.rewardType = 'NOTHING',
    this.rewardDisplay = '',
    this.rewardValue,
    this.rewardReferenceId,
    this.weight = 1,
    this.maxWins,
    this.currentWins = 0,
    this.dailyMaxWins,
    this.isGuaranteed = false,
    this.isActive = true,
    this.sortOrder = 0,
    this.exposure = 0,
  });

  bool get hasInventory => maxWins == null || currentWins < maxWins!;

  factory SegmentModel.fromJson(Map<String, dynamic> j) => SegmentModel(
    id: _P.i0(j['id']),
    title: _P.s(j['title']),
    color: _P.s(j['color']),
    icon: _P.s(j['icon']),
    rewardType: _P.s(j['reward_type']),
    rewardDisplay: _P.s(j['reward_display']),
    rewardValue: _P.i(j['reward_value']),
    rewardReferenceId: _P.i(j['reward_reference_id']),
    weight: _P.i0(j['weight']),
    maxWins: _P.i(j['max_wins']),
    currentWins: _P.i0(j['current_wins']),
    dailyMaxWins: _P.i(j['daily_max_wins']),
    isGuaranteed: _P.b(j['is_guaranteed']),
    isActive: _P.b(j['is_active']),
    sortOrder: _P.i0(j['sort_order']),
    exposure: _P.parseMoney(j['exposure']),
  );
}

/// یک راه واقعی دریافت شانس چرخش — از موتور کمپین یا مرحلهٔ چالش.
class ChanceWayModel {
  const ChanceWayModel({
    this.key = '',
    this.title = '',
    this.bonus = 1,
    this.cap,
  });

  /// نوع مأموریت (PURCHASE/INVITE_ACCEPTED/…) — فقط برای انتخاب آیکن.
  final String key;
  final String title;
  final int bonus;
  final int? cap;

  factory ChanceWayModel.fromJson(Map<String, dynamic> j) => ChanceWayModel(
    key: _P.s(j['key']),
    title: _P.s(j['title']),
    bonus: _P.i0(j['bonus']) == 0 ? 1 : _P.i0(j['bonus']),
    cap: _P.i(j['cap']),
  );
}

class WheelModel {
  final int id;
  final int? campaign;
  final String title;
  final String description;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int maxSpinPerCustomer;
  final int maxSpinPerDay;
  final bool isActive;
  final List<SegmentModel> segments;
  final CampaignDisplayConfig display;
  final String? bannerImage;
  final List<String> rules;
  final bool showInList;
  final bool isFeatured;
  final int showcaseOrder;

  /// شرکت‌کنندگان واقعی، تعداد قطعه و راه‌های شانس — همه از سرور.
  final int participants;
  final int segmentCount;
  final List<ChanceWayModel> chanceWays;

  /// دامنهٔ تأمین مالی گردونه؛ null یعنی از کمپین والد به‌میراث می‌برد.
  final int? center;
  final int? region;

  /// جمع ریسک قطعه‌های ریالی و مقدار قفل‌شده روی کیف‌پول صاحب بودجه.
  final BudgetBlockModel budget;

  const WheelModel({
    required this.id,
    this.campaign,
    this.center,
    this.region,
    this.title = '',
    this.description = '',
    this.startsAt,
    this.endsAt,
    this.maxSpinPerCustomer = 1,
    this.maxSpinPerDay = 1,
    this.isActive = true,
    this.segments = const [],
    this.display = const CampaignDisplayConfig(),
    this.bannerImage,
    this.rules = const [],
    this.showInList = true,
    this.isFeatured = false,
    this.showcaseOrder = 0,
    this.participants = 0,
    this.segmentCount = 0,
    this.chanceWays = const [],
    this.budget = const BudgetBlockModel(),
  });

  factory WheelModel.fromJson(Map<String, dynamic> j) => WheelModel(
    id: _P.i0(j['id']),
    campaign: _P.i(j['campaign']),
    center: _P.i(j['center']),
    region: _P.i(j['region']),
    title: _P.s(j['title']),
    description: _P.s(j['description']),
    startsAt: _P.dt(j['starts_at']),
    endsAt: _P.dt(j['ends_at']),
    maxSpinPerCustomer: _P.i0(j['max_spin_per_customer']),
    maxSpinPerDay: _P.i0(j['max_spin_per_day']),
    isActive: _P.b(j['is_active']),
    segments: _P.l(j['segments']).map(SegmentModel.fromJson).toList(),
    display: CampaignDisplayConfig.fromConfig(_P.m(j['display_config'])),
    bannerImage: j['banner_image'] == null ? null : _P.s(j['banner_image']),
    rules: _P.ss(j['rules']),
    showInList: j['show_in_list'] == null ? true : _P.b(j['show_in_list']),
    isFeatured: _P.b(j['is_featured']),
    showcaseOrder: _P.i0(j['showcase_order']),
    participants: _P.i0(j['participants']),
    segmentCount: _P.i0(j['segment_count']),
    chanceWays: _P
        .l(j['chance_ways'])
        .whereType<Map<String, dynamic>>()
        .map(ChanceWayModel.fromJson)
        .toList(),
    budget: BudgetBlockModel.fromJson(_P.m(j['budget'])),
  );
}

class SpinModel {
  final int id;
  final int wheel;
  final String customerName;
  final String segmentTitle;
  final String rewardType;
  final String status;
  final String deliveryStatus;
  final DateTime? spunAt;
  final DateTime? grantedAt;

  const SpinModel({
    required this.id,
    required this.wheel,
    this.customerName = '',
    this.segmentTitle = '',
    this.rewardType = '',
    this.status = 'PENDING',
    this.deliveryStatus = 'NOT_REQUIRED',
    this.spunAt,
    this.grantedAt,
  });

  bool get grantFailed => status == 'FAILED';
  bool get isPhysical => rewardType == 'PHYSICAL';

  factory SpinModel.fromJson(Map<String, dynamic> j) => SpinModel(
    id: _P.i0(j['id']),
    wheel: _P.i0(j['wheel']),
    customerName: _P.s(j['customer_name']),
    segmentTitle: _P.s(j['segment_title']),
    rewardType: _P.s(j['reward_type']),
    status: _P.s(j['status']),
    deliveryStatus: _P.s(j['delivery_status']),
    spunAt: _P.dt(j['spun_at']),
    grantedAt: _P.dt(j['reward_granted_at']),
  );
}

/// یک نقطهٔ روزانه از `GET /wheels/admin/<id>/stats/`
class WheelDailyStat {
  final String date;
  final int spins;
  final int wins;

  const WheelDailyStat({required this.date, this.spins = 0, this.wins = 0});

  factory WheelDailyStat.fromJson(Map<String, dynamic> j) => WheelDailyStat(
    date: _P.s(j['date']),
    spins: _P.i0(j['spins']),
    wins: _P.i0(j['wins']),
  );
}

/// آمار صفحهٔ مدیریت گردونه — KPIها + سری ۱۴ روزه
class WheelStatsModel {
  final int totalSpins;
  final int winners;
  final int noPrize;
  final int prizeCost;
  final List<WheelDailyStat> daily;

  const WheelStatsModel({
    this.totalSpins = 0,
    this.winners = 0,
    this.noPrize = 0,
    this.prizeCost = 0,
    this.daily = const [],
  });

  factory WheelStatsModel.fromJson(Map<String, dynamic> j) => WheelStatsModel(
    totalSpins: _P.i0(j['total_spins']),
    winners: _P.i0(j['winners']),
    noPrize: _P.i0(j['no_prize']),
    prizeCost: _P.parseMoney(j['prize_cost']),
    daily: _P.l(j['daily']).map(WheelDailyStat.fromJson).toList(),
  );
}

// ============================================================
// Customer Commerce — Pricing / Preview / Purchase / Coupon / Spin
// (نگاشت مستقیم پاسخ بک‌اند؛ هیچ مبلغی اینجا محاسبه نمی‌شود — §55)
// ============================================================

class DiscountLineModel {
  final int id;
  final String code;
  final String title;
  final int amount;

  const DiscountLineModel({
    this.id = 0,
    this.code = '',
    this.title = '',
    this.amount = 0,
  });

  factory DiscountLineModel.fromJson(Map<String, dynamic> j) =>
      DiscountLineModel(
        id: _P.i0(j['id']),
        code: _P.s(j['code']),
        title: _P.s(j['title']),
        amount: _P.parseMoney(j['amount']),
      );
}

/// آیتم تأییدشده در پاسخ Order Preview (شکاف #21 — Server authoritative).
class PreviewItemModel {
  final String itemType;
  final int referenceId;
  final String title;
  final int quantity;
  final int unitPrice;
  final int discountAmount;
  final int finalPrice;
  final bool available;
  final bool subscriptionCovered;

  const PreviewItemModel({
    this.itemType = '',
    this.referenceId = 0,
    this.title = '',
    this.quantity = 1,
    this.unitPrice = 0,
    this.discountAmount = 0,
    this.finalPrice = 0,
    this.available = true,
    this.subscriptionCovered = false,
  });

  factory PreviewItemModel.fromJson(Map<String, dynamic> j) => PreviewItemModel(
    itemType: _P.s(j['item_type']),
    referenceId: _P.i0(j['reference_id']),
    title: _P.s(j['title']),
    quantity: _P.i0(j['quantity']),
    unitPrice: _P.parseMoney(j['unit_price']),
    discountAmount: _P.parseMoney(j['discount_amount']),
    finalPrice: _P.parseMoney(j['final_price']),
    available: j['available'] == true,
    subscriptionCovered: _P.b(j['subscription_covered']),
  );

  String get key => '$itemType:$referenceId';

  String get typeLabel => switch (itemType) {
    'COURSE' => 'دوره آموزشی',
    'TEST' => 'آزمون شخصیت',
    'SUBSCRIPTION' => 'اشتراک',
    'ADDON' => 'افزودنی',
    'WALLET_TOPUP' => 'شارژ کیف پول',
    'SERVICE' => 'خدمت',
    _ => itemType,
  };
}

/// PricingBreakdown بک‌اند (orders/preview و پاسخ purchase/topup).
class PricingModel {
  final int subtotal;
  final List<DiscountLineModel> discounts;
  final int discountAmount;
  final int coverageAmount;
  final int taxAmount;
  final int feeAmount;
  final int totalAmount;
  final int walletUsable;
  final int walletAmount;
  final int payableAmount;
  final String currency;
  final List<PreviewItemModel> items;

  const PricingModel({
    this.subtotal = 0,
    this.discounts = const [],
    this.discountAmount = 0,
    this.coverageAmount = 0,
    this.taxAmount = 0,
    this.feeAmount = 0,
    this.totalAmount = 0,
    this.walletUsable = 0,
    this.walletAmount = 0,
    this.payableAmount = 0,
    this.currency = 'IRT',
    this.items = const [],
  });

  factory PricingModel.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const PricingModel();
    return PricingModel(
      subtotal: _P.parseMoney(j['subtotal']),
      discounts: _P.l(j['discounts']).map(DiscountLineModel.fromJson).toList(),
      discountAmount: _P.parseMoney(j['discount_amount']),
      coverageAmount: _P.parseMoney(j['coverage_amount']),
      taxAmount: _P.parseMoney(j['tax_amount']),
      feeAmount: _P.parseMoney(j['fee_amount']),
      totalAmount: _P.parseMoney(j['total_amount']),
      walletUsable: _P.parseMoney(j['wallet_usable']),
      walletAmount: _P.parseMoney(j['wallet_amount']),
      payableAmount: _P.parseMoney(j['payable_amount']),
      currency: _P.s(j['currency']).isEmpty ? 'IRT' : _P.s(j['currency']),
      items: _P.l(j['items']).map(PreviewItemModel.fromJson).toList(),
    );
  }

  /// باقیمانده‌ای که درگاه باید دریافت کند (motalagh be gateway).
  int get gatewayAmount =>
      (payableAmount - walletAmount) < 0 ? 0 : payableAmount - walletAmount;
  bool get needsPayment => gatewayAmount > 0;
}

/// پاسخ مشترک purchase / topup / upgrade با پرداخت:
/// order ساخته شده و payment_url (در صورت نیاز به پرداخت) از سرور می‌آید.
class OrderPaymentResult {
  final int? orderId;
  final String orderNumber;
  final String status;
  final int payableAmount;
  final bool paymentRequired;
  final int? paymentId;
  final String paymentUrl;
  final int upgradeCredit;
  final WalletTxModel? transaction;
  final PricingModel? pricing;

  const OrderPaymentResult({
    this.orderId,
    this.orderNumber = '',
    this.status = '',
    this.payableAmount = 0,
    this.paymentRequired = false,
    this.paymentId,
    this.paymentUrl = '',
    this.upgradeCredit = 0,
    this.transaction,
    this.pricing,
  });

  factory OrderPaymentResult.fromJson(Map<String, dynamic> j) =>
      OrderPaymentResult(
        orderId: _P.i(j['order_id'] ?? j['order']),
        orderNumber: _P.s(j['order_number']),
        status: _P.s(j['status']),
        payableAmount: _P.parseMoney(j['payable_amount']),
        paymentRequired: j['payment_required'] == true,
        paymentId: _P.i(j['payment_id']),
        paymentUrl: _P.s(j['payment_url']),
        upgradeCredit: _P.parseMoney(j['upgrade_credit']),
        transaction: j['transaction'] is Map<String, dynamic>
            ? WalletTxModel.fromJson(_P.m(j['transaction']))
            : null,
        pricing: j['pricing'] is Map<String, dynamic>
            ? PricingModel.fromJson(_P.m(j['pricing']))
            : null,
      );
}

/// پاسخ POST /subscriptions/<id>/upgrade/preview/ — تمام مبالغ از سرور.
class UpgradePreviewModel {
  final int currentPlanId;
  final String currentPlanTitle;
  final int targetPlanId;
  final String targetPlanTitle;
  final int remainingDays;
  final int totalDays;
  final int remainingValue;
  final int targetPrice;
  final int discount;
  final int finalUpgradePrice;
  final String currency;

  const UpgradePreviewModel({
    this.currentPlanId = 0,
    this.currentPlanTitle = '',
    this.targetPlanId = 0,
    this.targetPlanTitle = '',
    this.remainingDays = 0,
    this.totalDays = 0,
    this.remainingValue = 0,
    this.targetPrice = 0,
    this.discount = 0,
    this.finalUpgradePrice = 0,
    this.currency = 'IRT',
  });

  factory UpgradePreviewModel.fromJson(Map<String, dynamic> j) =>
      UpgradePreviewModel(
        currentPlanId: _P.i0(j['current_plan_id']),
        currentPlanTitle: _P.s(j['current_plan_title']),
        targetPlanId: _P.i0(j['target_plan_id']),
        targetPlanTitle: _P.s(j['target_plan_title']),
        remainingDays: _P.i0(j['remaining_days']),
        totalDays: _P.i0(j['total_days']),
        remainingValue: _P.parseMoney(j['remaining_value']),
        targetPrice: _P.parseMoney(j['target_price']),
        discount: _P.parseMoney(j['discount']),
        finalUpgradePrice: _P.parseMoney(j['final_upgrade_price']),
        currency: _P.s(j['currency']),
      );
}

/// عضو catalog قابلیت‌های کاربر — GET /subscriptions/my/features/
class FeatureCatalogItem {
  final String code;
  final String title;
  final String featureType;
  final String unit;
  final bool isMetered;
  final bool unlimited;
  final double limit;
  final double used;
  final double reserved;
  final double? remaining;
  final int minIntervalDays;
  final DateTime? nextAvailableAt;
  final String grantedByLevel;

  const FeatureCatalogItem({
    this.code = '',
    this.title = '',
    this.featureType = 'QUOTA',
    this.unit = '',
    this.isMetered = true,
    this.unlimited = false,
    this.limit = 0,
    this.used = 0,
    this.reserved = 0,
    this.remaining,
    this.minIntervalDays = 0,
    this.nextAvailableAt,
    this.grantedByLevel = '',
  });

  factory FeatureCatalogItem.fromJson(Map<String, dynamic> j) =>
      FeatureCatalogItem(
        code: _P.s(j['code']),
        title: _P.s(j['title']),
        featureType: _P.s(j['feature_type']),
        unit: _P.s(j['unit']),
        isMetered: _P.b(j['is_metered']),
        unlimited: _P.b(j['unlimited']),
        limit: _P.d(j['limit']) ?? 0,
        used: _P.d(j['used']) ?? 0,
        reserved: _P.d(j['reserved']) ?? 0,
        remaining: _P.d(j['remaining']),
        minIntervalDays: _P.i0(j['min_interval_days']),
        nextAvailableAt: _P.dt(j['next_available_at']),
        grantedByLevel: _P.s(_P.m(j['granted_by'])['level']),
      );

  /// فاصلهٔ قابلیت («هر N روز یک بار»): اگر سرور زمانِ آزادشدن داده،
  /// یعنی سهمیه هست ولی هنوز از آخرین مصرف واقعی نگذشته است.
  bool get onCooldown =>
      nextAvailableAt != null && nextAvailableAt!.isAfter(DateTime.now());

  Duration? get cooldownRemaining =>
      onCooldown ? nextAvailableAt!.difference(DateTime.now()) : null;
}

/// وضعیت یک کلید `module.feature` برای صاحب زنجیره (متقاضی ← مرکز ← منطقه).
/// سطوح پایین‌تر فقط کاهنده‌اند؛ `grantedByLevel` می‌گوید چه کسی داده است.
class Entitlement {
  final bool granted;
  final bool unlimited;
  final double? remaining;
  final int minIntervalDays;
  final DateTime? nextAvailableAt;
  final String grantedByLevel;

  const Entitlement({
    this.granted = false,
    this.unlimited = false,
    this.remaining,
    this.minIntervalDays = 0,
    this.nextAvailableAt,
    this.grantedByLevel = '',
  });

  const Entitlement.notGranted() : this(granted: false);

  factory Entitlement.fromCatalog(FeatureCatalogItem f) => Entitlement(
    granted: true,
    unlimited: f.unlimited,
    remaining: f.unlimited ? null : f.remaining,
    minIntervalDays: f.minIntervalDays,
    nextAvailableAt: f.nextAvailableAt,
    grantedByLevel: f.grantedByLevel,
  );

  /// سهمیه تمام‌شده با قابلیتِ نامحدود فرق دارد: اینجا عدد صفر است.
  bool get exhausted => granted && !unlimited && (remaining ?? 0) <= 0;

  bool get onCooldown =>
      nextAvailableAt != null && nextAvailableAt!.isAfter(DateTime.now());

  Duration? get cooldownRemaining =>
      onCooldown ? nextAvailableAt!.difference(DateTime.now()) : null;

  /// پیامکِ گیت: «بخر» یا «صبر کن» یا «سهمیه‌ات تمام».
  CommerceGateVerdict get verdict => !granted
      ? CommerceGateVerdict.notGranted
      : onCooldown
      ? CommerceGateVerdict.cooldown
      : exhausted
      ? CommerceGateVerdict.quotaExhausted
      : CommerceGateVerdict.usable;
}

enum CommerceGateVerdict { usable, notGranted, quotaExhausted, cooldown }

/// نتیجه اعتبارسنجی کوپن — POST /discounts/validate/
/// (نامعتبر = HTTP 200 با valid=false؛ حتماً روی valid شرط بگذارید)
class CouponValidationModel {
  final bool valid;
  final int discountAmount;
  final int subtotal;
  final int total;
  final String message;
  final List<DiscountLineModel> lines;

  const CouponValidationModel({
    this.valid = false,
    this.discountAmount = 0,
    this.subtotal = 0,
    this.total = 0,
    this.message = '',
    this.lines = const [],
  });

  factory CouponValidationModel.fromJson(Map<String, dynamic> j) =>
      CouponValidationModel(
        valid: j['valid'] == true,
        discountAmount: _P.parseMoney(j['discount_amount']),
        subtotal: _P.parseMoney(j['subtotal']),
        total: _P.parseMoney(j['total']),
        message: _P.s(j['message']),
        lines: _P.l(j['lines']).map(DiscountLineModel.fromJson).toList(),
      );
}

/// درگاه‌های فعال — GET /payments/methods/ (§30/#33: فرانت هیچ درگاهی را
/// hardcode نمی‌کند؛ لیست را سرور تعیین می‌کند).
class PaymentMethodModel {
  final String code;
  final String label;
  final bool isSandbox;

  const PaymentMethodModel({
    this.code = '',
    this.label = '',
    this.isSandbox = false,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> j) =>
      PaymentMethodModel(
        code: _P.s(j['code']),
        label: _P.s(j['label']),
        isSandbox: j['is_sandbox'] == true,
      );
}

/// وضعیت پرداخت — GET /payments/<id>/status/
class PaymentStatusModel {
  final int paymentId;
  final int? orderId;
  final String orderNumber;
  final String status;
  final int amount;
  final DateTime? paidAt;
  final String failureCode;
  final String failureReason;
  final String gateway;
  final String transactionId;
  final String gatewayTransactionId;
  final String trackingCode;

  const PaymentStatusModel({
    this.paymentId = 0,
    this.orderId,
    this.orderNumber = '',
    this.status = 'PENDING',
    this.amount = 0,
    this.paidAt,
    this.failureCode = '',
    this.failureReason = '',
    this.gateway = '',
    this.transactionId = '',
    this.gatewayTransactionId = '',
    this.trackingCode = '',
  });

  bool get isRefunded => status == 'REFUNDED' || status == 'PARTIALLY_REFUNDED';
  bool get isPaid => status == 'SUCCESSFUL' || status == 'PAID' || isRefunded;
  bool get isFailed => status == 'FAILED' || status == 'CANCELLED';
  bool get isPending => !isPaid && !isFailed;

  factory PaymentStatusModel.fromJson(Map<String, dynamic> j) =>
      PaymentStatusModel(
        paymentId: _P.i0(j['payment_id'] ?? j['id']),
        orderId: _P.i(j['order_id'] ?? j['order']),
        orderNumber: _P.s(j['order_number']),
        status: _P.s(j['status']),
        amount: _P.parseMoney(j['amount']),
        paidAt: _P.dt(j['paid_at']),
        failureCode: _P.s(j['failure_code']),
        failureReason: _P.s(j['failure_reason']),
        gateway: _P.s(j['gateway']),
        transactionId: _P.s(j['transaction_id']),
        gatewayTransactionId: _P.s(j['gateway_transaction_id']),
        trackingCode: _P.s(j['tracking_code']),
      );
}

/// نتیجه spin گردونه — نتیجه و جایزه کاملاً از بک‌اند (§27/#55).
class SpinRemainingModel {
  final int remainingTotal;
  final int remainingToday;
  final int maxTotal;
  final int maxDaily;
  final int usedTotal;
  final int chancesEarned;
  final int chancesAvailable;

  const SpinRemainingModel({
    this.remainingTotal = 0,
    this.remainingToday = 0,
    this.maxTotal = 0,
    this.maxDaily = 0,
    this.usedTotal = 0,
    this.chancesEarned = 0,
    this.chancesAvailable = 0,
  });

  factory SpinRemainingModel.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const SpinRemainingModel();
    return SpinRemainingModel(
      remainingTotal: _P.i0(j['remaining_total']),
      remainingToday: _P.i0(j['remaining_today']),
      maxTotal: _P.i0(j['max_total']),
      maxDaily: _P.i0(j['max_daily']),
      usedTotal: _P.i0(j['used_total']),
      chancesEarned: _P.i0(j['chances_earned']),
      chancesAvailable: _P.i0(j['chances_available']),
    );
  }
}

class SpinResultModel {
  final int spinId;
  final int? segmentId;
  final String segmentTitle;
  final String rewardType;
  final String rewardDisplay;
  final String status;
  final String deliveryStatus;
  final SpinRemainingModel remaining;

  const SpinResultModel({
    this.spinId = 0,
    this.segmentId,
    this.segmentTitle = '',
    this.rewardType = 'NOTHING',
    this.rewardDisplay = '',
    this.status = 'PENDING',
    this.deliveryStatus = 'NOT_REQUIRED',
    this.remaining = const SpinRemainingModel(),
  });

  bool get isWin => rewardType.isNotEmpty && rewardType != 'NOTHING';
  bool get granted => status == 'GRANTED';

  factory SpinResultModel.fromJson(Map<String, dynamic> j) => SpinResultModel(
    spinId: _P.i0(j['spin_id'] ?? j['id']),
    segmentId: _P.i(j['segment_id']),
    segmentTitle: _P.s(j['segment_title']),
    rewardType: _P.s(j['reward_type']),
    rewardDisplay: _P.s(j['reward_display']),
    status: _P.s(j['status']),
    deliveryStatus: _P.s(j['delivery_status']),
    remaining: SpinRemainingModel.fromJson(
      j['remaining_spins'] is Map<String, dynamic>
          ? _P.m(j['remaining_spins'])
          : null,
    ),
  );
}

/// جایزه اهداشده موتور کمپین (شانس/کد تخفیف/اعتبار) با سابقه پس‌گرفتن.
class CampaignGrantModel {
  final int id;
  final int campaign;
  final String campaignCode;
  final String customerName;
  final int sequence;
  final String kind;
  final int? rewardValue;
  final String status;
  final String rewardReferenceType;
  final int? rewardReferenceId;
  final int? sourceOrderId;
  final DateTime? consumedAt;
  final String clawbackNote;
  final DateTime? createdAt;

  const CampaignGrantModel({
    required this.id,
    this.campaign = 0,
    this.campaignCode = '',
    this.customerName = '',
    this.sequence = 0,
    this.kind = '',
    this.rewardValue,
    this.status = 'GRANTED',
    this.rewardReferenceType = '',
    this.rewardReferenceId,
    this.sourceOrderId,
    this.consumedAt,
    this.clawbackNote = '',
    this.createdAt,
  });

  bool get clawedBack => status == 'CLAWED_BACK';
  bool get clawbackFailed => status == 'CLAWBACK_FAILED';
  bool get chanceUnused => kind == 'WHEEL_CHANCE' && status == 'GRANTED';

  factory CampaignGrantModel.fromJson(Map<String, dynamic> j) =>
      CampaignGrantModel(
        id: _P.i0(j['id']),
        campaign: _P.i0(j['campaign']),
        campaignCode: _P.s(j['campaign_code']),
        customerName: _P.s(j['customer_name']),
        sequence: _P.i0(j['sequence']),
        kind: _P.s(j['kind']),
        rewardValue: _P.i(j['reward_value']),
        status: _P.s(j['status']),
        rewardReferenceType: _P.s(j['reward_reference_type']),
        rewardReferenceId: _P.i(j['reward_reference_id']),
        sourceOrderId: _P.i(j['source_order_id']),
        consumedAt: _P.dt(j['consumed_at']),
        clawbackNote: _P.s(j['clawback_note']),
        createdAt: _P.dt(j['created_at']),
      );
}

/// سفارش با جزئیات پرداخت/برگشت (رسید و جزئیات سفارش مشتری)
class OrderPaymentsBundle {
  final OrderModel order;
  final List<PaymentModel> payments;
  final List<RefundModel> refunds;

  const OrderPaymentsBundle({
    required this.order,
    this.payments = const [],
    this.refunds = const [],
  });
}

// ============================================================
// هدف تخفیف (§10.12) — واژگان + گزینه‌های انتخابی
// ============================================================
class TaxonomyOption {
  /// شمارهٔ ردیف یا مقدار انتخابی (سطح/مخاطب/نوع رشته‌ای است).
  /// همین نوع گزینهٔ جعبه‌های جستجو هم هست (هدف تخفیف، فیلتر مخاطب، …).
  final Object value;
  final String label;

  const TaxonomyOption({required this.value, required this.label});

  factory TaxonomyOption.fromJson(Map<String, dynamic> j) =>
      TaxonomyOption(value: j['value'] ?? '', label: _P.s(j['label']));

  /// شناسه‌ها گاهی رشته و گاهی عدد می‌رسند — مقایسه با متنِ مقدار.
  bool sameValue(Object other) => value.toString() == other.toString();

  @override
  bool operator ==(Object other) =>
      other is TaxonomyOption && other.sameValue(value);

  @override
  int get hashCode => value.toString().hashCode;
}

class TargetKind {
  final String kind;
  final String label;
  final List<TaxonomyOption> options;

  /// برای دسته‌ها: دامنه‌ای که این دسته زیرمجموعهٔ آن است.
  final String parent;

  /// منبع گزینه دارد → جعبۀ جستجو؛ وگرنه شناسۀ دستی.
  final bool pickable;

  const TargetKind({
    required this.kind,
    this.label = '',
    this.options = const [],
    this.parent = '',
    this.pickable = false,
  });

  factory TargetKind.fromJson(Map<String, dynamic> j) => TargetKind(
    kind: _P.s(j['kind']),
    label: _P.s(j['label']),
    options: [for (final o in _P.l(j['options'])) TaxonomyOption.fromJson(o)],
    parent: _P.s(j['parent']),
    pickable: _P.b(j['pickable']),
  );
}

class TargetKindsModel {
  final List<TargetKind> kinds;
  final List<TargetKind> categories;

  const TargetKindsModel({this.kinds = const [], this.categories = const []});

  static const TargetKindsModel empty = TargetKindsModel();

  factory TargetKindsModel.fromJson(Map<String, dynamic> j) => TargetKindsModel(
    kinds: [for (final k in _P.l(j['kinds'])) TargetKind.fromJson(k)],
    categories: [for (final k in _P.l(j['categories'])) TargetKind.fromJson(k)],
  );

  /// همهٔ اهداف قابل انتخاب، دامنه‌ها اول و «همه» در ابتدا.
  List<TargetKind> get selectable => [
    const TargetKind(kind: 'ALL', label: 'همه کالاها'),
    ...kinds,
    ...categories,
  ];

  List<TaxonomyOption> optionsFor(String kind) {
    for (final k in [...kinds, ...categories]) {
      if (k.kind == kind) return k.options;
    }
    return const [];
  }

  /// جعبۀ جستجو یا ورودی دستی؟ (دامنه‌ای که منبع گزینه ثبت نکرده دستی می‌شود)
  bool isPickable(String kind) {
    for (final k in [...kinds, ...categories]) {
      if (k.kind == kind) return k.pickable;
    }
    return false;
  }

  String labelFor(String kind) {
    if (kind == 'ALL') return 'همه کالاها';
    for (final k in [...kinds, ...categories]) {
      if (k.kind == kind) return k.label.isEmpty ? kind : k.label;
    }
    return kind;
  }
}

/// فیلتر مخاطب صدور کوپن (§10.13) — کلید + برچسب فارسی + نوع ورودی.
class AudienceFilter {
  final String key;
  final String label;

  /// ids | text | int | bool | date
  final String kind;

  /// منبع گزینه دارد → جعبۀ جستجو؛ وگرنه ورودی متن/تاریخ.
  final bool pickable;

  const AudienceFilter({
    required this.key,
    this.label = '',
    this.kind = 'text',
    this.pickable = false,
  });

  factory AudienceFilter.fromJson(Map<String, dynamic> j) => AudienceFilter(
    key: _P.s(j['key']),
    label: _P.s(j['label']),
    kind: _P.s(j['kind']),
    pickable: _P.b(j['options']),
  );
}

// ============================================================
// رشتهٔ صدور کوپن (§10.13)
// ============================================================
class CouponBatchModel {
  final int id;
  final String title;
  final int discount;
  final String discountTitle;
  final Map<String, dynamic> audience;
  final List<Map<String, dynamic>> audienceLabel;
  final int? sampleCount;
  final bool randomSample;
  final String message;
  final bool sendSms;
  final bool sendInApp;
  final String status;
  final int issuedCount;
  final int smsSentCount;
  final DateTime? createdAt;
  final DateTime? issuedAt;

  const CouponBatchModel({
    required this.id,
    this.title = '',
    this.discount = 0,
    this.discountTitle = '',
    this.audience = const {},
    this.audienceLabel = const [],
    this.sampleCount,
    this.randomSample = false,
    this.message = '',
    this.sendSms = false,
    this.sendInApp = false,
    this.status = 'DRAFT',
    this.issuedCount = 0,
    this.smsSentCount = 0,
    this.createdAt,
    this.issuedAt,
  });

  factory CouponBatchModel.fromJson(Map<String, dynamic> j) => CouponBatchModel(
    id: _P.i0(j['id']),
    title: _P.s(j['title']),
    discount: _P.i0(j['discount']),
    discountTitle: _P.s(j['discount_title']),
    audience: _P.m(j['audience']),
    audienceLabel: _P.l(j['audience_label']),
    sampleCount: _P.i(j['sample_count']),
    randomSample: _P.b(j['random_sample']),
    message: _P.s(j['message']),
    sendSms: _P.b(j['send_sms']),
    sendInApp: _P.b(j['send_in_app']),
    status: _P.s(j['status']),
    issuedCount: _P.i0(j['issued_count']),
    smsSentCount: _P.i0(j['sms_sent_count']),
    createdAt: _P.dt(j['created_at']),
    issuedAt: _P.dt(j['issued_at']),
  );
}

/// پیش‌نمایش مخاطبان یک رشتهٔ صدور (قبل از صادر کردن).
class BatchPreviewModel {
  final int total;
  final int alreadyIssued;
  final int? remainingCapacity;
  final bool sharedPublicCode;
  final List<Map<String, dynamic>> sample;

  const BatchPreviewModel({
    this.total = 0,
    this.alreadyIssued = 0,
    this.remainingCapacity,
    this.sharedPublicCode = false,
    this.sample = const [],
  });

  factory BatchPreviewModel.fromJson(Map<String, dynamic> j) =>
      BatchPreviewModel(
        total: _P.i0(j['total']),
        alreadyIssued: _P.i0(j['already_issued']),
        remainingCapacity: _P.i(j['remaining_capacity']),
        sharedPublicCode: _P.b(j['shared_public_code']),
        sample: _P.l(j['sample']),
      );
}

/// کوپن اختصاصی به‌نام یک نفر (§10.13)
class DiscountGrantModel {
  final int id;
  final String code;
  final int discount;
  final String discountTitle;
  final int? batch;
  final int? customer;
  final int? user;
  final String owner;
  final String status;
  final DateTime? endsAt;
  final bool isUsable;
  final DateTime? usedAt;
  final DateTime? smsSentAt;
  final String? replacementCode;
  final int? order;
  final DateTime? createdAt;

  const DiscountGrantModel({
    required this.id,
    this.code = '',
    this.discount = 0,
    this.discountTitle = '',
    this.batch,
    this.customer,
    this.user,
    this.owner = '',
    this.status = 'ACTIVE',
    this.endsAt,
    this.isUsable = false,
    this.usedAt,
    this.smsSentAt,
    this.replacementCode,
    this.order,
    this.createdAt,
  });

  factory DiscountGrantModel.fromJson(Map<String, dynamic> j) =>
      DiscountGrantModel(
        id: _P.i0(j['id']),
        code: _P.s(j['code']),
        discount: _P.i0(j['discount']),
        discountTitle: _P.s(j['discount_title']),
        batch: _P.i(j['batch']),
        customer: _P.i(j['customer']),
        user: _P.i(j['user']),
        owner: _P.s(j['owner']),
        status: _P.s(j['status']),
        endsAt: _P.dt(j['ends_at']),
        isUsable: j['is_usable'] == true,
        usedAt: _P.dt(j['used_at']),
        smsSentAt: _P.dt(j['sms_sent_at']),
        replacementCode: j['replacement_code']?.toString(),
        order: _P.i(j['order']),
        createdAt: _P.dt(j['created_at']),
      );
}

/// رکورد مصرف تخفیف — مبنای بازگرداندن و کد جایگزین (§10.13)
class DiscountUsageModel {
  final int id;
  final int discount;
  final String discountTitle;
  final String owner;
  final String orderNumber;
  final int? grant;
  final String? grantCode;
  final String status;
  final int discountAmount;
  final DateTime? usedAt;
  final DateTime? restoredAt;
  final String restoreNote;

  const DiscountUsageModel({
    required this.id,
    this.discount = 0,
    this.discountTitle = '',
    this.owner = '',
    this.orderNumber = '',
    this.grant,
    this.grantCode,
    this.status = 'ACTIVE',
    this.discountAmount = 0,
    this.usedAt,
    this.restoredAt,
    this.restoreNote = '',
  });

  factory DiscountUsageModel.fromJson(Map<String, dynamic> j) =>
      DiscountUsageModel(
        id: _P.i0(j['id']),
        discount: _P.i0(j['discount']),
        discountTitle: _P.s(j['discount_title']),
        owner: _P.s(j['owner']),
        orderNumber: _P.s(j['order_number']),
        grant: _P.i(j['grant']),
        grantCode: j['grant_code']?.toString(),
        status: _P.s(j['status']),
        discountAmount: _P.parseMoney(j['discount_amount']),
        usedAt: _P.dt(j['used_at']),
        restoredAt: _P.dt(j['restored_at']),
        restoreNote: _P.s(j['restore_note']),
      );
}
