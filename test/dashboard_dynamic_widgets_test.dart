// test/dashboard_dynamic_widgets_test.dart
//
// رندر «رجیستری‌محور» داشبورد: کارت‌ها از همان چیزی که سرور اعلام می‌کند
// ساخته می‌شوند و هیچ دادهٔ ساختگی‌ای در UI نیست.
//
// این تست‌ها قید می‌کنند که:
//  - جدول از کیت ادمین (AdminTableBox) با ستون‌های سرور رندر می‌شود؛
//  - خالی/خطا/تلاش‌دوباره به‌ازای هر ویت جداست (خطای یک کارت، بقیه را نمی‌سوزاند)؛
//  - نوار ابزار فقط دامنه‌ها و مراکزی را نشان می‌دهد که سرور در context گذاشته؛
//  - دادهٔ متقاضی از همان کیت موجود (AdminKpiRow / ردیف لیست / رویداد) رندر
//    می‌شود و برای متقاضی هیچ فیلتر تاریخ یا مرکز ساخته نمی‌شود؛
//  - هر کلیک فقط همان مسیری را push می‌کند که سرور داده — نه مسیر حدسی، و
//    رکورد بی‌مسیر اصلاً کلیک نمی‌شود.
//
// هر بارگذاری/کلیکی که به dio می‌رسد داخل runAsync انجام می‌شود: در منطقهٔ
// fake-asyncِ testWidgets زنجیرهٔ asyncِ سرویس تا آخر جلو نمی‌آید.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_toolbar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_item_list_tile.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_section.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'dashboard_fixture.dart';

const _settleTimeout = Duration(seconds: 5);
const _harnessPath = '/dashboard';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

/// بستر واقعی GoRouter: مسیر اعلام‌شدهٔ سرور با همان رشته push می‌شود و چون
/// در رجیستری تست ثبت نشده، errorBuilder آن را ثبت می‌کند.
Widget _harness(
  DashboardProvider provider,
  Widget child, {
  List<String>? pushed,
}) {
  final router = GoRouter(
    initialLocation: _harnessPath,
    errorBuilder: (context, state) {
      pushed?.add(state.uri.toString());
      return const Scaffold(body: SizedBox.shrink());
    },
    routes: [
      GoRoute(
        path: _harnessPath,
        builder: (context, state) => Scaffold(body: child),
      ),
    ],
  );
  return ChangeNotifierProvider<DashboardProvider>.value(
    value: provider,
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
  );
}

/// بار provider از سرویس ساختگی، بیرون از درخت ویجت و در منطقهٔ واقعی.
Future<DashboardProvider> _boot(
  WidgetTester tester,
  DashboardFakeApi api,
) async {
  final provider = api.provider();
  await tester.runAsync(() => provider.load());
  return provider;
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 50),
  EnginePhase.sendSemanticsUpdate,
  _settleTimeout,
);

/// کلیک روی چیزی که درخواست شبکهٔ تازه می‌زند.
Future<void> _tapAsync(WidgetTester tester, Finder finder) =>
    tester.runAsync(() async {
      await tester.tap(finder);
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });

/// یک ویت را با context و دادهٔ واقعیِ همان registry بار و رندر می‌کند.
Future<(DashboardFakeApi, DashboardProvider, WidgetTester)> _mountWidget(
  WidgetTester tester, {
  required String key,
  required String kind,
  required String source,
  Map<String, dynamic>? context,
  double height = 460,
  List<String>? pushed,
  List<Map<String, dynamic>>? filters,
}) async {
  final api = DashboardFakeApi(
    context:
        context ??
        staffContext(
          widgets: [
            widgetJson(key, kind, source, 'main', 10, filters: filters),
          ],
          analytics: [defaultAnalyticsCatalog().first],
        ),
  );
  final provider = await _boot(tester, api);
  final def = provider.widgetsIn('main').single;

  await tester.pumpWidget(
    _harness(
      provider,
      SizedBox(
        width: 1400,
        height: height,
        child: DashboardWidgetSection(def: def, height: height),
      ),
      pushed: pushed,
    ),
  );
  await _settle(tester);
  return (api, provider, tester);
}

