// lib/app/services/services/matchmaking/case_workflow_runtime_service.dart
// خواندن/پیش بردنِ گردش‌کار **همین پرونده**.
//
// صفحه‌ها هیچ‌وقت خودشان ترتیب مرحله را نمی‌سازند: مسیر، عنوان نقش، تنظیمات و
// دکمه‌های مجاز از `workflow/case/<id>/current-step/` می‌آید و پیشروی فقط با
// `advance/` انجام می‌شود تا پرش روی ویژگی حذف‌شدهٔ همین پرونده سرور تصمیم
// بگیرد، نه کلاینت.

import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class CaseWorkflowRuntimeService extends CommerceBaseService {
  static const _base = '/matchmaking/workflow/case/';

  /// مرحلهٔ جاری + Stepper داینامیک + اقدامات مجاز همین کاربر.
  Future<CaseWorkflowRuntime> currentStep(
    int caseId, {
    required int centerId,
    required int regionId,
  }) => _get('$_base$caseId/current-step/', centerId, regionId);

  /// پیشروی به ویژگی بعدیِ فعال (یا [feature] اگر مشخص شود) و پاسخ تازه.
  ///
  /// پاسخ `advance/` فقط `steps` را برمی‌گرداند؛ برای اینکه فراخوان همیشه یک
  /// وضعیت کامل داشته باشد، بعد از پیشروی `current-step/` دوباره خوانده می‌شود.
  Future<CaseWorkflowRuntime> advance(
    int caseId, {
    String? feature,
    String? toStep,
    String note = '',
    required int centerId,
    required int regionId,
  }) async {
    try {
      await dio.post(
        '$_base$caseId/advance/',
        data: {
          if (feature != null && feature.isNotEmpty) 'feature': feature,
          if (toStep != null && toStep.isNotEmpty) 'to_step': toStep,
          if (note.isNotEmpty) 'note': note,
        },
        queryParameters: _scope(centerId, regionId),
      );
    } catch (e) {
      fail(e);
    }
    return currentStep(caseId, centerId: centerId, regionId: regionId);
  }

  Future<CaseWorkflowRuntime> _get(
    String path,
    int centerId,
    int regionId,
  ) async {
    try {
      final r = await dio.get(
        path,
        queryParameters: _scope(centerId, regionId),
      );
      final data = unwrap(r);
      return CaseWorkflowRuntime.fromJson(
        data is Map<String, dynamic> ? data : const {},
      );
    } catch (e) {
      fail(e);
    }
  }

  static Map<String, String> _scope(int centerId, int regionId) => {
    'center_id': '$centerId',
    'region_id': '$regionId',
  };
}
