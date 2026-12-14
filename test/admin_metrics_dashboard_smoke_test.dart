// Smoke test برای داشبورد تحلیل همسان‌گزینی
// فقط بررسی می‌کند که صفحه بدون خطا رندر می‌شود.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_admin_metrics_dashboard/admin_metrics_dashboard_view.dart';

void main() {
  testWidgets('Desktop variant renders without errors', (tester) async {
    tester.view.physicalSize = const Size(1536, 1536);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      ResponsiveBreakpoints.builder(
        breakpoints: [
          for (final name in BreakpointName.values)
            Breakpoint(
              start: name.start,
              end: name.end,
              name: name.name,
            ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: AdminMetricsDashboardView(),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('داشبورد مدیریتی'), findsOneWidget);
    expect(find.text('موفقیت کل'), findsOneWidget);
    expect(find.text('معرفی‌های انجام شده'), findsOneWidget);
    expect(find.text('نمودار روند معرفی‌ها و موفقیت'), findsOneWidget);
    expect(find.text('وضعیت معرفی‌ها'), findsOneWidget);
    expect(find.text('مراکز فعال به تفکیک استان'), findsOneWidget);
    expect(find.text('عملکرد مراکز برتر'), findsOneWidget);
    expect(find.textContaining('جدیدترین فعالیت'), findsOneWidget);
    expect(find.textContaining('اطلاعیه'), findsWidgets);
    expect(find.text('مشاهده همه مراکز'), findsOneWidget);
  });

  testWidgets('Mobile advisor variant renders without errors',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      ResponsiveBreakpoints.builder(
        breakpoints: [
          for (final name in BreakpointName.values)
            Breakpoint(
              start: name.start,
              end: name.end,
              name: name.name,
            ),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/admin-metrics-dashboard',
            routes: [
              GoRoute(
                path: '/admin-metrics-dashboard',
                builder: (context, state) => const Scaffold(
                  body: AdminMetricsDashboardView(),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('عملکرد مرکز'), findsOneWidget);
    expect(find.text('پروژه‌های فعال'), findsOneWidget);
    expect(find.text('معرفی‌های امروز'), findsOneWidget);
    expect(find.text('جلسات امروز'), findsWidgets);
    expect(find.text('نرخ موفقیت'), findsOneWidget);
    expect(find.text('عملیات سریع'), findsOneWidget);
    expect(find.text('پیام‌ها'), findsOneWidget);
    expect(find.text('جلسه جدید'), findsOneWidget);
    expect(find.text('پروژه جدید'), findsOneWidget);
    expect(find.text('معرفی جدید'), findsOneWidget);
    expect(find.text('آخرین معرفی‌ها'), findsOneWidget);
    expect(find.text('نمودار معرفی‌ها'), findsOneWidget);
    expect(find.text('مشاهده همه جلسات'), findsOneWidget);
    expect(find.textContaining('اعلان‌ها و هشدارها'), findsOneWidget);
    expect(find.textContaining('گزارش ماهانه عملکرد مرکز'), findsOneWidget);
  });
}