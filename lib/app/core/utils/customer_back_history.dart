// lib/app/core/utils/customer_back_history.dart
//
// تاریخچه‌ی مکان‌نمای مشتری — دکمه‌ی بازگشت هدر باید به «صفحه‌ای که کاربر
// در آن بوده» برگردد، نه داشبورد قدیمی.
//
// چرا لازم است: جابه‌جایی با context.go (مثل منوی پایین CustomerFooterNav)
// استکِ imperative روتر را پاک می‌کند؛ بعد از آن هیچ routeای برای pop وجود
// ندارد و هدر مجبور بود به '/customer-dashboard' فالبک کند. این سرویس با
// گوش‌دادن به routerDelegate مثل تاریخچه‌ی مرورگر مسیرها را نگه می‌دارد:
// ورود به مسیرِ قبلیِ استک = برگشت واقعی (سرِ استک چیده می‌شود)، وگرنه push.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';

class CustomerBackHistory {
  CustomerBackHistory._();

  static final CustomerBackHistory instance = CustomerBackHistory._();

  final List<String> _stack = <String>[];
  static const int _cap = 25;

  /// اتصال به روتر؛ یک‌بار در main() صدا زده می‌شود.
  void attach(GoRouter router) {
    void seed() {
      // برگِ واقعی (cfg.last) — uri بعد از push مسیر قبلی را نگه می‌دارد.
      final path = routerLeafLocation(router);
      if (path != null) record(path);
    }

    router.routerDelegate.addListener(seed);
    // مسیرِ فعلی را هم بنویس تا اولین go قبلی داشته باشد (شروع سرد).
    seed();
  }

  /// ثبت مسیر فعلی بعد از هر تغییر روتر.
  @visibleForTesting
  void record(String path) {
    if (_stack.isNotEmpty && _stack.last == path) return;
    // برگشت روی مسیری که قبلاً در استک بوده (مثل مرورگر):
    // همه‌ی جلوتری‌ها چیده می‌شوند تا previous دوباره جلو را نشان ندهد.
    if (_stack.length >= 2) {
      final idx = _stack.lastIndexOf(path, _stack.length - 2);
      if (idx != -1) {
        _stack.removeRange(idx + 1, _stack.length);
        return;
      }
    }
    _stack.add(path);
    if (_stack.length > _cap) {
      _stack.removeRange(0, _stack.length - _cap);
    }
  }

  /// نزدیک‌ترین مسیرِ «قبل از» مسیر فعلی؛ null یعنی تاریخچه‌ای نیست.
  String? previous(String currentPath) {
    final idx = _stack.lastIndexOf(currentPath);
    if (idx <= 0) return null;
    return _stack[idx - 1];
  }

  /// همه‌ی مسیرهای قبلِ مسیر فعلی، از نزدیک‌ترین به دورترین — تا اگر
  /// نزدیک‌ترین مقصد به‌دلیل ریدایرکت روی همان صفحه بنشیند، فشارِ بعدی یک
  /// صفحه‌ی واقعی عقب‌تر برود.
  List<String> historyBefore(String currentPath) {
    final idx = _stack.lastIndexOf(currentPath);
    if (idx <= 0) return const <String>[];
    return _stack.sublist(0, idx).reversed.toList();
  }

  /// چیدنِ یک مسیر از تاریخچه (به‌کارِ نگهبانِ بازگشتِ سیستمی): اگر رفتن به
  /// مقصد به‌دلیل ریدایرکت روی همان صفحه‌ی فعلی بنشیند (مثلاً بازگشت به
  /// صفحه‌ی ورودِ ازقبل‌لاگین‌شده)، آن ورودی حذف می‌شود تا فشارِ بعدیِ
  /// بازگشت یک صفحه‌ی واقعی عقب‌تر برود یا به پیامِ خروج برسد.
  void prune(String path) => _stack.removeWhere((p) => p == path);

  @visibleForTesting
  void reset() => _stack.clear();
}

/// مسیرِ برگِ استکِ روتر، بدون نیاز به context (همان چیزی که کاربر می‌بیند).
///
/// `cfg.last` برگِ واقعی را می‌دهد (شامل push داخل ShellRoute). در go_router
/// ۱۷، بعد از push هنوز `uri` روی مسیرِ قبلیِ go می‌ماند — اگر uri را ملاک
/// کنیم تاریخچه و عنوان هدر صفحهٔ push‌شده را هرگز نمی‌بینند.
String? routerLeafLocation(GoRouter router) {
  try {
    final cfg = router.routerDelegate.currentConfiguration;
    if (cfg.matches.isEmpty) return null;
    final leaf = cfg.last.matchedLocation;
    if (leaf.isNotEmpty) return leaf;
    final path = cfg.uri.path;
    if (path.isNotEmpty) return path;
    return null;
  } on Object {
    return null;
  }
}

/// مسیرِ واقعیِ صفحه‌ای که الان دیده می‌شود.
///
/// چرا با scope نه context: هدرِ شل (ShellRouteWrapper) **بالای** Navigatorِ
/// تودرتوی شل رسم می‌شود، پس GoRouterState.of(هدر) به ShellRouteMatch می‌رسد و
/// matchedLocation‌اش بعد از pushِ یک صفحه‌ی داخل شل روی مسیرِ قبلی می‌ماند.
/// برگِ استکِ روتر همیشه همان صفحه‌ی visible است. اگر context بیرون درختِ
/// روتر باشد (صفحه‌ای که با Navigator.push باز شده) null برمی‌گردد.
String? customerCurrentLocation(BuildContext context) {
  try {
    final leaf = routerLeafLocation(GoRouter.of(context));
    if (leaf != null) return leaf;
  } on Object {
    // بی‌روتر
  }
  try {
    return GoRouterState.of(context).matchedLocation;
  } on Object {
    return null;
  }
}

