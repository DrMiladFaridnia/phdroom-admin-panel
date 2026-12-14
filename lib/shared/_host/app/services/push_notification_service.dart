// lib/app/services/push_notification_service.dart
//
// مدیریت FCM + نمایش محلی با کانال اختصاصی و صدای hatef_notify.

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/pushfa_bridge.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_firebase_bridge.dart';

/// شناسه کانال ثابت — تغییر صدا بعداً نیاز به channel id جدید دارد.
const String kHatefNotifyChannelId = 'hatef_general';
const String kHatefNotifyChannelName = 'اعلان‌های جانا';
const String kHatefNotifySound = 'hatef_notify';
const String _kPrefPromptShown = 'notif_permission_prompt_shown';
const String _kPrefToken = 'fcm_device_token';

typedef NotificationTapCallback = void Function(Map<String, dynamic> data);

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  NotificationTapCallback? onTap;
  String? _token;
  bool _ready = false;
  bool get isReady => _ready;
  String? get token => _token;

  Future<void> init({NotificationTapCallback? onNotificationTap}) async {
    onTap = onNotificationTap;
    if (kIsWeb) return;

    try {
      await _initLocalOnly();
      final ok = await PushFirebaseBridge.initialize();
      if (ok) {
        await PushFirebaseBridge.setupMessaging(this);
        _ready = true;
      } else {
        debugPrint('[Push] Firebase unavailable — local channel ready only');
      }
    } catch (e, st) {
      debugPrint('[Push] init error: $e\n$st');
    }
  }

  Future<void> _initLocalOnly() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final data = jsonDecode(payload);
          if (data is Map) {
            onTap?.call(Map<String, dynamic>.from(data));
          }
        } catch (_) {
          onTap?.call({'deep_link': payload});
        }
      },
    );

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        kHatefNotifyChannelId,
        kHatefNotifyChannelName,
        description: 'اعلان‌های مهم سامانه جانا',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(kHatefNotifySound),
      ),
    );
  }

  /// پیش‌نمایش توضیح سپس درخواست مجوز سیستم.
  Future<bool> ensurePermissionWithRationale(BuildContext context) async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getBool(_kPrefPromptShown) ?? false;

    PermissionStatus status = await Permission.notification.status;
    if (status.isGranted) {
      await refreshAndRegisterToken();
      await onPermissionGranted?.call();
      return true;
    }

    if (!shown || status.isDenied) {
      final go = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: const Text('فعال‌سازی اعلان‌ها'),
              content: const Text(
                'با فعال‌سازی اعلان‌ها، از رویدادهای مهم پرونده، پشتیبانی، '
                'دوره و معرفی‌ها هم‌زمان مطلع می‌شوید.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('الان نه'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('فعال کن'),
                ),
              ],
            ),
          ) ??
          false;
      await prefs.setBool(_kPrefPromptShown, true);
      if (!go) return false;
    }

    status = await Permission.notification.request();
    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('اعلان‌ها غیرفعال است'),
            content: const Text(
              'برای دریافت اعلان، از تنظیمات گوشی مجوز اعلان این برنامه را فعال کنید.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('بستن'),
              ),
              FilledButton(
                onPressed: () {
                  openAppSettings();
                  Navigator.pop(ctx);
                },
                child: const Text('باز کردن تنظیمات'),
              ),
            ],
          ),
        );
      }
      return false;
    }

    if (status.isGranted) {
      await refreshAndRegisterToken();
      await onPermissionGranted?.call();
      return true;
    }
    return false;
  }

  /// بعد از گرفتن مجوز (مثلاً kick کردن domestic sync) — از main ست می‌شود.
  Future<void> Function()? onPermissionGranted;

  Future<PermissionStatus> currentPermissionStatus() async {
    if (kIsWeb) return PermissionStatus.denied;
    return Permission.notification.status;
  }

  Future<void> refreshAndRegisterToken({
    String appRole = 'customer',
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      // پوش اصلی: Pushfa SDK (Subscriber ID). توکن FCM دیگر ثبت نمی‌شود.
      final sid = await PushfaBridge.registerForPush();
      if (sid != null && sid.isNotEmpty) {
        _token = sid;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kPrefToken, sid);
        await _registerTokenOnServer(
          sid,
          channel: 'pushfa',
          appRole: appRole,
          centerId: centerId,
          regionId: regionId,
        );
      } else {
        debugPrint('[Push] Pushfa subscriber unavailable — domestic sync will cover');
      }
    } catch (e) {
      debugPrint('[Push] register token failed: $e');
    }
  }

  Future<void> deactivateCurrentToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = _token ?? prefs.getString(_kPrefToken);
      if (t == null || t.isEmpty) return;
      final dio = ApiClient().dio;
      await dio.post(
        '/system/notifications/devices/deactivate/',
        data: {'token': t},
      );
      await prefs.remove(_kPrefToken);
      _token = null;
    } catch (e) {
      debugPrint('[Push] deactivate failed: $e');
    }
  }

  Future<void> showLocal({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'hatef_notify.wav',
    );
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        kHatefNotifyChannelId,
        kHatefNotifyChannelName,
        channelDescription: 'اعلان‌های مهم سامانه جانا',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound(kHatefNotifySound),
        icon: '@mipmap/ic_launcher',
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: ios,
    );
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: jsonEncode(data ?? {}),
    );
  }

  Future<Map<String, dynamic>?> consumeInitialMessage() =>
      PushFirebaseBridge.consumeInitialMessage();

  Future<void> _registerTokenOnServer(
    String token, {
    String channel = 'fcm',
    required String appRole,
    required int centerId,
    required int regionId,
  }) async {
    final platform = (!kIsWeb && Platform.isIOS)
        ? 'ios'
        : (!kIsWeb && Platform.isAndroid)
            ? 'android'
            : 'web';
    final dio = ApiClient().dio;
    await dio.post(
      '/system/notifications/devices/',
      data: {
        'token': token,
        'channel': channel,
        'platform': platform,
        'app_role': appRole,
        'center_id': centerId,
        'region_id': regionId,
      },
    );
  }
}
