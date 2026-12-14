// تست دامنهٔ خواندن محتوای ثابت (مرکز/منطقه) برای صفحات مشتری.
//
// باگی که این تست می‌بندد: صفحات مشتری دامنه را از CenterProvider می‌خواندند،
// و `app_routes._initializeCenter` برای مشتری همان را عمداً روی سنبلهٔ
// «مدیریت کل» یعنی (center=-1, region=0) قفل می‌کند. نتیجه روی سیم:
//   GET /api/blog/public/posts/by-keys/?keys=…&region_id=0      (بی center_id)
// یعنی محتوای سراسری به‌جای محتوای مرکزِ همان مشتری.
//
// پوشش:
//  - قاعدهٔ pickStaticScope (مشتری ← پروفایلش، کارمند ← نشست، نبود ← سراسری)
//  - resolveStaticScope بدون Providerها نباید crash کند
//  - StaticContentProvider مقدار غیرمثبت را نرمال می‌کند تا region_id=0
//    هرگز روی سیم نرود و کلید کش دوشاخه نشود

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_scope.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';

/// دامنه‌ای که Provider به سرویس می‌دهد، آن‌جا که سرویس query می‌سازد
class _CapturedScope {
  final List<String> keys;
  final int centerId;
  final int regionId;
  _CapturedScope(this.keys, this.centerId, this.regionId);
}

class _FakeBlogService extends BlogService {
  final List<_CapturedScope> calls = [];

  @override
  Future<Map<String, dynamic>> getStaticContents(
    List<String> keys, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    calls.add(_CapturedScope(keys, centerId, regionId));
    return {
      'success': true,
      'data': <String, BlogPost?>{for (final k in keys) k: null},
    };
  }
}

void main() {
  group('pickStaticScope — دامنه از کجا؟', () {
    test('مشتری: مرکز پروفایلش، نه CenterProvider (که برای او قفل است)', () {
      // حالت واقعی گزارش‌شده: نشست مشتری روی (-1, 0) و مرکز پروفایل ۷
      final scope = pickStaticScope(
        customerScope: true,
        customerCenterId: 7,
        customerRegionId: -1,
        sessionCenterId: -1,
        sessionRegionId: 0,
      );
      expect(scope.centerId, 7);
      expect(scope.regionId, -1);
    });

    test('مشتری: هنوز مرکزش را نگرفته → سراسری (ادعای پنل نشت نمی‌کند)', () {
      final scope = pickStaticScope(
        customerScope: true,
        customerCenterId: -1,
        customerRegionId: -1,
        sessionCenterId: 3,
        sessionRegionId: 2,
      );
      expect(scope.centerId, -1);
      expect(scope.regionId, -1);
    });

    test('مشتری: «مجموعه جانا گستر» (center=0) همان سراسری است', () {
      final scope = pickStaticScope(
        customerScope: true,
        customerCenterId: 0,
        customerRegionId: 0,
        sessionCenterId: -1,
        sessionRegionId: -1,
      );
      expect(scope.centerId, -1);
      expect(scope.regionId, -1);
    });

    test('کارمند: همان انتخاب نشست پنل', () {
      final scope = pickStaticScope(
        customerScope: false,
        customerCenterId: -1,
        customerRegionId: -1,
        sessionCenterId: 4,
        sessionRegionId: 9,
      );
      expect(scope.centerId, 4);
      expect(scope.regionId, 9);
    });

    test('کارمند کل‌مجموعه: سنبلهٔ (-1, 0) به سراسری تبدیل می‌شود', () {
      final scope = pickStaticScope(
        customerScope: false,
        customerCenterId: -1,
        customerRegionId: -1,
        sessionCenterId: -1,
        sessionRegionId: 0,
      );
      expect(scope.centerId, -1);
      expect(scope.regionId, -1);
    });
  });

  group('resolveStaticScope — خواندن از درخت Provider', () {
    ({int centerId, int regionId})? captured;

    Widget harness() => MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => captured = resolveStaticScope(context),
          child: const Text('read'),
        ),
      ),
    );

    setUp(() => captured = null);

    testWidgets('CenterProvider تنها منبع کارمند است', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CenterProvider()..setCenter(centerId: 4, regionId: 9),
          child: harness(),
        ),
      );
      await tester.tap(find.text('read'));
      await tester.pump();

      expect(captured, isNotNull);
      expect(captured!.centerId, 4);
      expect(captured!.regionId, 9);
    });

    testWidgets('درخت بدون Provider: crash نمی‌کند، سراسری می‌دهد', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.tap(find.text('read'));
      await tester.pump();

      expect(captured, isNotNull);
      expect(captured!.centerId, -1);
      expect(captured!.regionId, -1);
    });
  });

  group('StaticContentProvider — دامنه روی سیم', () {
    test('مقدار غیرمثبت نرمال می‌شود: region_id=0 ارسال نمی‌شود', () async {
      final service = _FakeBlogService();
      final provider = StaticContentProvider(service: service);

      // همان چیزی که صفحات مشتری از (-1, 0) می‌گرفتند
      provider.setScope(centerId: -1, regionId: 0);
      await provider.loadKeys(const ['home_hero']);

      expect(service.calls.length, 1);
      expect(service.calls.single.centerId, -1);
      expect(service.calls.single.regionId, -1);
    });

    test('کلید کش برای دامنهٔ یکسان دوشاخه نمی‌شود', () async {
      final service = _FakeBlogService();
      final provider = StaticContentProvider(service: service);

      provider.setScope(centerId: 7, regionId: -1);
      await provider.loadKeys(const ['home_hero']);
      provider.setScope(centerId: 7, regionId: 0); // همان دامنه، با صفر
      await provider.loadKeys(const ['home_hero'], force: false);

      // بار دوم تازه است → درخواست دوم نمی‌شود
      expect(service.calls.length, 1);
      expect(provider.regionId, -1);
    });

    test('تغییر مرکز واقعاً دامنه را عوض می‌کند', () async {
      final service = _FakeBlogService();
      final provider = StaticContentProvider(service: service);

      provider.setScope(centerId: 7, regionId: -1);
      await provider.loadKeys(const ['about_us_main']);
      provider.setScope(centerId: 8, regionId: -1);
      await provider.loadKeys(const ['about_us_main']);

      expect(service.calls.map((c) => c.centerId), [7, 8]);
    });
  });
}
