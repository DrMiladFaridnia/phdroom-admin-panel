// test/region_entitlements_admin_test.dart
//
// صفحهٔ «دسترسی منطقه»: سه تب باید دادهٔ واقعی endpointهای منطقه را
// نشان دهند — وتوی ماژول (بج‌ها)، استخر سهمیه (سقف نامحدود)، و فضای
// مراکز (حوّل بایت به گیگ + فراخوانی تک‌مرکزی).

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/region_entitlements_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class _FakeAdapter implements HttpClientAdapter {
  /// کلید → سازندهٔ بدنه؛ اولین مسیرِ شامل‌شونده برنده است.
  _FakeAdapter(this.routes);

  final Map<String, Object Function()> routes;
  final calls = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o.path);
    for (final entry in routes.entries) {
      if (o.path.contains(entry.key)) {
        return ResponseBody.fromString(
          jsonEncode(entry.value()),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'status_code': 200, 'message': 'ok'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

/// همان پاکت success_response بک‌اند.
Object ok(Object data) => {
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': data,
    };

/// ماژول‌ها: یک منقضی، یک فعال بدون انقضا، یک نخریده.
Object modulesBody() => ok({
      'region': {'id': 3, 'name': 'موسسهٔ نمونه'},
      'results': [
        {
          'module_id': 7,
          'code_name': 'matchmaking',
          'name': 'همسان‌گزینی',
          'module_type': 'CLOUD',
          'is_purchased': true,
          'is_expired': true,
          'expire_date': '2026-09-01T00:00:00Z',
        },
        {
          'module_id': 8,
          'code_name': 'learning',
          'name': 'آموزش',
          'module_type': 'CLOUD',
          'is_purchased': true,
          'is_expired': false,
          'expire_date': null,
        },
        {
          'module_id': 9,
          'code_name': 'smart_search',
          'name': 'جستجوی هوشمند',
          'module_type': 'CLOUD',
          'is_purchased': false,
          'is_expired': false,
          'expire_date': null,
        },
      ],
    });

Object poolsBody() => ok({
      'region_id': 3,
      'pools': [
        {
          'region_id': 3,
          'feature': 'cloud.storage_gb',
          'purchased': '100',
          'allocated': '60',
          'unallocated': '40',
          'centers': [
            {
              'center_id': 11,
              'center': 'مرکز الف',
              'quantity': '60',
              'used': '12.5',
              'reserved': '0',
              'remaining': '47.5',
              'is_active': true,
            }
          ],
        },
        {
          'region_id': 3,
          'feature': 'matchmaking.intro_limit_month',
          'purchased': null,
          'allocated': '0',
          'unallocated': null,
          'centers': [],
        },
      ],
    });

Object storageBody(int centerId, String name, {int? quotaBytes}) => ok({
      'center_id': centerId,
      'used_bytes': 3221225472,
      'files_bytes': 2147483648,
      'record_bytes': 1073741824,
      'quota_bytes': quotaBytes,
      'remaining_bytes': quotaBytes == null ? null : quotaBytes - 3221225472,
      'within_quota': true,
      'measured_at': '2026-09-21T10:00:00Z',
      'center': {'id': centerId, 'name': name},
    });

_FakeAdapter _installAdapter() {
  final adapter = _FakeAdapter({
    'cloud/regions/3/centers/': () => {
          'results': [
            {'id': 11, 'name': 'مرکز الف'},
            {'id': 12, 'name': 'مرکز ب'},
          ],
          'count': 2,
          'total_pages': 1,
          'current_page': 1,
        },
    'cloud/regions/': () => {
          'results': [
            {'id': 3, 'name': 'موسسهٔ نمونه'},
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
        },
    'regions/3/modules/': modulesBody,
    'regions/3/quota-pool/': poolsBody,
    'centers/11/storage/': () =>
        storageBody(11, 'مرکز الف', quotaBytes: 107374182400),
    'centers/12/storage/': () => storageBody(12, 'مرکز ب'),
  });
  ApiClient().dio.httpClientAdapter = adapter;
  return adapter;
}

Future<void> _openPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: RegionEntitlementsView()));
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(Tab, label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('region page shows module veto badges and expiring info',
      (tester) async {
    _installAdapter();
    await _openPage(tester);

    expect(find.byType(AdminPage), findsOneWidget);
    expect(find.text('ماژول‌های موسسه'), findsOneWidget);
    expect(find.text('موسسهٔ نمونه'), findsWidgets);
    expect(find.text('همسان‌گزینی'), findsOneWidget);
    expect(find.text('منقضی'), findsOneWidget);
    expect(find.text('خریداری‌شده'), findsOneWidget);
    expect(find.text('خریداری‌نشده'), findsOneWidget);
    expect(find.text('بدون انقضا'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quota pool tab lists purchased and unlimited pools',
      (tester) async {
    _installAdapter();
    await _openPage(tester);
    await _openTab(tester, 'استخر سهمیه');

    expect(find.text('cloud.storage_gb'), findsOneWidget);
    expect(find.text('matchmaking.intro_limit_month'), findsOneWidget);
    // سقف نامحدود در ستون خرید و علامت بی‌سهم در ستون تخصیص‌نیافته
    expect(find.text('نامحدود'), findsOneWidget);
    expect(find.text('∞'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('storage tab measures every center of the region',
      (tester) async {
    final adapter = _installAdapter();
    await _openPage(tester);
    await _openTab(tester, 'فضای مراکز');

    expect(
        adapter.calls
            .where((p) => p.contains('centers/11/storage/'))
            .length,
        greaterThanOrEqualTo(1));
    expect(
        adapter.calls
            .where((p) => p.contains('centers/12/storage/'))
            .length,
        greaterThanOrEqualTo(1));
    expect(find.text('مرکز الف'), findsWidgets);
    // ۳ گیگ مصرف کل + ۱۰۰ گیگ سقف برای مرکز الف
    expect(find.textContaining('گیگ'), findsWidgets);
    // مرکز ب سقفی ندارد → کنترل نمی‌شود و بج «بدون سقف»
    expect(find.text('کنترل نمی‌شود'), findsOneWidget);
    expect(find.text('بدون سقف'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
