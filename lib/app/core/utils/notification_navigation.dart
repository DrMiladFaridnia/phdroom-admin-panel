// lib/app/core/utils/notification_navigation.dart
//
// رزولوشن مسیر مقصد اعلان — فقط برای موارد صریح و قابل‌اقدام.
// صفحهٔ اعلان‌ها برای نمایش است؛ به «ایجاد خبر/دوره» و مشابه هدایت نمی‌کند.

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';

/// مسیر کامل صفحهٔ صندوق اعلان‌ها — برای مشتری و کارکنان یکسان است
/// (صفحهٔ سیستم `/system/notifications` مدیریت تنظیمات است، نه صندوق شخصی).
const String kNotificationsInboxRoute = '/customer-dashboard/notifications';

int? _asInt(Object? v) {
  if (v is int) return v;
  return int.tryParse('$v');
}

String? _asString(Object? v) {
  if (v == null) return null;
  final s = '$v'.trim();
  return s.isEmpty ? null : s;
}

Map<String, dynamic>? _payloadOf(Map<String, dynamic> n) {
  final p = n['payload'];
  if (p is Map<String, dynamic>) return p;
  if (p is Map) return Map<String, dynamic>.from(p);
  return null;
}

/// آیا اعلان مربوط به ارجاع / اقدام لازم است؟ (دستهٔ چهارم کارکنان)
bool isReferralNotification(Map<String, dynamic> n) {
  final payload = _payloadOf(n);
  if (payload == null) {
    final blob = '${n['title'] ?? ''} ${n['message'] ?? ''}';
    return blob.contains('ارجاع');
  }
  if (payload.containsKey('assigned_by')) return true;
  final kind = _asString(payload['kind'])?.toLowerCase();
  if (kind == 'referral' || kind == 'assignment') return true;
  final type = n['type'];
  final typeInt = type is int ? type : int.tryParse('$type');
  // NotificationType.ACTION_REQUIRED = 5
  if (typeInt == 5) return true;
  final blob =
      '${kind ?? ''} ${payload['entity_type'] ?? ''} ${n['title'] ?? ''} ${n['message'] ?? ''}';
  return blob.contains('ارجاع');
}

/// رزولوشن مسیر کلیک روی یک اعلان — خودِ محتوا (دوره، خبر، استوری، …).
/// هرگز به صفحات «ایجاد» (خبر/دوره) نمی‌رود.
/// شناسهٔ داخل payload بر deep_link قدیمیِ فهرست مقدم است تا اعلان‌های
/// ذخیره‌شده هم همان مورد را باز کنند.
String? resolveNotificationRoute(
  BuildContext context,
  Map<String, dynamic> notification, {
  bool? customerScope,
}) {
  final customer = customerScope ??
      ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
  final payload = _payloadOf(notification);

  if (payload != null) {
    final fromPayload = _routeFromPayload(payload, customer: customer);
    if (fromPayload != null) return fromPayload;
  }

  final fromModule = _routeFromModule(notification, customer: customer);
  if (fromModule != null) return fromModule;

  final deep = _asString(notification['deep_link']) ??
      _asString(payload?['deep_link']) ??
      _asString(payload?['url']);
  if (deep != null && deep.startsWith('/')) {
    return upgradeNotificationDeepLink(deep);
  }
  return null;
}

/// لینک‌های قدیمیِ فهرست را به صفحهٔ خودِ محتوا برمی‌گرداند.
String upgradeNotificationDeepLink(String deep) {
  final uri = Uri.tryParse(deep);
  if (uri == null) return deep;

  final courseId = _asInt(uri.queryParameters['courseId']);
  if (uri.path == '/customer-dashboard/courses' && courseId != null) {
    return '/customer-dashboard/course-details?courseId=$courseId';
  }

  final newsId = _asInt(uri.queryParameters['newsId']) ??
      _asInt(uri.queryParameters['postId']);
  if ((uri.path == '/customer-dashboard/news' ||
          uri.path == '/customer-dashboard/blog') &&
      newsId != null) {
    return '/customer-dashboard/blog-detail?postId=$newsId';
  }

  if (uri.path == '/customer-dashboard/exams') {
    return '/personality-tests/my-exams';
  }

  final storyId = _asInt(uri.queryParameters['storyId']);
  if (uri.path == '/customer-dashboard/smart-home' && storyId != null) {
    return '/customer-dashboard/smart-home?storyId=$storyId';
  }

  final requestId = _asInt(uri.queryParameters['requestId']);
  if (uri.path == '/customer-dashboard/new-request' && requestId != null) {
    return '/customer-dashboard/new-request?requestId=$requestId';
  }

  return deep;
}

