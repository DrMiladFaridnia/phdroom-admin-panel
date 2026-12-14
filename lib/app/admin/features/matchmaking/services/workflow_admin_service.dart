// lib/app/services/services/matchmaking/workflow_admin_service.dart
// «مدیریت گردش‌کار» — خواندن/نوشتن معماری گردش‌کار پیکربندی‌پذیر.
// هیچ ترتیب یا قاعده‌ای این‌جا ساخته نمی‌شود: فرانت فقط payload می‌فرستد و
// خطای فارسیِ validator بک‌اند را نمایش می‌دهد.

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class WorkflowAdminService extends CommerceBaseService {
  static const _base = '/matchmaking/workflow/';

  // ------------------------------------------------------------ خواندنی
  Future<List<WorkflowFeatureModel>> features({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}features/',
        queryParameters: _scope(centerId, regionId),
      );
      return [
        for (final j in _list(unwrap(r)))
          WorkflowFeatureModel.fromJson(j),
      ];
    } catch (e) {
      fail(e);
    }
  }

  Future<List<WorkflowModel>> list({
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
    bool allRegions = false,
  }) async {
    try {
      final r = await dio.get(
        '${_base}list/',
        queryParameters: {
          ..._scope(
            centerId,
            regionId,
            forCenterId: forCenterId,
            forRegionId: forRegionId,
          ),
          if (allRegions) 'all_regions': '1',
        },
      );
      return WorkflowModel.listFrom(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  Future<WorkflowModel?> globalWorkflow({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}global/',
        queryParameters: _scope(centerId, regionId),
      );
      final data = unwrap(r);
      return data is Map<String, dynamic> ? WorkflowModel.fromJson(data) : null;
    } catch (e) {
      fail(e);
    }
  }

  Future<WorkflowModel?> centerWorkflow({
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}center/',
        queryParameters: _scope(
          centerId,
          regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        ),
      );
      final data = unwrap(r);
      return data is Map<String, dynamic> ? WorkflowModel.fromJson(data) : null;
    } catch (e) {
      fail(e);
    }
  }

  /// گردش‌کار مؤثر مرکز + پرچم ارث‌بری (بدون fallback منطقه).
  Future<EffectiveWorkflow> effective({
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}effective/',
        queryParameters: _scope(
          centerId,
          regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        ),
      );
      return EffectiveWorkflow.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<List<WorkflowRoleOption>> roles({
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final r = await dio.get(
        '${_base}roles/',
        queryParameters: _scope(
          centerId,
          regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        ),
      );
      return WorkflowRoleOption.listFrom(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  Future<WorkflowModel> detail(
    int id, {
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final r = await dio.get(
        '$_base$id/',
        queryParameters: _scope(
          centerId,
          regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        ),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ------------------------------------------------------------ نوشتنی
  Future<WorkflowValidationResult> validate(
    List<Map<String, dynamic>> steps, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final r = await dio.post(
        '${_base}validate/',
        data: {'steps': steps},
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowValidationResult.fromJson(
          unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ساخت گردش‌کار در دامنهٔ جاری، یا اگر `targetCenterId`/`targetRegionId` داده
  /// شوند در دامنهٔ آن مرکز/منطقه (فقط از «مدیریت کل» یا مدیر همان منطقه).
  /// بک‌اند `center_id`/`region_id` بدنه را بر دامنهٔ نشست اولویت می‌دهد؛ برای
  /// مرکز region_id باید ‎-1 و برای منطقه center_id باید ‎-1 باشد.
  Future<WorkflowModel> create({
    required String title,
    required List<Map<String, dynamic>> steps,
    required int centerId,
    required int regionId,
    int? targetCenterId,
    int? targetRegionId,
  }) async {
    try {
      final r = await dio.post(
        '${_base}create/',
        data: {
          'title': title,
          'steps': steps,
          'center_id': ?targetCenterId,
          'region_id': ?targetRegionId,
        },
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ویرایش کامل. اگر گردش‌کار در حال استفاده باشد، بک‌اند نسخهٔ تازه می‌سازد
  /// و `replaced` برمی‌گرداند — شناسهٔ پاسخ با [id] فرق دارد.
  Future<WorkflowModel> update(
    int id, {
    String? title,
    required List<Map<String, dynamic>> steps,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final r = await dio.put(
        '$_base$id/',
        data: {'title': ?title, 'steps': steps},
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// کلون یک گردش‌کار. دامنهٔ مقصد از [forCenterId]/[forRegionId] خوانده
  /// می‌شود و دامنهٔ نشست ([centerId]/[regionId]) دسترسی خودِ کاربر را می‌سنجد.
  Future<WorkflowModel> clone(
    int id, {
    String? title,
    required int centerId,
    required int regionId,
    int? forCenterId,
    int? forRegionId,
  }) async {
    try {
      final r = await dio.post(
        '$_base$id/clone/',
        data: {
          if (title != null && title.isNotEmpty) 'title': title,
          'center_id': ?forCenterId,
          'region_id': ?forRegionId,
        },
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<WorkflowModel> activate(int id, {required int centerId, required int regionId}) =>
      _postWorkflow('$_base$id/activate/', centerId, regionId);

  Future<WorkflowModel> deactivate(int id, {required int centerId, required int regionId}) =>
      _postWorkflow('$_base$id/deactivate/', centerId, regionId);

  /// تغییر ترتیب با فهرست **کامل** کدها (خروجی Drag & Drop).
  Future<WorkflowModel> reorder(
    int id, {
    required List<String> features,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final r = await dio.post(
        '$_base$id/order/',
        data: {'features': features},
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<WorkflowModel> toggleFeature(
    int id,
    String code, {
    required bool enabled,
    required int centerId,
    required int regionId,
  }) =>
      _postWorkflow(
        '$_base$id/toggle-feature/$code/',
        centerId,
        regionId,
        data: {'enabled': enabled},
      );

  Future<WorkflowModel> setRole(
    int id,
    String code, {
    required int? roleId,
    required int centerId,
    required int regionId,
  }) =>
      _postWorkflow(
        '$_base$id/step-role/$code/',
        centerId,
        regionId,
        data: {'role_id': roleId},
      );

  Future<WorkflowModel> setSettings(
    int id,
    String code, {
    required Map<String, dynamic> settings,
    required int centerId,
    required int regionId,
  }) =>
      _postWorkflow(
        '$_base$id/step-settings/$code/',
        centerId,
        regionId,
        data: {'settings': settings},
      );

  /// نقش‌های عمومیِ خودِ گردش‌کار (مدیر سامانه / بالینی): جای مرحلهٔ خطی
  /// ندارند، پس با همین endpoint ذخیره می‌شوند و کدِ نقش را می‌سازند.
  /// گردش‌کار هرگز جانشین نمی‌شود (ترتیب مسیر پرونده عوض نمی‌شود).
  Future<WorkflowModel> setRoleSlots(
    int id, {
    required Map<String, int?> slots,
    required int centerId,
    required int regionId,
  }) =>
      _postWorkflow(
        '$_base$id/role-slots/',
        centerId,
        regionId,
        data: {'slots': slots},
      );

  Future<WorkflowModel> _postWorkflow(
    String path,
    int centerId,
    int regionId, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final r = await dio.post(
        path,
        data: data ?? const {},
        queryParameters: _scope(centerId, regionId),
      );
      return WorkflowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// دامنهٔ نشست (centerId/regionId) همان چیزی است که لایه‌های دسترسی Django
  /// می‌سنجند؛ forCenterId/forRegionId کانال جداگانهٔ «مقصد» است و نباید با آن
  /// یکی شود (دیالوگ مرکز/موسسه دامنهٔ خودِ رکورد را مدیریت می‌کند).
  static Map<String, String> _scope(
    int centerId,
    int regionId, {
    int? forCenterId,
    int? forRegionId,
  }) => {
    'center_id': '$centerId',
    'region_id': '$regionId',
    if (forCenterId != null) 'for_center_id': '$forCenterId',
    if (forRegionId != null) 'for_region_id': '$forRegionId',
  };

  static List<Map<String, dynamic>> _list(dynamic raw) => [
    for (final j in (raw is List ? raw : const []))
      if (j is Map<String, dynamic>) j,
  ];
}
