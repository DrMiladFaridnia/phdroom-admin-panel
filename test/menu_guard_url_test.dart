// pages/test/menu_guard_url_test.dart
//
// گارد URL منو: منوی گرفته‌شده از اشتراکِ مرکز/منطقه باید با تایپ مسیر هم
// باز نشود — و هیچ حالت دیگری (دادهٔ نرسیده، دامنهٔ کل، مشتری، صفحهٔ غیرمنو)
// نباید قفل شود.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/permission_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';

/// سایدبار دامنهٔ مرکز: فقط urlهای داده‌شده در آن دیده می‌شوند.
SidebarMenuResponse _sidebar(List<String> urls, {String type = 'center'}) {
  return SidebarMenuResponse.fromJson({
    'menus': [
      {
        'type': type,
        'center_id': 5,
        'region_id': -1,
        'menu': [
          for (final u in urls)
            {
              'obj': {'id': u.hashCode, 'title': u, 'url': u},
              'children': const <Map<String, dynamic>>[],
              'allowed': true,
            },
        ],
      },
    ],
    'current_center_id': 5,
    'current_region_id': -1,
  });
}

/// `/access/user-permissions/` — رجیستری منوهایی که نقش این کاربر خواسته.
UserPermissions _registry(List<String> urls) => UserPermissions.fromJson({
  'user_id': 3,
  'center_id': 5,
  'region_id': -1,
  'menus': [
    for (final u in urls)
      {
        'route': u,
        'permissions': {
          'view': true,
          'add': true,
          'edit': true,
          'delete': true,
        },
      },
  ],
});

String? _block({
  required String path,
  required SidebarMenuResponse? sidebar,
  required UserPermissions? registry,
  bool customerScope = false,
  bool globalScope = false,
}) => MenuGuard.blockTarget(
  path: path,
  sidebar: sidebar,
  registry: registry,
  customerScope: customerScope,
  globalScope: globalScope,
);

