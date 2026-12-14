import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'dashboard_fixture.dart';

Widget _harness(DashboardProvider provider) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const Scaffold(body: SizedBox.shrink()),
      ),
    ],
  );
  return ChangeNotifierProvider<DashboardProvider>.value(
    value: provider,
    child: ChangeNotifierProvider<SidebarMenuProvider>(
      create: (_) => SidebarMenuProvider(),
      child: ResponsiveBreakpoints.builder(
        breakpoints: [
          for (final name in BreakpointName.values)
            Breakpoint(start: name.start, end: name.end, name: name.name),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'staff dashboard loads and hovers without mouse_tracker recursion',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = DashboardFakeApi(context: staffContext());
      final provider = api.provider();

      await tester.runAsync(() => provider.load());
      await tester.pumpWidget(_harness(provider));
      await tester.pump();

      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 100));

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(const Offset(720, 400));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveTo(const Offset(900, 600));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.removePointer();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
    },
  );
}
