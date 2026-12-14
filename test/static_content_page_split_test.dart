// تست صفحهٔ مستقل «محتوای ثابت» (جداسازی تب از مدیریت اخبار).
//
// پوشش:
//  - گیت مشاهده از رجیستری منوها: منوی تازهٔ /blog/static-content
//  - نبودِ grant → پیام عدم دسترسی (نه رندر پنل)
//  - fallback گیت ویرایش: grant ویرایش «مدیریت اخبار» هم ذخیره را مجاز می‌کند
//    (دو صفحه روی یک endpointهای /api/blog/posts/ نشسته‌اند)
//
// شبکه با HttpClientAdapter جعلی سرو می‌شود؛ همان الگوی course_management_smoke_test.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_content_management_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';

/// پاسخ‌های جعلی سرور: رجیستری پرمیژن + رجیستری بخش‌های محتوای ثابت.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter({required this.menuGrants});

  /// route → permissions همان `/access/user-permissions/`
  final Map<String, Map<String, bool>> menuGrants;

  int staticSectionsCalls = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (path.endsWith('/access/user-permissions/')) {
      return _json({
        'success': true,
        'data': {
          'user_id': 1,
          'center_id': -1,
          'region_id': -1,
          'menus': [
            for (final e in menuGrants.entries)
              {'route': e.key, 'permissions': e.value},
          ],
        },
      });
    }
    if (path.endsWith('/api/blog/posts/static-sections/')) {
      staticSectionsCalls++;
      //Interceptor پوشش {success,data} را باز می‌کند — همان ساختار واقعی سرور
      return _json({
        'success': true,
        'data': {
          'pages': [
            {
              'id': 'home',
              'title': 'صفحه اصلی',
              'icon': 'home',
              'sections': [
                {
                  'key': 'home_hero',
                  'title': 'بخش اصلی بالای صفحه',
                  'type': 'hero',
                  'category': 'خانه',
                  'description': 'عنوان، زیرعنوان، توضیح، تصویر و دکمه اصلی صفحه',
                  'repeatable': false,
                  'needs_cta': true,
                  'protected': false,
                  'max_images': 1,
                  'type_label': 'بخش اصلی',
                  'post': null,
                  'override': null,
                  'is_default': true,
                },
              ],
            },
          ],
          'scope': {'kind': 'global', 'label': 'سراسری', 'can_write': true},
        },
      });
    }
    return _json({'success': false, 'message': 'not stubbed'}, status: 404);
  }

  ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// هر درخواستی که تست برایش stub نساخته → خطای شبکه (مسیر fail بستهٔ provider).
class _DenyAllAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({'success': false, 'message': 'blocked in test'}),
      400,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Widget _app(PermissionCacheProvider permissions) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => StaticContentProvider()),
        ChangeNotifierProvider<PermissionCacheProvider>(create: (_) => permissions),
      ],
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: StaticContentManagementView(),
        ),
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

/// همان PermissionCacheProvider، فقط در تست قابل‌ساخت است (سازندهٔ خود
/// ChangeNotifierProvider در هر درختی dispose‌اش می‌کند و همان instance در
/// درخت دومِ تست، «استفاده پس از dispose» می‌دهد).
class _TestPermissions extends PermissionCacheProvider {
  @override
  void dispose() {}
}

/// پرمیشن‌ها را پیش از ساخت صفحه بار می‌کنیم — همان چیزی که در اپ واقعی
/// لاگین انجام می‌دهد (صفحه هیچ‌وقت با provider خالی cold-start نمی‌شود؛
/// load اقامی داخل didChangeDependenciesِ فاز build نگران‌کننده است).
/// بارگذاری بیرون از فاز build با postFrame انجام می‌شود (الگوی تست‌های دیگر
/// صفحات گیت‌شده) و سپس همان provider وارد درخت صفحهٔ واقعی می‌شود.
Future<PermissionCacheProvider> _loadedPermissions(
  WidgetTester tester,
  _StubAdapter adapter,
) async {
  ApiClient().dio.httpClientAdapter = adapter;
  final permissions = _TestPermissions();
  await tester.pumpWidget(
    MaterialApp(
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CenterProvider()),
          ChangeNotifierProvider<PermissionCacheProvider>(
            create: (_) => permissions,
          ),
        ],
        child: const _PermissionsLoader(),
      ),
    ),
  );
  for (var i = 0; i < 10 && !permissions.isLoaded; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
  expect(permissions.isLoaded, isTrue);
  return permissions;
}

