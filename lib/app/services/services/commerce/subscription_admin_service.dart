// lib/app/services/services/commerce/subscription_admin_service.dart
// سرویس ادمین اشتراک: پلن‌ها، قابلیت‌ها، اشتراک‌ها، تنظیم سهمیه.
// Endpointها از routes خود پروژه â€” حدس زده نشده‌اند (خروجی resolveشده بک‌اند).

import 'dart:math';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/models/commerce/region_entitlement_models.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';

/// Dio's ResponseInterceptor already unwraps {success, data}. A single plan
/// is itself a map with an 'items' field, not a paginated list envelope.
/// Preserve the entity before applying any generic list unwrapping.
PlanModel decodeAdminPlanResponse(Object? body) {
  Object? raw = body;
  if (raw is Map && raw.containsKey('data') && !raw.containsKey('id')) {
    raw = raw['data'];
  }
  if (raw is! Map || !raw.containsKey('id') || !raw.containsKey('code')) {
    throw const FormatException('پاسخ پلن ساختار معتبری ندارد.');
  }
  final plan = PlanModel.fromJson({
    for (final entry in raw.entries) entry.key.toString(): entry.value,
  });
  if (plan.id <= 0 || plan.code.isEmpty) {
    throw const FormatException('پاسخ پلن شناسه یا کد معتبری ندارد.');
  }
  return plan;
}

class SubscriptionAdminService extends CommerceBaseService {
  static const _plans = 'api/v1/subscriptions/admin/plans/';
  static const _features = 'api/v1/subscriptions/admin/features/';

  /// رجیستری ماژول‌ها — منبعش تنظیمات خودِ اپ (apps.py) است، نه جدول دستی.
  static const _moduleRegistry = 'api/v1/subscriptions/admin/module-registry/';

  /// کاتالوگ قابلیت‌ها — فقط کلیدهایی که سرور واقعاً گیت می‌کند.
  static const _featureRegistry =
      'api/v1/subscriptions/admin/feature-registry/';

  /// کاتالوگ فرم پلن — همان رجیستری‌ها، ولی با دامنهٔ مرکز/منطقه و وتوی منطقه.
  static const _planCatalog = 'api/v1/subscriptions/admin/plan-catalog/';
  static const _subs = 'api/v1/subscriptions/admin/subscriptions/';
  static const _usage = 'api/v1/subscriptions/admin/usage/';
  static const _addonGrant = 'api/v1/subscriptions/admin/addons/grant/';
  static const _grant = 'api/v1/subscriptions/admin/grant/';

  /// «منوهای مجاز» اشتراک سازمانی — روی همان ردیف اشتراک نوشته می‌شود.
  static const _scopeMenus = 'api/v1/subscriptions/admin/scope/menus/';
  static const _regions = 'api/v1/subscriptions/regions/';
  static const _centers = 'api/v1/subscriptions/centers/';

  /// کاتالوگ خواندنی آزمون‌ها (فقط id/name/exam_type) — برای انتخابگر پلن.
  static const _exams = 'api/personality-tests/exams/';

