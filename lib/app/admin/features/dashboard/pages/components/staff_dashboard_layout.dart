// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/staff_dashboard_layout.dart
//
//  داشبورد کارکنان (ادمین/مشاور/واسط/منشی) — بازسازی «مو به مو» از دو تصویر مرجع.
//
//  قاعدهٔ null: هر تزئین تصویر که فیلد بک‌اند ندارد ساخته نمی‌شود.
//  استوری از /api/v1/stories/feed/ می‌آید (widget نیست، سرویس مستقل است)،
//  KPI از /dashboard/summary/?group=...، جدول‌ها از /dashboard/table/<key>/،
//  نمودارها از /dashboard/analytics/?widget=<key>&...، جمع‌بندی از /insights/.
//
//  اسم‌های واقعی widget ها از dashboard/services/widgets.py می‌آید:
//    section=kpi       → kpi_management / kpi_mediator / kpi_counselor /
//                        kpi_secretary / kpi_global  (هر کاربر فقط یکی)
//    section=hero      → quick_actions (دسترسی سریع)
//    section=main      → recent_referrals, recent_introductions,
//                        overdue_followups, pending_evaluations, my_cases,
//                        recent_assessments, recent_registrations,
//                        incomplete_registrations, cases_need_completion,
//                        center_schedule, mediators_performance,
//                        counselors_performance
//    section=side      → latest_activities, today_sessions,
//                        upcoming_sessions, sessions_calendar
//    section=analytics → map_regions, center_performance (نظرسنجی ۱۰ سوالی),
//                        introduction_status_mix, quick_insights
//    section=bottom    → (کاوشگر به /advanced-reports منتقل شد)
//
//  چیدمان صفحه (بازنگری):
//    ۱. ردیف KPI  (خوش‌آمد حذف شد)
//    ۱٫۵ کارت‌های موسسه (فقط مدیریت کل)
//    ۲. استوری بار
//    ۳. دسترسی سریع
//    ۴. جداول ارجاعات/معرفی‌ها — تب تمام‌عرض
//    ۵. نقشه پرانرژی + نمودارها
//    ۵٫۵ اسلایدشوی تبلیغات (سایز خوش‌آمد، زیر نقشه)
//    ۶. ستون‌های باقی‌ماندهٔ نقش

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_promo_banner.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_kpi_band.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_quick_access.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_region_cards.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_story_bar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_bottom_columns.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_map_section.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

class StaffDashboardLayout extends StatelessWidget {
  const StaffDashboardLayout({super.key, required this.dashboard});

  final DashboardProvider dashboard;

  // ─────────────────────────────────────────────────────────────
  // لیست‌های هر سکشن از رجیستری سرور
  // ─────────────────────────────────────────────────────────────

  /// KPI — سرور فقط یکی می‌فرستد (بر اساس نقش اصلی) ولی همین یکی
  /// چندین آیتم داره (girls, boys, successful_marriages, ...).
  List<DashboardWidgetDef> get _kpiDefs => dashboard.widgetsIn('kpi');

  /// main — جدول‌ها و نمودارهای اصلی.
  List<DashboardWidgetDef> get _mainDefs => dashboard.widgetsIn('main');

  /// side — فعالیت‌ها، جلسات، تقویم.
  List<DashboardWidgetDef> get _sideDefs => dashboard.widgetsIn('side');

  /// analytics — نقشه + نمودارهای تحلیل + جمع‌بندی سریع.
  List<DashboardWidgetDef> get _analyticsDefs =>
      dashboard.widgetsIn('analytics');

  /// ویتِ رجیستریِ این کاربر با کلید داده‌شده؛ null یعنی اعلام نشده.
  DashboardWidgetDef? _defFor(String key) {
    for (final d in [..._mainDefs, ..._sideDefs]) {
      if (d.key == key) return d;
    }
    return null;
  }

  /// باکس فقط با دادهٔ واقعی ساخته می‌شود؛ loading/error دیده می‌شوند.
  bool _visible(DashboardWidgetDef? def) =>
      def != null && !dashboardWidgetIsEmpty(dashboard, def);

