// lib/app/widgets/activity_detector/activity_detector.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/session_timeout_manager.dart';

class ActivityDetector extends StatefulWidget {
  final Widget child;
  final bool debugMode;

  const ActivityDetector({
    super.key,
    required this.child,
    this.debugMode = false,
  });

  @override
  State<ActivityDetector> createState() => _ActivityDetectorState();
}

class _ActivityDetectorState extends State<ActivityDetector> {
  // ✅ استفاده از instance
  final SessionTimeoutManager _timeoutManager = SessionTimeoutManager.instance;
  DateTime? _lastResetTime;

  @override
  void initState() {
    super.initState();

    if (widget.debugMode) {
      _timeoutManager.enableTestMode();
      debugPrint('🧪 ActivityDetector: Debug mode enabled');
    }

    // [غیرفعال] auto-logout — تایمر شروع نمی‌شود
    // _timeoutManager.startTimer();
    _lastResetTime = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        // [غیرفعال] auto-logout
        // _resetTimer('User tap/click');
      },
      onPointerMove: (_) {
        final now = DateTime.now();
        if (_lastResetTime == null ||
            now.difference(_lastResetTime!) > const Duration(seconds: 2)) {
          // [غیرفعال] auto-logout
          // _resetTimer('User mouse move');
          _lastResetTime = now;
        }
      },
      // ⚠️ onPointerHover عمداً حذف شد: چون فلاتر وقتی ویجتی زیر نشانگر
      // ماوس ری‌بیلد میشه (مثل DebugTimerOverlay که هر ۱ ثانیه setState
      // میزنه)، یک PointerHoverEvent مصنوعی تولید می‌کنه و تایمر رو
      // بدون فعالیت واقعی کاربر مدام ریست می‌کرد.
      child: widget.child,
    );
  }

  void _resetTimer(String source) {
    _timeoutManager.resetTimer();
    if (widget.debugMode) {
      debugPrint('🖱️ ActivityDetector: Timer reset by $source');
      debugPrint(
        '🖱️ Remaining time: ${_timeoutManager.getRemainingTime().inSeconds}s',
      );
    }
  }

  @override
  void dispose() {
    _timeoutManager.dispose();
    super.dispose();
  }
}
