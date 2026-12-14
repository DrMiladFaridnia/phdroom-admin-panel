// test/dashboard_dynamic_test.dart
//
// قرارداد داشبورد داینامیک بین Flutter و /api/v1/dashboard/.
//
// آنچه این تست ثابت می‌کند (مرزهای امنیتی، نه ظاهر):
//  1. رجیستری بک‌اند تنها منبع چیدمان است — کلاینت ویت اختراع نمی‌کند.
//  2. هر ویت مستقل بارگذاری می‌شود (lazy)؛ endpoint یکجایی وجود ندارد.
//  3. فیلترها فقط از گزینه‌های اعلام‌شدهٔ سرور انتخاب می‌شوند و هرگز دامنهٔ
//     امنیتی را گسترش نمی‌دهند.
//  4. هیچ شناسهٔ مالکیتی (customer_id/user_id) از کلاینت نمی‌رود.
//  5. پذیرش/رد ترکیب تحلیلی کار سرور است و whitelist همان‌جا برمی‌گردد.
//  6. ویت متقاضی از customer/<key>/ بدون هیچ کوئری‌ای خوانده می‌شود و کد
//     دامنه (status/kind/direction) هرگز متن نمایشی نمی‌شود.
//
// بدنه‌های پاسخ و context ساختگی در dashboard_fixture.dart زندگی می‌کنند.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';

import 'dashboard_fixture.dart';

