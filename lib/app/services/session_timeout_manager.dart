// lib/app/services/session_timeout_manager.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionTimeoutManager {
  // ✅ Singleton با getter
  static SessionTimeoutManager? _instance;

  static SessionTimeoutManager get instance {
    _instance ??= SessionTimeoutManager._internal();
    return _instance!;
  }

  SessionTimeoutManager._internal();

  // ============================================================
  // Constants
  // ============================================================
  static const Duration _defaultTimeout = Duration(minutes: 20);
  static const Duration _testTimeout = Duration(seconds: 30);

  // ============================================================
  // State
  // ============================================================
  Timer? _timer;
  DateTime? _lastActivityTime;
  bool _isActive = false;
  bool _isTestMode = false;
  int _resetCount = 0;

  VoidCallback? onLogout;
  VoidCallback? onTimerReset;

  // ============================================================
  // Getters
  // ============================================================
  bool get isActive => _isActive;
  int get resetCount => _resetCount;

  Duration getRemainingTime() {
    if (!_isActive || _lastActivityTime == null) {
      return _getTimeoutDuration();
    }
    final elapsed = DateTime.now().difference(_lastActivityTime!);
    final remaining = _getTimeoutDuration() - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  // ============================================================
  // تنظیمات
  // ============================================================
  void enableTestMode() {
    _isTestMode = true;
    debugPrint('🧪 Test Mode Enabled: ${_testTimeout.inSeconds}s timeout');
  }

  void disableTestMode() {
    _isTestMode = false;
    debugPrint('🧪 Test Mode Disabled: ${_defaultTimeout.inMinutes}m timeout');
  }

  Duration _getTimeoutDuration() {
    return _isTestMode ? _testTimeout : _defaultTimeout;
  }

  // ============================================================
  // مدیریت تایمر
  // ============================================================

  Future<void> startTimer() async {
    debugPrint('🟢 SessionTimeoutManager: Starting timer...');
    await _loadState();

    if (!_isActive) {
      _resetTimer();
    }
  }

  void _resetTimer() {
    debugPrint('🔄 ===== RESET TIMER CALLED =====');
    debugPrint('🔄 Before reset - Remaining: ${getRemainingTime().inSeconds}s');
    debugPrint('🔄 Reset count: $_resetCount');

    _timer?.cancel();
    _timer = null;

    _lastActivityTime = DateTime.now();
    _resetCount++;
    _isActive = true;

    final duration = _getTimeoutDuration();
    debugPrint('🔄 New timer duration: ${duration.inSeconds}s');
    debugPrint('🔄 New start time: $_lastActivityTime');

    _timer = Timer(duration, () {
      debugPrint('⏰ Timer expired!');
      _handleTimeout();
    });

    _saveState();
    onTimerReset?.call();

    debugPrint('🔄 After reset - Remaining: ${getRemainingTime().inSeconds}s');
    debugPrint('🔄 ===== RESET TIMER COMPLETED =====');
  }

  /// ✅ متد عمومی برای ریست تایمر
  Future<void> resetTimer() async {
    _resetTimer();
  }

  void _handleTimeout() {
    debugPrint('⏰ SessionTimeoutManager: Handling timeout...');
    debugPrint('⏰ isActive: $_isActive');

    if (_isActive) {
      _isActive = false;
      _clearState();
      debugPrint('🚪 SessionTimeoutManager: Auto-logout triggered');
      onLogout?.call();
    } else {
      debugPrint(
        '⏭️ SessionTimeoutManager: Timeout ignored (timer already inactive)',
      );
    }
  }

  // ============================================================
  // SharedPreferences
  // ============================================================

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_lastActivityTime != null) {
        await prefs.setString(
          'session_last_activity',
          _lastActivityTime!.toIso8601String(),
        );
      }
      await prefs.setBool('session_is_active', _isActive);
      debugPrint('💾 Session state saved');
    } catch (e) {
      debugPrint('⚠️ Error saving session state: $e');
    }
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastActivityStr = prefs.getString('session_last_activity');
      final isActive = prefs.getBool('session_is_active') ?? false;

      if (lastActivityStr != null) {
        final lastActivity = DateTime.parse(lastActivityStr);
        final elapsed = DateTime.now().difference(lastActivity);

        if (elapsed < _getTimeoutDuration()) {
          _lastActivityTime = lastActivity;
          _isActive = isActive;

          final remaining = _getTimeoutDuration() - elapsed;
          debugPrint('🔄 Session restored: remaining=${remaining.inSeconds}s');

          _timer?.cancel(); // ✅ کنسل کردن هر تایمر قبلی قبل از ساخت تایمر جدید
          _timer = Timer(remaining, () {
            debugPrint('⏰ Timer expired after resume!');
            _handleTimeout();
          });
        } else {
          debugPrint('⏰ Session expired: ${elapsed.inMinutes}m passed');
          _isActive = false;
          _lastActivityTime = null;
          await _clearState();
          _handleTimeout();
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error loading session state: $e');
    }
  }

  Future<void> _clearState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_last_activity');
      await prefs.remove('session_is_active');
      debugPrint('🗑️ Session state cleared');
    } catch (e) {
      debugPrint('⚠️ Error clearing session state: $e');
    }
  }

  // ============================================================
  // متدهای عمومی
  // ============================================================

  void pauseTimer() {
    _timer?.cancel();
    _timer = null;
    _isActive = false;
    _clearState();
    debugPrint('⏸️ SessionTimeoutManager: Timer paused');
  }

  void resumeTimer() {
    if (!_isActive) {
      _isActive = true;
      _resetTimer();
      debugPrint('▶️ SessionTimeoutManager: Timer resumed');
    }
  }

  Future<void> stopTimer() async {
    _timer?.cancel();
    _timer = null;
    _isActive = false;
    _lastActivityTime = null;
    await _clearState();
    debugPrint('⏹️ SessionTimeoutManager: Timer stopped');
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _isActive = false;
    _clearState();
    debugPrint('🗑️ SessionTimeoutManager: Disposed');
  }

  void forceLogout() {
    debugPrint('⚠️ SessionTimeoutManager: Force logout triggered');
    _clearState();
    _handleTimeout();
  }

  String getDebugInfo() {
    final remaining = getRemainingTime();
    return '''
    🧪 SessionTimeoutManager Debug Info:
    ├─ Is Active: $_isActive
    ├─ Test Mode: $_isTestMode
    ├─ Timeout: ${_getTimeoutDuration().inSeconds}s
    ├─ Remaining: ${remaining.inSeconds}s
    ├─ Reset Count: $_resetCount
    ├─ Last Activity: ${_lastActivityTime?.difference(DateTime.now()).inSeconds ?? 'N/A'}s ago
    └─ Timer: ${_timer != null ? 'Running' : 'Stopped'}
    ''';
  }
}
