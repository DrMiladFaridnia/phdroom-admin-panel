// integration_test/sidebar_nav_test.dart
//
// تست یکپارچگی روی مرورگر واقعی (flutter drive -d web-chrome):
// اپ واقعی (main.dart) بالا می‌آید، سشن کارمند از همان OTP سرور گرفته می‌شود،
// سپس روی آیتم‌های واقعی سایدبار کلیک می‌شود و بررسی می‌کنیم که
// «فرزندِ شل» واقعاً عوض می‌شود یا نه — دقیقاً همان شکلی که کاربر گزارش داد
// (URL عوض می‌شود ولی صفحه نمی‌رود داخل صفحهٔ خودش).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/shell_route_wrapper.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/app/widgets/sidebar_menu/sidebar_menu.dart';
import 'package:smart_admin_app/main.dart' as app;
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phone = '09027611984';
const _otp = '123456';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sidebar taps must swap the shell child page', (tester) async {
    // 1) نشست کارمند با همان flow واقعی OTP روی سرور
    final dio = Dio(
      BaseOptions(
        baseUrl: '${AppConfig.apiBaseUrl}/',
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    debugPrint('NAVMINT: send-otp to ${AppConfig.apiBaseUrl}');
    await dio.post('customers/auth/send-otp/', data: {'phone_number': _phone});
    final verify = await dio.post(
      'customers/auth/verify-otp/',
      data: {'phone_number': _phone, 'otp': _otp},
    );
    final body = verify.data['data'] as Map<String, dynamic>;
    final access = body['access'] as String;
    final refresh = body['refresh'] as String?;
    debugPrint('NAVMINT: got staff token (len=${access.length})');

    // 2) همان چیزی که verifyOTP در اپ ذخیره می‌کند — پیش از بوت main()
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    if (refresh != null) await prefs.setString('refresh_token', refresh);
    await prefs.setString('user_type', 'staff');

    // 3) بوت واقعی اپ (همان main پروداکشن)
    await app.main();
    await tester.pump();

    // 4) انتظار برای شل (مسیر '/' به خانه کارمند ریدایرکت می‌شود)
    await _pumpUntil(tester, find.byType(ShellRouteWrapper), maxTicks: 80);
    expect(
      find.byType(ShellRouteWrapper),
      findsOneWidget,
      reason: 'shell never mounted — app may be stuck on signin/role screen',
    );
    debugPrint('NAVLOC: initial=${_loc(tester)} child=${_childType(tester)}');

    // اگر سایدبار داخل drawer است (ویوپورت باریک)، drawer را باز کن
    if (find.byType(SidebarMenu).evaluate().isEmpty) {
      await _openDrawerIfAny(tester);
    }
    await _pumpUntil(tester, find.byType(SidebarMenu), maxTicks: 60);
    expect(
      find.byType(SidebarMenu),
      findsWidgets,
      reason: 'SidebarMenu not rendered even after opening drawer',
    );

    // 5) صبر برای رسیدن منوها از سرور
    final sp = Provider.of<SidebarMenuProvider>(
      tester.element(find.byType(SidebarMenu).first),
      listen: false,
    );
    for (var i = 0; i < 80 && sp.menus.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    final leaves = _collectLeaves(sp);
    debugPrint(
      'NAVLEAVES(${leaves.length}): ${leaves.map((l) => l.url).toList()}',
    );
    expect(leaves, isNotEmpty, reason: 'sidebar has no navigable leaf menus');

    // 6) تا سه برگِ متفاوت را کلیک کن و نتیجه را ثبت کن
    final targets = <SidebarNode>[];
    for (final leaf in leaves) {
      if (targets.any((t) => t.url == leaf.url)) continue;
      targets.add(leaf);
      if (targets.length == 3) break;
    }

    final failures = <String>[];
    for (final node in targets) {
      final beforeLoc = _loc(tester);
      final beforeChild = _childType(tester);

      Finder tile = find.widgetWithText(ListTile, node.title);
      if (tile.evaluate().isEmpty) {
        tile = find.text(node.title); // کاشی workflow (InkWell)
      }
      expect(tile, findsWidgets, reason: 'tile for ${node.url} not in tree');
      await tester.ensureVisible(tile.first);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(tile.first, warnIfMissed: false);

      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      final exc = tester.takeException();
      final afterLoc = _loc(tester);
      final afterChild = _childType(tester);
      debugPrint(
        'NAV TAP ${node.url} title="${node.title}" '
        'loc: $beforeLoc -> $afterLoc | child: $beforeChild -> $afterChild | '
        'exc: $exc',
      );
      if (afterChild == beforeChild) {
        failures.add(
          'menu "${node.title}" (${node.url}): URL "$beforeLoc"->"$afterLoc" '
          'but shell child stayed $afterChild'
          '${exc == null ? '' : ' | exception: $exc'}',
        );
      }
    }

    expect(failures, isEmpty, reason: 'sidebar clicks that did NOT change '
        'page:\n$failures');
  });
}

// ============================================================
// helpers
// ============================================================

String _loc(WidgetTester tester) {
  final ctx = tester.element(find.byType(ShellRouteWrapper));
  final router = GoRouter.of(ctx);
  return router.routerDelegate.currentConfiguration.matches.last
      .matchedLocation;
}

Type _childType(WidgetTester tester) {
  final w = tester.widget<ShellRouteWrapper>(find.byType(ShellRouteWrapper));
  return w.child.runtimeType;
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  required int maxTicks,
}) async {
  for (var i = 0; i < maxTicks && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// در عرض باریک، سایدبار داخل Scaffold.drawer است؛ اولین scaffold با
/// drawer را پیدا و باز می‌کند.
Future<void> _openDrawerIfAny(WidgetTester tester) async {
  for (final candidate in find.byType(Scaffold).evaluate()) {
    final widget = candidate.widget as Scaffold;
    if (widget.drawer == null) continue;
    final state = tester.state<ScaffoldState>(
      find.byWidget(widget).first,
    );
    state.openDrawer();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return;
  }
}

/// فقط برگ‌های قابل‌کلیک بدون باز کردن ExpansionTile (سطح ریشهٔ هر گروه).
List<SidebarNode> _collectLeaves(SidebarMenuProvider sp) {
  final out = <SidebarNode>[];

  bool valid(SidebarNode n) =>
      n.isActive &&
      n.allowed &&
      !n.hasChildren &&
      n.url.isNotEmpty &&
      n.url != '#';

  for (final group in sp.menus) {
    group.menu?.where(valid).forEach(out.add);
    group.adminMenu?.where(valid).forEach(out.add);
    for (final center in group.centers ?? const <SidebarCenter>[]) {
      center.menu.where(valid).forEach(out.add);
    }
  }
  return out;
}