  // ---------------- Plans ----------------
  /// دامنه از نشست (CenterProvider) فرستاده می‌شود؛ بک‌اند فهرست را با همان
  /// دامنه می‌برید («هر مرکز و منطقه مال خودش را می‌بیند»).
  Future<List<PlanModel>> listPlans({int? centerId, int? regionId}) async {
    try {
      final r = await dio.get(
        _plans,
        queryParameters: {'center_id': ?centerId, 'region_id': ?regionId},
      );
      return ResponseHelper.getList<PlanModel>(
        r.data,
        fromJson: PlanModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }

  /// جزئیات یک پلن + آمار مشترکین (active/total/recent).
  Future<PlanModel> planDetail(int id, {int? centerId, int? regionId}) async {
    try {
      final r = await dio.get(
        '$_plans$id/',
        queryParameters: {'center_id': ?centerId, 'region_id': ?regionId},
      );
      return decodeAdminPlanResponse(r.data);
    } catch (e) {
      fail(e);
    }
  }

  Future<PlanModel> createPlan(
    Map<String, dynamic> payload, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post(
        _plans,
        data: _withScope(payload, centerId, regionId),
      );
      return decodeAdminPlanResponse(r.data);
    } catch (e) {
      fail(e);
    }
  }

  Future<PlanModel> updatePlan(
    int id,
    Map<String, dynamic> payload, {
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.patch(
        '$_plans$id/',
        data: _withScope(payload, centerId, regionId),
      );
      return decodeAdminPlanResponse(r.data);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deletePlan(int id, {int? centerId, int? regionId}) async {
    try {
      await dio.delete(
        '$_plans$id/',
        queryParameters: {'center_id': ?centerId, 'region_id': ?regionId},
      );
    } catch (e) {
      fail(e);
    }
  }

  /// دامنه در بدنه هم می‌نشیند؛ middleware سرور از همان‌جا می‌خواند.
  static Map<String, dynamic> _withScope(
    Map<String, dynamic> payload,
    int? centerId,
    int? regionId,
  ) => {...payload, 'center_id': ?centerId, 'region_id': ?regionId};

  // ---------------- Features ----------------
  Future<List<FeatureModel>> listFeatures({int? moduleId}) async {
    try {
      final r = await dio.get(
        _features,
        queryParameters: {'module_id': ?moduleId},
      );
      return ResponseHelper.getList<FeatureModel>(
        r.data,
        fromJson: FeatureModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<FeatureModel> createFeature(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_features, data: payload);
      return FeatureModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<FeatureModel> updateFeature(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.patch('$_features$id/', data: payload);
      return FeatureModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ردیف‌های خام رجیستری ماژول؛ با `all=true` ماژول‌های زیرساختی هم می‌آیند
  /// (قابلیت می‌تواند داخل یک اپ ضروری تعریف شده باشد).
  Future<List<Map<String, dynamic>>> listModuleRegistry({
    bool all = false,
  }) async {
    try {
      final r = await dio.get(
        _moduleRegistry,
        queryParameters: {'all': ?(all ? '1' : null)},
      );
      return ResponseHelper.getList<Map<String, dynamic>>(r.data);
    } catch (e) {
      fail(e);
    }
  }

  /// ردیف‌های کاتالوگ قابلیت — هر سطر یک کلید است که سرور واقعاً گیت می‌کند،
  /// با نام فارسی‌اش؛ پس ادمین چیزی که در کد نیست تعریف نمی‌کند.
  Future<List<Map<String, dynamic>>> listFeatureRegistry() async {
    try {
      final r = await dio.get(_featureRegistry);
      return ResponseHelper.getList<Map<String, dynamic>>(r.data);
    } catch (e) {
      fail(e);
    }
  }

  /// کاتالوگ آزمون‌ها برای انتخابگر محتوای پلن (ردیف‌های خام).
  Future<List<Map<String, dynamic>>> listExams() async {
    try {
      final r = await dio.get(_exams);
      return ResponseHelper.getList<Map<String, dynamic>>(r.data);
    } catch (e) {
      fail(e);
    }
  }

  /// کاتالوگ یک‌پاسخِ فرم پلن: `scope` + `modules` + `features` و برای مخاطب
  /// متقاضی `content` (دوره/دسته/نوع/برچسب/آزمون). دامنه از نشست سرور خوانده
  /// می‌شود، پس فرم هیچ‌وقت دورهٔ مرکز دیگر یا ماژولِ نخریدهٔ منطقه را
  /// پیشنهاد نمی‌دهد.
  Future<Map<String, dynamic>> planCatalog({
    String? audienceType,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        _planCatalog,
        queryParameters: {
          'audience_type': ?audienceType,
          'center_id': ?centerId,
          'region_id': ?regionId,
        },
      );
      return (unwrap(r) as Map<String, dynamic>?) ?? const {};
    } catch (e) {
      fail(e);
    }
  }

  /// Server-authoritative dedicated PhdRoom defaults, shared by both forms.
  /// Contains only catalogue references, never invented prices or quantities.
  Future<Map<String, dynamic>> phdRoomDefaults({
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        'api/v1/subscriptions/admin/phdroom-defaults/',
        queryParameters: {'center_id': ?centerId, 'region_id': ?regionId},
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- Subscriptions ----------------
  /// `planId` فقط اشتراک‌های همان پلن را نگه می‌دارد — دیالوگ
  /// «خریداران این پلن» در صفحهٔ مدیریت پلن‌ها با همین فراخوانی می‌کند.
  Future<Paged<SubscriptionModel>> listSubscriptions({
    int page = 1,
    String? status,
    int? planId,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        _subs,
        queryParameters: {
          'page': page,
          if (status?.isNotEmpty ?? false) 'status': status,
          if (planId != null && planId > 0) 'plan': planId,
          if (centerId != null && centerId > 0) 'center_id': centerId,
          if (regionId != null && regionId > 0) 'region_id': regionId,
        },
      );
      return Paged.fromJson(r.data, SubscriptionModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionDetailModel> subscriptionDetail(int id) async {
    try {
      final r = await dio.get('$_subs$id/');
      return SubscriptionDetailModel.fromJson(
        unwrap(r) as Map<String, dynamic>,
      );
    } catch (e) {
      fail(e);
    }
  }

  /// اعطای افزودنی توسط ادمین (رایگان؛ سازگاری سمت سرویس).
  Future<Map<String, dynamic>> assignAddon({
    required int subscriptionId,
    required int planId,
  }) async {
    try {
      final r = await dio.post(
        _addonGrant,
        data: {'subscription_id': subscriptionId, 'plan_id': planId},
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  /// اعطای دستی اشتراک پایه به یک مالک — بدون سفارش و پرداخت.
  ///
  /// اشتراک مرکز/منطقه را سرور فقط از «مدیریت کل» می‌پذیرد؛ برای همان‌جا
  /// `audienceType` را CENTER/REGION می‌فرستیم و مالک را با id خام می‌دهیم.
  /// `menuIds` فقط برای همان مخاطب سازمانی معنا دارد (null = دست نزن).
  Future<Map<String, dynamic>> grantSubscription({
    required String audienceType,
    required int ownerId,
    required int planId,
    List<int>? menuIds,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post(
        _grant,
        data: _withScope(
          {
            'audience_type': audienceType,
            'owner_id': ownerId,
            'plan_id': planId,
            'menu_ids': ?menuIds,
          },
          centerId,
          regionId,
        ),
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  /// اشتراک پایهٔ فعال یک مرکز/موسسه — برای پیش‌نمایش دیالوگ ویرایش.
  /// افزودنی‌ها (parent پر) پایه نیستند و اینجا برنمی‌گردند.
  Future<({int? planId, String? title})> activeOrgSubscription({
    required String audienceType,
    required int ownerId,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final mode = audienceType.toLowerCase();
      final r = await dio.get(
        'api/v1/subscriptions/admin/scope/',
        queryParameters: {
          'mode': mode,
          '${mode}_id': ownerId,
          'center_id': ?centerId,
          'region_id': ?regionId,
        },
      );
      final data = unwrap(r);
      final rows = data is Map ? (data['subscriptions'] as List? ?? const []) : const [];
      for (final row in rows) {
        if (row is! Map) continue;
        if (row['parent_subscription'] != null) continue;
        final id = row['plan'];
        final planId = id is int ? id : int.tryParse('$id');
        final title = row['plan_title']?.toString();
        if (planId != null && planId > 0) {
          return (
            planId: planId,
            title: (title == null || title.isEmpty) ? null : title,
          );
        }
      }
      return (planId: null, title: null);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- مجازهای منوی سازمان (دید + عملیات) ----------------

  /// فهرست «منوهای مجاز» فعلی یک مرکز/منطقه. سرور سه حالت را جدا می‌دارد:
  /// `declared == null` یعنی فهرستی ثبت نشده (هیچ منویی وتو نمی‌شود)،
  /// `[]` یعنی صریحاً هیچ منویی.
  Future<OrgMenuGrant> scopeMenus({
    required String audienceType,
    required int ownerId,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(
        _scopeMenus,
        queryParameters: {
          'audience_type': audienceType,
          'owner_id': ownerId,
          'center_id': ?centerId,
          'region_id': ?regionId,
        },
      );
      return OrgMenuGrant.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// جایگزینی کامل فهرست — سرور همان فهرست را روی همهٔ اشتراک‌های فعال
  /// همان دامنه می‌نشاند.
  Future<List<int>> setScopeMenus({
    required String audienceType,
    required int ownerId,
    required List<int> menuIds,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post(
        _scopeMenus,
        data: _withScope(
          {
            'audience_type': audienceType,
            'owner_id': ownerId,
            'menu_ids': menuIds,
          },
          centerId,
          regionId,
        ),
      );
      final data = unwrap(r);
      if (data is Map && data['menu_ids'] is List) {
        return (data['menu_ids'] as List)
            .map((e) => (e as num).toInt())
            .toList();
      }
      return const [];
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionModel> subscriptionAction(
    int id,
    String action, {
    String? reason,
  }) async {
    try {
      final r = await dio.post(
        '$_subs$id/$action/',
        data: {if (reason?.isNotEmpty ?? false) 'reason': reason},
      );
      return SubscriptionModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionModel> setAutoRenew(int id, bool enabled) async {
    try {
      final r = await dio.post(
        '$_subs$id/auto_renew/',
        data: {'enabled': enabled ? 'true' : 'false'},
      );
      return SubscriptionModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionModel> renew(int subscriptionId) async {
    try {
      final r = await dio.post('api/v1/subscriptions/$subscriptionId/renew/');
      return SubscriptionModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<Map<String, dynamic>> adjustUsage({
    required int usageSubscriptionId,
    required String featureKey,
    required double amount,
    required String reason,
  }) async {
    try {
      final r = await dio.post(
        '$_usage$usageSubscriptionId/adjust/',
        data: {'feature_key': featureKey, 'amount': amount, 'reason': reason},
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- Region entitlements (وتوی منطقه / استخر سهمیه / فضا) ----------------

  /// ماژول‌های یک منطقه با وضعیت خرید؛ `regionName` نام منطقهٔ پاسخ است.
  Future<RegionModulesBundle> listRegionModules(int regionId) async {
    try {
      final r = await dio.get('$_regions$regionId/modules/');
      // unwrap اینجا results را به‌جای کل بدنه می‌دهد و region را می‌سوزاند.
      var body = r.data;
      if (body is Map<String, dynamic> && body['data'] is Map) {
        body = body['data'];
      }
      return RegionModulesBundle.fromJson(
        body is Map<String, dynamic> ? body : const {},
      );
    } catch (e) {
      fail(e);
    }
  }

  /// خرید/لغو دستی یک ماژول در سطح منطقه (همان چیزی که وتوی پایین‌دست را تعیین می‌کند).
  Future<Map<String, dynamic>> setRegionModule(
    int regionId, {
    required Object module,
    required bool isActive,
    DateTime? expireDate,
  }) async {
    try {
      final expire = expireDate?.toIso8601String();
      final r = await dio.post(
        '$_regions$regionId/modules/',
        data: {
          'module': module,
          'is_active': isActive ? 'true' : 'false',
          'expire_date': ?expire,
        },
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  /// استخرهای سهمیهٔ منطقه؛ با `feature` فقط همان قابلیت.
  Future<List<RegionPoolModel>> listRegionPools(
    int regionId, {
    String? feature,
  }) async {
    try {
      final r = await dio.get(
        '$_regions$regionId/quota-pool/',
        queryParameters: {'feature': ?feature},
      );
      final data = unwrap(r);
      if (data is List) {
        return [
          for (final e in data)
            if (e is Map<String, dynamic>) RegionPoolModel.fromJson(e),
        ];
      }
      final map = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      if (map.containsKey('feature')) return [RegionPoolModel.fromJson(map)];
      return [
        for (final e in (map['pools'] as List? ?? const []))
          if (e is Map<String, dynamic>) RegionPoolModel.fromJson(e),
      ];
    } catch (e) {
      fail(e);
    }
  }

  /// سقف یک مرکز روی یک قابلیت؛ quantity=0 یعنی بی‌سهم کردنش.
  Future<Map<String, dynamic>> allocateRegionQuota(
    int regionId, {
    required int centerId,
    required String feature,
    required num quantity,
  }) async {
    try {
      final r = await dio.post(
        '$_regions$regionId/quota-pool/',
        data: {
          'center_id': centerId,
          'feature': feature,
          'quantity': quantity.toString(),
        },
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  Future<CenterStorageModel> centerStorage(
    int centerId, {
    bool refresh = false,
  }) async {
    try {
      final r = await dio.get(
        '$_centers$centerId/storage/',
        queryParameters: {'refresh': ?(refresh ? '1' : null)},
      );
      return CenterStorageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// خرید/اعزام Add-on برای اشتراک — از طریق Order عمومی (قیمت از سرور).
  /// idempotencyKey فقط برای جلوگیری double-submit سمت UI است.
  static String newIdempotencyKey() =>
      'ui-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';

  static const int shirazCenterId = 23;

  Future<Map<String, dynamic>> fetchShirazCenterSubscriptions() async {
    try {
      final r = await dio.get(
        'api/v1/subscriptions/admin/scope/',
        queryParameters: {'mode': 'center', 'center_id': shirazCenterId},
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }
}

/// اشتراک‌های یک سازمان (مرکز/منطقه) در رابطِ سرویس مشتری.
///
/// صفحهٔ ولتِ «من و سازمان» همین `SubscriptionProvider` را با این سرویس
/// تغذیه می‌کند (§52/§53). سرور برای یک دامنه یک پاسخ با سه فهرست می‌دهد،
/// پس سه خواندنِ همزمانِ provider فقط یک درخواست شبکه می‌زند.
class OrgSubscriptionService extends CustomerSubscriptionService {
  OrgSubscriptionService({required this.mode, required this.ownerId});

  /// 'center' | 'region'
  final String mode;
  final int ownerId;

  static const _scope = 'api/v1/subscriptions/admin/scope/';

  Future<Map<String, dynamic>>? _inFlight;

  Future<Map<String, dynamic>> _payload() {
    final pending = _inFlight;
    if (pending != null) return pending;
    final started = _fetch().whenComplete(() => _inFlight = null);
    _inFlight = started;
    return started;
  }

  Future<Map<String, dynamic>> _fetch() async {
    try {
      final r = await dio.get(
        _scope,
        queryParameters: {'mode': mode, '${mode}_id': ownerId},
      );
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  List<T> _rows<T>(
    Map<String, dynamic> payload,
    String key,
    T Function(Map<String, dynamic>) parse,
  ) => (payload[key] as List? ?? const [])
      .whereType<Map<String, dynamic>>()
      .map(parse)
      .toList();

  @override
  Future<List<SubscriptionModel>> mySubscriptions() async =>
      _rows(await _payload(), 'subscriptions', SubscriptionModel.fromJson);

  @override
  Future<List<FeatureCatalogItem>> myFeatures() async =>
      _rows(await _payload(), 'features', FeatureCatalogItem.fromJson);

  @override
  Future<List<SubscriptionUsageGroupModel>> myUsage() async =>
      _rows(await _payload(), 'usage', SubscriptionUsageGroupModel.fromJson);
}

/// پاسخ `admin/scope/menus/` — سه حالتِ متفاوت، پس `declared` متحمل است.
class OrgMenuGrant {
  const OrgMenuGrant({
    required this.audienceType,
    required this.ownerId,
    this.declared,
    this.effective,
    this.subscriptionIds = const [],
  });

  final String audienceType;
  final int ownerId;

  /// فهرست ثبت‌شدهٔ خودِ این دامنه؛ null یعنی هنوز فهرستی ثبت نشده.
  final List<int>? declared;

  /// چیزی که سرور واقعاً مجاز می‌داند (تقاطع با منطقهٔ بالادست).
  final List<int>? effective;
  final List<int> subscriptionIds;

  bool get vetoed => declared != null;

  factory OrgMenuGrant.fromJson(Map<String, dynamic> json) => OrgMenuGrant(
    audienceType: '${json['audience_type'] ?? ''}',
    ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
    declared: _ids(json['declared']),
    effective: _ids(json['effective']),
    subscriptionIds: _ids(json['subscriptions']) ?? const [],
  );

  static List<int>? _ids(Object? value) =>
      value is List ? value.map((e) => (e as num).toInt()).toList() : null;
}
