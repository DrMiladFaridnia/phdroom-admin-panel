// lib/app/services/domestic_push_background_io.dart
//
// همگام‌سازی اعلان وقتی اپ بسته/در پس‌زمینه است (Android WorkManager).

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/services/domestic_push_cursor.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_notification_service.dart';

const String kDomesticPushBgTask = 'hatef_domestic_push_sync';
const String kDomesticPushBgUnique = 'hatef_domestic_push_unique';

@pragma('vm:entry-point')
void hatefDomesticPushCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await runDomesticPushBackgroundSync();
    } catch (e, st) {
      debugPrint('[DomesticPushBG] task error: $e\n$st');
    }
    return true;
  });
}

Future<void> ensureDomesticPushBackgroundScheduled() async {
  if (kIsWeb) return;
  try {
    await Workmanager().initialize(
      hatefDomesticPushCallbackDispatcher,
      isInDebugMode: kDebugMode,
    );
    await Workmanager().registerPeriodicTask(
      kDomesticPushBgUnique,
      kDomesticPushBgTask,
      frequency: const Duration(minutes: 15),
      initialDelay: const Duration(minutes: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 5),
    );
  } catch (e) {
    debugPrint('[DomesticPushBG] schedule failed: $e');
  }
}

Future<void> cancelDomesticPushBackground() async {
  if (kIsWeb) return;
  try {
    await Workmanager().cancelByUniqueName(kDomesticPushBgUnique);
  } catch (_) {}
}

Future<int> runDomesticPushBackgroundSync() async {
  final prefs = await SharedPreferences.getInstance();
  // isolate پس‌زمینه کش جدا دارد؛ cursor را که اپ اصلی نوشته تازه بخوان.
  await prefs.reload();

  // توکن‌ها روی موبایل در FlutterSecureStorage هستند (نه SharedPreferences).
  const secure = FlutterSecureStorage();
  final userType = await secure.read(key: 'user_type');
  final access = userType == 'staff'
      ? await secure.read(key: 'access_token')
      : await secure.read(key: 'customer_access_token');
  if (access == null || access.isEmpty) {
    debugPrint('[DomesticPushBG] no access token — skip');
    return 0;
  }

  final lastSeen = prefs.getInt(kDomesticPushLastSeenIdPref) ?? 0;
  final dio = Dio(
    BaseOptions(
      baseUrl: '${AppConfig.apiBaseUrl}/',
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Authorization': 'Bearer $access',
        'Accept': 'application/json',
      },
    ),
  );

  if (lastSeen <= 0) {
    try {
      final resp = await dio.get(
        'system/notifications/',
        queryParameters: {'page': 1},
      );
      final results = resp.data is Map ? resp.data['results'] : null;
      var maxId = 0;
      if (results is List) {
        for (final item in results) {
          if (item is! Map) continue;
          final id = item['id'] is int
              ? item['id'] as int
              : int.tryParse('${item['id']}') ?? 0;
          if (id > maxId) maxId = id;
        }
      }
      await prefs.setInt(kDomesticPushLastSeenIdPref, maxId);
    } catch (e) {
      debugPrint('[DomesticPushBG] seed failed: $e');
    }
    return 0;
  }

  List results = const [];
  try {
    final resp = await dio.get(
      'system/notifications/',
      queryParameters: {
        'page': 1,
        'is_read': 'false',
        'after_id': lastSeen,
      },
    );
    final raw = resp.data is Map ? resp.data['results'] : null;
    if (raw is List) results = raw;
  } catch (e) {
    debugPrint('[DomesticPushBG] fetch failed: $e');
    return 0;
  }
  if (results.isEmpty) return 0;

  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin.initialize(
    const InitializationSettings(android: androidInit),
  );
  final androidPlugin = plugin.resolvePlatformSpecificImplementation<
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

  final items = <Map<String, dynamic>>[
    for (final item in results)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
  items.sort((a, b) {
    final ai = a['id'] is int ? a['id'] as int : int.tryParse('${a['id']}') ?? 0;
    final bi = b['id'] is int ? b['id'] as int : int.tryParse('${b['id']}') ?? 0;
    return ai.compareTo(bi);
  });

  var maxId = lastSeen;
  var shown = 0;
  for (final n in items) {
    final id = n['id'] is int ? n['id'] as int : int.tryParse('${n['id']}') ?? 0;
    if (id <= lastSeen) continue;
    final title = (n['title'] ?? '').toString();
    final body = (n['message'] ?? '').toString();
    if (title.isEmpty && body.isEmpty) {
      if (id > maxId) maxId = id;
      continue;
    }
    final data = <String, dynamic>{
      'notification_id': id,
      'module': n['module'] ?? '',
      'deep_link': n['deep_link'] ?? '',
      'source': 'domestic_bg',
    };
    await plugin.show(
      id,
      title.isEmpty ? 'اعلان جدید' : title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          kHatefNotifyChannelId,
          kHatefNotifyChannelName,
          channelDescription: 'اعلان‌های مهم سامانه جانا',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(kHatefNotifySound),
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(data),
    );
    shown++;
    if (id > maxId) maxId = id;
  }
  if (maxId > lastSeen) {
    await prefs.setInt(kDomesticPushLastSeenIdPref, maxId);
  }
  return shown;
}
