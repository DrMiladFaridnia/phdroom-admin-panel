// test/dashboard_fixture.dart
//
// سرور ساختگی /api/v1/dashboard/ برای تست‌های داشبورد داینامیک.
//
// پاسخ‌ها عیناً قرارداد بک‌اند‌اند (پوشش {success,status_code,message,data,
// errors}، سطرهای {"cells": [...]}، کلیدهای دامنه center_id/region_id و
// whitelist تحلیل). تست‌ها همین فایل را import می‌کنند تا هیچ‌کدام قرارداد
// را دوباره و به‌شکل دلخواه ننویسد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dashboard_service.dart';

/// یک پاسخ برنامه‌ریزی‌شده: یا دادهٔ موفق، یا پیام خطای سرور.
class Stub {
  const Stub(this.data, {this.message = 'موفق'}) : status = 200, errors = null;

  const Stub.error(
    this.message, {
    this.status = 403,
    this.errors = const {},
  }) : data = null;

  final Object? data;
  final String message;
  final int status;
  final Map<String, dynamic>? errors;
}

class DashboardFakeApi {
  DashboardFakeApi({Map<String, dynamic>? context}) {
    // «اولین شامل‌شدن برنده است»: قطعه‌های متقاضی خاص‌ترند (customer/my_sessions_calendar/
    // شامل calendar/ است) پس باید پیش از قطعه‌های کارمند سوار شوند.
    mountCustomerWidgets();
    mount('context/', Stub(context ?? staffContext()));
    mount('summary/', const Stub(summaryPayload));
    mount('table/', const Stub(tablePayload));
    mount('activity/', const Stub(activityPayload));
    mount('calendar/', const Stub(calendarPayload));
    mount('map/', const Stub(mapPayload));
    mount('analytics/', const Stub(analyticsPayload));
    mount('centers/', const Stub(cascadeCentersPayload));
  }

  /// هر ده بیلدر متقاضی روی مسیر `customer/<key>/` — به همان شکل بک‌اند.
  void mountCustomerWidgets() {
    mount('customer/customer_quick_cards/', const Stub(customerCardsPayload));
    mount('customer/my_courses/', const Stub(customerCoursesPayload));
    mount(
      'customer/recommended_courses/',
      const Stub(customerRecommendedPayload),
    );
    mount('customer/my_exams/', const Stub(customerExamsPayload));
    mount('customer/customer_news/', const Stub(customerNewsPayload));
    mount('customer/my_staff/', const Stub(customerStaffPayload));
    mount('customer/my_recent_requests/', const Stub(customerRequestsPayload));
    mount(
      'customer/customer_activities/',
      const Stub(customerActivitiesPayload),
    );
    mount('customer/my_upcoming_sessions/', const Stub(customerEventsPayload));
    mount('customer/my_sessions_calendar/', const Stub(customerEventsPayload));
    mount('customer/customer_workflow/', const Stub(customerWorkflowPayload));
  }

  /// به ترتیب اضافه می‌شوند و اولین «شامل‌شدن» برنده است.
  final List<(String, Stub)> routes = [];
  final List<RequestOptions> calls = [];

  Dio get dio {
    final d = Dio(
      BaseOptions(
        baseUrl: 'http://test.local/',
        contentType: Headers.jsonContentType,
      ),
    );
    d.httpClientAdapter = _Adapter(this);
    return d;
  }

  DashboardProvider provider() =>
      DashboardProvider(service: DashboardService(dio: dio));

  void mount(String fragment, Stub stub) {
    routes.removeWhere((r) => r.$1 == fragment);
    routes.add((fragment, stub));
  }

  List<RequestOptions> to(String fragment) => calls
      .where((c) => c.path.contains(fragment))
      .toList(growable: false);

