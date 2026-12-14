// test/course_management_smoke_test.dart
//
// Smoke test صفحه «مدیریت دوره‌ها» — مطابق الگوی home_view_smoke_test.dart
// با minimal GoRouter محلی (نه روتر واقعی اپ) + MultiProvider حداقلی.
// بدون HTTP واقعی — خطای شبکه سرویس‌ها catch می‌شود → فقط spinner/no-access.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_management_desktop_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';

Widget _app(Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => PermissionCacheProvider()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/course/courses',
          routes: [
            GoRoute(
              path: '/course/courses',
              builder: (context, state) => child,
            ),
          ],
        ),
      ),
    );

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('صفحه مدیریت بدون پرمیشن لودشده → بدون crash', (tester) async {
    tester.view.physicalSize = const Size(1536, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const CourseManagementDesktopView()),
    );
    // چند فریم — لود پرمیشن (که در تست خطای شبکه دارد) و بعد از آن
    // صفحه یا spinner است یا پیام عدم دسترسی؛ در هر دو نباید exception باشد.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });
}