/// همان کار با یک ویت متقاضی: context متقاضی و source 'customer'.
Future<(DashboardFakeApi, DashboardProvider, WidgetTester)>
_mountCustomerWidget(
  WidgetTester tester, {
  required String key,
  required String kind,
  String section = 'main',
  double height = 330,
  String? route,
  List<String>? pushed,
}) async {
  final api = DashboardFakeApi(
    context: customerContext(
      widgets: [customerWidgetJson(key, kind, section, 10, route: route)],
    ),
  );
  final provider = await _boot(tester, api);
  final def = provider.widgetsIn(section).single;

  await tester.pumpWidget(
    _harness(
      provider,
      SizedBox(
        width: 1400,
        height: height,
        child: DashboardWidgetSection(def: def, height: height),
      ),
      pushed: pushed,
    ),
  );
  await _settle(tester);
  return (api, provider, tester);
}

Future<(DashboardFakeApi, DashboardProvider)> _mountToolbar(
  WidgetTester tester,
  DashboardFakeApi api,
) async {
  final provider = await _boot(tester, api);
  await tester.pumpWidget(
    _harness(provider, const SizedBox(width: 1400, child: DashboardToolbar())),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return (api, provider);
}

/// باز کردن یک درراپ فیلتر (بدون شبکه) تا گزینه‌هایش پیدا شوند.
Future<void> _openDropdown(WidgetTester tester, String closedLabel) async {
  await tester.tap(find.text(closedLabel).last);
  await _settle(tester);
}

void main() {
  setUpAll(_loadVazirmatn);

  // ============================================================ جدول

  testWidgets('جدول با ستون‌ها و سلول‌های اعلام‌شدهٔ سرور رندر می‌شود', (
    tester,
  ) async {
    await _mountWidget(
      tester,
      key: 'tbl_recent_registrations',
      kind: 'table',
      source: 'table',
    );

    expect(find.text('عنوان tbl_recent_registrations'), findsOneWidget);
    expect(find.text('نام'), findsWidgets);
    expect(find.text('کاربر آزمایش'), findsOneWidget);
    // عدد با رقم فارسی می‌آید، نه لاتین
    expect(find.textContaining('۴۲'), findsOneWidget);
    expect(find.text('42000'), findsNothing);
  });

  testWidgets('صفحه‌بندی جدول به provider صفحهٔ تازه می‌دهد', (tester) async {
    final (api, _, _) = await _mountWidget(
      tester,
      key: 'tbl_recent_registrations',
      kind: 'table',
      source: 'table',
    );

    await _tapAsync(tester, find.text('۲').last);
    await _settle(tester);

    expect(api.to('table/').last.queryParameters['page'], '2');
  });

  testWidgets('جدول خالی: حالت خالی همان ویت، نه خطا', (tester) async {
    final api = DashboardFakeApi(
      context: staffContext(
        widgets: [widgetJson('tbl_a', 'table', 'table', 'main', 10)],
      ),
    );
    api.mount('table/', const Stub(emptyTablePayload));
    final provider = await _boot(tester, api);

    await tester.pumpWidget(
      _harness(
        provider,
        SizedBox(
          width: 1400,
          height: 430,
          child: DashboardWidgetSection(
            def: provider.widgetsIn('main').single,
            height: 430,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('داده‌ای موجود نیست'), findsOneWidget);
    expect(find.text('تلاش دوباره'), findsNothing);
  });

  // ==================================================== فیلتر همان ویت

  testWidgets('نوار فیلتر فقط از فیلترهای اعلام‌شدهٔ رجیستری ساخته می‌شود', (
    tester,
  ) async {
    await _mountWidget(
      tester,
      key: 'tbl_cases',
      kind: 'table',
      source: 'table',
      height: 520,
      filters: [
        choiceFilterJson('gender', 'جنسیت', [
          ('female', 'دختر'),
          ('male', 'پسر'),
        ]),
        choiceFilterJson('step', 'مرحله پرونده', [('MARRIED', 'متاهل')]),
        textFilterJson('search', 'جستجو'),
      ],
    );

    // هر فیلتر انتخابی یک درراپ، و گزینه‌ها فقط در فهرست سرورند
    expect(find.byType(AdminDropdown<String>), findsNWidgets(2));
    expect(find.text('همه جنسیت'), findsWidgets);
    expect(find.text('همه مرحله پرونده'), findsWidgets);
    expect(find.text('متاهل'), findsNothing);
    // فیلتر متنی اعلام‌شده = همان جعبهٔ جستجوی کیت ادمین
    expect(find.byType(AdminSearchField), findsOneWidget);
  });

  testWidgets('ویت بدون فیلتر اعلام‌شده: نه درراپ، نه جعبهٔ جستجو', (
    tester,
  ) async {
    await _mountWidget(
      tester,
      key: 'tbl_plain',
      kind: 'table',
      source: 'table',
      height: 520,
    );

    expect(find.byType(AdminDropdown<String>), findsNothing);
    expect(find.byType(AdminSearchField), findsNothing);
    expect(find.text('کاربر آزمایش'), findsOneWidget);
  });

  testWidgets('انتخاب گزینه، فقط همان ویت را با فیلترِ سرور دوباره می‌گیرد', (
    tester,
  ) async {
    final (api, provider, _) = await _mountWidget(
      tester,
      key: 'tbl_cases',
      kind: 'table',
      source: 'table',
      height: 520,
      filters: [
        choiceFilterJson('gender', 'جنسیت', [
          ('female', 'دختر'),
          ('male', 'پسر'),
        ]),
        textFilterJson('search', 'جستجو'),
      ],
    );
    final tablesBefore = api.to('table/').length;
    final callsBefore = api.calls.length;

    await _openDropdown(tester, 'همه جنسیت');
    await _tapAsync(tester, find.text('دختر').last);
    await _settle(tester);

    final params = api.to('table/').last.queryParameters;
    expect(params['gender'], 'female');
    expect(params['page'], '1');
    expect(api.to('table/'), hasLength(tablesBefore + 1));
    // فقط همان ویت دوباره بار می‌شود
    expect(api.calls.length, callsBefore + 1);
    expect(provider.widgetFilter('tbl_cases', 'gender'), 'female');
    expect(find.text('دختر'), findsWidgets);
  });

  // ============================================================ خطای مستقل

  testWidgets('خطای یک ویت فقط همان کارت را می‌سوزاند و retry دارد', (
    tester,
  ) async {
    final api = DashboardFakeApi(
      context: staffContext(
        widgets: [
          widgetJson('tbl_a', 'table', 'table', 'main', 10),
          widgetJson('kpi_a', 'kpi', 'summary', 'kpi', 20),
        ],
      ),
    );
    api.mount('table/', const Stub.error('اجازهٔ دسترسی به این جدول نیست'));
    final provider = await _boot(tester, api);

    expect(provider.slot('kpi_a').status, SlotStatus.ready);
    expect(provider.slot('tbl_a').hasError, isTrue);

    await tester.pumpWidget(
      _harness(
        provider,
        SizedBox(
          width: 1400,
          height: 430,
          child: DashboardWidgetSection(
            def: provider.widgetsIn('main').single,
            height: 430,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('اجازهٔ دسترسی به این جدول نیست'), findsOneWidget);
    expect(find.text('تلاش دوباره'), findsOneWidget);

    // سرور اجازه داد ⇒ همان کارت بدون ریفرش بقیهٔ ویت‌ها داده را می‌گیرد
    api.mount('table/', const Stub(tablePayload));
    final mapsBefore = api.to('map/').length;
    await _tapAsync(tester, find.text('تلاش دوباره'));
    await _settle(tester);

    expect(find.text('کاربر آزمایش'), findsOneWidget);
    expect(api.to('map/'), hasLength(mapsBefore));
  });

  // ============================================================ KPI

  testWidgets('کارت KPI برچسب و مقدار سرور را نشان می‌دهد', (tester) async {
    await _mountWidget(
      tester,
      key: 'kpi_top',
      kind: 'kpi',
      source: 'summary',
      height: 180,
    );

    expect(find.text('پرونده‌ها'), findsOneWidget);
    expect(find.text('درآمد'), findsOneWidget);
    expect(find.textContaining('۱'), findsWidgets);
  });

  // ============================================================ نقشه

  testWidgets('ویت نقشه پوشش و استان‌ها را از /map/ می‌گیرد', (tester) async {
    await _mountWidget(tester, key: 'geo_map', kind: 'map', source: 'map');

    expect(find.text('پوشش داده'), findsOneWidget);
    expect(find.text('۸۰٪'), findsOneWidget);
    expect(find.text('تهران'), findsOneWidget);
    expect(find.text('اصفهان'), findsOneWidget);
  });

  // ============================================================ تقویم/فعالیت

  testWidgets('ویت تقویم عنوان جلسه و نگهدارنده را نشان می‌دهد', (
    tester,
  ) async {
    await _mountWidget(
      tester,
      key: 'cal_sessions',
      kind: 'calendar',
      source: 'calendar',
    );

    expect(find.text('جلسهٔ مشاوره'), findsOneWidget);
    expect(find.textContaining('دکتر رضایی'), findsOneWidget);
  });

  testWidgets('ویت فعالیت از feed ممیزی رندر می‌شود', (tester) async {
    await _mountWidget(
      tester,
      key: 'act_latest',
      kind: 'list',
      source: 'activity',
    );

    expect(find.text('ایجاد پرونده'), findsOneWidget);
    expect(find.textContaining('admin'), findsOneWidget);
  });

  // ============================================================ نمودار

  testWidgets('کارت نمودار فقط انتخابگرهای دیتاست سرور را می‌گیرد', (
    tester,
  ) async {
    await _mountWidget(
      tester,
      key: 'ch_gender',
      kind: 'chart',
      source: 'analytics',
    );

    // برچسب‌های بعد/معیار از whitelist سرورند
    expect(find.text('جنسیت'), findsWidgets);
    expect(find.text('تعداد'), findsWidgets);
    expect(find.text('پرونده‌ها'), findsNothing);
    // footnote: پوشش داده از سرور
    expect(find.textContaining('پوشش داده'), findsOneWidget);
  });

  // ============================================================ نوار ابزار

  testWidgets('نوار ابزار دامنهٔ اعلام‌شده و فیلترهای مجاز را نشان می‌دهد', (
    tester,
  ) async {
    final provider = await _boot(tester, DashboardFakeApi());

    await tester.pumpWidget(
      _harness(
        provider,
        const SizedBox(width: 1400, child: DashboardToolbar()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('سراسری'), findsWidgets);
    expect(find.text('نوسازی'), findsOneWidget);
    expect(find.text('از'), findsOneWidget);
    expect(find.text('تا'), findsOneWidget);
    // گزینهٔ «بدون فیلتر مرکز» یعنی همان دامنهٔ سرور، نه یک مرکز ساختگی
    expect(find.text('بدون فیلتر مرکز'), findsOneWidget);
  });

  testWidgets('اگر سرور انتخاب مرکز را مجاز نداند، فیلتر مرکز پنهان می‌شود', (
    tester,
  ) async {
    final api = DashboardFakeApi(
      context: staffContext(
        mode: 'center',
        centerId: 3,
        regionId: 1,
        filters: const {
          'date_range': false,
          'region_selectable': false,
          'center_selectable': false,
          'regions': [],
          'centers': [],
        },
      ),
    );
    final provider = await _boot(tester, api);

    await tester.pumpWidget(
      _harness(
        provider,
        const SizedBox(width: 1400, child: DashboardToolbar()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('بدون فیلتر مرکز'), findsNothing);
    expect(find.text('از'), findsNothing);
    expect(find.text('تا'), findsNothing);
    expect(find.text('مرکز الف'), findsWidgets);
  });

  // ============================================================ فیلتر منطقه

  testWidgets(
    'درراپ موسسه فقط وقتی سرور آن را انتخاب‌پذیر اعلام کرده ساخته می‌شود',
    (tester) async {
      await _mountToolbar(
        tester,
        DashboardFakeApi(
          context: staffContext(mode: 'center', centerId: 3, regionId: 1),
        ),
      );
      expect(find.text('همه موسسه‌ها'), findsNothing);

      // دامنهٔ سراسری: سرور regions را اعلام کرده ⇒ فیلتر ساخته می‌شود
      await _mountToolbar(tester, DashboardFakeApi());
      expect(find.text('همه موسسه‌ها'), findsOneWidget);
    },
  );

  testWidgets(
    'انتخاب موسسه: ادعای region_id به /centers/ و به داده‌ها می‌رود',
    (tester) async {
      final (api, provider) = await _mountToolbar(tester, DashboardFakeApi());
      expect(api.to('centers/'), isEmpty);

      await _openDropdown(tester, 'همه موسسه‌ها');
      await _tapAsync(tester, find.text('موسسهٔ ۲').last);
      await _settle(tester);

      expect(provider.isNarrowedToRegion, isTrue);
      expect(provider.regionId, 2);
      expect(api.to('centers/').single.queryParameters['region_id'], '2');
      // همان ادعا به هر ویت می‌رود؛ مرکزِ تنگ‌شده با خود برنمی‌گردد
      final kpi = api.to('summary/').last.queryParameters;
      expect(kpi['region_id'], '2');
      expect(kpi['center_id'], '-1');
      expect(provider.scopeLabel, 'موسسهٔ ۲');
    },
  );

  testWidgets('فهرست مرکز پس از تغییر موسسه، همان پاسخ /centers/ است', (
    tester,
  ) async {
    final (api, _) = await _mountToolbar(tester, DashboardFakeApi());

    await _openDropdown(tester, 'همه موسسه‌ها');
    await _tapAsync(tester, find.text('موسسهٔ ۲').last);
    await _settle(tester);

    await _openDropdown(tester, 'بدون فیلتر مرکز');
    expect(find.text('مرکز ب'), findsOneWidget);
    // گزینهٔ context پیشین جایش را به cascade داده
    expect(find.text('مرکز الف'), findsNothing);
    expect(api.to('centers/'), hasLength(1));
  });

  testWidgets('«دامنهٔ کامل» هر دو تنگ‌کردن را با یک کلیک پاک می‌کند', (
    tester,
  ) async {
    final (api, provider) = await _mountToolbar(tester, DashboardFakeApi());

    await _openDropdown(tester, 'همه موسسه‌ها');
    await _tapAsync(tester, find.text('موسسهٔ ۲').last);
    await _settle(tester);
    expect(find.text('دامنهٔ کامل'), findsOneWidget);

    await _tapAsync(tester, find.text('دامنهٔ کامل'));
    await _settle(tester);

    expect(provider.isNarrowedToRegion, isFalse);
    expect(provider.isNarrowedToCenter, isFalse);
    expect(provider.regionId, -1);
    expect(find.text('دامنهٔ کامل'), findsNothing);
    // بازگشت به «همه مناطق» فهرست context را برمی‌گرداند، نه درخواست تازه
    expect(api.to('centers/'), hasLength(1));
    await _openDropdown(tester, 'بدون فیلتر مرکز');
    expect(find.text('مرکز الف'), findsOneWidget);
    expect(find.text('مرکز ب'), findsNothing);
  });

  // ============================================================ متقاضی

  testWidgets(
    'کارت‌های سریع متقاضی از همان AdminKpiRow با مقدار سرور ساخته می‌شوند',
    (tester) async {
      await _mountCustomerWidget(
        tester,
        key: 'customer_quick_cards',
        kind: 'cards',
        section: 'hero',
        height: 300,
      );

      expect(find.byType(AdminKpiRow), findsOneWidget);
      expect(find.text('پروفایل من'), findsOneWidget);
      expect(find.text('دوره‌های من'), findsOneWidget);
      expect(find.text('۳'), findsOneWidget);
      expect(find.text('C-12'), findsNothing);
    },
  );

  testWidgets('اسلایدر دوره‌های من عنوان واقعی، پیشرفت و شمسی فارسی دارد', (
    tester,
  ) async {
    await _mountCustomerWidget(tester, key: 'my_courses', kind: 'slider');

    expect(find.text('دورهٔ ارتباط مؤثر'), findsOneWidget);
    expect(find.textContaining('۴۵٪'), findsOneWidget);
    expect(find.textContaining('۱۴۰۵/۰۶/۲۸'), findsOneWidget);
    expect(find.text('1405/06/28'), findsNothing);
    // کد دامنهٔ وضعیت هرگز نمایش داده نمی‌شود
    expect(find.text('active'), findsNothing);
  });

  testWidgets('لیست کادر خدماتی نام و نقش فارسی را نشان می‌دهد', (
    tester,
  ) async {
    await _mountCustomerWidget(tester, key: 'my_staff', kind: 'list');

    expect(find.text('سرکار مرادی'), findsOneWidget);
    expect(find.text('دکتر رضایی'), findsOneWidget);
    expect(find.text('واسط'), findsOneWidget);
    expect(find.text('مشاور'), findsOneWidget);
  });

  testWidgets('لیست جلسات متقاضی همان رندرکنندهٔ رویداد را به کار می‌گیرد', (
    tester,
  ) async {
    await _mountCustomerWidget(
      tester,
      key: 'my_upcoming_sessions',
      kind: 'list',
      section: 'bottom',
    );

    expect(find.text('جلسه مشاور'), findsOneWidget);
    expect(find.textContaining('اتاق ۲'), findsOneWidget);
    // برچسب نگهدارندهٔ خالی («—») برای متقاضی ساخته نمی‌شود
    expect(find.text('— · اتاق ۲'), findsNothing);
  });

  testWidgets(
    'تقویم متقاضی از customer/<key>/ و نه از تقویم کارمند پر می‌شود',
    (tester) async {
      await _mountCustomerWidget(
        tester,
        key: 'my_sessions_calendar',
        kind: 'calendar',
        section: 'bottom',
      );

      expect(find.text('جلسه مشاور'), findsOneWidget);
      // تقویم کارمند (جلسهٔ مشاوره/دکتر رضایی) هرگز به متقاضی نشت نمی‌کند
      expect(find.text('جلسهٔ مشاوره'), findsNothing);
      expect(find.textContaining('دکتر رضایی'), findsNothing);
    },
  );

  testWidgets('کارت خالی متقاضی: حالت خالی، نه خطا', (tester) async {
    final api = DashboardFakeApi(
      context: customerContext(
        widgets: [customerWidgetJson('my_courses', 'slider', 'main', 10)],
      ),
    );
    api.mount('customer/my_courses/', const Stub({'items': []}));
    final provider = await _boot(tester, api);

    await tester.pumpWidget(
      _harness(
        provider,
        SizedBox(
          width: 1400,
          height: 330,
          child: DashboardWidgetSection(
            def: provider.widgetsIn('main').single,
            height: 330,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('داده‌ای موجود نیست'), findsOneWidget);
    expect(find.text('تلاش دوباره'), findsNothing);
  });

  testWidgets('نوار ابزار متقاضی هیچ فیلتر دامنه/تاریخ نمی‌سازد', (
    tester,
  ) async {
    final provider = await _boot(
      tester,
      DashboardFakeApi(context: customerContext()),
    );

    await tester.pumpWidget(
      _harness(
        provider,
        const SizedBox(width: 1400, child: DashboardToolbar()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('متقاضی'), findsWidgets);
    expect(find.text('نوسازی'), findsOneWidget);
    expect(find.text('از'), findsNothing);
    expect(find.text('تا'), findsNothing);
    expect(find.text('بدون فیلتر مرکز'), findsNothing);
  });

  // ============================================================ ناوبری

  testWidgets('کارت سریع متقاضی همان مسیری را می‌رود که سرور برای او داده', (
    tester,
  ) async {
    final pushed = <String>[];
    await _mountCustomerWidget(
      tester,
      key: 'customer_quick_cards',
      kind: 'cards',
      section: 'hero',
      height: 300,
      pushed: pushed,
    );

    await _tapAsync(tester, find.text('پروفایل من'));
    await _settle(tester);
    expect(pushed, ['/customer-dashboard/profile']);

    // push درخت داشبورد را عوض می‌کند ⇒ کارت دوم روی بستر تازه بررسی می‌شود
    await _mountCustomerWidget(
      tester,
      key: 'customer_quick_cards',
      kind: 'cards',
      section: 'hero',
      height: 300,
      pushed: pushed,
    );
    await _tapAsync(tester, find.text('کیف پول'));
    await _settle(tester);

    expect(pushed, [
      '/customer-dashboard/profile',
      '/customer-dashboard/wallet',
    ]);
  });

  testWidgets('ردیف دوره با کلید کوئری سرور باز می‌شود، نه مسیر ساختگی', (
    tester,
  ) async {
    final pushed = <String>[];
    await _mountCustomerWidget(
      tester,
      key: 'my_courses',
      kind: 'slider',
      pushed: pushed,
    );

    await _tapAsync(tester, find.text('دورهٔ ارتباط مؤثر'));
    await _settle(tester);

    expect(pushed, ['/customer-dashboard/course-details?courseId=7']);
  });

  testWidgets('رکورد بی‌مسیر اصلاً کلیک نمی‌شود', (tester) async {
    final pushed = <String>[];
    await _mountCustomerWidget(
      tester,
      key: 'my_staff',
      kind: 'list',
      section: 'side',
      pushed: pushed,
    );

    await _tapAsync(tester, find.text('دکتر رضایی'));
    await _settle(tester);

    expect(pushed, isEmpty);
  });

  testWidgets(
    '«مشاهده همه» فقط با مسیر رجیستری ساخته می‌شود و همان‌جا می‌رود',
    (tester) async {
      final pushed = <String>[];
      await _mountCustomerWidget(
        tester,
        key: 'customer_news',
        kind: 'slider',
        pushed: pushed,
      );
      // customerWidgetJson بی‌route می‌ماند ⇒ پیوندی در هدر نیست
      expect(find.text('مشاهده همه'), findsNothing);

      await _mountCustomerWidget(
        tester,
        key: 'customer_news',
        kind: 'slider',
        route: '/customer-dashboard/blog',
        pushed: pushed,
      );
      expect(find.text('مشاهده همه'), findsOneWidget);

      await _tapAsync(tester, find.text('مشاهده همه'));
      await _settle(tester);

      expect(pushed, ['/customer-dashboard/blog']);
    },
  );

  // ============================================================ قاعدهٔ null

  testWidgets('سلول تهی جدول «ثبت‌نشده» می‌شود، نه خط تیره', (tester) async {
    final api = DashboardFakeApi(
      context: staffContext(
        widgets: singleWidgetJson('tbl_null', 'table', 'table'),
      ),
    );
    api.mount(
      'table/',
      const Stub({
        'columns': [
          {'key': 'name', 'label': 'نام', 'flex': 2},
          {'key': 'center', 'label': 'مرکز', 'flex': 1},
        ],
        'rows': [
          {
            'cells': [null, 'مرکز الف'],
          },
          {
            'cells': ['', 'مرکز ب'],
          },
        ],
        'page': 1,
        'pages': 1,
        'total': 2,
      }),
    );
    final provider = await _boot(tester, api);

    await tester.pumpWidget(
      _harness(
        provider,
        SizedBox(
          width: 1400,
          height: 330,
          child: DashboardWidgetSection(
            def: provider.widgetsIn('main').single,
            height: 330,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text(notRecorded), findsNWidgets(2));
    expect(find.text('—'), findsNothing);
  });

  testWidgets('ردیف لیست: مهمِ تهی «ثبت‌نشده»، اختیاریِ تهی حذف می‌شود', (
    tester,
  ) async {
    final api = DashboardFakeApi(
      context: customerContext(
        widgets: [customerWidgetJson('my_staff', 'list', 'main', 10)],
      ),
    );
    api.mount(
      'customer/my_staff/',
      const Stub({
        'staff': [
          {'key': 'mediator', 'role': '', 'name': ''},
          {'key': 'counselor', 'role': 'مشاور', 'name': 'دکتر رضایی'},
        ],
        'case_number': 'C-12',
      }),
    );
    final provider = await _boot(tester, api);

    await tester.pumpWidget(
      _harness(
        provider,
        SizedBox(
          width: 1400,
          height: 330,
          child: DashboardWidgetSection(
            def: provider.widgetsIn('main').single,
            height: 330,
          ),
        ),
      ),
    );
    await _settle(tester);

    final tiles = tester
        .widgetList<ListTile>(
          find.descendant(
            of: find.byType(ItemListTile),
            matching: find.byType(ListTile),
          ),
        )
        .toList();
    final blank = tiles.firstWhere(
      (t) => (t.title! as Text).data == notRecorded,
    );
    // عنوانِ تهی placeholder ساختگی نیست؛ subtitle/trailingِ تهی slot نمی‌سازد
    expect(blank.subtitle, isNull);
    expect(blank.trailing, isNull);
    final real = tiles.firstWhere(
      (t) => (t.title! as Text).data == 'دکتر رضایی',
    );
    expect((real.subtitle! as Text).data, 'مشاور');
    expect(find.text('—'), findsNothing);
  });

  testWidgets('کارت سریعِ بی‌مقدار اسلات مقدار ندارد، نه «ثبت‌نشده»', (
    tester,
  ) async {
    await _mountCustomerWidget(
      tester,
      key: 'customer_quick_cards',
      kind: 'cards',
      section: 'hero',
      height: 300,
    );

    final cards = tester
        .widgetList<AdminKpiCard>(find.byType(AdminKpiCard))
        .toList();
    // کارت فقط‌ناوبری: value از سرور نمی‌آید ⇒ هیچ متنی در اسلات مقدار نیست
    expect(cards.where((c) => c.data.value.isEmpty), hasLength(3));
    expect(find.text(notRecorded), findsNothing);
    expect(find.text('—'), findsNothing);
    // کارت داده‌دار همان مقدار سرور را نشان می‌دهد
    expect(cards.where((c) => c.data.value == '۳'), hasLength(1));
  });
}
