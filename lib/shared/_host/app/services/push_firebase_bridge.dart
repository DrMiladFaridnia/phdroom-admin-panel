// lib/app/services/push_firebase_bridge.dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/services/domestic_push_cursor.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_notification_service.dart';

void _advanceDomesticCursor(Map<String, dynamic> data) {
  final raw = data['notification_id'];
  final id = raw is int ? raw : int.tryParse('$raw');
  if (id != null && id > 0) {
    advanceDomesticPushCursor(id);
  }
}

@pragma('vm:entry-point')
Future<void> hatefFirebaseBackgroundHandler(RemoteMessage message) async {
  // اگر پیام فقط data باشد (نه notification payload)، سیستم خودش tray نشان
  // نمی‌دهد — اینجا لوکال می‌سازیم. با notification payload معمولاً OS نشان می‌دهد.
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  try {
    final n = message.notification;
    if (n != null) {
      // OS خودش نشان می‌دهد؛ فقط cursor را جلو ببر
      _advanceDomesticCursor(Map<String, dynamic>.from(message.data));
      return;
    }
    final data = Map<String, dynamic>.from(message.data);
    final title = data['title']?.toString() ?? 'اعلان جدید';
    final body = data['body']?.toString() ?? data['message']?.toString() ?? '';
    if (body.isEmpty && title == 'اعلان جدید') return;
    await PushNotificationService.instance.showLocal(
      title: title,
      body: body,
      data: data,
    );
    _advanceDomesticCursor(data);
  } catch (e) {
    debugPrint('[PushFirebase] bg handler: $e');
  }
}

class PushFirebaseBridge {
  static Future<bool> initialize() async {
    if (kIsWeb) return false;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(hatefFirebaseBackgroundHandler);
      return true;
    } catch (e) {
      debugPrint('[PushFirebase] init failed: $e');
      return false;
    }
  }

  static Future<void> setupMessaging(PushNotificationService svc) async {
    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final n = message.notification;
      final title = n?.title ?? message.data['title']?.toString() ?? 'اعلان جدید';
      final body = n?.body ?? message.data['body']?.toString() ?? '';
      final data = Map<String, dynamic>.from(message.data);
      await svc.showLocal(title: title, body: body, data: data);
      _advanceDomesticCursor(data);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final data = Map<String, dynamic>.from(message.data);
      _advanceDomesticCursor(data);
      svc.onTap?.call(data);
    });

    messaging.onTokenRefresh.listen((t) async {
      svc.refreshAndRegisterToken();
    });
  }

  static Future<String?> getToken() async {
    try {
      // Android 13+: بدون مجوز اعلان، توکن گاهی خالی می‌ماند.
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('[PushFirebase] permission=${settings.authorizationStatus}');
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('[PushFirebase] getToken: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> consumeInitialMessage() async {
    try {
      final msg = await FirebaseMessaging.instance.getInitialMessage();
      if (msg == null) return null;
      return Map<String, dynamic>.from(msg.data);
    } catch (_) {
      return null;
    }
  }
}