/// منطق یکپارچه‌ی دکمه‌ی بازگشت هدر (مشتری و کارمند — MobilePageHeader و TopBar):
/// ۱) popRoute روتر ← پاپ از ناوبری‌ای که واقعاً صفحه‌ی بالا را نشان می‌دهد
///    (شل‌های تودرتو و ریشه، به ترتیبِ اولویتِ فریمورک) با احترام به PopScope
///    (نگهبان «ذخیره‌نشده»). Navigator.of(context) / context.pop به‌تنهایی
///    نمی‌تواند: هدرِ شل بیرون/بالای Navigatorِ تودرتوی شل رسم می‌شود و
///    صفحه‌های آن ناوبری را نمی‌بیند — همان چیزی که دکمه را روی بعضی
///    صفحه‌ها بی‌عمل می‌کرد.
/// ۲) صفحه‌ی باز شده بیرون از روتر (MaterialPageRoute) ← maybePop خودِ ناوبری
/// ۳) تاریخچه دارد ← go به همان صفحه‌ی قبلی
/// ۴) هیچ‌کدام ← لندینگ نقش (مشتری: customerLanding · کارمند: /dashboard)
void customerHeaderBack(BuildContext context) {
  GoRouter? router;
  try {
    router = GoRouter.of(context);
  } on Object {
    router = null;
  }

  NavigatorState? navigator;
  try {
    navigator = Navigator.of(context);
  } on Object {
    navigator = null;
  }

  if (router == null) {
    // بی‌روتر (صفحه‌ای که بیرون از درخت روتر باز شده) فقط می‌شود pop کرد.
    if (navigator != null && navigator.canPop()) navigator.maybePop();
    return;
  }

  // مسیرِ فعلی پیش از هر await خوانده می‌شود: اگر pop نشود که تغییری نمی‌کند،
  // و اگر بشود دیگر برای تاریخچه لازم نیست (context هم بعد از await امن نیست).
  _popThenHistory(
    router,
    navigator,
    customerCurrentLocation(context),
    fallback: _headerBackLanding(context),
  );
}

/// مقصد فالبک وقتی تاریخچه خالی است — بر اساس نقش فعلی.
String _headerBackLanding(BuildContext context) {
  try {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!(auth.userType == 'customer')) return '/dashboard';
  } on Object {
    // Provider بیرون درخت
  }
  return customerLanding;
}

/// آیا مسیر فعلی «خانه»ی همان نقش است؟ (فلش بازگشت نباید بیاید)
bool isHeaderBackHome(String? location) {
  if (location == null || location.isEmpty) return true;
  final clean = location.split('?').first;
  if (clean == '/dashboard') return true;
  if (clean == '/customer-dashboard') return true;
  if (clean == customerLanding) return true;
  return false;
}

/// ریشه‌های فوتر مشتری — روی خودِ تب فلش لازم نیست؛ روی صفحات داخلیِ
/// زیرشان (جزئیات دوره/خبر/…) حتماً لازم است.
const Set<String> kCustomerHeaderTabRoots = {
  '/customer-dashboard/smart-home',
  // my-case فوتر دارد ولی فلش بازگشت هم لازم است (کار با پیشنهاد/تشخیص).
  '/customer-dashboard/path-wizard',
  '/customer-dashboard/courses',
  '/customer-dashboard/profile',
  '/customer-dashboard/services-hub',
};

/// آیا فلش بازگشت هدر موبایل باید دیده شود؟
///
/// - اگر استک قابل pop باشد (مثلاً push به جزئیات) → همیشه بله
/// - وگرنه فقط وقتی مسیر «خانه / تب ریشه» نیست (جزئیات، کیف، سفارش، …)
bool shouldShowCustomerHeaderBack(
  BuildContext context, {
  String? location,
}) {
  final loc = location ?? customerCurrentLocation(context);
  try {
    if (GoRouter.of(context).canPop()) return true;
  } on Object {
    try {
      if (Navigator.of(context).canPop()) return true;
    } on Object {
      // —
    }
  }
  if (isHeaderBackHome(loc)) return false;
  final clean = (loc ?? '').split('?').first;
  if (kCustomerHeaderTabRoots.contains(clean)) return false;
  return clean.isNotEmpty;
}

Future<void> _popThenHistory(
  GoRouter router,
  NavigatorState? navigator,
  String? current, {
  required String fallback,
}) async {
  if (await router.routerDelegate.popRoute()) return;
  if (navigator != null &&
      navigator.canPop() &&
      await navigator.maybePop()) {
    return;
  }

  final history = CustomerBackHistory.instance;
  String? target;
  for (final candidate in current == null
      ? const <String>[]
      : history.historyBefore(current)) {
    if (candidate != current) {
      target = candidate;
      break;
    }
  }
  target ??= fallback;
  if (target == current) return; // هیچ عقب‌ترِ معناداری نیست

  router.go(target);

  // اگر وتوی منو/ریدایرکتِ امنیتی مقصد را روی همان صفحه‌ی فعلی نشاند، آن
  // ورودی را می‌چینیم تا فشارِ بعدی در حلقه‌ی بی‌حرکت گیر نکند (عینِ
  // AppBackButtonGuard) — post-frame، چون ریدایرکت در فریمِ بعدِ go اعمال
  // می‌شود و awaitِ ساده در محیطِ تست (FakeAsync) به جایی نمی‌رسد.
  if (current == null) return;
  final String bouncedFrom = target;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (routerLeafLocation(router) == current) {
      history.prune(bouncedFrom);
    }
  });
}
