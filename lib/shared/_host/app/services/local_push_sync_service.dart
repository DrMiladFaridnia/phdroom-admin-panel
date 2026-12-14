// lib/app/services/local_push_sync_service.dart
//
// پشتیبان پوش برای اینترنت ملی: بدون وابستگی به FCM/GMS،
// اعلان‌های جدید را از API خودمان می‌گیرد و با flutter_local_notifications نشان می‌دهد.
// FCM همچنان کانال اول است؛ این لایه وقتی FCM نرسد (یا اپ باز/resume شود) پوشش می‌دهد.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/domestic_push_background.dart';
import 'package:smart_admin_app/shared/_host/app/services/domestic_push_cursor.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_notification_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';

const String _kPrefDomesticToken = 'domestic_push_token';
const Duration _kPollInterval = Duration(seconds: 25);

class LocalPushSyncService {
  LocalPushSyncService._();
  static final LocalPushSyncService instance = LocalPushSyncService._();

  final SystemCoreService _api = SystemCoreService();
  Timer? _timer;
  bool _syncing = false;
  bool _started = false;
  String? _token;
  String _appRole = 'customer';
  int _centerId = -1;
  int _regionId = -1;

  bool get isStarted => _started;
  String? get token => _token;

  /// شروع همگام‌سازی دوره‌ای + ثبت توکن domestic روی سرور.
  Future<void> start({
    String appRole = 'customer',
    int centerId = -1,
    int regionId = -1,
  }) async {
    if (kIsWeb) return;
    _appRole = appRole;
    _centerId = centerId;
    _regionId = regionId;

    await _ensureDomesticTokenRegistered();
    _started = true;
    await syncOnce();
    _timer?.cancel();
    _timer = Timer.periodic(_kPollInterval, (_) {
      unawaited(syncOnce());
    });
    unawaited(ensureDomesticPushBackgroundScheduled());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _started = false;
    unawaited(cancelDomesticPushBackground());
  }

  Future<void> onAppResumed() async {
    if (!_started) return;
    await syncOnce();
  }

  /// وقتی FCM هم همان اعلان را نشان داد، last_seen را جلو ببر تا دوبل نشود.
  Future<void> markSeenId(int id) => advanceDomesticPushCursor(id);

  Future<void> deactivate() async {
    stop();
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = _token ?? prefs.getString(_kPrefDomesticToken);
      if (t == null || t.isEmpty) return;
      await ApiClient().dio.post(
        '/system/notifications/devices/deactivate/',
        data: {'token': t},
      );
    } catch (e) {
      debugPrint('[DomesticPush] deactivate failed: $e');
    }
  }

  Future<void> _ensureDomesticTokenRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    var t = prefs.getString(_kPrefDomesticToken);
    if (t == null || t.isEmpty) {
      t =
          'dom_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';
      await prefs.setString(_kPrefDomesticToken, t);
    }
    _token = t;

    final platform = kIsWeb
        ? 'web'
        : defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : defaultTargetPlatform == TargetPlatform.android
                ? 'android'
                : 'web';
    try {
      await ApiClient().dio.post(
        '/system/notifications/devices/',
        data: {
          'token': t,
          'channel': 'domestic',
          'platform': platform,
          'app_role': _appRole,
          'center_id': _centerId,
          'region_id': _regionId,
          'device_id': t,
        },
      );
    } catch (e) {
      debugPrint('[DomesticPush] register failed: $e');
    }
  }

  /// یک دور همگام‌سازی: اعلان‌های جدیدتر از last_seen را لوکال نشان بده.
  Future<int> syncOnce() async {
    if (kIsWeb || _syncing) return 0;
    _syncing = true;
    var shown = 0;
    try {
      final lastSeen = await domesticPushLastSeenId();

      // اولین اجرا: فقط نقطهٔ شروع را seed کن تا اعلان‌های قدیمی اسپم نشوند.
      if (lastSeen <= 0) {
        final seed = await _api.getNotifications(page: 1);
        if (seed['success'] == true) {
          final raw = seed['results'];
          var maxId = 0;
          if (raw is List) {
            for (final item in raw) {
              if (item is! Map) continue;
              final id = (item['id'] is int)
                  ? item['id'] as int
                  : int.tryParse('${item['id']}') ?? 0;
              if (id > maxId) maxId = id;
            }
          }
          await advanceDomesticPushCursor(maxId);
        }
        return 0;
      }

      final result = await _api.getNotifications(
        page: 1,
        isRead: 'false',
        afterId: lastSeen,
      );
      if (result['success'] != true) return 0;

      final raw = result['results'];
      if (raw is! List || raw.isEmpty) return 0;

      // API معمولاً نزولی است؛ برای نمایش و به‌روز کردن lastSeen صعودی پیمایش کن
      final items = List<Map<String, dynamic>>.from(
        raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      items.sort((a, b) {
        final ai =
            (a['id'] is int) ? a['id'] as int : int.tryParse('${a['id']}') ?? 0;
        final bi =
            (b['id'] is int) ? b['id'] as int : int.tryParse('${b['id']}') ?? 0;
        return ai.compareTo(bi);
      });

      var maxId = lastSeen;
      for (final n in items) {
        final id =
            (n['id'] is int) ? n['id'] as int : int.tryParse('${n['id']}') ?? 0;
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
          'event_type': n['event_type'] ?? '',
          'deep_link': n['deep_link'] ?? '',
          'related_id': n['related_id'] ?? '',
          'source': 'domestic_sync',
        };
        final payload = n['payload'];
        if (payload is Map) {
          for (final key in [
            'kind',
            'ticket_id',
            'case_id',
            'course_id',
            'news_id',
            'exam_id',
            'story_id',
            'request_id',
            'url',
          ]) {
            if (payload[key] != null) data[key] = payload[key];
          }
        }

        await PushNotificationService.instance.showLocal(
          title: title.isEmpty ? 'اعلان جدید' : title,
          body: body,
          data: data,
        );
        shown++;
        if (id > maxId) maxId = id;
      }

      if (maxId > lastSeen) {
        await advanceDomesticPushCursor(maxId);
      }
    } catch (e) {
      debugPrint('[DomesticPush] sync error: $e');
    } finally {
      _syncing = false;
    }
    return shown;
  }
}
