// lib/app/core/utils/notification_tap_handler.dart
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/app/routes/app_routes.dart';
import 'package:smart_admin_app/app/core/utils/notification_navigation.dart';

/// هدایت مستقیم با مسیر داخل‌اپ (مثلاً از کلیک پوشفا: hatef://open?r=...).
void handleNotificationDeepLink(String route) {
  final ctx = AcnooAppRoutes.navigatorKey.currentContext;
  if (ctx == null) return;

  final auth = Provider.of<AuthProvider>(ctx, listen: false);
  if (!auth.isAuthenticated) {
    ctx.go('/authentication/signin');
    return;
  }

  final cleaned = upgradeNotificationDeepLink(route.trim());
  if (cleaned.startsWith('/')) {
    followNotificationRoute(ctx, cleaned, replace: true);
    return;
  }
  ctx.go(kNotificationsInboxRoute);
}

/// هدایت پس از کلیک روی اعلان سیستمی (foreground/background/terminated).
void handleNotificationTapData(Map<String, dynamic> data) {
  final ctx = AcnooAppRoutes.navigatorKey.currentContext;
  if (ctx == null) return;

  final auth = Provider.of<AuthProvider>(ctx, listen: false);
  if (!auth.isAuthenticated) {
    // بعد از لاگین کاربر می‌تواند از صندوق اعلان‌ها وارد شود
    ctx.go('/authentication/signin');
    return;
  }

  // ساخت شکل شبیه رکورد API برای resolve مشترک
  final notification = <String, dynamic>{
    'payload': data,
    'deep_link': data['deep_link'],
    'module': data['module'],
    'related_id': data['related_id'],
    'title': data['title'],
    'message': data['body'] ?? data['message'],
  };

  final route = resolveNotificationRoute(
    ctx,
    notification,
    customerScope: (auth.userType == 'customer'),
  );
  if (route != null && route.isNotEmpty) {
    followNotificationRoute(ctx, route, replace: true);
    return;
  }
  ctx.go(kNotificationsInboxRoute);
}

/// شناسهٔ استوری اگر مسیر، خانه با `storyId` باشد.
int? storyIdOfNotificationRoute(String route) {
  final uri = Uri.tryParse(route);
  if (uri == null || uri.path != '/customer-dashboard/smart-home') return null;
  final id = int.tryParse(uri.queryParameters['storyId'] ?? '');
  if (id == null || id <= 0) return null;
  return id;
}

/// باز کردن مقصد اعلان. استوری اگر از قبل روی همان خانه باشیم مستقیم
/// بیننده را می‌آورد؛ در غیر این صورت مسیر خانه با شناسه باز می‌شود
/// و خودِ خانه بیننده را بالا می‌آورد.
void followNotificationRoute(
  BuildContext context,
  String route, {
  bool replace = false,
}) {
  final storyId = storyIdOfNotificationRoute(route);
  if (storyId != null) {
    var same = false;
    try {
      final uri = GoRouterState.of(context).uri;
      same = uri.path == '/customer-dashboard/smart-home' &&
          int.tryParse(uri.queryParameters['storyId'] ?? '') == storyId;
    } catch (_) {}
    if (same) {
      presentNotificationStory(context, storyId);
      return;
    }
  }
  if (replace) {
    context.go(route);
  } else {
    context.push(route);
  }
}

void presentNotificationStory(BuildContext context, int storyId) {
  closeAllStoryViewers(context);
  openStoryViewer(context, storyId: storyId);
}