  // ─────────────────────────────────────────────────────────────
  // build
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // ریشه فقط پرچم دروازه را گوش می‌دهد؛ اسلات‌ها همین‌جا بازسازی می‌شوند.
    context.watch<DashboardProvider>();
    // دو جدول تمام‌عرض: «آخرین ارجاعات» بالای بخش تحلیل، «آخرین معرفی‌ها»
    // زیر آن — از ستون‌های سه‌تاییِ قدیم خارج شده‌اند (تصمیم کاربر).
    final referralDef = _defFor('recent_referrals');
    final introductionsDef = _defFor('recent_introductions');
    final showReferral = _visible(referralDef);
    final showIntroductions = _visible(introductionsDef);
    final visibleMain = [
      for (final d in _mainDefs)
        if (_visible(d)) d,
    ];
    final visibleSide = [
      for (final d in _sideDefs)
        if (_visible(d)) d,
    ];
    final columnDefs = [
      for (final d in [...visibleMain, ...visibleSide])
        if (!StaffBottomColumns.renderedElsewhere.contains(d.key)) d,
    ];
    // بخش تحلیل فقط وقتی می‌آید که یکی از کارت‌های همان بخش داده داشته باشد.
    const analyticsKeys = {
      'introduction_status_mix',
      'center_performance',
    };
    final showMapSection = _analyticsDefs.any(
      (d) =>
          _visible(d) &&
          (d.kind == 'map' || analyticsKeys.contains(d.key)),
    );

    var step = 0;
    Duration stagger() {
      step += 1;
      return Duration(milliseconds: 70 * step);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── ۰. خوش‌آمد یکپارچه (یک باکس) ───────────────────────
        DashReveal(
          delay: stagger(),
          child: const DashboardHeroRow(),
        ),
        const SizedBox(height: 18),

        // ── ۱. ردیف KPI (بالای بالا) ───────────────────────────
        // سرور بر اساس نقش اصلیِ کاربر، یکی از این‌ها رو می‌ده:
        //   kpi_management / kpi_mediator / kpi_counselor / kpi_secretary
        if (_kpiDefs.any(_visible)) ...[
          DashReveal(
            delay: stagger(),
            child: StaffKpiBand(defs: _kpiDefs),
          ),
          const SizedBox(height: 18),
        ],

        // ── ۱٫۵ کارت‌های موسسه — فقط مدیریت کل، زیر KPI ────────
        DashReveal(delay: stagger(), child: const StaffRegionCards()),

        // ── ۲. استوری بار (زیر کارت‌های KPI) ────────────────────
        DashReveal(delay: stagger(), child: const StaffStoryBar()),
        const SizedBox(height: 18),

        // ── ۳. دسترسی سریع (کاشی‌های نقش‌محور از منوی مجاز) ───
        DashReveal(delay: stagger(), child: const StaffQuickAccess()),
        const SizedBox(height: 18),

        // ── ۴. جداول دوتایی: ارجاعات + معرفی‌ها کنار هم ──────
        if (showReferral && showIntroductions) ...[
          DashReveal(
            delay: stagger(),
            child: StaffTwinTables(
              left: referralDef!,
              right: introductionsDef!,
            ),
          ),
          const SizedBox(height: 18),
        ] else if (showReferral) ...[
          DashReveal(
            delay: stagger(),
            child: SizedBox(
              height: 360,
              child: StaffColumnCard(def: referralDef!, bounded: true),
            ),
          ),
          const SizedBox(height: 18),
        ] else if (showIntroductions) ...[
          DashReveal(
            delay: stagger(),
            child: SizedBox(
              height: 360,
              child: StaffColumnCard(def: introductionsDef!, bounded: true),
            ),
          ),
          const SizedBox(height: 18),
        ],

        // ── ۵. نقشه + وضعیت معرفی‌ها — دقیقاً زیر جداول
        if (showMapSection) ...[
          DashReveal(delay: stagger(), child: const StaffMapSection()),
          const SizedBox(height: 18),
        ],

        // ── ۵٫۵ اسلایدشوی تبلیغات (سایز خوش‌آمد، زیر نقشه) ───
        DashReveal(
          delay: stagger(),
          child: const DashboardPromoBanner(),
        ),
        const SizedBox(height: 18),

        // ── ۶. ستون‌های باقی‌ماندهٔ نقش ───────────────────────
        if (columnDefs.isNotEmpty) ...[
          DashReveal(
            delay: stagger(),
            child: StaffBottomColumns(
              mainDefs: visibleMain,
              sideDefs: visibleSide,
            ),
          ),
          const SizedBox(height: 18),
        ],

        // کاوشگر «تحلیل داده‌ها» به /advanced-reports منتقل شد.
        const SizedBox(height: 36),
      ],
    );
  }
}
