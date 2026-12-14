// shared routing helpers extracted from app_routes.dart
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

// lib/app/routes/app_routes.dart



// نسخهٔ قبلیِ صفحهٔ اشتراک (SubscriptionPage) مدتی کنار مسیر نگه داشته شد؛
// دیگر routed نیست — مسیر به MembershipSubscriptionsView متصل به بک‌اند رسید.
// import '../features/subscription/subscription_page.dart';



// باگ ۲۶ — یک‌بار برای هر مسیر، نه در هر refresh روتر.
String? menuDeniedToastPath;

void notifyMenuDenied(String path) {
  if (menuDeniedToastPath == path) return;
  menuDeniedToastPath = path;
  ToastService().showErrorGlobal('دسترسی این بخش برای نقش شما فعال نیست.');
}

bool pathReservedForManager(String path) {
  var normalized = path;
  if (normalized.length > 1 && normalized.endsWith('/')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  const reserved = {
    '/system/dashboard',
    '/system/audit',
    '/system/workflow',
    '/system/kpi',
    '/system/score',
    '/system/scheduler',
    '/advanced-reports',
  };
  return reserved.contains(normalized) ||
      normalized.startsWith('/advanced-reports/');
}

bool isManagerialStaff(AuthProvider auth) {
  if (auth.user?.isSuperuser == true) return true;
  return auth.roles.any((role) => role.code == 'manager');
}

/// مسیرِ درخواستی که ورود (یا قفل نشست) آن را قطع کرده؛ بعد از احراز برمی‌گردد.
class PendingAuthPath {
  static String? value;

  static bool isReturnable(String path) {
    if (path.isEmpty || path == '/') return false;
    const blocked = [
      '/authentication',
      '/splash',
      '/welcome',
      '/role-selection',
      '/otp-verification',
      '/fallback-login',
      '/auth-policy',
      '/complete-profile',
      '/pages/404',
      '/access-denied',
    ];
    return !blocked.any(path.startsWith);
  }

  static void remember(Uri uri) {
    if (!isReturnable(uri.path)) return;
    value = uri.toString();
  }

  static String? take() {
    final next = value;
    value = null;
    if (next == null || next.isEmpty) return null;
    final path = Uri.parse(next).path;
    if (!isReturnable(path)) return null;
    return next;
  }
}

/// مسیر برگشتی API برای ادمین — فقط path نسبی معتبر؛ وگرنه داشبورد.
String adminSafeRedirect(Object? raw, {String fallback = '/dashboard'}) {
  if (raw is! String) return fallback;
  final u = raw.trim();
  if (u.isEmpty || u == 'options') return fallback;
  if (u.startsWith('http://') || u.startsWith('https://')) return fallback;
  if (!u.startsWith('/')) return fallback;
  if (u.startsWith('/customer-dashboard')) return fallback;
  if (u.startsWith('/pages/404') || u.startsWith('/access-denied')) {
    return fallback;
  }
  return u;
}

bool customerDeniedStaffPath(String path) {
  const prefixes = [
    '/orders/admin',
    '/revenue/admin',
    '/wallets/transactions',
    '/discounts/admin',
    '/comments/admin',
  ];
  return prefixes.any(path.startsWith);
}