class _PermissionsLoader extends StatefulWidget {
  const _PermissionsLoader();

  @override
  State<_PermissionsLoader> createState() => _PermissionsLoaderState();
}

class _PermissionsLoaderState extends State<_PermissionsLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final center = Provider.of<CenterProvider>(context, listen: false);
      Provider.of<PermissionCacheProvider>(context, listen: false)
          .loadPermissions(
            centerId: center.centerId,
            regionId: center.regionId,
          );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient().dio.httpClientAdapter = _DenyAllAdapter();
  });

  testWidgets('grant روی منوی تازهٔ /blog/static-content → پنل رندر می‌شود', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1536, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final adapter = _StubAdapter(
      menuGrants: const {
        '/blog/static-content': {
          'view': true,
          'add': false,
          'edit': true,
          'delete': false,
        },
      },
    );
    final permissions = await _loadedPermissions(tester, adapter);

    await tester.pumpWidget(_app(permissions));
    await _settle(tester);

    expect(tester.takeException(), isNull);
    // داده از همان endpoint رجیستری می‌آید و پنل چیپ صفحه را می‌سازد
    expect(adapter.staticSectionsCalls, greaterThanOrEqualTo(1));
    expect(find.text('همهٔ صفحه‌ها'), findsOneWidget);
    expect(find.text('بخش اصلی بالای صفحه'), findsOneWidget);
    expect(
      find.text('شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.'),
      findsNothing,
    );
  });

  testWidgets(
    'بدون grant → پیام عدم دسترسی و هیچ درخواست رجیستری‌ای زده نمی‌شود',
    (tester) async {
      tester.view.physicalSize = const Size(1536, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // منوی دیگری grant دارد — گیت باید دقیقاً روی url این صفحه باشد
      final adapter = _StubAdapter(
        menuGrants: const {
          '/blog/management': {
            'view': true,
            'add': true,
            'edit': true,
            'delete': true,
          },
        },
      );
      final permissions = await _loadedPermissions(tester, adapter);

      await tester.pumpWidget(_app(permissions));
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(
        find.text('شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('static-panel')), findsNothing);
      expect(adapter.staticSectionsCalls, 0);
    },
  );

  testWidgets('فقط view روی منوی تازه → ردیف‌ها قفل (بدون grant ویرایش)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1536, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final adapter = _StubAdapter(
      menuGrants: const {
        '/blog/static-content': {
          'view': true,
          'add': false,
          'edit': false,
          'delete': false,
        },
      },
    );
    final permissions = await _loadedPermissions(tester, adapter);

    await tester.pumpWidget(_app(permissions));
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('بخش اصلی بالای صفحه'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  testWidgets(
    'fallback ویرایش: view از منوی تازه + edit از /blog/management → قلم قابل ویرایش',
    (tester) async {
      tester.view.physicalSize = const Size(1536, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubAdapter(
        menuGrants: const {
          '/blog/static-content': {
            'view': true,
            'add': false,
            'edit': false,
            'delete': false,
          },
          '/blog/management': {
            'view': false,
            'add': false,
            'edit': true,
            'delete': false,
          },
        },
      );
      final permissions = await _loadedPermissions(tester, adapter);

      await tester.pumpWidget(_app(permissions));
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('بخش اصلی بالای صفحه'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    },
  );
}
