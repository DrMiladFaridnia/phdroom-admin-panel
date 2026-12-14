// lib/app/routes/menu_guard.dart

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/models/permission_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';

/// منوی گرفته‌شده از اشتراکِ مرکز/منطقه نباید با تایپ URL هم باز شود.
///
/// دو پاسخِ همین سرور، بدون درخواست تازه، مقایسه می‌شوند:
/// * `/access/user-permissions/` → «این مسیر یکی از منوهای سامانه است»؛
/// * `/menus/sidebar/` → منوهایی که وتوی اشتراک روی آن‌ها نیست.
/// پس «در رجیستری هست ولی در سایدبار نیست» = منویی که سازمانش ندارد.
///
/// قاعدهٔ بنیادی fail-open است (همان قراردادی که سرور دارد): تا فهرستی ثبت
/// نشده، تا داده‌ها نرسیده‌اند، در دامنهٔ کل، برای مشتری و برای صفحه‌هایی که
/// منو نیستند هیچ مسیری بسته نمی‌شود — هیچ ادمینی نباید قفل شود.
class MenuGuard {
  /// مقصد هدایت؛ همان جایی که سایدبار باز می‌کند.
  static const String adminLanding = '/dashboard';

  /// مسیرهایی که هرگز زیر گارد منو نیستند: داشبورد (مقصد خودِ هدایت، پس
  /// حلقهٔ بی‌پایان می‌سازد)، ورود/ثبت‌نام و همهٔ صفحات مشتری.
  static const List<String> _alwaysOpen = [
    '/splash',
    '/welcome',
    '/authentication',
    '/role-selection',
    '/otp-verification',
    '/fallback-login',
    '/auth-policy',
    '/complete-profile',
    '/customer',
    adminLanding,
  ];

  /// `null` یعنی آزاد. در غیر این صورت مسیرِ مقصد هدایت.
  static String? blockTarget({
    required String path,
    required SidebarMenuResponse? sidebar,
    required UserPermissions? registry,
    bool customerScope = false,
    bool globalScope = false,
  }) {
    if (customerScope || globalScope) return null;
    // داده نرسیده (یا خطا خورده) → قفل نکن.
    if (sidebar == null || registry == null) return null;

    final clean = _normalize(path);
    if (_alwaysOpen.any(clean.startsWith)) return null;

    final allowed = sidebarUrls(sidebar);
    // سایدبار موفق ولی خالی (دامنهٔ غلط مثل -1/-1) ≠ «همهٔ منوها وتو شده».
    // در غیر این صورت رجیستری پر + سایدبار خالی = ریدایرکت همه به داشبورد.
    if (allowed.isEmpty) return null;
    for (final menuUrl in registryUrls(registry)) {
      final withheld = _normalize(menuUrl);
      if (!withheld.startsWith('/') || withheld.length < 2) continue;
      if (allowed.contains(withheld)) continue;
      if (_matches(clean, withheld, allowed)) return adminLanding;
    }
    return null;
  }

  /// همهٔ urlهای منوی سایدبار — درختِ هر گروه، منوی ادمین منطقه و زیرمنوی
  /// تک‌تک مراکز. حضورِ یک گره (حتی با `allowed: false` که فقط وتوی نقش است)
  /// یعنی وتوی اشتراک روی آن نیست.
  static Set<String> sidebarUrls(SidebarMenuResponse sidebar) {
    final urls = <String>{};
    void walk(SidebarNode node) {
      urls.add(_normalize(node.url));
      node.children.forEach(walk);
    }

    for (final group in sidebar.menus) {
      group.menu?.forEach(walk);
      group.adminMenu?.forEach(walk);
      for (final center in group.centers ?? const <SidebarCenter>[]) {
        center.menu.forEach(walk);
      }
    }
    return urls;
  }

  static Set<String> registryUrls(UserPermissions registry) =>
      registry.routes.map((r) => _normalize(r.route)).toSet();

  static String _normalize(String route) {
    var r = route.trim();
    // Sidebar may keep `?catalog=center` while the router/registry use the
    // bare path — compare path only so Superuser is not blocked on plans.
    final q = r.indexOf('?');
    if (q != -1) r = r.substring(0, q);
    if (r.endsWith('/') && r.length > 1) {
      r = r.substring(0, r.length - 1);
    }
    return r;
  }

  /// خودِ منو و صفحه‌های زیر آن (`/matchmaking/cases` → `/matchmaking/cases/7`).
  /// تلفظ مفرد/جمعِ همان منو هم پوشش داده می‌شود، همان‌طور که
  /// `UserPermissions` مسیر جانشین را می‌شناسد (`/cloud/regions` ↔ `/cloud/region`)
  /// — جز وقتی آن تلفظِ دیگر خودش منوی مجاز باشد (دو منوی واقعی‌اند، نه یکی).
  static bool _matches(String path, String menuUrl, Set<String> allowed) {
    if (path == menuUrl || path.startsWith('$menuUrl/')) return true;
    final alias = _aliasOf(menuUrl);
    if (alias == null || allowed.contains(alias)) return false;
    return path == alias || path.startsWith('$alias/');
  }

  static String? _aliasOf(String route) {
    final lastSlash = route.lastIndexOf('/');
    if (lastSlash <= 0) return null;
    final parent = route.substring(0, lastSlash);
    final last = route.substring(lastSlash + 1);
    if (last.isEmpty) return null;
    final alternative = last.endsWith('s') && last.length > 1
        ? last.substring(0, last.length - 1)
        : '${last}s';
    return '$parent/$alternative';
  }
}

/// روتر باید بعد از رسیدن سایدبار و دسترسی‌ها دوباره ارزیابی شود، وگرنه
/// ورودِ مستقیم با URL (بارگذاری کامل صفحه) پیش از رسیدن داده‌ها آزاد می‌ماند.
class MenuGuardPulse extends ChangeNotifier {
  MenuGuardPulse._();

  static final MenuGuardPulse instance = MenuGuardPulse._();

  int _version = 0;
  int get version => _version;

  void poke() => notifyListeners();

  @override
  void notifyListeners() {
    _version++;
    super.notifyListeners();
  }
}
