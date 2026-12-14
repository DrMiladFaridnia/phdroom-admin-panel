// lib/app/widgets/activity_detector/debug_timer_overlay.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/session_timeout_manager.dart';

class DebugTimerOverlay extends StatefulWidget {
  const DebugTimerOverlay({super.key});

  @override
  State<DebugTimerOverlay> createState() => _DebugTimerOverlayState();
}

class _DebugTimerOverlayState extends State<DebugTimerOverlay> {
  // ✅ استفاده از instance
  final SessionTimeoutManager _timeoutManager = SessionTimeoutManager.instance;
  Duration _remaining = const Duration(minutes: 20);
  bool _isActive = false;
  int _resetCount = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _updateInfo();
        _startTimer();
      }
    });
  }

  void _updateInfo() {
    setState(() {
      _remaining = _timeoutManager.getRemainingTime();
      _isActive = _timeoutManager.isActive; // ✅ استفاده از getter
      _resetCount = _timeoutManager.resetCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    final minutes = _remaining.inMinutes;
    final seconds = _remaining.inSeconds % 60;
    final isWarning = _remaining.inSeconds < 60;

    return Positioned(
      top: 100,
      right: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _isActive
              ? (isWarning
                    ? Colors.red.shade800
                    : Colors.black.withOpacity(0.85))
              : Colors.grey.shade800.withOpacity(0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isWarning ? Colors.red : Colors.green.shade700,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isActive ? Icons.timer : Icons.timer_off,
                  color: isWarning ? Colors.red.shade300 : Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '⏱️ Auto-Logout',
                  style: TextStyle(
                    color: isWarning ? Colors.red.shade300 : Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isWarning
                        ? Colors.red.shade900
                        : Colors.green.shade900,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: isWarning
                          ? Colors.red.shade300
                          : Colors.green.shade300,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _isActive ? '🟢 فعال' : '⏸️ متوقف',
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.refresh, size: 12, color: Colors.white54),
                const SizedBox(width: 4),
                Text(
                  'ریست: $_resetCount بار',
                  style: const TextStyle(color: Colors.white54, fontSize: 9),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
