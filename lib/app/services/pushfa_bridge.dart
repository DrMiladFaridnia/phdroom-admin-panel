// lib/app/services/pushfa_bridge.dart
//
// پل Dart به Pushfa Android SDK (کد نیتیو در MainActivity.kt).
// فقط اندروید؛ روی بقیهٔ پلتفرم‌ها null برمی‌گرداند.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PushfaBridge {
  PushfaBridge._();

  static const MethodChannel _channel = MethodChannel('smart_admin/pushfa');
  static const EventChannel _routes = EventChannel('smart_admin/pushfa_routes');

  static StreamSubscription<dynamic>? _routeSub;
  static void Function(String route)? _onRoute;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// ثبت دستگاه در Pushfa (بعد از اجازه اعلان) و برگرداندن Subscriber ID.
  static Future<String?> registerForPush() async {
    if (!supported) return null;
    try {
      final id = await _channel.invokeMethod<String>('registerForPush');
      if (id == null || id.isEmpty) return null;
      return id;
    } catch (e) {
      debugPrint('[Pushfa] registerForPush failed: $e');
      return null;
    }
  }

  /// Subscriber ID فعلی (اگر قبلاً ثبت شده باشد).
  static Future<String?> subscriberId() async {
    if (!supported) return null;
    try {
      final id = await _channel.invokeMethod<String>('subscriberId');
      return (id == null || id.isEmpty) ? null : id;
    } catch (e) {
      debugPrint('[Pushfa] subscriberId failed: $e');
      return null;
    }
  }

  /// گوش دادن به مسیر کلیک اعلان (اپ باز / گرم).
  static void listenRoutes(void Function(String route) onRoute) {
    if (!supported) return;
    _onRoute = onRoute;
    _routeSub?.cancel();
    _routeSub = _routes.receiveBroadcastStream().listen((event) {
      final route = '$event'.trim();
      if (route.startsWith('/')) {
        _onRoute?.call(route);
      }
    }, onError: (e) {
      debugPrint('[Pushfa] route stream error: $e');
    });
  }

  /// مسیر منتظر از کلیک اعلان وقتی اپ بسته بوده.
  static Future<String?> consumePendingRoute() async {
    if (!supported) return null;
    try {
      final route = await _channel.invokeMethod<String>('consumePendingRoute');
      if (route == null || route.isEmpty) return null;
      return route.startsWith('/') ? route : null;
    } catch (e) {
      debugPrint('[Pushfa] consumePendingRoute failed: $e');
      return null;
    }
  }
}
