// lib/app/widgets/course_lesson_player/player_error_messages.dart
//
// ترجمه خطاهای پخش به پیام فارسی — هیچ متن فنی (PlatformException/
// DioException/BetterPlayerException) و هیچ URL/توکن به کاربر نشان داده
// نمی‌شود. کدها دقیقاً با errors.code بک‌اند (course/api/media_stream.py
// و EnrollmentViewSet) هم‌نام‌اند.

import 'package:smart_admin_app/shared/course/widgets/course_lesson_player/lesson_player_state.dart';

/// کدهای دسترسی بک‌اند → پیام فارسی + بازیافت‌پذیری
class PlayerErrorMessages {
  const PlayerErrorMessages._();

  static final Map<String, String> _faMessageByCode = {
    'LESSON_LOCKED': 'این جلسه قفل است — ابتدا جلسهٔ قبلی را کامل کنید.',
    'ACCESS_REVOKED': 'دسترسی شما به این دوره فعال نیست.',
    'ACCESS_EXPIRED': 'مدت دسترسی شما به این دوره پایان یافته است.',
    'COURSE_UNAVAILABLE': 'این دوره در حال حاضر قابل مشاهده نیست.',
    'SUBSCRIPTION_REQUIRED': 'برای تماشای این جلسه به اشتراک نیاز دارید.',
    'ENROLLMENT_NOT_FOUND': 'ثبت‌نام شما برای این دوره پیدا نشد.',
    'VIDEO_NOT_FOUND': 'فایل ویدئوی این جلسه موجود نیست.',
    'LESSON_UNAVAILABLE': 'این جلسه غیرفعال است.',
    // بازیافتنی: توکن منقضی → تلاش دوباره با آدرس تازه
    'AUTH_REQUIRED': 'اتصال امن پخش به پایان رسیده است؛ دوباره تلاش کنید.',
    'STREAM_EXPIRED': 'اتصال امن پخش به پایان رسیده است؛ دوباره تلاش کنید.',
    'NETWORK': 'اتصال اینترنت شما برقرار نیست. پس از بازیابی اتصال دوباره '
        'تلاش کنید.',
  };

  /// کدهایی که کاربر می‌تواند با «تلاش دوباره» عبور کند
  static const Set<String> _retryableCodes = {
    'AUTH_REQUIRED',
    'STREAM_EXPIRED',
    'NETWORK',
  };

  static LessonPlaybackFailure fromErrorCode(String? code,
      {String? fallbackMessage}) {
    if (code != null) {
      final known = _faMessageByCode[code];
      if (known != null) {
        return LessonPlaybackFailure(
          code: code,
          message: known,
          retryable: _retryableCodes.contains(code),
        );
      }
    }
    final trimmed = fallbackMessage?.trim();
    return LessonPlaybackFailure(
      code: code ?? 'UNKNOWN',
      message: trimmed != null && trimmed.isNotEmpty
          ? _sanitize(trimmed)
          : 'امکان دریافت ویدئو وجود ندارد. لطفاً دوباره تلاش کنید.',
      retryable: true,
    );
  }

  /// خطای شبکه (Dio) بدون افشای متن خام
  static const networkFailure = LessonPlaybackFailure(
    code: 'NETWORK',
    message: 'اتصال اینترنت شما برقرار نیست. پس از بازیابی اتصال دوباره '
        'تلاش کنید.',
    retryable: true,
  );

  /// خطای خودِ پلیر (engine) — پیام عمومی، بدون نام پکیج/استک‌تریس
  static const playFailure = LessonPlaybackFailure(
    code: 'PLAYBACK',
    message: 'پخش ویدئو با مشکل مواجه شد. دوباره تلاش کنید.',
    retryable: true,
  );

  /// حذف هرگونه اثر URL/توکن از پیام سرور پیش از نمایش
  static String _sanitize(String raw) {
    var out = raw;
    if (out.length > 160) out = '${out.substring(0, 160)}…';
    out = out.replaceAll(RegExp(r'https?://\S+'), '[نشانی حذف شد]');
    return out;
  }
}
