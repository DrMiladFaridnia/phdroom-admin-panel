// test/header_username_after_refresh_test.dart
//
// نام کاربر در هدر پس از رفرشِ صفحه. روی وب هر لود یک ایزولیت تازه است؛ اگر
// `checkAuthStatus` فقط توکن را بخواند و پروفایل را از استور برنگرداند،
// `TopBarWidget` تا لاگین بعدی «کاربر» نشان می‌دهد.
//
// این تست همان زنجیرهٔ واقعی را می‌سازد: نشستِ seed شده در استور ←
// checkAuthStatus ← شل با هدر دسکتاپ.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/shell_route_wrapper.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';
import 'package:smart_admin_app/shared/_host/generated/l10n.dart';

const _userName = 'رضا آزمایشی';

/// نشستِ ادمینِ seed شده در استور، دقیقاً مثل مرورگری که پیش‌تر لاگین کرده.
Future<AuthProvider> _restoreSession() async {
  final storage = StorageService();
  await storage.saveTokens(access: 'STAFF-ACCESS', userType: 'staff');
  await storage.saveUserType('staff');
  await storage.saveUser({
    'id': 7,
    'username': 'reza',
    'email': '',
    'full_name': _userName,
    'is_active': true,
    'date_joined': '2026-01-01T00:00:00.000',
  });

  final provider = AuthProvider();
  try {
    await provider.checkAuthStatus();
  } catch (_) {
    // خوانش نقش/مجوزها در تست به شبکه می‌رود و بی‌اثر می‌شود؛ بازیابی
    // پروفایل پیش از آن انجام شده است.
  }
  return provider;
}

class _NoopSidebar extends SidebarMenuProvider {
  @override
  Future<void> loadMenus({
    required int centerId,
    required int regionId,
    bool customerScope = false,
    bool force = false,
  }) async {}
}

class _NoopPermissions extends PermissionCacheProvider {
  @override
  Future<bool> loadPermissions({
    required int centerId,
    required int regionId,
    bool forceRefresh = false,
  }) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('پس از رفرش، هدر نام کاربر را نشان می‌دهد نه «کاربر»', (
    tester,
  ) async {
    late AuthProvider auth;
    // خوانش نقش/مجوزها تایمر (timeout) دارد؛ در ناحیهٔ fake-async باید
    // داخل runAsync اجرا شود وگرنه تا ابد منتظر می‌ماند.
    await tester.runAsync(() async {
      auth = await _restoreSession();
    });
    expect(
      auth.user?.fullName,
      _userName,
      reason: 'بازیابی از استور انجام نشد',
    );

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const path = '/dashboard';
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

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
            ChangeNotifierProvider<AuthProvider>(create: (_) => auth),
            ChangeNotifierProvider(create: (_) => CenterProvider()),
            ChangeNotifierProvider(create: (_) => RoleProvider()),
            ChangeNotifierProvider(create: (_) => UserProvider()),
            ChangeNotifierProvider<SidebarMenuProvider>(
              create: (_) => _NoopSidebar(),
            ),
            ChangeNotifierProvider(create: (_) => AppStateProvider()),
            ChangeNotifierProvider(create: (_) => CenterSelectionProvider()),
            ChangeNotifierProvider<PermissionCacheProvider>(
              create: (_) => _NoopPermissions(),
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

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
    });

    expect(find.text(_userName), findsWidgets);
    expect(find.text('کاربر'), findsNothing);
  });
}