  RequestOptions get lastCall => calls.last;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.api);

  final DashboardFakeApi api;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    api.calls.add(options);

    Stub? stub;
    for (final (fragment, candidate) in api.routes) {
      if (options.path.contains(fragment)) {
        stub = candidate;
        break;
      }
    }
    if (stub == null) {
      return _body(
        {'success': false, 'status_code': 404, 'message': 'not found'},
        404,
      );
    }
    if (stub.status != 200) {
      return _body(
        {
          'success': false,
          'status_code': stub.status,
          'message': stub.message,
          'errors': stub.errors ?? const {},
        },
        stub.status,
      );
    }
    return _body({
      'success': true,
      'status_code': 200,
      'message': stub.message,
      'data': stub.data,
    }, 200);
  }

  ResponseBody _body(Object? json, int status) => ResponseBody.fromString(
    jsonEncode(json),
    status,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

// ============================================================ بدنهٔ پیش‌فرض

const Map<String, dynamic> summaryPayload = {
  'items': [
    {'key': 'total_cases', 'label': 'پرونده‌ها', 'value': 1234},
    {'key': 'total_revenue', 'label': 'درآمد', 'value': 500000},
  ],
};

const Map<String, dynamic> tablePayload = {
  'columns': [
    {'key': 'name', 'label': 'نام', 'flex': 2},
    {'key': 'center', 'label': 'مرکز', 'flex': 1},
    {'key': 'score', 'label': 'امتیاز', 'flex': 1},
  ],
  'rows': [
    {
      'cells': ['کاربر آزمایش', 'مرکز الف', 42000],
    },
  ],
  'page': 1,
  'pages': 3,
  'total': 30,
};

const Map<String, dynamic> emptyTablePayload = {
  'columns': [
    {'key': 'name', 'label': 'نام', 'flex': 2},
  ],
  'rows': [],
  'page': 1,
  'pages': 1,
  'total': 0,
};

const Map<String, dynamic> activityPayload = {
  'items': [
    {
      'id': 1,
      'user': 'admin',
      'action': 'create',
      'status': 'success',
      'title': 'ایجاد پرونده',
      'description': '',
      'date': '2026-09-20T10:30:00Z',
    },
  ],
  'page': 1,
  'pages': 1,
  'total': 1,
};

const Map<String, dynamic> calendarPayload = {
  'events': [
    {
      'id': 9,
      'source': 'Meeting',
      'title': 'جلسهٔ مشاوره',
      'case_number': 'C-9',
      'start': '2026-09-21T08:00:00Z',
      'status': 'scheduled',
      'location': 'اتاق ۳',
      'holder': 'دکتر رضایی',
    },
  ],
};

const Map<String, dynamic> mapPayload = {
  'provinces': [
    {'name': 'تهران', 'value': 12},
    {'name': 'اصفهان', 'value': 5},
  ],
  'regions': [
    {'id': 1, 'name': 'موسسهٔ ۱'},
  ],
  'centers': [
    {'id': 3, 'name': 'مرکز الف'},
  ],
  'data_coverage_percent': 80,
};

/// feeds.build_centers → {centers:[{id,name,region_id,region_name}]}
const Map<String, dynamic> cascadeCentersPayload = {
  'centers': [
    {'id': 9, 'name': 'مرکز ب', 'region_id': 2, 'region_name': 'موسسهٔ ۲'},
  ],
};

const Map<String, dynamic> analyticsPayload = {
  'dataset': {'key': 'customers', 'label': 'کاربران'},
  'x': {'key': 'gender', 'label': 'جنسیت'},
  'series': null,
  'metric': {'key': 'count', 'label': 'تعداد'},
  'chart_type': 'pie',
  'columns': [
    {'key': 'count', 'label': 'تعداد', 'flex': 1},
  ],
  'buckets': [
    {'x': 'مذکر', 'value': 7, 'values': {}},
    {'x': 'مؤنث', 'value': 5, 'values': {}},
  ],
  'has_unknown': false,
  'data_coverage_percent': 100,
};

/// خطای «ترکیب مجاز نیست» با whitelist همان دیتاست.
Stub rejectedAnalytics() => const Stub.error(
  'بعد انتخابی برای این دیتاست مجاز نیست',
  status: 400,
  errors: {
    'dimensions': ['gender', 'age_group'],
  },
);

// ============================================================ context

/// context کارمند با دامنهٔ جهانی — رجیستری کامل ویت‌ها.
Map<String, dynamic> staffContext({
  String mode = 'global',
  int centerId = -1,
  int regionId = -1,
  List<Map<String, dynamic>>? widgets,
  Map<String, dynamic>? filters,
  List<Map<String, dynamic>>? analytics,
}) => {
  'user_type': 'staff',
  'context_kind': 'generic',
  'active_context': {
    'center_id': centerId,
    'region_id': regionId,
    'scope': mode,
    'label': mode == 'global' ? 'سراسری' : 'مرکز الف',
  },
  'available_contexts': [
    {
      'center_id': -1,
      'region_id': -1,
      'scope': 'global',
      'label': 'سراسری',
    },
    if (mode == 'center')
      {
        'center_id': centerId,
        'region_id': regionId,
        'scope': 'center',
        'label': 'مرکز الف',
      },
  ],
  'effective_scope': {'mode': mode},
  'capabilities': ['MANAGEMENT'],
  'available_widgets': widgets ?? defaultWidgets(),
  'available_filters':
      filters ??
      {
        'date_range': true,
        'region_selectable': mode == 'global',
        'center_selectable': true,
        'regions': const [
          {'id': 1, 'name': 'موسسهٔ ۱'},
          {'id': 2, 'name': 'موسسهٔ ۲'},
        ],
        'centers': const [
          {'id': 3, 'name': 'مرکز الف', 'region_id': 1},
        ],
      },
  'available_analytics': analytics ?? defaultAnalyticsCatalog(),
};

List<Map<String, dynamic>> defaultWidgets() => [
  widgetJson('kpi_top', 'kpi', 'summary', 'kpi', 10),
  widgetJson('quick_actions', 'cards', 'context', 'hero', 5),
  widgetJson(
    'tbl_recent_registrations',
    'table',
    'table',
    'main',
    20,
    filters: [
      choiceFilterJson('gender', 'جنسیت', [('female', 'دختر'), ('male', 'پسر')]),
      textFilterJson('search', 'جستجو'),
    ],
  ),
  widgetJson('act_latest', 'list', 'activity', 'side', 30),
  widgetJson('cal_sessions', 'calendar', 'calendar', 'side', 40),
  widgetJson('geo_map', 'map', 'map', 'bottom', 50),
  widgetJson('ch_gender', 'chart', 'analytics', 'main', 60),
];

/// WidgetFilterDef.to_json برای یک فیلتر انتخابی (options همان whitelist سرور).
Map<String, dynamic> choiceFilterJson(
  String key,
  String label,
  List<(String, String)> options,
) => {
  'key': key,
  'label': label,
  'kind': 'choice',
  'options': [
    for (final (value, optionLabel) in options) {
      'value': value,
      'label': optionLabel,
    },
  ],
};

/// فیلتر متنی (search): بدون گزینه، چون مقدارش آزاد است.
Map<String, dynamic> textFilterJson(String key, String label) => {
  'key': key,
  'label': label,
  'kind': 'text',
  'options': const [],
};

Map<String, dynamic> widgetJson(
  String key,
  String kind,
  String source,
  String section,
  int order, {
  String? route,
  List<Map<String, dynamic>>? filters,
}) => {
  'key': key,
  'title': 'عنوان $key',
  'kind': kind,
  'source': source,
  'section': section,
  'order': order,
  'capabilities': const [],
  'global_filters': const ['date_range'],
  'filters': filters ?? const [],
  'route': route,
};

/// فقط یک دیتاست/یک ویت — تا ویجت‌تست‌ها سبک بمانند.
List<Map<String, dynamic>> singleWidgetJson(
  String key,
  String kind,
  String source, {
  List<Map<String, dynamic>>? filters,
}) => [
  widgetJson(key, kind, source, 'main', 10, filters: filters),
];

List<Map<String, dynamic>> defaultAnalyticsCatalog() => [
  {
    'key': 'customers',
    'label': 'کاربران',
    'default_x': 'gender',
    'default_metric': 'count',
    'dimensions': [
      {'key': 'gender', 'label': 'جنسیت', 'kind': 'categorical'},
      {'key': 'age_group', 'label': 'گروه سنی', 'kind': 'categorical'},
      {'key': 'month', 'label': 'ماه', 'kind': 'time'},
    ],
    'metrics': [
      {'key': 'count', 'label': 'تعداد'},
    ],
  },
  {
    'key': 'finance',
    'label': 'مالی',
    'default_x': 'month',
    'default_metric': 'revenue',
    'dimensions': [
      {'key': 'month', 'label': 'ماه', 'kind': 'time'},
      {'key': 'center', 'label': 'مرکز', 'kind': 'categorical'},
    ],
    'metrics': [
      {'key': 'revenue', 'label': 'درآمد'},
    ],
  },
];

// ============================================================ متقاضی

/// context متقاضی — عین build_customer_context: بدون فیلتر سراسری،
/// بدون دامنهٔ قابل‌انتخاب، بدون capability و بدون تحلیل.
Map<String, dynamic> customerContext({
  List<Map<String, dynamic>>? widgets,
}) => {
  'user_type': 'customer',
  'context_kind': 'customer',
  'active_context': {
    'center_id': 3,
    'region_id': 1,
    'scope': 'center',
    'label': 'متقاضی',
  },
  'available_contexts': [],
  'effective_scope': {'mode': 'self', 'center_id': 3, 'region_id': 1},
  'capabilities': [],
  'permissions': {},
  'available_widgets': widgets ?? defaultCustomerWidgets(),
  'available_filters': {
    'date_range': false,
    'region_selectable': false,
    'center_selectable': false,
    'regions': [],
    'centers': [],
  },
  'available_analytics': [],
};

Map<String, dynamic> customerWidgetJson(
  String key,
  String kind,
  String section,
  int order, {
  String? route,
  String source = 'customer',
}) => {
  'key': key,
  'title': 'عنوان $key',
  'kind': kind,
  'source': source,
  'section': section,
  'order': order,
  'capabilities': const [],
  'global_filters': const [],
  'route': route,
};

/// رجیستری دوازده ویت متقاضی (dashboard/services/widgets.py).
List<Map<String, dynamic>> defaultCustomerWidgets() => [
  customerWidgetJson('customer_quick_cards', 'cards', 'hero', 10),
  customerWidgetJson('customer_workflow', 'cards', 'hero', 11,
      route: '/customer-dashboard/my-case'),
  // «دسترسی سریع» endpoint ندارد؛ روی payload کارت‌های سریع سوار است.
  customerWidgetJson('customer_quick_actions', 'cards', 'hero', 12,
      source: 'context'),
  customerWidgetJson('my_courses', 'slider', 'main', 20,
      route: '/customer-dashboard/my-courses'),
  customerWidgetJson('recommended_courses', 'slider', 'main', 21,
      route: '/customer-dashboard/courses'),
  customerWidgetJson('my_exams', 'cards', 'main', 22,
      route: '/personality-tests/exams'),
  customerWidgetJson('customer_news', 'slider', 'main', 23,
      route: '/customer-dashboard/blog'),
  customerWidgetJson('my_staff', 'list', 'side', 30,
      route: '/customer-dashboard/my-case'),
  customerWidgetJson('my_recent_requests', 'list', 'side', 31,
      route: '/customer-dashboard/my-case'),
  customerWidgetJson('customer_activities', 'list', 'side', 32,
      route: '/customer-dashboard/notifications'),
  customerWidgetJson('my_upcoming_sessions', 'list', 'bottom', 40,
      route: '/customer-dashboard/meetings-calendar'),
  customerWidgetJson('my_sessions_calendar', 'calendar', 'bottom', 41,
      route: '/customer-dashboard/meetings-calendar'),
];

/// build_customer_quick_cards → {cards:[{key,title,route,value}],
/// quick_actions:[{key,title,route,locked_message?}]}
const Map<String, dynamic> customerCardsPayload = {
  'cards': [
    {'key': 'profile', 'title': 'پروفایل من', 'route': '/customer-dashboard/profile', 'value': null},
    {'key': 'courses', 'title': 'دوره‌های من', 'route': '/customer-dashboard/my-courses', 'value': 3},
    {'key': 'exams', 'title': 'آزمون‌های من', 'route': '/customer-dashboard/my-courses-exams', 'value': 1},
    {'key': 'acquaintance', 'title': 'جستجوی همسر', 'route': '/customer-dashboard/matchmaking', 'value': 'C-12'},
    {'key': 'wallet', 'title': 'کیف پول', 'route': '/customer-dashboard/wallet', 'value': null},
    {'key': 'support', 'title': 'پشتیبانی', 'route': '/customer-dashboard/support', 'value': null},
  ],
  // پنج کاشیِ «دسترسی سریع»؛ «پرونده من» بی‌مسیر و با پیامِ سرور می‌آید.
  // «اخبار» حذف شده (اسلایدر خبر روی همان داشبورد است).
  'quick_actions': [
    {'key': 'wallet', 'title': 'کیف پول', 'route': '/customer-dashboard/wallet'},
    {'key': 'courses', 'title': 'دوره‌ها', 'route': '/customer-dashboard/my-courses'},
    {'key': 'exams', 'title': 'آزمون‌ها', 'route': '/personality-tests/exams'},
    {'key': 'subscriptions', 'title': 'اشتراک', 'route': '/customer-dashboard/subscriptions'},
    {
      'key': 'my_case',
      'title': 'پرونده من',
      'route': null,
      'locked_message': 'برای دیدن پرونده، اول فرم همسان‌گزینی را کامل و ثبت کن.',
    },
  ],
};

/// build_customer_workflow → {workflow:{percent,done_count,total_count,
/// stages:[{key,title,detail,state,route,cta}],next_step},case_number}
///
/// قرارداد: «route/cta» فقط روی مرحلهٔ جاری پر است (مرحلهٔ قفل‌شده یا
/// تمام‌شده دکمه ندارد).
const Map<String, dynamic> customerWorkflowPayload = {
  'workflow': {
    'percent': 44,
    'done_count': 4,
    'total_count': 9,
    'stages': [
      {
        'key': 'REGISTRATION',
        'title': 'ثبت‌نام',
        'detail': 'ثبت‌نام شما انجام شده است.',
        'state': 'done',
        'route': null,
        'cta': null,
      },
      {
        'key': 'PROFILE_FORM',
        'title': 'تکمیل فرم همسریابی',
        'detail': 'فرم شما تکمیل شده است.',
        'state': 'done',
        'route': null,
        'cta': null,
      },
      {
        'key': 'AI_CHAT',
        'title': 'گفت‌وگوی هوشمند',
        'detail': 'تناقض‌های اطلاعات پرونده بررسی و رفع شده است.',
        'state': 'done',
        'route': null,
        'cta': null,
      },
      {
        'key': 'SECRETARY',
        'title': 'واسط',
        'detail': 'بررسی واسط انجام شده است.',
        'state': 'done',
        'route': null,
        'cta': null,
      },
      {
        'key': 'MEDIATOR',
        'title': 'مشاور',
        'detail': 'جلسه‌ای برای شما زمان‌بندی شده است.',
        'state': 'current',
        'route': '/customer-dashboard/meetings-calendar',
        'cta': 'مشاهده جزئیات جلسه',
      },
      {
        'key': 'COUNSELOR',
        'title': 'جلسه مشاوره',
        'detail': 'پس از «مشاور» شروع می‌شود.',
        'state': 'locked',
        'route': null,
        'cta': null,
      },
      {
        'key': 'MATCHMAKING',
        'title': 'جستجوی همسان',
        'detail': 'پس از «جلسه مشاوره» شروع می‌شود.',
        'state': 'locked',
        'route': null,
        'cta': null,
      },
      {
        'key': 'MEETING',
        'title': 'جلسه آشنایی',
        'detail': 'پس از «جستجوی همسان» شروع می‌شود.',
        'state': 'locked',
        'route': null,
        'cta': null,
      },
      {
        'key': 'FINAL_RESULT',
        'title': 'ثبت نتیجه',
        'detail': 'پس از «جلسه آشنایی» شروع می‌شود.',
        'state': 'locked',
        'route': null,
        'cta': null,
      },
    ],
    'next_step': {
      'key': 'MEDIATOR',
      'title': 'مشاور',
      'hint': 'جلسه‌ای برای شما زمان‌بندی شده است.',
      'action_label': 'مشاهده جزئیات جلسه',
      'action_route': '/customer-dashboard/meetings-calendar',
    },
  },
  'case_number': 'C-12',
};

/// build_my_courses → {items:[{id,title,slug,status,progress,cover,enrolled_at,route}]}
const Map<String, dynamic> customerCoursesPayload = {
  'items': [
    {
      'id': 7,
      'title': 'دورهٔ ارتباط مؤثر',
      'slug': 'effective-communication',
      'status': 'active',
      'progress': 45.0,
      'cover': null,
      'enrolled_at': '1405/06/28',
      'route': '/customer-dashboard/course-details?courseId=7',
    },
  ],
};

/// build_recommended_courses
const Map<String, dynamic> customerRecommendedPayload = {
  'items': [
    {
      'id': 11,
      'title': 'دورهٔ مهارت گفتگو',
      'slug': 'dialogue-skill',
      'summary': 'تمرین گفتگوی سازنده',
      'category': 'مهارت زندگی',
      // بک‌اند با `_money` قیمت را عددِ صحیح (تومان) می‌فرستد، نه رشتهٔ Decimal.
      'price': 250000,
      'is_free': false,
      'cover': null,
      'route': '/customer-dashboard/course-details?courseId=11',
    },
  ],
};

/// build_my_exams → {items:[{exam_id,title,description,image,route,
///exam_type,exam_type_display,question_count,price,is_free,
///subscription_covered,created_at,status,status_label,cta,cta_label,
///deadline,has_access}],total,limit}
/// داشبورد همین کارت‌های کاتالوگ را می‌سازد، پس فیلدهای تجاری هم عین سروراند
/// (چهار آزمون فعالِ دیتابیس: id/نوع/تعداد سوال/قیمت واقعی).
const Map<String, dynamic> customerExamsPayload = {
  'items': [
    // رکوردِ خودِ متقاضی: دسترسی GRANTED و هنوز شروع‌نشده → «شروع آزمون»
    {
      'exam_id': 34,
      'title': 'آزمون شخصیت NEO',
      'description': 'ارزیابی ۵ عامل بزرگ شخصیت',
      'image': null,
      'route': '/personality-tests/exams',
      'exam_type': 'NEO',
      'exam_type_display': 'NEO',
      'question_count': 240,
      'price': 110000,
      'is_free': false,
      'subscription_covered': false,
      'created_at': '2026-06-11T09:30:00+03:30',
      'status': 'NOT_STARTED',
      'status_label': 'شروع‌نشده',
      'cta': 'start',
      'cta_label': 'شروع آزمون',
      'deadline': '1405/09/30',
      'has_access': true,
    },
    // سه آیتم کاتالوگ (بدون دسترسی) → «افزودن به سبد»؛ بی‌وضعیت و بی‌مهلت
    {
      'exam_id': 37,
      'title': 'پرسشنامه شاکله',
      'description': 'آزمون شخصیت‌سنجی ۱۳۵ سوالی دوسزینه‌ای (الف/ب)',
      'image': null,
      'route': '/personality-tests/exams',
      'exam_type': 'EPI',
      'exam_type_display': 'EPI',
      'question_count': 135,
      'price': 131000,
      'is_free': false,
      'subscription_covered': false,
      'created_at': '2026-08-20T10:00:00+03:30',
      'status': '',
      'status_label': '',
      'cta': 'start',
      'cta_label': 'شروع آزمون',
      'deadline': '',
      'has_access': false,
    },
    {
      'exam_id': 36,
      'title': 'پرسشنامه ارزیابی اولیه PMC',
      'description': 'ارزیابی جامع ویژگی‌های فردی و خانوادگی',
      'image': null,
      'route': '/personality-tests/exams',
      'exam_type': 'PMC',
      'exam_type_display': 'PMC',
      'question_count': 339,
      'price': 124000,
      'is_free': false,
      'subscription_covered': false,
      'created_at': '2026-08-05T08:10:00+03:30',
      'status': '',
      'status_label': '',
      'cta': 'start',
      'cta_label': 'شروع آزمون',
      'deadline': '',
      'has_access': false,
    },
    {
      'exam_id': 35,
      'title': 'آزمون کتل (16PF)',
      'description': 'ارزیابی ۱۶ عامل زیربنایی شخصیت',
      'image': null,
      'route': '/personality-tests/exams',
      'exam_type': 'CATTELL',
      'exam_type_display': 'CATTELL',
      'question_count': 187,
      'price': 117000,
      'is_free': false,
      'subscription_covered': false,
      'created_at': '2026-07-18T14:20:00+03:30',
      'status': '',
      'status_label': '',
      'cta': 'start',
      'cta_label': 'شروع آزمون',
      'deadline': '',
      'has_access': false,
    },
  ],
  'total': 4,
  'limit': 4,
};

/// build_customer_news
const Map<String, dynamic> customerNewsPayload = {
  'items': [
    {
      'id': 21,
      'title': 'کارگاه حضوری خانواده',
      'summary': 'ثبت‌نام کارگاه آغاز شد',
      'category': 'رویداد',
      'cover': null,
      'date': '1405/07/01',
      'route': '/customer-dashboard/blog-detail?postId=21',
    },
  ],
};

/// build_my_staff → {staff:[{key,role,name}],case_number}
const Map<String, dynamic> customerStaffPayload = {
  'staff': [
    {'key': 'mediator', 'role': 'واسط', 'name': 'سرکار مرادی'},
    {'key': 'counselor', 'role': 'مشاور', 'name': 'دکتر رضایی'},
  ],
  'case_number': 'C-12',
};

/// build_my_recent_requests
const Map<String, dynamic> customerRequestsPayload = {
  'items': [
    {
      'id': 5,
      'direction': 'sent',
      'status': 'PENDING',
      'status_label': 'در انتظار پاسخ',
      'other_name': 'کاربر آزمایش',
      'other_code': 'K-99',
      'date': '1405/07/02',
      'route': '/customer-dashboard/matchmaking',
    },
  ],
};

/// build_customer_activities → {items:[{label,kind,route,date,jalali}]}
const Map<String, dynamic> customerActivitiesPayload = {
  'items': [
    {
      'label': 'ثبت‌نام دوره «ارتباط مؤثر»',
      'kind': 'course',
      'route': '/customer-dashboard/course-details?courseId=7',
      'date': '2026-09-20T10:30:00Z',
      'jalali': '1405/06/29',
    },
  ],
};

/// build_my_upcoming_sessions / build_my_sessions_calendar
const Map<String, dynamic> customerEventsPayload = {
  'events': [
    {
      'id': 3,
      'source': 'CounselorSession',
      'title': 'جلسه مشاور',
      'start': '2026-09-26T08:00:00Z',
      'status': 'scheduled',
      'location': 'اتاق ۲',
    },
  ],
};
