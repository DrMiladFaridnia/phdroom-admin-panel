// pages/test/customer_case_access_test.dart
//
// دسترسی محدودٔ متقاضی به پروندهٔ خودش — رفتار رابط کاربری:
//
//   ۱) سایدبار کاستومر: منوهای گردش‌کار همسان‌گزینی (فرم/رفع تناقض/پرونده)
//      استایل متفاوتی دارند و نمایششان به وضعیت پرونده وابته است.
//   ۲) صفحهٔ جزئیات پروندهٔ خودِ متقاضی: دکمهٔ عملیات کارکنان و «تحلیل دو
//      نفره» دیده نمی‌شوند و سه دکمهٔ دیگر می‌مانند.
//   ۳) «پیشنهاد گزینه» برای خودِ متقاضی ابتدا از پایان‌نقطهٔ پیش‌بررسی
//      سرور می‌پرسد (گردش‌کار/معرفی/اشتراک/فاصلهٔ مصرف) و پیام همان‌جا
//      نمایش داده می‌شود.
//   ۴) گزارش معرفی‌ها و سخت‌گیریِ خود متقاضی از پایان‌نقطه‌های my خوانده
//      می‌شوند، نه پایان‌نقطه‌های کارشناسی.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';

/// سایدبار کاستومر با سه منوی گردش‌کار (به ترتیب فرم ← رفع تناقض ← پرونده).
///
/// نمایش هر منو از گیتِ گردش‌کارِ سرور تبعیت می‌کند:
///   - فرم فقط تا وقتی تکمیل نشده (formDone=false).
///   - رفع تناقض فقط بعد از فرم و تا وقتی خودش تکمیل نشده
///     (formDone && contradictionInWorkflow && !contradictionDone).
///   - پرونده من فقط وقتی کل گردش‌کار باز شده (caseUnlocked).
Map<String, dynamic> _customerSidebar({
  bool contradictionInWorkflow = true,
  bool caseUnlocked = true,
  bool formDone = false,
  bool contradictionDone = false,
}) {
  final showForm = !formDone;
  final showContradiction =
      formDone && contradictionInWorkflow && !contradictionDone;
  final menu = <Map<String, dynamic>>[
    if (showForm)
      {
        'obj': {
          'id': 1,
          'title': 'همسان‌گزینی',
          'url': '/customer-dashboard/path-wizard',
          'style_group': 'matchmaking_workflow',
        },
        'children': const <Map<String, dynamic>>[],
        'allowed': true,
      },
    if (showContradiction)
      {
        'obj': {
          'id': 2,
          'title': 'رفع تناقض',
          'url': '/customer-dashboard/ai-chat',
          'style_group': 'matchmaking_workflow',
        },
        'children': const <Map<String, dynamic>>[],
        'allowed': true,
      },
    if (caseUnlocked)
      {
        'obj': {
          'id': 3,
          'title': 'پرونده من',
          'url': '/customer-dashboard/my-case',
          'style_group': 'matchmaking_workflow',
        },
        'children': const <Map<String, dynamic>>[],
        'allowed': true,
      },
    {
      'obj': {'id': 4, 'title': 'داشبورد', 'url': '/dashboard'},
      'children': const <Map<String, dynamic>>[],
      'allowed': true,
    },
  ];

  return {
    'menus': [
      {'type': 'center', 'center_id': 7, 'region_id': -1, 'menu': menu},
    ],
    'current_center_id': 7,
    'current_region_id': -1,
  };
}

List<SidebarNode> _customerNodes(Map<String, dynamic> sidebar) {
  final groups = SidebarMenuResponse.fromJson(sidebar).menus;
  final out = <SidebarNode>[];
  for (final g in groups) {
    out.addAll(g.menu ?? <SidebarNode>[]);
  }
  return out;
}