String? _routeFromModule(
  Map<String, dynamic> notification, {
  required bool customer,
}) {
  final module = _asString(notification['module'])?.toLowerCase();
  final id = _asInt(notification['related_id']);
  if (module == null || id == null || id <= 0) return null;
  switch (module) {
    case 'course':
      return '/customer-dashboard/course-details?courseId=$id';
    case 'news':
      return '/customer-dashboard/blog-detail?postId=$id';
    case 'story':
      return '/customer-dashboard/smart-home?storyId=$id';
    case 'exam':
      return '/personality-tests/my-exams';
    case 'matchmaking':
      if (customer) return '/customer-dashboard/my-case';
      return '/matchmaking/cases/$id';
    case 'support':
      return '/customer-dashboard/private-chat?ticketId=$id';
    default:
      return null;
  }
}

String? _routeFromPayload(
  Map<String, dynamic> payload, {
  required bool customer,
}) {
  final kind = _asString(payload['kind'])?.toLowerCase();

  // ── تیکت پشتیبانی (مشتری و کارمند → همان گفتگو) ──
  if (kind == 'support_ticket' || payload['ticket_id'] != null) {
    final id = _asInt(payload['ticket_id']);
    if (id != null) {
      return '/customer-dashboard/private-chat?ticketId=$id';
    }
  }

  // ── دوره — صفحهٔ جزئیات، نه فهرست ──
  if (kind == 'course' || payload['course_id'] != null) {
    final id = _asInt(payload['course_id']);
    if (id != null) {
      return '/customer-dashboard/course-details?courseId=$id';
    }
  }

  // ── خبر ──
  if (kind == 'news' || payload['news_id'] != null) {
    final id = _asInt(payload['news_id']);
    if (id != null) {
      return '/customer-dashboard/blog-detail?postId=$id';
    }
  }

  // ── آزمون ──
  if (kind == 'exam' || payload['exam_id'] != null) {
    final id = _asInt(payload['exam_id']);
    if (id != null) {
      return '/personality-tests/my-exams';
    }
  }

  // ── استوری — خانه با شناسه تا بینندهٔ همان استوری باز شود ──
  if (kind == 'story' || payload['story_id'] != null) {
    final id = _asInt(payload['story_id']);
    if (id != null) {
      return '/customer-dashboard/smart-home?storyId=$id';
    }
    return '/customer-dashboard/smart-home';
  }

  // ── درخواست معرفی ──
  if (kind == 'match_request' ||
      kind == 'introduction' ||
      payload['request_id'] != null) {
    if (!customer) return null;
    final id = _asInt(payload['request_id']);
    if (id != null) {
      return '/customer-dashboard/new-request?requestId=$id';
    }
    return '/customer-dashboard/new-request';
  }

  // ── پرونده همسان‌گزینی / ورک‌فلو ──
  final caseId = _asInt(payload['case_id']);
  if (caseId != null ||
      kind == 'matchmaking_case' ||
      kind == 'assignment' ||
      kind == 'referral') {
    if (customer) return '/customer-dashboard/my-case';
    if (caseId != null) return '/matchmaking/cases/$caseId';
  }

  // ── جلسه با شناسه ──
  if (payload.containsKey('meeting_id')) {
    return '/customer-dashboard/meetings-calendar';
  }

  return null;
}
