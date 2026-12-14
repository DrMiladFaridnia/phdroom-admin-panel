// test/login_landing_test.dart
//
// ماتریس روتینگ داشبورد (اسپک):
//   کارمند  هر عرضی                → داشبورد اصلی (ECommerceAdminDashboardView)
//   مشتری   عرض ≥ ۹۰۰ (هر بستری)   → همان داشبورد اصلی
//   مشتری   عرض < ۹۰۰ (هر بستری)   → صفحهٔ خانهٔ اپ (/customer-dashboard/smart-home)
//
// ملاک تنها عرض است؛ بستر (اپ نصب‌شده/مرورگر) در تصمیم نقشی ندارد.
// هیچ route تازه‌ای ساخته نشده؛ تصمیم مقصد یک تابع خالص است (تا با عرض
// تست‌شدنی بماند) و شل/redirect همان را صدا می‌زند.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';

final _routesSource = File('lib/app/routes/app_routes.dart').readAsStringSync();

/// بدنهٔ تابع «خانهٔ همسان‌سازی» (برای قفل کردن تصمیم مقصد روی متن رجیستری).
String get _homeRouteFn {
  final start = _routesSource.indexOf('static String _getHomeRoute');
  final end = _routesSource.indexOf('\n  }', start);
  return _routesSource.substring(start, end);
}

void main() {
  group('مقصد مشتری = عرض صفحه', () {
    test('عرض باریک (موبایل): همان صفحهٔ خانهٔ اپ، نه داشبورد', () {
      for (final width in <double>[400, 600, 899.9]) {
        expect(
          customerLandingRoute(screenWidth: width),
          '/customer-dashboard/smart-home',
        );
      }
    });

    test('عرض جادار (دسکتاپ/تبلت): مشتری داشبورد اصلی را می‌بیند', () {
      for (final width in <double>[kDashboardMinWidth, 1366, 1920, 4000]) {
        expect(customerLandingRoute(screenWidth: width), '/dashboard');
      }
    });

    test('آستانه فقط به عرض نگاه می‌کند، نه به نام دستگاه', () {
      expect(customerMayOpenDashboard(screenWidth: 899.9), isFalse);
      expect(customerMayOpenDashboard(screenWidth: 900), isTrue);
    });

    test('تصمیم تنها از عرض می‌گذرد، نه از بستر', () {
      expect(_routesSource, isNot(contains('nativeApp:')));
      expect(
        File('lib/app/core/utils/platform_mode.dart').readAsStringSync(),
        isNot(contains('nativeApp')),
      );
    });
  });

  group('رجیستری مسیرها', () {
    test('«داشبورد اصلی» همان ویو تکِ سیستم است، نه کیت موازی', () {
      expect(_routesSource, contains("path: '/dashboard'"));
      expect(
        _routesSource,
        contains('child: const ECommerceAdminDashboardView()'),
      );
    });

    test('جریان موبایل مشتری دست‌نخورده باقی می‌ماند', () {
      expect(_routesSource, contains("path: '/customer-dashboard'"));
      expect(
        _routesSource,
        contains('const NoTransitionPage(child: CustomerDashboardView())'),
      );
      expect(_routesSource, contains("path: '/customer-dashboard/smart-home'"));
    });

    test('کارمند در هر سه سکو بدون شرط سکویی به /dashboard می‌رود', () {
      expect(_homeRouteFn, contains("return '/dashboard';"));
      expect(_homeRouteFn, isNot(contains('isNativeApp')));
      expect(_homeRouteFn, isNot(contains('screenWidth')));
    });

    test('شاخهٔ مشتری در خانهٔ همسان‌سازی همان تصمیم عرض صفحه است', () {
      expect(
        _homeRouteFn,
        matches(RegExp(r'customerScope\)\s*\{\s*return customerLanding;')),
      );
    });

    test('نگهبان مشتری دیگر بی‌قیدوشرط از /dashboard بیرون نمی‌اندازد', () {
      expect(_routesSource, contains('customerMayOpenDashboard('));
      expect(
        _routesSource,
        contains(
          "!mayOpenDashboard && currentPath.startsWith('/dashboard')",
        ),
      );
      // بقیهٔ شاخهٔ ادمین همچنان برای مشتری بسته است.
      expect(_routesSource, contains("currentPath.startsWith('/accounts')"));
    });

    test('ماتریس دو طرفه و زنده: کوچک⇒خانهٔ اپ، بزرگ⇒داشبورد', () {
      // باریک شدن، داشبورد را به خانهٔ اپ می‌اندازد…
      expect(
        _routesSource,
        contains(
          "!mayOpenDashboard && currentPath.startsWith('/dashboard')",
        ),
      );
      // …و پهن شدن، خانهٔ اپ را به داشبورد برمی‌گرداند (فقط مسیر فرود).
      expect(
        _routesSource,
        contains("currentPath == '/customer-dashboard/smart-home'"),
      );
      // عرضِ تازه باید خودِ روتر را بیدار کند، نه فقط ناوبری بعدی را.
      expect(_routesSource, contains('DashboardSizePulse.instance'));
      expect(_routesSource, contains('Listenable.merge(['));
    });
  });
}
