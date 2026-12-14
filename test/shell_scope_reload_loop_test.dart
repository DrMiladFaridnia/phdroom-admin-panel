// test/shell_scope_reload_loop_test.dart
//
// آزمون رگرسیونِ حلقهٔ بی‌پایانِ شل (ANR «hatef isn't responding» روی هر دکمه).
//
// چرا این تست؟ شل برای «تغییر دامنه» منوها را دوباره می‌خواند. ملاکِ نسخهٔ
// قدیمی `sidebarProvider.currentCenterId/currentRegionId` بود که وقتی پاسخی
// نرسیده باشد ‎-1‎ برمی‌گرداند، در حالی که دامنهٔ جهانیِ ادمین `(-1, 0)` است —
// پس نابرابری همیشه برقرار می‌ماند: هر build دوباره `_loadSidebarMenus` را
// می‌انداخت، هر بار هم `loadPermissions` با `notifyListeners` روتر را poke
// می‌کرد → build تازه → حلقه. نشانه‌اش روی گوشی: نخِ رابط کاربری ۱۰۰٪ درگیر و
// ANR با هر لمس.
//
// انتظارات:
//  ۱) در حالت پایدار (دامنهٔ ثابت) تعدادِ خوانش‌ها باید محدود بماند؛
//  ۲) تغییرِ واقعیِ دامنه باید دقیقاً یک بار تازه‌سازی بسازد (رگرسیونِ خودِ
//     قابلیت، نه فقط حذفِ حلقه).

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/shell_route_wrapper.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/generated/l10n.dart';

/// دامنهٔ ثابتِ ادمینِ بدونِ نقش: `CenterProvider` پس از مقداردهی اولیه
/// روی `(-1, 0)` می‌نشیند؛ همان دامنه‌ای که با ‎-1‎هایِ «داده نرسیده» در
/// `SidebarMenuProvider` سازگار نیست.
class _StaffAuth extends AuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  String? get userType => 'staff';
}

/// شمارندهٔ خوانشِ سایدبار — شبکه زده نمی‌شود، فقط تعداد فراخوانی ثبت
/// می‌شود (بدنهٔ حلقه در شل همین فراخوانی‌ها هستند).
class _CountingSidebar extends SidebarMenuProvider {
  int calls = 0;

  @override
  Future<void> loadMenus({
    required int centerId,
    required int regionId,
    bool customerScope = false,
    bool force = false,
  }) async {
    calls++;
  }
}

class _CountingPermissions extends PermissionCacheProvider {
  int calls = 0;

  @override
  Future<bool> loadPermissions({
    required int centerId,
    required int regionId,
    bool forceRefresh = false,
  }) async {
    calls++;
    return true;
  }
}

void main() {
  late _CountingSidebar sidebar;
  late _CountingPermissions permissions;
  late CenterProvider center;

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const path = '/matchmaking/cases';
    final router = GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: path,
          builder: (context, state) =>
              ShellRouteWrapper(child: Scaffold(body: ListView())),
        ),
      ],
    );

    sidebar = _CountingSidebar();
    permissions = _CountingPermissions();
    center = CenterProvider();

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
            ChangeNotifierProvider<AuthProvider>(create: (_) => _StaffAuth()),
            ChangeNotifierProvider<CenterProvider>(create: (_) => center),
            ChangeNotifierProvider(create: (_) => RoleProvider()),
            ChangeNotifierProvider(create: (_) => UserProvider()),
            ChangeNotifierProvider<SidebarMenuProvider>(
              create: (_) => sidebar,
            ),
            ChangeNotifierProvider(create: (_) => AppStateProvider()),
            ChangeNotifierProvider(create: (_) => CenterSelectionProvider()),
            ChangeNotifierProvider<PermissionCacheProvider>(
              create: (_) => permissions,
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('ar'),
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            builder: (context, child) => rf.ResponsiveBreakpoints.builder(
              breakpoints: const [
                rf.Breakpoint(start: 0, end: 450, name: 'XS'),
                rf.Breakpoint(start: 450, end: 700, name: 'SM'),
                rf.Breakpoint(start: 700, end: 900, name: 'MD'),
                rf.Breakpoint(start: 900, end: 1240, name: 'LG'),
                rf.Breakpoint(start: 1240, end: 2000, name: 'XL'),
              ],
              child: child!,
            ),
          ),
        ),
      );

      // ~۲ ثانیه زمانِ واقعی — با حلقهٔ قدیمی ده‌ها دور (هر ۱۰۰ms یک دور)
      // در همین پنجره جا می‌شد.
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
  }

  testWidgets('دامنهٔ ثابت شل حلقهٔ تازه‌سازی منو نمی‌سازد', (tester) async {
    await pumpShell(tester);

    // یک خوانش برای مقداردهی اولیه؛ نه بیشتر.
    expect(
      sidebar.calls,
      lessThanOrEqualTo(2),
      reason: 'شل باید پس از یک بار خوانش آرام بگیرد، نه هر ۱۰۰ میلی‌ثانیه',
    );
    expect(permissions.calls, lessThanOrEqualTo(2));
  });

  testWidgets('تغییر واقعی دامنه دقیقاً یک تازه‌سازی می‌سازد', (tester) async {
    await pumpShell(tester);
    final before = sidebar.calls;

    await tester.runAsync(() async {
      center.setCenter(centerId: 7, regionId: -1);
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });

    expect(sidebar.calls - before, 1);
    expect(permissions.calls - before, greaterThanOrEqualTo(0));
  });
}