void main() {
  group('گارد URL منو — مسیری که منوی گرفته‌شده است', () {
    test('منوی ثبت‌نشده در اشتراک، با تایپ URL بسته می‌شود', () {
      final denied = _block(
        path: '/course/orders',
        sidebar: _sidebar(['/course/courses', '/dashboard']),
        registry: _registry(['/course/courses', '/course/orders']),
      );
      expect(denied, MenuGuard.adminLanding);
    });

    test('صفحات جزئیاتیِ زیر منوی بسته هم بسته‌اند', () {
      final denied = _block(
        path: '/matchmaking/cases/7',
        sidebar: _sidebar(['/matchmaking/smart-search']),
        registry: _registry(['/matchmaking/cases']),
      );
      expect(denied, MenuGuard.adminLanding);
    });

    test('تلفظ مفرد/جمعِ همان منو هم بسته می‌شود', () {
      final denied = _block(
        path: '/cloud/region',
        sidebar: _sidebar(['/accounts']),
        registry: _registry(['/cloud/regions']),
      );
      expect(denied, MenuGuard.adminLanding);
    });

    test('تلفظِ مجاور اگر خودش منوی مجاز باشد بسته نمی‌شود', () {
      // /cloud/region منوی مجاز است؛ پس /cloud/regionsِ بسته نباید آن را ببندد.
      final allowed = _block(
        path: '/cloud/region',
        sidebar: _sidebar(['/cloud/region']),
        registry: _registry(['/cloud/regions', '/cloud/region']),
      );
      expect(allowed, isNull);
    });

    test('اسلش اضافی روی مسیر باعث بلوک نمی‌شود', () {
      final denied = _block(
        path: '/course/orders/',
        sidebar: _sidebar(['/course/orders']),
        registry: _registry(['/course/orders/']),
      );
      expect(denied, isNull);
    });
  });

  group('گارد URL منو — fail-open (هیچ ادمینی قفل نشود)', () {
    test('سایدبار هنوز نرسیده → آزاد', () {
      expect(
        _block(
          path: '/course/orders',
          sidebar: null,
          registry: _registry(['/course/orders']),
        ),
        isNull,
      );
    });

    test('رجیستری دسترسی هنوز نرسیده → آزاد', () {
      expect(
        _block(
          path: '/course/orders',
          sidebar: _sidebar(['/dashboard']),
          registry: null,
        ),
        isNull,
      );
    });

    test('دامنهٔ کل (مدیریت کل) هرگز وتو نمی‌شود', () {
      expect(
        _block(
          path: '/course/orders',
          sidebar: _sidebar(['/dashboard']),
          registry: _registry(['/course/orders']),
          globalScope: true,
        ),
        isNull,
      );
    });

    test('مشتری به منوهای ادمین گارد نمی‌شود', () {
      expect(
        _block(
          path: '/course/orders',
          sidebar: _sidebar(['/dashboard']),
          registry: _registry(['/course/orders']),
          customerScope: true,
        ),
        isNull,
      );
    });

    test('صفحه‌ای که منو نیست (در رجیستری نیست) آزاد است', () {
      expect(
        _block(
          path: '/course/create',
          sidebar: _sidebar(['/course/courses']),
          registry: _registry(['/course/courses']),
        ),
        isNull,
      );
    });

    test('مقصد هدایت و مسیرهای ورود/مشتری هرگز بسته نمی‌شوند', () {
      final allClosed = _sidebar(const <String>[]);
      final registry = _registry([
        MenuGuard.adminLanding,
        '/customer-dashboard/wallet',
        '/authentication/signin',
        '/course/orders',
      ]);
      for (final path in [
        '/dashboard',
        '/customer-dashboard/wallet',
        '/authentication/signin',
      ]) {
        expect(
          _block(path: path, sidebar: allClosed, registry: registry),
          isNull,
          reason: path,
        );
      }
      // ولی همان سایدبارِ خالی منوی واقعی را می‌بندد (هیچ فهرستی ثبت نشده؟
      // نه: اینجا رجیستری منو را می‌شناسد و سایدبار آن را ندارد).
      expect(
        _block(path: '/course/orders', sidebar: allClosed, registry: registry),
        MenuGuard.adminLanding,
      );
    });

    test('url بدون مسیر (گرهٔ container مثل #) چیزی را نمی‌بندد', () {
      expect(
        _block(
          path: '/system/audit',
          sidebar: _sidebar(['/system/audit']),
          registry: _registry(['#', '']),
        ),
        isNull,
      );
    });
  });

  group('گارد URL منو — خواندن درست پاسخ‌های سرور', () {
    test(
      'urlهای سایدبار از همهٔ گروه‌ها جمع می‌شوند (موسسه + مراکز + فرزند)',
      () {
        final sidebar = SidebarMenuResponse.fromJson({
          'menus': [
            {
              'type': 'region',
              'region_id': 2,
              'admin_menu': [
                {
                  'obj': {'id': 1, 'title': 'کاربران', 'url': '/accounts'},
                  'children': [
                    {
                      'obj': {
                        'id': 2,
                        'title': 'نقش‌ها',
                        'url': '/access/roles',
                      },
                      'children': const <Map<String, dynamic>>[],
                      'allowed': false,
                    },
                  ],
                  'allowed': true,
                },
              ],
              'centers': [
                {
                  'center': {'id': 5, 'name': 'مرکز'},
                  'center_id': 5,
                  'menu': [
                    {
                      'obj': {
                        'id': 3,
                        'title': 'دوره‌ها',
                        'url': '/course/courses',
                      },
                      'children': const <Map<String, dynamic>>[],
                      'allowed': true,
                    },
                  ],
                },
              ],
            },
          ],
          'current_center_id': -1,
          'current_region_id': 2,
        });

        expect(MenuGuard.sidebarUrls(sidebar), {
          '/accounts',
          '/access/roles',
          '/course/courses',
        });
      },
    );

    test('حضورِ گره با allowed:false وتوی اشتراک نیست (وتوی نقش است)', () {
      final sidebar = SidebarMenuResponse.fromJson({
        'menus': [
          {
            'type': 'center',
            'center_id': 5,
            'menu': [
              {
                'obj': {'id': 1, 'title': 'سفارش‌ها', 'url': '/course/orders'},
                'children': const <Map<String, dynamic>>[],
                'allowed': false,
              },
            ],
          },
        ],
        'current_center_id': 5,
        'current_region_id': -1,
      });
      expect(
        _block(
          path: '/course/orders',
          sidebar: sidebar,
          registry: _registry(['/course/orders']),
        ),
        isNull,
      );
    });
  });

  group('نبض روتر و خواندهٔ اختیاریِ providerها', () {
    test('poke شنونده را بیدار می‌کند و شماره را بالا می‌برد', () {
      final pulse = MenuGuardPulse.instance;
      var fired = 0;
      void listener() => fired++;
      final before = pulse.version;

      pulse.addListener(listener);
      pulse.poke();
      pulse.removeListener(listener);
      pulse.poke();

      expect(fired, 1);
      expect(pulse.version, before + 2);
    });

    testWidgets('Provider.of با نوع nullable هر دو provider را پیدا می‌کند', (
      tester,
    ) async {
      var sidebarSeen = false;
      var registrySeen = false;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SidebarMenuProvider()),
            ChangeNotifierProvider(create: (_) => PermissionCacheProvider()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                sidebarSeen =
                    Provider.of<SidebarMenuProvider?>(context, listen: false) !=
                    null;
                registrySeen =
                    Provider.of<PermissionCacheProvider?>(
                      context,
                      listen: false,
                    ) !=
                    null;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      expect(sidebarSeen, isTrue);
      expect(registrySeen, isTrue);
    });

    test('روتر گارد را در redirect صدا می‌زند و روی نبض گوش می‌دهد', () {
      final source = File('lib/app/routes/app_routes.dart').readAsStringSync();
      final redirect = source.substring(
        source.indexOf('redirect: (context, state) {'),
        source.indexOf('routes: ['),
      );
      expect(source, contains('refreshListenable: MenuGuardPulse.instance'));
      expect(redirect, contains('MenuGuard.blockTarget('));
      expect(redirect, contains('globalScope: centerProvider.isGlobalScope'));
    });

    test('هر دو provider نبض را بعد از تغییر داده می‌فرستند', () {
      final source = File(
        'lib/app/providers/sidebar_menu_provider.dart',
      ).readAsStringSync();
      final registry = File(
        'lib/app/providers/permission_provider_new.dart',
      ).readAsStringSync();
      for (final body in [source, registry]) {
        expect(body, contains('MenuGuardPulse.instance.poke()'));
        expect(body, contains('void notifyListeners()'));
      }
    });

    test('شل رجیستری منوها را هم بار می‌کند تا گارد بی‌داده نماند', () {
      final shell = File(
        'lib/app/pages/shell_route_wrapper/shell_route_wrapper.dart',
      ).readAsStringSync();
      final start = shell.indexOf('void _loadSidebarMenus(');
      final loader = shell.substring(
        start,
        shell.indexOf('.loadMenus(', start),
      );
      expect(loader, contains('loadPermissions(centerId: centerId'));
    });
  });
}
