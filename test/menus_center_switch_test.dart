// test/menus_center_switch_test.dart
//
// P0 — Flutter menu state after Center/Region switch + backend contract.
// هدف (spec §30): بعد از تعویض مرکز، منوی مجازِ مرکزِ قبلی نباید در state باقی
// بماند. همچنین قرارداد پاسخ Sidebar/Accessible با مدل Flutter چک می‌شود.
//
// این تست فقط لایه Repository/State را می‌زند (widget نیست).

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      options.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(options);
  }
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody _ok(Object data) => _json({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': data,
    });

// --- قرارداد واقعی backend (menus/api.py SidebarMenuAPIView) ---
const _centerAMenus = {
  'menus': [
    {
      'type': 'center',
      'center': {'id': 101, 'name': 'مرکز ۱۰۱', 'logo_url': null},
      'center_id': 101,
      'menu': [
        {
          'obj': {
            'id': 1,
            'title': 'داشبورد',
            'url': '/dashboard/',
            'icon': 'bi bi-speedometer2',
            'order': 0,
            'parent': null,
          },
          'children': [],
          'allowed': true,
          'center_id': 101,
          'region_id': -1,
        },
        {
          'obj': {
            'id': 2,
            'title': 'فروشگاه',
            'url': '/shop/',
            'icon': 'bi bi-bag',
            'order': 1,
            'parent': null,
          },
          'children': [],
          'allowed': true,
          'center_id': 101,
          'region_id': -1,
        },
      ],
    }
  ],
  'current_center_id': 101,
  'current_region_id': -1,
};

// مرکز ۲۰۲: «فروشگاه» مجاز نیست → نباید باقی بماند
const _centerBMenus = {
  'menus': [
    {
      'type': 'center',
      'center': {'id': 202, 'name': 'مرکز ۲۰۲', 'logo_url': null},
      'center_id': 202,
      'menu': [
        {
          'obj': {
            'id': 1,
            'title': 'داشبورد',
            'url': '/dashboard/',
            'icon': 'bi bi-speedometer2',
            'order': 0,
            'parent': null,
          },
          'children': [],
          'allowed': true,
          'center_id': 202,
          'region_id': -1,
        },
      ],
    }
  ],
  'current_center_id': 202,
  'current_region_id': -1,
};

