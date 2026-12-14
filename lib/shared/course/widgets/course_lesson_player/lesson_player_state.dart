// lib/app/widgets/course_lesson_player/lesson_player_state.dart
//
// ماشین‌حالت پلیر جلسه — تفکیک «وضعیت پخش» از «وضعیت دسترسی».
// منبع حقیقت دسترسی، پاسخ بک‌اند (کد خطای stream-url) است، نه مقدار محلی.

import 'dart:async';

/// وضعیت پخش/دسترسی پلیر جلسه
enum LessonPlaybackStatus {
  /// در حال گرفتن آدرس امضاشده / بررسی دسترسی سمت سرور
  checkingAccess,

  /// آماده — هنوز پخش شروع نشده (پوستر)
  ready,

  playing,
  paused,
  buffering,

  /// ویدئو تا انتها دیدِه شد (کاملاً تماشا)
  completed,

  /// دسترسی لغو/منقضی شده — اشتراک/ثبت‌نام لازم است
  accessDenied,

  /// جلسه قفل است (قفل ترتیبی)
  lessonLocked,

  /// خطای شبکه / سروری غیردسترسی
  networkError,

  /// خطای پخش ناشناس (بدون افشای جزئیات فنی)
  playError,
}

/// خطای دسترسی/پخش ترجمه‌شده — کد ماشین‌خوان بک‌اند + پیام فارسی
class LessonPlaybackFailure {
  final String code;
  final String message;

  /// درخواست دوباره آدرس پخش می‌تواند مشکل را حل کند (مثلاً انقضای token)
  final bool retryable;

  const LessonPlaybackFailure({
    required this.code,
    required this.message,
    this.retryable = false,
  });

  bool get isAccessDenied =>
      const {'ACCESS_REVOKED', 'ACCESS_EXPIRED', 'COURSE_UNAVAILABLE'}
          .contains(code);

  bool get isLocked => code == 'LESSON_LOCKED';
}

/// نتیجه گزارش پیشرفت به سرور (برای صف ارسال مجدد)
class ProgressReportOutcome {
  final bool success;

  /// پاسخ جدید سرور برای پیشرفت همان فایل (می‌تواند null باشد)
  final Map<String, dynamic>? videoProgress;

  /// پیشرفت تازهٔ کل دوره (در صورت ارائهٔ سرور) — برای به‌روزرسانی آمار
  final Map<String, dynamic>? courseProgress;

  /// پیام خطای ترجمه‌شده (فقط برای نمایش — هرگز لاگ نمی‌شود)
  final String? error;

  const ProgressReportOutcome({
    required this.success,
    this.videoProgress,
    this.courseProgress,
    this.error,
  });
}

/// امضای تابع گزارش پیشرفت — صفحه مالک سرویس است، پلیر فقط صدا می‌زند.
/// durationSeconds: طول واقعی مدیا از پلیر (۰ اگر ناشناخته) — سرور فقط
/// وقتی آن را مصرف می‌کند که duration فایل را در دیتابیس نداشته باشد.
typedef ProgressReporter = Future<ProgressReportOutcome> Function(
  int positionSeconds,
  int watchedSecondsTotal,
  int durationSeconds,
);

/// قالب‌های فارسی مشترک (ارقام و MM:SS)
class LessonPlayerFormat {
  const LessonPlayerFormat._();

  static final List<String> _faDigits =
      List.generate(10, (i) => String.fromCharCode(0x06F0 + i));

  static String faNum(Object value) {
    final raw = '$value';
    final out = StringBuffer();
    for (final c in raw.split('')) {
      final d = int.tryParse(c);
      out.write(d != null ? _faDigits[d] : c);
    }
    return out.toString();
  }

  static String mmss(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '${faNum(m)}:${faNum(s)}';
  }
}
