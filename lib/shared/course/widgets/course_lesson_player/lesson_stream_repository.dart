// lib/app/widgets/course_lesson_player/lesson_stream_repository.dart
//
// دریافت آدرس پخش امضاشده + مدیریت انقضا. هیچ‌گاه URL کامل/توکن لاگ
// نمی‌شود؛ فقط کد خطا. درخواست‌های قدیمی با generation نادیده گرفته
// می‌شوند (race: تعویض سریع جلسه/تلاش مجدد هم‌زمان).

import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/course/widgets/course_lesson_player/lesson_player_state.dart';
import 'package:smart_admin_app/shared/course/widgets/course_lesson_player/player_error_messages.dart';

class LessonStreamInfo {
  /// نشانی مطلق آماده برای پلیر (MediaUrl.resolve روی مسیر امضاشده)
  final String absoluteUrl;

  /// لحظهٔ انقضای توکن — پیش از آن باید تازه‌سازی شود
  final DateTime expiresAt;

  const LessonStreamInfo({
    required this.absoluteUrl,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// با حاشیهٔ ۶۰ ثانیه «نزدیک انقضا» حساب می‌شود
  bool get needsRefresh =>
      DateTime.now()
          .add(const Duration(seconds: 60))
          .isAfter(expiresAt);
}

class LessonStreamRepository {
  LessonStreamRepository({
    required this.service,
    required this.enrollmentId,
    required this.fileId,
  });

  final CourseService service;
  final int enrollmentId;
  final int fileId;

  int _generation = 0;


  /// دریافت (یا در صورت نیاز، تمدید) آدرس پخش.
  /// خروجی: Either-مانند — یکی از info یا failure پر است.
  Future<LessonStreamResult> fetch({bool forceRefresh = false}) async {
    final generation = ++_generation;
    try {
      final result = await service.getLessonStreamUrl(
        enrollmentId: enrollmentId,
        fileId: fileId,
      );
      if (generation != _generation) {
        return LessonStreamResult.stale();
      }
      if (result['success'] == true && result['data'] is Map) {
        final data = Map<String, dynamic>.from(result['data'] as Map);
        final relative = (data['url'] ?? '').toString();
        final rawExpiry = data['expires_in'];
        final expiresIn = rawExpiry is num
            ? rawExpiry.toInt()
            : int.tryParse('$rawExpiry') ?? 600;
        final absolute = MediaUrl.resolve(relative);
        if (absolute != null) {
          return LessonStreamResult.success(LessonStreamInfo(
            absoluteUrl: absolute,
            expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
          ));
        }
        return LessonStreamResult.failure(const LessonPlaybackFailure(
          code: 'STREAM_INVALID',
          message: 'آدرس پخش معتبر نیست. دوباره تلاش کنید.',
          retryable: true,
        ));
      }
      final code = _errorCodeOf(result);
      final message = result['error']?.toString();
      return LessonStreamResult.failure(
        PlayerErrorMessages.fromErrorCode(code, fallbackMessage: message),
      );
    } catch (e) {
      if (generation != _generation) return LessonStreamResult.stale();
      if (!kReleaseMode) {
        // فقط نام کلاس خطا — بدون URL/توکن
        debugPrint('LessonStreamRepository error: ${e.runtimeType}');
      }
      return LessonStreamResult.failure(PlayerErrorMessages.networkFailure);
    }
  }

  /// لغو نتیجه‌های در پرواز (هنگام dispose/تعویض جلسه)
  void invalidate() => _generation++;

  static String? _errorCodeOf(Map<String, dynamic> result) {
    final errors = result['errors'];
    if (errors is Map && errors['code'] != null) {
      return errors['code'].toString();
    }
    final statusCode = result['statusCode'];
    if (statusCode == 401) return 'AUTH_REQUIRED';
    if (statusCode == 403) return 'ACCESS_REVOKED';
    if (statusCode == 404) return 'ENROLLMENT_NOT_FOUND';
    // بدون کد وضعیت و بدون کد دسترسی = قطع ترنسپورت (به «ناشناس» تبدیل نشود)
    if (statusCode == null) return 'NETWORK';
    return null;
  }
}

class LessonStreamResult {
  final LessonStreamInfo? info;
  final LessonPlaybackFailure? failure;

  /// پاسخِ درخواستِ بی‌اعتبارشده (تازه‌تر از آن رسیده) — بی‌صدا نادیده
  final bool stale;

  const LessonStreamResult._({this.info, this.failure, this.stale = false});

  factory LessonStreamResult.success(LessonStreamInfo info) =>
      LessonStreamResult._(info: info);

  factory LessonStreamResult.failure(LessonPlaybackFailure failure) =>
      LessonStreamResult._(failure: failure);

  factory LessonStreamResult.stale() =>
      const LessonStreamResult._(stale: true);
}