void main() {
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
  });

  void stubSidebar(Map<String, dynamic> Function(int centerId) pick) {
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
      captured.add(o);
      if (o.path.endsWith('menus/sidebar/')) {
        final centerId = (o.queryParameters['center_id'] ?? -1) as int;
        return _ok(pick(centerId));
      }
      // accessible
      return _ok([
        {
          'id': 1,
          'title': 'داشبورد',
          'url': '/dashboard/',
          'icon': 'bi bi-speedometer2',
          'parent': null,
          'is_active': true,
          'children': <Map<String, dynamic>>[],
        }
      ]);
    });
  }

  group('MenuService contract', () {
    test('getSidebarMenus reads data.menus and echoes center/region', () async {
      stubSidebar((_) => _centerAMenus);
      final res = await MenuService().getSidebarMenus(centerId: 101, regionId: -1);
      expect(res['success'], isTrue);
      expect((res['menus'] as List).length, 1);
      expect(res['current_center_id'], 101);
      expect(res['current_region_id'], -1);
      final group = (res['menus'] as List).first as Map<String, dynamic>;
      expect(group['type'], 'center');
      expect((group['menu'] as List).length, 2);
      expect(captured.single.path, 'menus/sidebar/');
      expect(captured.single.queryParameters['center_id'].toString(), '101');
      expect(captured.single.queryParameters['region_id'].toString(), '-1');
    });

    test('getAccessibleMenus unwraps data list', () async {
      stubSidebar((_) => _centerAMenus);
      final res = await MenuService().getAccessibleMenus(centerId: 101, regionId: -1);
      expect(res['success'], isTrue);
      expect(res['menus'], isA<List>());
      expect((res['menus'] as List).first, isA<Map<String, dynamic>>());
      expect(captured.single.path, 'menus/accessible/');
    });

    test('401 → success=false with statusCode', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        return _json({'success': false, 'message': 'Unauthorized'}, 401);
      });
      final res = await MenuService().getSidebarMenus(centerId: -1, regionId: 0);
      expect(res['success'], isFalse);
      expect(res['menus'], isEmpty);
      expect(res['statusCode'], 401);
    });

    test('403 → success=false (no menu leak)', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        return _json({'success': false, 'message': 'Forbidden'}, 403);
      });
      final res = await MenuService().getSidebarMenus(centerId: 5, regionId: -1);
      expect(res['success'], isFalse);
      expect(res['menus'], isEmpty);
      expect(res['statusCode'], 403);
    });

    test('malformed body → success=false (no crash, no menu leak)', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        return ResponseBody.fromString(
          'not-json',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.textPlainContentType],
          },
        );
      });
      final res = await MenuService().getSidebarMenus(centerId: -1, regionId: 0);
      expect(res['success'], isFalse);
      expect(res['menus'], isEmpty);
    });

    test('empty menus list is valid (not an error)', () async {
      stubSidebar((_) => {
            'menus': <Map<String, dynamic>>[],
            'current_center_id': 101,
            'current_region_id': -1,
          });
      final res = await MenuService().getSidebarMenus(centerId: 101, regionId: -1);
      expect(res['success'], isTrue);
      expect(res['menus'], isEmpty);
    });

    test('getMenus parses paginated list row contract', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        return _ok({
          'results': [
            {
              'id': 7,
              'title': 'کاربران',
              'url': '/accounts/users/',
              'icon': 'bi bi-people',
              'order': 1,
              'parent': 3,
              'parent_title': 'مدیریت',
              'is_active': true,
              'depth': 1,
              'path': 'مدیریت',
            }
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      });
      final res = await MenuService().getMenus(centerId: -1, regionId: 0);
      expect(res['success'], isTrue);
      final rows = res['results'] as List<MenuModel>;
      expect(rows.single.id, 7);
      expect(rows.single.title, 'کاربران');
      expect(rows.single.parentId, 3);
      expect(rows.single.parentTitle, 'مدیریت');
      expect(rows.single.isActive, isTrue);
      expect(rows.single.depth, 1);
      expect(rows.single.path, 'مدیریت');
      expect(rows.single.isClickable, isTrue);
    });
  });

  group('SidebarMenuModel parsing (backend contract)', () {
    test('parses nested group/node and allowed flag', () {
      final resp = SidebarMenuResponse.fromJson({
        'menus': [
          {
            'type': 'region',
            'name': 'موسسه ۱',
            'region_id': 5,
            'logo': null,
            'admin_menu': [
              {
                'obj': {'id': 10, 'title': 'مراکز', 'url': '/cloud/centers/', 'icon': null, 'order': 0, 'parent': null},
                'children': [
                  {
                    'obj': {'id': 11, 'title': 'ایجاد مرکز', 'url': '#', 'icon': null, 'order': 0, 'parent': 10},
                    'children': <Map<String, dynamic>>[],
                    'allowed': false,
                    'center_id': -1,
                    'region_id': 5,
                  },
                ],
                'allowed': true,
                'center_id': -1,
                'region_id': 5,
              }
            ],
            'centers': <Map<String, dynamic>>[],
          }
        ],
        'current_center_id': -1,
        'current_region_id': 5,
      });
      expect(resp.menus.single.isRegion, isTrue);
      expect(resp.currentCenterId, -1);
      expect(resp.currentRegionId, 5);
      final admin = resp.menus.single.adminMenu!;
      expect(admin.single.title, 'مراکز');
      expect(admin.single.isAllowed, isTrue);
      expect(admin.single.children.single.title, 'ایجاد مرکز');
      expect(admin.single.children.single.isAllowed, isFalse);
      expect(admin.single.children.single.url, '#');
    });

    test('url defaults to "#" when missing', () {
      final node = SidebarNode.fromJson({
        'obj': {'id': 1, 'title': 'x', 'icon': null, 'order': 0, 'parent': null},
        'children': <Map<String, dynamic>>[],
        'allowed': true,
        'center_id': -1,
        'region_id': 0,
      });
      expect(node.url, '#');
      expect(node.hasChildren, isFalse);
    });
  });

  group('P0 — Center switch cache leak', () {
    test('switching center drops previous center menus', () async {
      stubSidebar((centerId) => centerId == 101 ? _centerAMenus : _centerBMenus);

      final provider = SidebarMenuProvider();
      await provider.loadMenus(centerId: 101, regionId: -1);

      final titlesA = provider.menus
          .expand((g) => g.menu ?? <SidebarNode>[])
          .map((n) => n.title)
          .toSet();
      expect(titlesA, containsAll(<String>{'داشبورد', 'فروشگاه'}));
      expect(provider.currentCenterId, 101);

      // تعویض به مرکز ۲۰۲ (فروشگاه مجاز نیست)
      await provider.loadMenus(centerId: 202, regionId: -1);

      final titlesB = provider.menus
          .expand((g) => g.menu ?? <SidebarNode>[])
          .map((n) => n.title)
          .toSet();
      expect(titlesB, contains('داشبورد'));
      expect(titlesB, isNot(contains('فروشگاه')),
          reason: 'منوی مرکز قبلی نباید بعد از تعویض در state باقی بماند');
      expect(provider.currentCenterId, 202);
    });

    test('region switch drops previous global menus', () async {
      stubSidebar((centerId) => centerId == -1
          ? {
              'menus': [
                {
                  'type': 'global',
                  'name': 'مدیریت کل',
                  'menu': [
                    {
                      'obj': {'id': 99, 'title': 'مدیریت کل', 'url': '/dashboard/', 'icon': null, 'order': 0, 'parent': null},
                      'children': <Map<String, dynamic>>[],
                      'allowed': true,
                      'center_id': -1,
                      'region_id': 0,
                    }
                  ],
                  'center_id': -1,
                }
              ],
              'current_center_id': -1,
              'current_region_id': 0,
            }
          : _centerBMenus);

      final provider = SidebarMenuProvider();
      await provider.loadMenus(centerId: -1, regionId: 0);
      expect(
        provider.menus.expand((g) => g.menu ?? <SidebarNode>[]).map((n) => n.title),
        contains('مدیریت کل'),
      );

      await provider.loadMenus(centerId: 202, regionId: -1);
      expect(
        provider.menus.expand((g) => g.menu ?? <SidebarNode>[]).map((n) => n.title),
        isNot(contains('مدیریت کل')),
      );
    });

    test('reload() forces a fresh fetch (no stale cache)', () async {
      var calls = 0;
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        calls++;
        return _ok(calls == 1 ? _centerAMenus : _centerBMenus);
      });

      final provider = SidebarMenuProvider();
      await provider.loadMenus(centerId: 101, regionId: -1);
      expect(
        provider.menus.expand((g) => g.menu ?? <SidebarNode>[]).map((n) => n.title),
        contains('فروشگاه'),
      );

      provider.reload(centerId: 202, regionId: -1);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        provider.menus.expand((g) => g.menu ?? <SidebarNode>[]).map((n) => n.title),
        isNot(contains('فروشگاه')),
      );
    });

    test('error on switch keeps error state (no silent stale menus)', () async {
      var calls = 0;
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        calls++;
        if (calls == 1) return _ok(_centerAMenus);
        return _json({'success': false, 'message': 'Forbidden'}, 403);
      });

      final provider = SidebarMenuProvider();
      await provider.loadMenus(centerId: 101, regionId: -1);
      expect(provider.menus, isNotEmpty);

      await provider.loadMenus(centerId: 202, regionId: -1);
      expect(provider.menus, isEmpty,
          reason: 'بعد از خطا، منوهای مرکز قبلی نباید نمایش داده شوند');
      expect(provider.error, isNotNull);
    });

    test('reset() clears menus (logout hygiene)', () async {
      stubSidebar((_) => _centerAMenus);
      final provider = SidebarMenuProvider();
      await provider.loadMenus(centerId: 101, regionId: -1);
      expect(provider.menus, isNotEmpty);

      provider.reset();
      expect(provider.menus, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });
  });
}
