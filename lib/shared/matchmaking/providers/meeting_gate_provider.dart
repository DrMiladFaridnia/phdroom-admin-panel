// lib/app/providers/meeting_gate_provider.dart
//
// دروازه بازخورد جلسه (مشابه اسنپ بعد از سفر):
// بعد از هر جلسه «برگزار شده»، کاربر باید بازخورد بدهد و تا ثبت نکند
// اجازه استفاده از هیچ صفحه‌ای را ندارد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/build_safe_notify.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';

class PendingMeeting {
  const PendingMeeting({
    required this.meetingId,
    required this.otherName,
    required this.scheduledAt,
  });

  final int meetingId;
  final String otherName;
  final DateTime? scheduledAt;

  String get scheduledLabel {
    final dt = scheduledAt;
    if (dt == null) return '';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d - $hh:$mm';
  }
}

class MeetingGateProvider extends ChangeNotifier {
  final AcquaintanceService _service = AcquaintanceService();

  PendingMeeting? _pendingMeeting;
  bool _checked = false;
  bool _checking = false;
  String? _error;
  DateTime? _lastCheckAt;

  // روتر قبل از تصمیم دروازه این‌جا را می‌خواند؛ بدون کش، هر ناوبری یک
  // درخواست به سرور می‌رفت. پنجره ۳۰ ثانیه‌ای هم تازه می‌ماند (کارشناس
  // جلسه را «برگزارشده» می‌کند و مشتری وسط همان نشست باید بگیرد) و هم
  // پشت سر هم ضربه نمی‌زند.
  static const _checkTtl = Duration(seconds: 30);

  PendingMeeting? get pendingMeeting => _pendingMeeting;
  bool get hasPending => _pendingMeeting != null;
  bool get checked => _checked;
  bool get checking => _checking;
  String? get error => _error;

  /// اگر کش دروازه تازه نیست، بررسی تازه می‌شود (برای redirect روتر).
  /// اگر بررسی در جریان است، همان Future منتظر می‌ماند — وگرنه روتر
  /// بی‌نتیجه از روی وضعیت قدیمی تصمیم می‌گیرد.
  Future<void> maybeCheck() async {
    final last = _lastCheckAt;
    final fresh = last != null && DateTime.now().difference(last) < _checkTtl;
    if (fresh && !_checking) return;
    await checkPendingMeeting();
  }

  /// خروج/ورود دوباره: کش بی‌اعتبار می‌شود تا کاربر بعدی وضعیت خودش را بگیرد.
  void reset() {
    _pendingMeeting = null;
    _checked = false;
    _error = null;
    _lastCheckAt = null;
    notifyListeners();
  }

  /// بررسی جلسات: آیا جلسه‌ی برگزار شده‌ای هست که بازخوردش ثبت نشده؟
  Future<void> checkPendingMeeting() async {
    if (_checking) return;
    _checking = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.myMeetings();
      if (result['success'] == true) {
        final data = result['data'];
        final List meetings = (data is List)
            ? data
            : (data is Map && data['data'] is List ? data['data'] as List : []);
        PendingMeeting? pending;
        for (final m in meetings) {
          if (m is! Map) continue;
          final status = (m['status'] ?? '').toString();
          final feedbackSubmitted = m['feedback_submitted'] == true;
          if (status == 'completed' && !feedbackSubmitted) {
            pending = PendingMeeting(
              meetingId: (m['id'] as num).toInt(),
              otherName: (m['other_customer_name'] ?? '').toString(),
              scheduledAt: DateTime.tryParse(
                (m['scheduled_at'] ?? '').toString(),
              ),
            );
            break;
          }
        }
        _pendingMeeting = pending;
      } else {
        _error = (result['error'] ?? 'خطا در دریافت جلسات').toString();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      // کش همیشه می‌نشیند (حتی خطای شبکه/سرور خاموش)؛ وگرنه هر redirect
      // یک بررسی دوباره آتش می‌زند و حلقهٔ پرمصرف ساخته می‌شود.
      // ناوبری بعدی پس از گذشت TTL دوباره تلاش می‌کند.
      _lastCheckAt = DateTime.now();
    }

    _checking = false;
    _checked = true;
    notifyListeners();
  }

  /// بعد از ثبت موفق بازخورد، دروازه باز می‌شود.
  void clearPending() {
    _pendingMeeting = null;
    // کش بی‌اعتبار: اگر جلسهٔ برگزارشدهٔ بی‌بازخوردِ دیگری باشد،
    // ناوبری بعدی دوباره از سرور می‌پرسد و دروازه دوباره بسته می‌شود.
    _lastCheckAt = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // روتر فقط روی MenuGuardPulse دوباره ارزیابی می‌شود؛ تغییر وضعیت دروازه
  // (رسیدن یک جلسهٔ بی‌بازخورد یا ثبت بازخورد) باید همان نبض را بزند تا
  // redirect پشت دروازه بنشیند یا از آن خارج شود. فقط وقتی hasPending عوض
  // می‌شود پالس می‌فرستیم — وگرنه هر notify (شروع/پایان checking) یک
  // redirect بی‌مورد و در بدترین حالت حلقهٔ بی‌پایان می‌ساخت.
  bool _lastPulsePending = false;

  @override
  void notifyListeners() {
    notifySafely(() {
      super.notifyListeners();
      if (hasPending != _lastPulsePending) {
        _lastPulsePending = hasPending;
        MenuGuardPulse.instance.poke();
      }
    });
  }
}