void main() {
  Future<(DashboardFakeApi, DashboardProvider)> _boot({
    Map<String, dynamic>? context,
    int centerId = -1,
    int regionId = -1,
  }) async {
    final api = DashboardFakeApi(context: context ?? staffContext());
    final provider = api.provider();
    await provider.load(centerId: centerId, regionId: regionId);
    return (api, provider);
  }

  // ============================================================ رجیستری‌محوری

  test('چیدمان از رجیستری بک‌اند می‌آید، نه از کلاینت', () async {
    final (_, provider) = await _boot();

    expect(
      provider.widgetsIn('hero').map((w) => w.key),
      contains('quick_actions'),
    );
    expect(provider.widgetsIn('main').map((w) => w.key), [
      'tbl_recent_registrations',
      'ch_gender',
    ]);
    expect(provider.widgetsIn('kpi').single.key, 'kpi_top');
    // ترتیب نمایش همان order سرور است
    final sideOrders = provider.widgetsIn('side').map((w) => w.order).toList();
    expect(sideOrders, [...sideOrders]..sort());
    expect(sideOrders.first, lessThan(sideOrders.last));
  });

  test('کلاینت هیچ ویتی اختراع نمی‌کند: رجیستری خالی ⇒ هیچ سکشنی', () async {
    final api = DashboardFakeApi(context: staffContext(widgets: const []));
    final provider = api.provider();
    await provider.load();

    for (final section in ['hero', 'kpi', 'main', 'side', 'bottom']) {
      expect(provider.widgetsIn(section), isEmpty);
    }
  });

  // ============================================================ بارگذاری تنبل

  test('هر ویت یک درخواست مستقل دارد و ویتِ بدون endpoint درخواست نمی‌دهد',
      () async {
    final (api, provider) = await _boot();

    expect(api.to('context/'), hasLength(1));
    expect(api.to('summary/'), hasLength(1));
    expect(api.to('table/'), hasLength(1));
    expect(api.to('activity/'), hasLength(1));
    expect(api.to('calendar/'), hasLength(1));
    expect(api.to('map/'), hasLength(1));
    expect(api.to('analytics/'), hasLength(1));

    // منبع quick_actions خودِ context است — endpoint جدا ندارد
    expect(api.calls.any((c) => c.path.contains('quick_actions')), isFalse);
    expect(provider.slot('quick_actions').status, SlotStatus.idle);
  });

  test('retry فقط همان ویت را می‌گیرد، نه کل داشبورد را', () async {
    final (api, provider) = await _boot();
    final before = api.to('table/').length;

    await provider.retry('tbl_recent_registrations');

    expect(api.to('table/'), hasLength(before + 1));
    expect(api.to('map/'), hasLength(1));
  });

  test('صفحهٔ تازهٔ جدول، همان ویت را با page تازه می‌گیرد', () async {
    final (api, provider) = await _boot();

    await provider.setPage('tbl_recent_registrations', 2);

    final params = api.lastCall.queryParameters;
    expect(params['page'], '2');
    expect(params.containsKey('search'), isFalse);
  });

  test('جستجوی جدول با search و بازنشانی صفحه می‌رود', () async {
    final (api, provider) = await _boot();
    await provider.setPage('tbl_recent_registrations', 2);

    await provider.setSearch('tbl_recent_registrations', 'رضایی');

    final params = api.lastCall.queryParameters;
    expect(params['search'], 'رضایی');
    expect(params['page'], '1');
  });

  // ============================================ فیلتر مخصوص همان ویت (حلقهٔ سوم)

  group('فیلتر مخصوص ویت = Scope + Global + Widget', () {
    test('فیلترها و گزینه‌هایشان را رجیستری سرور اعلام می‌کند', () async {
      final (_, provider) = await _boot();

      final table = provider.widgetsIn('main').first;
      expect(table.filters.map((f) => f.key), ['gender', 'search']);
      final gender = table.filter('gender')!;
      expect(gender.isChoice, isTrue);
      expect(gender.options.map((o) => (o.value, o.label)), [
        ('female', 'دختر'),
        ('male', 'پسر'),
      ]);
      expect(table.filter('search')!.isText, isTrue);
      // ویتی که رجیستری فیلتر ندارد، هیچ فیلتری هم نمی‌تواند بفرستد
      expect(provider.widgetsIn('bottom').single.filters, isEmpty);
    });

    test('انتخاب فیلتر فقط همان ویت را با همان کلید دوباره می‌گیرد', () async {
      final (api, provider) = await _boot();
      final before = api.calls.length;

      await provider.setWidgetFilter(
        'tbl_recent_registrations',
        'gender',
        'female',
      );

      final table = api.to('table/').last.queryParameters;
      expect(table['gender'], 'female');
      expect(table['page'], '1');
      expect(api.calls.length, before + 1);
      expect(
        api.to('map/').last.queryParameters.containsKey('gender'),
        isFalse,
      );
    });

    test('فیلتر ویت در کنار ادعای دامنه و بازهٔ تاریخ می‌نشیند', () async {
      final (api, provider) = await _boot();
      await provider.narrowToCenter(3);
      await provider.setDateRange(from: '1405-06-01', to: '1405-06-30');
      await provider.setWidgetFilter('tbl_recent_registrations', 'gender', 'male');

      final table = api.to('table/').last.queryParameters;
      expect(table['gender'], 'male');
      expect(table['center_id'], '3');
      expect(table['region_id'], '-1');
      expect(table['date_from'], '1405-06-01');
    });

    test('مقدار خالی فیلتر را از کوئری برمی‌دارد، نه اینکه خالی بفرستد',
        () async {
      final (api, provider) = await _boot();
      await provider.setWidgetFilter('tbl_recent_registrations', 'gender', 'male');
      await provider.setWidgetFilter('tbl_recent_registrations', 'gender', '');

      expect(
        api.to('table/').last.queryParameters.containsKey('gender'),
        isFalse,
      );
      expect(provider.widgetFilter('tbl_recent_registrations', 'gender'), '');
    });

    test('فیلتری که رجیستری برای آن ویت اعلام نکرده هرگز نمی‌رود', () async {
      final (api, provider) = await _boot();
      await provider.setWidgetFilter('kpi_top', 'gender', 'male');

      expect(api.to('summary/').last.queryParameters.containsKey('gender'),
          isFalse);
      for (final call in api.calls) {
        expect(call.queryParameters['gender'], isNot('male'));
      }
    });

    test('با تغییر دامنه، فیلترهای کهنه پاک می‌شوند', () async {
      final (api, provider) = await _boot();
      await provider.setWidgetFilter('tbl_recent_registrations', 'gender', 'male');

      await provider.switchContext(
        const DashboardContextOption(
          centerId: -1,
          regionId: -1,
          label: 'سراسری',
          scope: 'global',
        ),
      );

      expect(provider.widgetFilter('tbl_recent_registrations', 'gender'), '');
      expect(
        api.to('table/').last.queryParameters.containsKey('gender'),
        isFalse,
      );
    });

    test('search فقط به ویتی می‌رود که رجیستری‌اش اعلامش کرده', () async {
      final (api, provider) = await _boot();

      await provider.setSearch('act_latest', 'رضایی');
      expect(
        api.calls.any((c) => c.queryParameters['search'] == 'رضایی'),
        isFalse,
      );

      await provider.setSearch('tbl_recent_registrations', 'رضایی');
      expect(api.to('table/').last.queryParameters['search'], 'رضایی');
    });
  });

  // ============================================================ مرز دامنه

  test('ادعای دامنه فقط center/region است؛ شناسهٔ مالکیتی نمی‌رود', () async {
    final (api, _) = await _boot();

    for (final call in api.calls) {
      final params = call.queryParameters;
      expect(params.containsKey('customer_id'), isFalse);
      expect(params.containsKey('user_id'), isFalse);
      if (params.containsKey('center_id')) {
        expect(params['center_id'], '-1');
        expect(params['region_id'], '-1');
      }
    }
  });

  test('تنگ‌کردن به مرکزی که سرور اعلام نکرده رد می‌شود', () async {
    final (api, provider) = await _boot();
    final before = api.calls.length;

    await provider.narrowToCenter(999);

    expect(provider.isNarrowedToCenter, isFalse);
    expect(api.calls.length, before);
  });

  test('تنگ‌کردن مجاز، همان مرکز را به همهٔ endpointها می‌دهد', () async {
    final (api, provider) = await _boot();
    final afterLoad = api.calls.length;

    await provider.narrowToCenter(3);

    expect(provider.isNarrowedToCenter, isTrue);
    final refreshed = api.calls.skip(afterLoad);
    expect(refreshed, isNotEmpty);
    for (final call in refreshed.where((c) => !c.path.contains('context/'))) {
      expect(call.queryParameters['center_id'], '3');
    }
    // دامنهٔ امنیتی (region) دست‌نخورده می‌ماند
    expect(
      api.to('map/').last.queryParameters['region_id'],
      provider.regionId.toString(),
    );
  });

  test('تغییر موسسه، انتخاب مرکز را می‌اندازد و فهرست مراکز را از سرور می‌گیرد',
  () async {
    final (api, provider) = await _boot();
    await provider.narrowToCenter(3);
    expect(provider.isNarrowedToCenter, isTrue);

    await provider.selectRegion(2);

    expect(provider.isNarrowedToRegion, isTrue);
    expect(provider.isNarrowedToCenter, isFalse);
    expect(provider.regionId, 2);
    expect(provider.scopeMode, 'region');

    expect(api.to('centers/'), isNotEmpty);
    expect(api.to('centers/').last.queryParameters['region_id'], '2');
    expect(provider.centerOptions.map((c) => c.name), ['مرکز ب']);
    // ویت‌ها با همان ادعای تازه دوباره بار می‌شوند
    final table = api.to('table/').last.queryParameters;
    expect(table['region_id'], '2');
    expect(table['center_id'], '-1');
  });

  test('موسسه‌ای که سرور اعلام نکرده انتخاب نمی‌شود', () async {
    final (api, provider) = await _boot();
    final before = api.calls.length;

    await provider.selectRegion(77);

    expect(provider.isNarrowedToRegion, isFalse);
    expect(provider.regionId, -1);
    expect(api.calls.length, before);
  });

  test('بازگشت به «همه موسسه‌ها» فهرست context را برمی‌گرداند، بدون درخواست تازه',
  () async {
    final (api, provider) = await _boot();
    await provider.selectRegion(2);
    final centersCalls = api.to('centers/').length;

    await provider.selectRegion(null);

    expect(provider.isNarrowedToRegion, isFalse);
    expect(provider.regionId, -1);
    expect(provider.centerOptions.map((c) => c.name), ['مرکز الف']);
    expect(api.to('centers/').length, centersCalls);
  });

  test('دامنهٔ کامل هر دو تنگ‌کردن را پاک می‌کند', () async {
    final (api, provider) = await _boot();
    await provider.selectRegion(2);
    await provider.narrowToCenter(9);
    expect(provider.isNarrowedToCenter, isTrue);

    await provider.clearNarrowing();

    expect(provider.isNarrowedToCenter, isFalse);
    expect(provider.isNarrowedToRegion, isFalse);
    expect(api.to('table/').last.queryParameters['region_id'], '-1');
  });

  test('تاریخ سراسری با همان کلید شمسی ASCII به سرور می‌رسد', () async {
    final (api, provider) = await _boot();

    await provider.setDateRange(from: '1405-06-01', to: '1405-06-31');

    final params = api.to('table/').last.queryParameters;
    expect(params['date_from'], '1405-06-01');
    expect(params['date_to'], '1405-06-31');
  });

  test('رجیستری دامنهٔ تازه جای دامنهٔ قبلی را می‌گیرد', () async {
    final api = DashboardFakeApi(context: staffContext());
    final provider = api.provider();
    await provider.load();
    expect(provider.slot('kpi_top').status, SlotStatus.ready);

    api.mount(
      'context/',
      Stub(
        staffContext(
          mode: 'center',
          centerId: 3,
          regionId: 1,
          widgets: [widgetJson('kpi_top', 'kpi', 'summary', 'kpi', 10)],
        ),
      ),
    );
    await provider.load(centerId: 3, regionId: 1);

    expect(provider.centerId, 3);
    expect(provider.widgetsIn('main'), isEmpty);
    expect(api.to('context/'), hasLength(2));
  });

  // ============================================================ لایهٔ تحلیلی

  test('نوع نمودار از سرور خوانده می‌شود، نه از کلید ویت', () async {
    final (_, provider) = await _boot();

    final result = provider.slot('ch_gender').as<AnalyticsResult>();
    expect(result, isNotNull);
    expect(result!.chartType, 'pie');
    expect(result.buckets, hasLength(2));
  });

  test('انتخابگرهای تحلیلی فقط whitelist همان دیتاست را می‌دهند', () async {
    final (_, provider) = await _boot();

    final ds = provider.datasetFor('ch_gender')!;
    expect(ds.dimensions.map((d) => d.key), ['gender', 'age_group', 'month']);
    expect(ds.metrics.map((m) => m.key), ['count']);
    // پیش‌فرض‌ها هم از سرورند
    final selection = provider.analyticsOf('ch_gender');
    expect(selection.dataset, 'customers');
    expect(selection.x, 'gender');
    expect(selection.metric, 'count');
  });

  test('تغییر دیتاست، ترکیب دیتاست قبلی را نگه نمی‌دارد', () async {
    final (api, provider) = await _boot();

    await provider.setAnalytics('ch_gender', dataset: 'finance');

    final selection = provider.analyticsOf('ch_gender');
    expect(selection.dataset, 'finance');
    // بازنشانی یعنی پیش‌فرضِ خودِ دیتاستِ تازه، نه ترکیب دیتاست قبلی؛
    // درخواستِ با x خالی هرگز بیرون نمی‌رود.
    expect(selection.x, 'month');
    expect(selection.metric, 'revenue');
    expect(provider.datasetFor('ch_gender')!.key, 'finance');
    expect(api.to('analytics/').last.queryParameters['dataset'], 'finance');
  });

  test('رد شدن ترکیب از سرور ⇒ خطای همان ویت با allowedهای سرور', () async {
    final api = DashboardFakeApi(context: staffContext());
    api.mount('analytics/', rejectedAnalytics());
    final provider = api.provider();
    await provider.load();

    final slot = provider.slot('ch_gender');
    expect(slot.hasError, isTrue);
    expect(slot.error, contains('مجاز نیست'));
    expect(slot.allowed['dimensions'], ['gender', 'age_group']);
    // خطای یک ویت بقیه را نمی‌سوزاند
    expect(provider.slot('geo_map').status, SlotStatus.ready);
  });

  test('سرور برای هر ترکیب تازه نظر می‌دهد؛ کلاینت رأی نمی‌دهد', () async {
    final (api, provider) = await _boot();
    final before = api.to('analytics/').length;

    await provider.setAnalytics('ch_gender', x: 'not_allowed');

    expect(api.to('analytics/'), hasLength(before + 1));
    expect(api.to('analytics/').last.queryParameters['x'], 'not_allowed');
    expect(provider.slot('ch_gender').hasError, isFalse);
  });

  // ============================================================ مدل پاسخ

  group('مدل پاسخ', () {
    test('سطرهای جدول از کلید cells خوانده می‌شوند', () {
      final payload = TablePayload.fromJson(tablePayload);
      expect(payload.rows.first.first, 'کاربر آزمایش');
      expect(payload.columns.map((c) => c.label), ['نام', 'مرکز', 'امتیاز']);
      expect(payload.pages, 3);
    });

    test('تاریخ رویداد به وقت محلی و تاریخ نامعتبر به null می‌شود', () {
      final event = DashboardEvent.fromJson({
        'id': 1,
        'start': '2026-09-21T08:00:00Z',
      });
      expect(event.start, DateTime.parse('2026-09-21T08:00:00Z').toLocal());
      expect(ActivityItem.fromJson({'id': 2, 'date': 'bad'}).date, isNull);
    });

    test('فیلترهای اعلام‌شدهٔ سرور به booleans تبدیل می‌شوند', () {
      final def = DashboardWidgetDef.fromJson({
        ...widgetJson('k', 'kpi', 'summary', 'kpi', 1),
        'global_filters': const ['date_range', 'center'],
      });
      expect(def.hasDateFilter, isTrue);
      expect(def.hasCenterFilter, isTrue);
      expect(def.hasRegionFilter, isFalse);
    });

    test('پوشش و استان‌های نقشه از همان کلیدهای بک‌اند خوانده می‌شوند', () {
      final map = MapPayload.fromJson(mapPayload);
      expect(map.coveragePercent, 80);
      expect(map.provinces.map((p) => p.name), ['تهران', 'اصفهان']);
      expect(map.isEmpty, isFalse);
    });

    test('مسیر رکورد عیناً می‌ماند: نه رقم فارسی، نه مسیر خالی', () {
      final routed = CustomerListItem.fromJson({
        'title': 'دوره',
        'route': '/customer-dashboard/course-details?courseId=7',
      });
      expect(routed.route, '/customer-dashboard/course-details?courseId=7');

      expect(
        CustomerListItem.fromJson({'title': 'x', 'route': ''}).route,
        isNull,
      );
      expect(CustomerListItem.fromJson({'title': 'x'}).route, isNull);
    });

    test('مسیر هدر ویت هم از رجیستری خوانده می‌شود', () {
      expect(
        DashboardWidgetDef.fromJson({
          'key': 'k',
          'title': 't',
          'kind': 'list',
          'source': 'customer',
          'section': 'side',
          'order': 1,
          'capabilities': const [],
          'global_filters': const [],
          'route': '/customer-dashboard/blog',
        }).route,
        '/customer-dashboard/blog',
      );
      expect(
        DashboardWidgetDef.fromJson({
          'key': 'k',
          'title': 't',
          'kind': 'list',
          'source': 'customer',
          'section': 'side',
          'order': 1,
          'capabilities': const [],
          'global_filters': const [],
        }).route,
        isNull,
      );
    });
  });

  // ============================================================ متقاضی

  group('ویت‌های متقاضی', () {
    Future<(DashboardFakeApi, DashboardProvider)> _bootCustomer({
      List<Map<String, dynamic>>? widgets,
    }) async {
      final api = DashboardFakeApi(context: customerContext(widgets: widgets));
      final provider = api.provider();
      await provider.load();
      return (api, provider);
    }

    test('چیدمان متقاضی هم فقط از رجیستری سرور است', () async {
      final (_, provider) = await _bootCustomer();

      // hero: کارت‌های دسترسی + باکس «مسیر آشنایی شما» + دسترسی سریع — دقیقاً
      // همان سه ویتی که رجیستری سرور در سکشن hero اعلام می‌کند (۱۰، ۱۱، ۱۲).
      expect(provider.widgetsIn('hero').map((w) => w.key), [
        'customer_quick_cards',
        'customer_workflow',
        'customer_quick_actions',
      ]);
      expect(provider.widgetsIn('main').map((w) => w.key), [
        'my_courses',
        'recommended_courses',
        'my_exams',
        'customer_news',
      ]);
      expect(provider.widgetsIn('side').map((w) => w.key), [
        'my_staff',
        'my_recent_requests',
        'customer_activities',
      ]);
      expect(provider.widgetsIn('bottom').map((w) => w.key), [
        'my_upcoming_sessions',
        'my_sessions_calendar',
      ]);
    });

    test('هر ویت متقاضی از customer/<key>/ و بی‌هیچ کوئری خوانده می‌شود',
        () async {
      final (api, provider) = await _bootCustomer();

      final calls = api.to('customer/');
      // یازده بیلدر متقاضی (ده ویت داده + مسیر آشنایی) — هر کدام یک مسیر.
      expect(calls, hasLength(11));
      for (final call in calls) {
        expect(call.queryParameters, isEmpty, reason: call.path);
      }
      // ادعای دامنه فقط در مسیر context/ است؛ هیچ بیلدر متقاضی شناسه‌ای نمی‌برد
      for (final call in api.calls.where((c) => !c.path.contains('context/'))) {
        final params = call.queryParameters;
        for (final forbidden in [
          'customer_id',
          'center_id',
          'region_id',
          'date_from',
          'date_to',
        ]) {
          expect(params.containsKey(forbidden), isFalse, reason: forbidden);
        }
      }
      expect(provider.slot('my_courses').as<CustomerPayload>(), isNotNull);
    });

    test('فیلترهای سراسری کارمند به بیلدر متقاضی نمی‌رسند', () async {
      final (api, provider) = await _bootCustomer();

      await provider.setDateRange(from: '1405-06-01', to: '1405-06-31');
      await provider.narrowToCenter(3);
      await provider.retry('my_courses');

      expect(provider.isNarrowedToCenter, isFalse);
      final calls = api.to('customer/my_courses/');
      expect(calls.length, greaterThan(1));
      for (final call in calls) {
        expect(call.queryParameters, isEmpty);
      }
    });

    test('چهار شکل پاسخ متقاضی به ردیف/کارت/رویداد نگاشت می‌شود', () async {
      final (_, provider) = await _bootCustomer();

      final cards = provider.slot('customer_quick_cards').as<CustomerPayload>()!;
      expect(cards.rows.map((r) => r.key).toList(), [
        'profile',
        'courses',
        'exams',
        'acquaintance',
        'wallet',
        'support',
      ]);
      expect(cards.rows.first.title, 'پروفایل من');
      expect(cards.rows.first.trailing, isEmpty);
      expect(cards.rows[1].trailing, '۳');

      final courses = provider.slot('my_courses').as<CustomerPayload>()!;
      expect(courses.rows.single.title, 'دورهٔ ارتباط مؤثر');
      expect(courses.rows.single.trailing, '۱۴۰۵/۰۶/۲۸');

      final staff = provider.slot('my_staff').as<CustomerPayload>()!;
      expect(staff.rows.map((r) => r.subtitle).toList(), ['واسط', 'مشاور']);
      expect(staff.rows.first.title, 'سرکار مرادی');
      expect(staff.caseNumber, 'C-12');

      final sessions = provider
          .slot('my_sessions_calendar')
          .as<CustomerPayload>()!;
      expect(sessions.rows, isEmpty);
      expect(sessions.events.single.title, 'جلسه مشاور');
      expect(sessions.events.single.location, 'اتاق ۲');
    });

    test('کد دامنه (status/kind/direction) هرگز عنوان فرعی نمی‌شود', () async {
      final (_, provider) = await _bootCustomer();

      final exams = provider.slot('my_exams').as<CustomerPayload>()!;
      // رکوردِ خودِ متقاضی (دسترش GRANTED) اول می‌آید؛ بقیه آیتم‌های
      // کاتالوگ‌اند، پس فهرست یک‌تایی نیست.
      expect(exams.rows.first.title, 'آزمون شخصیت NEO');
      expect(exams.rows.first.subtitle, 'شروع‌نشده');
      expect(exams.rows.first.trailing, '۱۴۰۵/۰۹/۳۰');

      final requests = provider
          .slot('my_recent_requests')
          .as<CustomerPayload>()!;
      expect(requests.rows.single.title, 'کاربر آزمایش');
      expect(requests.rows.single.subtitle, 'در انتظار پاسخ');

      final activities = provider
          .slot('customer_activities')
          .as<CustomerPayload>()!;
      expect(activities.rows.single.subtitle, isEmpty);
      expect(activities.rows.single.trailing, '۱۴۰۵/۰۶/۲۹');

      for (final key in ['my_exams', 'my_recent_requests', 'customer_activities']) {
        final payload = provider.slot(key).as<CustomerPayload>()!;
        for (final row in payload.rows) {
          for (final code in ['AVAILABLE', 'PENDING', 'sent', 'course']) {
            expect([row.subtitle, row.trailing], isNot(contains(code)), reason: key);
          }
        }
      }
    });

    test('پیشرفت دوره به‌جای کد وضعیت، درصد نشان می‌دهد', () {
      final payload = CustomerPayload.fromJson(customerCoursesPayload);
      expect(payload.rows.single.subtitle, contains('۴۵٪'));
    });

    test('کلید ناشناختهٔ متقاضی: پیام سرور فقط همان ویت را می‌سوزاند',
        () async {
      final api = DashboardFakeApi(context: customerContext());
      api.mount(
        'customer/my_courses/',
        const Stub.error('این بخش وجود ندارد.', status: 404),
      );
      final provider = api.provider();
      await provider.load();

      expect(provider.slot('my_courses').error, 'این بخش وجود ندارد.');
      expect(provider.slot('my_staff').status, SlotStatus.ready);
    });
  });

  // ============================================================ پاک‌سازی

  test('reset همهٔ وضعیت را می‌پاکد (خروج / تغییر کاربر)', () async {
    final (_, provider) = await _boot();
    provider.reset();

    expect(provider.hasContext, isFalse);
    expect(provider.widgetsIn('main'), isEmpty);
    expect(provider.slot('kpi_top').status, SlotStatus.idle);
    expect(provider.dateFrom, isEmpty);
  });

  test('رد ۴۰۳ دامنه: پیام سرور می‌ماند و هیچ ویتی درخواست نمی‌دهد', () async {
    final api = DashboardFakeApi();
    api.mount('context/', const Stub.error('دامنهٔ درخواستی مجاز نیست'));
    final provider = api.provider();

    await provider.load(centerId: 999, regionId: -1);

    expect(provider.hasContext, isFalse);
    expect(provider.contextError, 'دامنهٔ درخواستی مجاز نیست');
    expect(api.calls, hasLength(1));
  });

  test('خطای یک ویت، بارگذاری بقیه را متوقف نمی‌کند', () async {
    final api = DashboardFakeApi(context: staffContext());
    api.mount('map/', const Stub.error('سرور در دسترس نیست', status: 500));
    final provider = api.provider();
    await provider.load();

    expect(provider.slot('geo_map').hasError, isTrue);
    expect(
      provider.slot('tbl_recent_registrations').status,
      SlotStatus.ready,
    );
  });
}