void main() {
  group('سایدبار کاستومر — استایل گردش‌کار', () {
    test('style_group از پاسخ سرور خوانده می‌شود', () {
      // فرم در حالتِ پیش از تکمیل، خودش استایل گردش‌کار را دارد.
      final beforeForm = _customerNodes(_customerSidebar(formDone: false));
      expect(
        {for (final n in beforeForm) n.title: n}['همسان‌گزینی']?.styleGroup,
        'matchmaking_workflow',
      );

      // وضعیتِ بعد از فرم (رفع تناقض فعال، پرونده هنوز بسته).
      final nodes = _customerNodes(
        _customerSidebar(
          formDone: true,
          contradictionDone: false,
          caseUnlocked: false,
        ),
      );
      final byTitle = {for (final n in nodes) n.title: n};

      expect(byTitle['رفع تناقض']?.styleGroup, 'matchmaking_workflow');
      // منوی عادی گروه استایل خالی دارد (تفاوت بصری باقی منوها)
      expect(byTitle['داشبورد']?.styleGroup, '');
    });

    test('منوی بی‌style_group به‌صورت پیش‌فرض خالی است، نه null', () {
      final node = SidebarNode.fromJson({
        'obj': {
          'id': 9,
          'title': 'کیف پول',
          'url': '/customer-dashboard/wallet',
        },
        'children': const <Map<String, dynamic>>[],
        'allowed': true,
      });
      expect(node.styleGroup, isEmpty);
    });
  });

  group('سایدبار کاستومر — ترتیب و گیتِ ورک‌فلو', () {
    test(
      'هر سه منوی گردش‌کار در سید ثبت شده‌اند (به ترتیب فرم ← تناقض ← پرونده)',
      () {
        final source = File(
          'lib/../../menus/management/commands/init_customer_menus.py',
        ).readAsStringSync();

        // آیتم‌ها با update_or_create روی url ثبت می‌شوند؛ ترتیبِ ظاهر شدن
        // در فهرست با order است: فرم (۲۰) ← رفع تناقض (۲۵) ← پرونده (۲۷).
        final formIdx = source.indexOf('/customer-dashboard/path-wizard');
        final contradictionIdx = source.indexOf('/customer-dashboard/ai-chat');
        final caseIdx = source.indexOf('/customer-dashboard/my-case');

        expect(formIdx, greaterThan(-1));
        expect(contradictionIdx, greaterThan(-1));
        expect(caseIdx, greaterThan(-1));
        expect(
          formIdx < contradictionIdx && contradictionIdx < caseIdx,
          isTrue,
        );
      },
    );

    test('رفع تناقض فقط وقتی در گردش‌کار فعال باشد دیده می‌شود', () {
      final withContradiction = _customerNodes(
        _customerSidebar(
          formDone: true,
          contradictionInWorkflow: true,
          contradictionDone: false,
        ),
      );
      expect(withContradiction.any((n) => n.title == 'رفع تناقض'), isTrue);

      final withoutContradiction = _customerNodes(
        _customerSidebar(
          formDone: true,
          contradictionInWorkflow: false,
          contradictionDone: false,
        ),
      );
      expect(withoutContradiction.any((n) => n.title == 'رفع تناقض'), isFalse);
    });

    test('فرم «همسان‌گزینی» بعد از تکمیل دیگر در سایدبار نیست', () {
      final notDone = _customerNodes(_customerSidebar(formDone: false));
      expect(notDone.any((n) => n.title == 'همسان‌گزینی'), isTrue);

      final done = _customerNodes(_customerSidebar(formDone: true));
      expect(done.any((n) => n.title == 'همسان‌گزینی'), isFalse);
    });

    test('رفع تناقض فقط بعد از تکمیل فرم و پیش از تکمیل خودش دیده می‌شود', () {
      // پیش از تکمیل فرم → رفع تناقض هنوز نیست
      final beforeForm = _customerNodes(_customerSidebar(formDone: false));
      expect(beforeForm.any((n) => n.title == 'رفع تناقض'), isFalse);

      // بعد از فرم و قبل از رفع تناقض → دیده می‌شود
      final afterForm = _customerNodes(
        _customerSidebar(formDone: true, contradictionDone: false),
      );
      expect(afterForm.any((n) => n.title == 'رفع تناقض'), isTrue);
      expect(afterForm.any((n) => n.title == 'همسان‌گزینی'), isFalse);

      // بعد از تکمیل کل گردش‌کار (پرونده باز شد) → رفع تناقض دیگر نیست
      final unlocked = _customerNodes(
        _customerSidebar(
          formDone: true,
          contradictionDone: true,
          caseUnlocked: true,
        ),
      );
      expect(unlocked.any((n) => n.title == 'رفع تناقض'), isFalse);
      expect(unlocked.any((n) => n.title == 'همسان‌گزینی'), isFalse);
      expect(unlocked.any((n) => n.title == 'پرونده من'), isTrue);
    });

    test('پرونده من تا تکمیل گردش‌کار دیده نمی‌شود', () {
      final locked = _customerNodes(_customerSidebar(caseUnlocked: false));
      expect(locked.any((n) => n.title == 'پرونده من'), isFalse);

      final unlocked = _customerNodes(_customerSidebar(caseUnlocked: true));
      expect(unlocked.any((n) => n.title == 'پرونده من'), isTrue);
    });

    test('سرور منوی فرم/رفع تناقض/پرونده را در زمان خودش اضافه می‌کند', () {
      // پیاده‌سازی گیت در menus/api.py است: منوی فرم فقط تا وقتی
      // form_done نباشد، ai-chat فقط بعد از فرم و تا وقتی contradiction_done
      // نباشد، و my-case فقط وقتی case_unlocked باشد در درخت می‌مانند.
      final source = File('lib/../../menus/api.py').readAsStringSync();
      expect(source, contains('_apply_matchmaking_workflow'));
      expect(source, contains("contradiction_in_workflow"));
      expect(source, contains("contradiction_done"));
      expect(source, contains("case_unlocked"));
      expect(source, contains('_WORKFLOW_STYLE'));
    });
  });

  group('صفحهٔ پروندهٔ خود متقاضی — دکمه‌ها', () {
    // دکمهٔ نقش (عملیات کارکنان) و تحلیل دو نفره برای خود متقاضی نیست؛
    // سه دکمهٔ پیشنهاد گزینه/سخت‌گیری/گزارش معرفی‌ها می‌مانند.
    test('دسکتاپ: دکمهٔ نقش و تحلیل دو نفره فقط برای کارکنان', () {
      final source = File(
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
      ).readAsStringSync();

      expect(
        source,
        contains(
          'final roleButton = data.isOwnCase ? null : _roleActionButton',
        ),
      );
      expect(source, contains("if (!data.isOwnCase)"));
      expect(source, contains("'تحلیل دو نفره'"));
    });

    test('موبایل: دکمهٔ نقش و تحلیل دو نفره فقط برای کارکنان', () {
      final source = File(
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ).readAsStringSync();

      expect(
        source,
        contains(
          'final roleButton = data.isOwnCase ? null : _roleActionButton',
        ),
      );
      expect(source, contains("if (!data.isOwnCase)"));
      expect(source, contains("'تحلیل دو نفره'"));
    });

    test('استپر گردش‌کار برای پروندهٔ خودِ مشتری بارگذاری نمی‌شود', () {
      final desktop = File(
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
      ).readAsStringSync();
      final mobile = File(
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ).readAsStringSync();

      for (final source in [desktop, mobile]) {
        final loadFn = source.substring(
          source.indexOf('Future<void> _loadWorkflowRuntime()'),
          source.indexOf('Future<void> _suggestCheckThenOpen('),
        );
        // بارگذاری فقط برای پرونده‌های کارکنانی است (caseId دار و isOwnCase false)
        expect(loadFn, contains('data.isOwnCase) return;'));
      }
    });
  });

  group('«پیشنهاد گزینه» — پیش‌بررسی سرور برای خود متقاضی', () {
    test('هر دو نما ابتدا از my-case/suggest-check می‌پرسند', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        // مسیر پایان‌نقطهٔ پیش‌بررسی
        expect(source, contains('/matchmaking/my-case/suggest-check/'));
        // فقط برای پروندهٔ خودِ متقاضی بر این شاخه می‌رود
        expect(source, contains('if (data.isOwnCase)'));
        // پیام سرور (نه یک خطای ثابت) نمایش داده می‌شود
        expect(source, contains('ToastService().showErrorGlobal'));
      }
    });

    test('پاسخ موفقیت پس از باز کردن پوشش با allowed شناخته می‌شود', () {
      // رگرشن: ResponseInterceptor پوشش {success,data} را باز می‌کند و
      // resp.data به همان `data` (یعنی {allowed, quota}) تبدیل می‌شود؛
      // جستجوی کلید success در بدنه باعث می‌شد پاسخ ۲۰۰ مجاز هم
      // «امکان پیشنهاد گزینه وجود ندارد» نشان دهد.
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains("raw['allowed'] == true"));
        // در شاخهٔ موفقیت other هیچ وابستگی به کلید success نباشد
        expect(source, isNot(contains("resp.data['success'] == true")));
      }
      // رفتار بازکنندگی اینترسپتور ثابت بماند
      final interceptor = File(
        'lib/app/services/interceptors/response_interceptor.dart',
      ).readAsStringSync();
      expect(interceptor, contains("response.data = data['data']"));
    });

    test('پیام مناسب هر حالت از suggest_options_block_reason می‌آید', () {
      final source = File(
        'lib/../../matchmaking/services/customer_case_access.py',
      ).readAsStringSync();

      // گردش‌کار (فرم + رفع تناقض)
      expect(source, contains('WORKFLOW_PENDING'));
      expect(source, contains('فرم همسان‌گزینی'));
      // معرفی در جریان
      expect(source, contains('INTRODUCTION_IN_PROGRESS'));
      // اشتراک: نبودن/قابلیت/سهمیه/فاصلهٔ مصرف
      expect(source, contains('SUBSCRIPTION_REQUIRED'));
      expect(source, contains('SUBSCRIPTION_COOLDOWN'));
      expect(source, contains('SUBSCRIPTION_QUOTA_EXCEEDED'));
      // پیام فاصلهٔ مصرف «هر N روز یک‌بار»
      expect(source, contains('هر'));
      expect(source, contains('یک‌بار'));
    });

    test('سرور همراه با مجاز بودن، اطلاعات سهمیه را هم برمی‌گرداند', () {
      final view = File(
        'lib/../../matchmaking/api/views.py',
      ).readAsStringSync();
      final service = File(
        'lib/../../matchmaking/services/customer_case_access.py',
      ).readAsStringSync();

      // پاسخ suggest-check شامل quota است
      expect(view, contains('smart_search_quota_info'));
      expect(view, contains("'quota': smart_search_quota_info(customer)"));
      // سهمیه از grant/فاصلهٔ مصرف اشتراک محاسبه می‌شود
      expect(service, contains('def smart_search_quota_info'));
      expect(service, contains("'remaining'"));
      expect(service, contains("'interval_days'"));
    });

    test('هر دو نما تعداد جستجوی باقی‌مانده را به متقاضی می‌گویند', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains('_suggestQuotaToast'));
        expect(source, contains("data['quota']"));
        expect(source, contains('جستجوی دیگر دارید'));
        expect(source, contains('ToastService().showInfoGlobal'));
      }
    });

    test('خود متقاضی بدون customerId به جستجوی هوشمند می‌رود', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        // پارامتر customerId برای خود متقاضی فرستاده نمی‌شود تا
        // پایان‌نقطهٔ my (یک گزینه) انتخاب شود، نه مسیر کارکنانی.
        expect(
          source,
          contains("'/matchmaking/smart-search?caseId=\${widget.caseId}'"),
        );
      }
    });
  });

  group('پیش‌بررسی دکمه‌های جزئیات پرونده روی همان صفحه', () {
    test('پیش‌بررسی کارشناسی پس از unwrap با allowed کار می‌کند', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains('/customers/admin/smart-search/precheck/'));
        expect(source, contains("raw.containsKey('allowed')"));
        expect(source, isNot(contains("raw['success'] == true && raw['data'] is Map")));
      }
    });

    test('تشخیص سخت‌گیری قبل از رفتن به صفحه پیش‌بررسی می‌شود', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains('_redlinePrecheckAllowed'));
        expect(source, contains('/customers/my/redline-diagnosis/'));
        expect(source, contains('/customers/admin/redline-diagnosis/'));
        // قبل از push صفحهٔ نتیجه
        final openFn = source.substring(
          source.indexOf('Future<void> _openRedlineDiagnosis()'),
          source.indexOf('Future<bool> _redlinePrecheckAllowed('),
        );
        expect(openFn, contains('if (!await _redlinePrecheckAllowed(cid)) return;'));
      }
    });

    test('گزارش معرفی‌ها خالی همان‌جا پیام می‌دهد', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/case_detail_view.dart',
        'lib/app/pages/matchmaking/views/case_detail_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains('معرفی یا بلاکی برای نمایش وجود ندارد.'));
        expect(source, contains('_introReportHasNoData'));
      }
    });
  });

  group('جستجوی هوشمند — حداکثر یک گزینه برای متقاضی', () {
    test('هر دو نما بر اساس نقش، پایان‌نقطه را انتخاب می‌کنند', () {
      for (final name in [
        'lib/app/pages/matchmaking/views/smart_search_desktop_view.dart',
        'lib/app/pages/customer/smart_search_mobile_view.dart',
      ]) {
        final source = File(name).readAsStringSync();
        // متقاضی لاگین‌شده → جستجوی خودش با یک نتیجه
        expect(source, contains('_ownCustomer'));
        expect(source, contains('mySmartSearch(topN: 1)'));
        // کارکنان → همان جستجوی کارشناسی با چند نتیجه
        expect(source, contains('adminSmartSearch('));
        expect(source, contains('topN: 5'));
      }
    });

    test('دادهٔ دمو هرگز به متقاضی نشان داده نمی‌شود', () {
      final source = File(
        'lib/app/pages/matchmaking/views/smart_search_desktop_view.dart',
      ).readAsStringSync();
      // در حالت خود متقاضی، جای خالی و معیارهای دمو حذف می‌شوند
      expect(source, contains('_EmptyOwnResult'));
      expect(source, contains('own ? const [] : _demoCriteria'));
      // نوار سهمیه فقط برای متقاضی است
      expect(source, contains('if (own) _quotaStrip(context)'));
    });

    test('بک‌اند هم نتیجهٔ متقاضی را به یک نفر محدود می‌کند', () {
      final source = File(
        'lib/../../customers/smart_search_api.py',
      ).readAsStringSync();
      expect(source, contains('top_n = max(1, min(top_n, 1))'));
    });
  });

  group('گزارش معرفی‌ها و سخت‌گیری — پایان‌نقطه‌های خود متقاضی', () {
    test('گزارش معرفی‌ها برای مشتری از my-case خوانده می‌شود', () {
      final service = File(
        'lib/app/services/services/matchmaking/acquaintance_service.dart',
      ).readAsStringSync();

      expect(service, contains('/matchmaking/my-case/acquaintance-status/'));
      expect(service, contains('/matchmaking/my-case/cancelled-requests/'));
      expect(service, contains('/matchmaking/my-case/search-blocks/'));
    });

    test('سخت‌گیری خود متقاضی از customers/my خوانده می‌شود', () {
      final service = File(
        'lib/app/services/services/matchmaking/smart_match_service.dart',
      ).readAsStringSync();

      expect(service, contains('/customers/my/redline-diagnosis/'));
      expect(service, contains('/customers/my/redline-users/'));
    });

    test(
      'صفحهٔ گزارش معرفی‌ها بر اساس نقش، پایان‌نقطهٔ درست را صدا می‌زند',
      () {
        final source = File(
          'lib/app/pages/matchmaking/views/case_intro_report_view.dart',
        ).readAsStringSync();

        // کارشناس → سه پایان‌نقطهٔ staff؛ مشتری → سه پایان‌نقطهٔ my
        expect(source, contains('_service.caseAcquaintanceStatus('));
        expect(source, contains('_service.myCaseAcquaintanceStatus()'));
        expect(source, contains('_service.myCancelledRequests()'));
        expect(source, contains('_service.mySearchBlocks()'));
      },
    );

    test('صفحهٔ سخت‌گیری برای مشتری دکمهٔ تحلیل دو نفره ندارد', () {
      for (final name in [
        'lib/app/pages/customer/strictness_result/strictness_result_view.dart',
        'lib/app/pages/customer/strictness_result/strictness_result_section.dart',
      ]) {
        final source = File(name).readAsStringSync();
        expect(source, contains('_ownCustomer'));
        // تحلیل دو نفره مخصوص کارکنان است
        expect(source, contains('const SizedBox.shrink()'));
      }
    });
  });

  group('سرویس و provider سایدبار کاستومر', () {
    test('MenuService مسیر customer-sidebar را صدا می‌زند', () {
      final source = File(
        'lib/app/services/services/menu_service.dart',
      ).readAsStringSync();
      expect(source, contains('menus/customer-sidebar/'));
      expect(source, contains('getCustomerSidebarMenus'));
    });

    test('SidebarMenuProvider برای مشتری از همان شاخه استفاده می‌کند', () {
      final source = File(
        'lib/app/providers/sidebar_menu_provider.dart',
      ).readAsStringSync();
      // customerScope دیگر منوها را خالی نمی‌کند؛ شاخهٔ customer را صدا می‌زند.
      expect(source, isNot(contains('skipping for customer')));
      expect(source, contains('getCustomerSidebarMenus'));
      expect(source, contains('_lastIsCustomer'));
    });

    test('شلِ اصلی سایدبار مشتری را با مرکزِ خودش بار می‌کند', () {
      final source = File(
        'lib/app/pages/shell_route_wrapper/shell_route_wrapper.dart',
      ).readAsStringSync();
      expect(source, contains('authProvider.customerCenterId'));
      expect(source, contains('customerScope: customerScope'));
    });
  });

  group('گارد URL — مسیرهای پورتال مشتری بسته نمی‌شوند', () {
    test(
      'مشتری با تایپ URL به پروندهٔ خودش می‌رسد (قفل سایدبار ادمین اجرا نمی‌شود)',
      () {
        expect(
          MenuGuard.blockTarget(
            path: '/customer-dashboard/my-case',
            sidebar: null,
            registry: null,
            customerScope: true,
          ),
          isNull,
        );
      },
    );
  });
}
