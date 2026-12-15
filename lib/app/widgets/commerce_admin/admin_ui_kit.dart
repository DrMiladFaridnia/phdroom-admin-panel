// lib/app/widgets/commerce_admin/admin_ui_kit.dart
//
// ════════════════════════════════════════════════════════════════════════
//  مرجع واحد استایل پنل ادمین (Admin UI Kit)
//    • ساختار صفحه/جدول/فیلتر/پیجینیشن  ← blog_management_desktop_view
//    • کارت‌های KPI                      ← تخفیف‌ها (discounts_admin_view)
//    • حالت موبایل (اندروید)             ← کارت‌برگشی مثل اپ موبایل اخبار
//    • بج وضعیت / فرمت پول و تاریخ       ← commerce_admin_shared
//
//  قانون: هیچ صفحهٔ ادمینی جدول، فیلتر، KPI، خالی، پیجینیشن یا اینپوت
//  دست‌ساز نمی‌سازد؛ همه از این فایل ارث می‌برند. اندازه فونت‌ها فقط از
//  AdminText (مقیاس ثابت) خوانده می‌شود.
//
//  آناتومی:
//    AdminPage
//      ├─ kpis   : [AdminKpiData]                    (اختیاری — سبک تخفیف)
//      ├─ filter : AdminFilterBar(children:[...])    (بدون لیبل بالای فیلدها)
//      └─ child  : AdminTableBox(columns, rows)      (تایتل داخلی ندارد؛
//                                                     عنوان صفحه در تاپ‌بار
//                                                     شل از routeBreadcrumbMap)
//
//  هر ردیف = AdminRowData؛ سلول iام با flex/alignment ستون iام تزریق می‌شود
//  (هماهنگی هدر/بدنه تضمینی است) و موبایل با `mobile` کارت می‌سازد.
//
//  ── حالت موبایل (عرض < AdminTokens.mobileBreakpoint) ──
//  هیچ بخشی «ثابت» نیست: صفحه یک اسکرول عمودی واحد روی پس‌زمینهٔ اسکافولد
//  است (بدون کادرِ سفیدِ AdminPageِ دسکتاپ؛ حاشیهٔ ۱۶ مثل موبایلِ لیست پرونده‌ها).
//    • کارت‌های KPI در موبایل اصلاً ساخته نمی‌شوند.
//    • فیلتربار = سرچ + چیپ «فیلتر»؛ بقیهٔ کنترل‌ها فقط داخل شیتِ فیلتر
//      (modal bottom sheet) دیده می‌شوند و آزادانه روی صفحه نیستند.
//      تب‌ها بیرونِ فیلتربارند و همان‌جا قابل‌مشاهده می‌مانند.
//    • ردیف‌های جدول: کارت‌به‌کارت با آناتومی «کارت رکورد» (مرجع:
//      records_page) — سرِ کارت = مربعِ شماره (یا تامبنیل ردیف) + عنوان و
//      زیرش حداکثر دو سطرِ کوچک «برچسب مقدار»؛ در انتهای سطر بجِ وضعیت و
//      سه‌نقطه. سپس نوارِ اطلاعاتِ سه‌ستونه (آیکن/برچسب/مقدار با جداکنندهٔ
//      عمودی)، ردیفِ «بازکردن اطلاعات» (ترکِ پیشرفت + برچسب + چیونِ دایرهای
//      — جمع‌شده رو به راست، باز شده ۹۰° می‌چرخد) و پنلِ جزئیات: باقیِ
//      فیلدها + دکمه‌های مشاهده/ویرایش/حذف. همهٔ رنگ‌ها از توکن‌های تم.
//    • دکمه‌های عملیاتِ ردیف روی کارت نمایش داده نمی‌شوند؛ کیت همان
//      AdminRowActionIcon/AdminRowActions های سلول «عملیات» را خودش می‌خواند و
//      زیر منوی سه‌نقطه (AdminCardMenuButton) می‌چیند — بدون تغییر در صفحه‌ها.
//      صفحه می‌تواند با `AdminRowData(actions: [...])` لیست را صریح بدهد.
//    • دکمهٔ اصلی (ایجاد/افزودن) از فیلتربار بیرون می‌آید و به‌صورت قرصی
//      شناور در پایین صفحه پین می‌شود (AdminButton primary خودش را در
//      AdminMobileFabScope ثبت می‌کند؛ ثبت در فاز layout اتفاق می‌افتد و
//      شل بعد از فریم مهر/بسته‌بندی می‌کند) — همیشه پایین، بدون تغییر صفحه‌ها.
// ════════════════════════════════════════════════════════════════════════

import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_desktop_layout.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

export 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_desktop_layout.dart';

// ============================================================
// 🎨 توکن‌ها و مقیاس تایپوگرافی ثابت
// ============================================================

abstract final class AdminTokens {
  static const font = 'Vazirmatn';

  static const card = Colors.white;
  static const ink = Color(0xFF0F2744);
  static const muted = Color(0xFF6B7C93);
  static const border = Color(0xFFE2E8F0);
  static const headerBg = Color(0xFFF5F8FC);

  static const blue = Color(0xFF1769E0);
  static const blueHover = Color(0xFF115BC0);
  static const bluePale = Color(0xFFE9F1FE);
  static const hoverPale = Color(0xFFEFF4FB);
  static const rowIcon = Color(0xFF5A6B85);
  static const green = Color(0xFF18A879);
  static const greenPale = Color(0xFFE6F7F0);
  static const red = Color(0xFFF0445E);
  static const redPale = Color(0xFFFDECEF);
  static const orange = Color(0xFFF5A623);
  static const orangePale = Color(0xFFFEF3E2);
  static const purple = Color(0xFF7B4CE2);
  static const purplePale = Color(0xFFF2ECFE);
  static const teal = Color(0xFF0E9F94);
  static const tealPale = Color(0xFFE4F6F4);
  static const pink = Color(0xFFE0567F);
  static const pinkPale = Color(0xFFFDEAEF);

  /// لهجه‌های تکمیلی کیت «دفتر شفاف» — برای بج/KPI وقتی تم اولیه کافی نیست.
  static const mint = Color(0xFF0D9488);
  static const mintPale = Color(0xFFCCFBF1);
  static const coral = Color(0xFFE11D48);
  static const coralPale = Color(0xFFFFE4E6);
  static const indigo = Color(0xFF4338CA);
  static const indigoPale = Color(0xFFE0E7FF);
  static const sky = Color(0xFF0EA5E9);
  static const skyPale = Color(0xFFE0F2FE);

  static const radius = 16.0;
  static const radiusSm = 12.0;
  static const radiusLg = 22.0;
  static const radiusXl = 28.0;
  static const radiusPill = 999.0;
  static const gap = 12.0;
  static const sectionGap = 16.0;
  static const rowHeight = 60.0;
  static const headerRowHeight = 54.0;
  static const inputHeight = 44.0;

  /// فاصلهٔ افقی بین ستون‌های جدول — هیچ سلولی نباید به سلول مجاور بچسبد.
  static const cellSpacing = 16.0;

  static const pageBreakpoint = 1100.0;
  static const filterWrapBreakpoint = 1020.0;
  static const mobileBreakpoint = 640.0;

  static const animFast = Duration(milliseconds: 160);
  static const animMed = Duration(milliseconds: 240);

  static BoxDecoration box() => BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  );

  /// سطح کارت/باکس — دفتر شفاف با سایهٔ دولایه و ته‌رنگ تم.
  static BoxDecoration surface(
    BuildContext context, {
    double radius = radiusLg,
    Color? color,
    bool softFill = false,
  }) {
    final fill = color ??
        (softFill
            ? Color.alphaBlend(
                context.primary.withValues(alpha: 0.045),
                context.cardBackground,
              )
            : context.cardBackground);
    return BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Color.alphaBlend(
          context.primary.withValues(alpha: 0.06),
          context.outlineVariant.withValues(alpha: 0.9),
        ),
      ),
      boxShadow: softShadow(context),
    );
  }

  /// پوستهٔ مخصوص جدول: نوار نور بالا + عمق بیشتر.
  static BoxDecoration ledgerShell(BuildContext context) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radiusXl),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.alphaBlend(
            context.primary.withValues(alpha: 0.055),
            context.cardBackground,
          ),
          context.cardBackground,
        ],
        stops: const [0, 0.18],
      ),
      border: Border.all(
        color: Color.alphaBlend(
          context.primary.withValues(alpha: 0.10),
          context.outlineVariant,
        ),
      ),
      boxShadow: [
        BoxShadow(
          color: context.primary.withValues(alpha: 0.08),
          blurRadius: 28,
          offset: const Offset(0, 14),
          spreadRadius: -10,
        ),
        ...softShadow(context),
      ],
    );
  }

  static List<BoxShadow> softShadow(BuildContext context) => [
    BoxShadow(
      color: context.cardShadowColor.withValues(alpha: 0.07),
      blurRadius: 22,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: context.primary.withValues(alpha: 0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> liftShadow(BuildContext context, Color accent) => [
    BoxShadow(
      color: accent.withValues(alpha: 0.28),
      blurRadius: 20,
      offset: const Offset(0, 8),
      spreadRadius: -2,
    ),
    BoxShadow(
      color: accent.withValues(alpha: 0.10),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];
}

/// مقیاس ثابت فونت — تنها منبع سایز در همه صفحات ادمین.
///
/// سرتیتر/زیرتیتر از دیالوگ مرجع
/// `simple_story_settings_dialog.dart` استخراج شده‌اند؛ هیچ صفحه/دیالوگی
/// نباید برای این دو نقش سایز یا وزن جدا بسازد.
abstract final class AdminText {
  static const kpiLabel = 11.5;
  static const kpiValue = 24.0;
  static const field = 14.5; // متن اینپوت/درراپ/سرستون/سلول
  static const cell = 14.5;
  static const cardTitle = 16.5; // عنوان کارت / گزینه
  static const caption = 10.5; // زیرمتن‌های خیلی ریز (ساعت، کد)
  static const button = 13.0;
  static const emptyTitle = 17.0;

  /// سرتیتر بخش/فیلد (مثل «عنوان استوری»)
  static const sectionTitle = 17.0;

  /// زیرتیتر راهنما زیر سرتیتر (مثل «همان چیزی که بیننده…»)
  static const sectionHelp = 13.0;

  /// عنوان گزینهٔ انتخابی داخل کارت
  static const optionTitle = 16.5;

  /// توضیح گزینهٔ انتخابی
  static const optionDesc = 13.5;

  /// عنوان دیالوگ / شیت
  static const dialogTitle = 25.0;

  /// زیرتیتر دیالوگ / شیت
  static const dialogSubtitle = 13.0;

  static TextStyle ts(
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.4,
  }) => TextStyle(
    fontFamily: AdminTokens.font,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle get body => ts(cell, FontWeight.w500, AdminTokens.ink);
  static TextStyle get bodyBold => ts(cell, FontWeight.w700, AdminTokens.ink);
  static TextStyle get soft => ts(field, FontWeight.w500, AdminTokens.muted);
  static TextStyle get header =>
      ts(sectionTitle, FontWeight.w800, AdminTokens.ink);
  static TextStyle get headerHelp =>
      ts(sectionHelp, FontWeight.w500, AdminTokens.muted);
  static TextStyle get choiceTitle =>
      ts(optionTitle, FontWeight.w800, AdminTokens.ink);
  static TextStyle get choiceDesc =>
      ts(optionDesc, FontWeight.w500, AdminTokens.muted);
  static TextStyle get modalTitle =>
      ts(dialogTitle, FontWeight.w800, AdminTokens.ink);
  static TextStyle get modalSubtitle =>
      ts(dialogSubtitle, FontWeight.w500, AdminTokens.muted);
}

// ============================================================
// 🧱 اسکلت صفحه
// ============================================================

/// عنوان صفحه داخل این کیت نیست؛ تاپ‌بار/ breadcrumb شل از
/// `routeBreadcrumbMap` (shell_route_wrapper/models) ساخته می‌شود.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.child,
    this.kpis,
    this.filter,
    this.loading = false,
    this.error = '',
    this.empty = false,
    this.emptyTitle = 'موردی یافت نشد',
    this.emptySubtitle = 'فیلترها یا عبارت جستجو را تغییر دهید',
    this.onRetry,
  });

  final Widget child;
  final List<AdminKpiData>? kpis;
  final Widget? filter;
  final bool loading;
  final String error;
  final bool empty;
  final String emptyTitle;
  final String emptySubtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: LayoutBuilder(
          builder: (context, c) {
            final body = _AdminBody(
              loading: loading,
              error: error,
              empty: empty,
              emptyTitle: emptyTitle,
              emptySubtitle: emptySubtitle,
              onRetry: onRetry,
              child: child,
            );
            // ── موبایل ──
            // بدون کادرِ سفیدِ دسکتاپ: اسکرول عمودی واحد روی پس‌زمینهٔ
            // اسکافولد با حاشیهٔ ۱۶ (مثل موبایلِ لیست پرونده‌ها) و قرصِ
            // شناورِ پایین؛ کارت‌های KPI اصلاً ساخته نمی‌شوند.
            if (c.maxWidth < AdminTokens.mobileBreakpoint) {
              return _AdminMobileLayout(filter: filter, body: body);
            }
            // ── دسکتاپ / تبلت ──
            // حاشیهٔ بالا صفر است تا کادر سفید به نوار ناوبری بالایی بچسبد.
            // compact فقط با عرض پنجره ≥ 1024 (نه عرض محتوای بعد از سایدبار).
            final compact = AdminDesktopLayout.isCompactOf(context);
            final desktopWindow = AdminDesktopLayout.isDesktopOf(context);
            final chromeGap = compact ? 10.0 : AdminTokens.sectionGap;
            final pad = compact
                ? const EdgeInsets.fromLTRB(14, 10, 14, 8)
                : const EdgeInsets.fromLTRB(18, 18, 18, 10);

            Widget kpiBlock() {
              if (kpis == null) return const SizedBox.shrink();
              return LayoutBuilder(
                builder: (context, kc) => AdminKpiRow(
                  cards: kpis!,
                  // ۲×۲ فقط زیر دسکتاپ پنجره؛ روی دسکتاپ همیشه یک ردیف.
                  compact: !desktopWindow &&
                      kc.maxWidth < AdminTokens.filterWrapBreakpoint,
                ),
              );
            }

            final surfaceChild = compact
                ? NestedScrollView(
                    headerSliverBuilder: (context, _) => [
                      if (kpis != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: chromeGap),
                            child: kpiBlock(),
                          ),
                        ),
                      if (filter != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: chromeGap),
                            child: filter!,
                          ),
                        ),
                    ],
                    body: body,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (kpis != null) ...[
                        kpiBlock(),
                        SizedBox(height: chromeGap),
                      ],
                      if (filter != null) ...[
                        filter!,
                        SizedBox(height: chromeGap),
                      ],
                      Expanded(child: body),
                    ],
                  );

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: DecoratedBox(
                decoration: AdminTokens.surface(context),
                child: Padding(padding: pad, child: surfaceChild),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// به جدول می‌گوید که در موبایل داخل اسکرولِ صفحه نشسته است (ارتفاع نامحدود)،
/// پس به‌جای `ListView` یک `Column` کارت می‌سازد.
class AdminMobileScrollScope extends InheritedWidget {
  const AdminMobileScrollScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AdminMobileScrollScope>()
          ?.enabled ??
      false;

  @override
  bool updateShouldNotify(AdminMobileScrollScope oldWidget) =>
      enabled != oldWidget.enabled;
}

// ============================================================
// 📱 شل موبایل — اسکرول واحد + دکمهٔ اصلیِ شناور پایین
// ============================================================

/// ثبت‌نامِ دکمه‌های اصلیِ (primary) فیلتربار برای حالت موبایل.
///
/// `AdminButton` با kind اصلی، وقتی داخل `AdminMobileFabScope` ساخته شود،
/// خودش را اینجا ثبت می‌کند و `SizedBox.shrink` برمی‌گرداند؛
/// `_AdminMobileLayout` آن‌ها را قرصیِ شناور پایین صفحه می‌چیند.
///
/// چون بیشترِ صفحه‌ها فیلتربار را داخل `LayoutBuilder` می‌سازند و ثبتِ
/// دکمه‌ها در فاز layout (بعد از buildِ شل) اتفاق می‌افتد، شل در پایانِ
/// هر فریم `commit` می‌زند. حذفِ ثبت‌های کهنه فقط وقتی انجام می‌شود که
/// صفحه فیلتربار را از نو ساخته باشد (`prune`) — rebuildهای خودِ شل
/// ثبتِ مجدد ندارند و نباید قرص‌ها را خالی کنند.
class AdminFabController {
  final Map<String, AdminButton> _latest = {};
  final Map<String, int> _gen = {};
  Map<String, AdminButton> _rendered = {};
  int generation = 0;

  void register(String key, AdminButton button) {
    _latest[key] = button;
    _gen[key] = generation;
  }

  List<AdminButton> get current => [for (final b in _latest.values) b];

  /// بسته‌بندیِ پایانِ فریم؛ true اگر لیستِ قرص‌ها یا نمونهٔ دکمه‌ای عوض
  /// شده باشد (ظهور/حذف/تازه‌شدن closure) تا شل نوار پایین را rebuild کند.
  bool commit({required bool prune}) {
    if (prune) {
      _gen.removeWhere((_, g) => g != generation);
      _latest.removeWhere((k, _) => !_gen.containsKey(k));
    }
    var changed = _latest.length != _rendered.length;
    if (!changed) {
      for (final e in _latest.entries) {
        if (!identical(_rendered[e.key], e.value)) {
          changed = true;
          break;
        }
      }
    }
    if (changed) _rendered = Map.of(_latest);
    generation++;
    return changed;
  }
}

/// InheritedWidget — به `AdminButton` می‌گوید موبایل است و دکمهٔ اصلی
/// باید به نوار شناور پایین منتقل شود.
class AdminMobileFabScope extends InheritedWidget {
  const AdminMobileFabScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AdminFabController controller;

  static AdminFabController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AdminMobileFabScope>()
      ?.controller;

  @override
  bool updateShouldNotify(AdminMobileFabScope oldWidget) =>
      controller != oldWidget.controller;
}

class _AdminMobileLayout extends StatefulWidget {
  const _AdminMobileLayout({required this.filter, required this.body});

  final Widget? filter;
  final Widget body;

  @override
  State<_AdminMobileLayout> createState() => _AdminMobileLayoutState();
}

class _AdminMobileLayoutState extends State<_AdminMobileLayout> {
  final AdminFabController _fab = AdminFabController();
  Widget? _lastFilter;

  /// شل ادمین همین فاصله را با Padding پایین محتوا می‌دهد؛
  /// دوباره بلند کردن FAB باعث می‌شود دکمه وسط صفحه بنشیند.
  double _footerLift(BuildContext context) => 0;

  @override
  Widget build(BuildContext context) {
    // ثبتِ دکمه‌های اصلی (فیلتربارهای LayoutBuilder-دار) در فاز layout
    // این ساخت اتفاق می‌افتد؛ پس پایانِ همان فریم پاس را مهر می‌کنیم.
    // فیلتربارِ تازه (نسلِ یکی‌شدهٔ widget.filter) یعنی صفحه از نو ساخته
    // شده و همهٔ دکمه‌های زنده دوباره ثبت می‌شوند — فقط آنوقت حذفِ
    // کهنه‌ها امن است؛ rebuildهای خودِ شل ثبتِ مجدد ندارند.
    final prune = !identical(_lastFilter, widget.filter);
    _lastFilter = widget.filter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_fab.commit(prune: prune)) setState(() {});
    });
    final footerLift = _footerLift(context);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final narrow = MediaQuery.sizeOf(context).width < 420;
    // باریک: FAB دو ردیف می‌شود و تب/کارت آخر را می‌پوشاند.
    final scrollBottom = (narrow ? 176.0 : 110.0) + footerLift + safeBottom;
    final fabBottom = 18.0 + footerLift + safeBottom;
    return AdminMobileFabScope(
      controller: _fab,
      child: Stack(
        children: [
          Positioned.fill(
            child: AdminMobileScrollScope(
              enabled: true,
              child: SingleChildScrollView(
                // حاشیه‌ها مثل موبایلِ لیست پرونده‌ها: ۱۶ افقی روی
                // پس‌زمینهٔ اسکافولد (بدون کادر سفید)؛ پایینِ خالی تا
                // آخرین کارت زیرِ دکمهٔ شناور / فوتر پنهان نماند.
                padding: EdgeInsets.fromLTRB(16, 10, 16, scrollBottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.filter != null) ...[
                      widget.filter!,
                      const SizedBox(height: AdminTokens.gap),
                    ],
                    widget.body,
                  ],
                ),
              ),
            ),
          ),
          // RTL: start = راست — بالای فوتر شناور شل، نه زیر آن.
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: fabBottom,
            child: Builder(
              builder: (context) {
                final buttons = _fab.current;
                if (buttons.isEmpty) return const SizedBox.shrink();
                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final b in buttons) _AdminFabPill(button: b),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// قرصِ شناور پایین — همان لیبل/آیکن/اکشن `AdminButton` اصلی، با تم خودکار.
class _AdminFabPill extends StatelessWidget {
  const _AdminFabPill({required this.button});

  final AdminButton button;

  @override
  Widget build(BuildContext context) {
    final enabled = button.onPressed != null;
    final ghost = button.kind == AdminButtonKind.ghost;
    final bg = ghost ? context.cardBackground : context.primary;
    final fg = ghost ? context.onSurface : Colors.white;
    final iconBg = ghost
        ? context.primary.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.18);
    final iconFg = ghost ? context.primary : Colors.white;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: ghost
              ? Border.all(color: context.outlineVariant)
              : null,
          boxShadow: AdminTokens.liftShadow(context, context.primary),
        ),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: button.onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(button.icon, size: 16, color: iconFg),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    button.label,
                    style: AdminText.ts(15, FontWeight.w800, fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminBody extends StatelessWidget {
  const _AdminBody({
    required this.loading,
    required this.error,
    required this.empty,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.child,
    this.onRetry,
  });

  final bool loading;
  final String error;
  final bool empty;
  final String emptyTitle;
  final String emptySubtitle;
  final Widget child;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(
        child: SizedBox(
          width: 42,
          height: 42,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: context.primary,
          ),
        ),
      );
    }
    if (error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.error.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.error.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(
                  IconsaxPlusLinear.danger,
                  size: 30,
                  color: context.error.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                error,
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  AdminText.emptyTitle,
                  FontWeight.w800,
                  context.onSurface,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 18),
                AdminButton(
                  label: 'تلاش مجدد',
                  icon: IconsaxPlusLinear.refresh,
                  kind: AdminButtonKind.ghost,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (empty) {
      return AdminEmptyState(
        title: emptyTitle, subtitle: emptySubtitle);
    }
    return child;
  }
}

// ============================================================
// 📊 کارت‌های KPI — سبک صفحهٔ تخفیف‌ها
// ============================================================

enum KpiTone { blue, green, red, orange, purple, teal, pink }

class AdminKpiData {
  const AdminKpiData({
    required this.label,
    required this.value,
    required this.icon,
    this.tone = KpiTone.blue,
    this.note,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final KpiTone tone;
  final String? note;

  /// null یعنی کارت فقط‌نمایشی است.
  final VoidCallback? onTap;

  /// رنگ‌های کارت از پالت تم خوانده می‌شوند (با تغییر تم عوض می‌شوند).
  (Color, Color) colors(BuildContext context) => switch (tone) {
    KpiTone.blue => (context.primary, context.primaryContainer),
    KpiTone.green => (context.greenColor, context.greenStatusContainer),
    KpiTone.red => (context.redColor, context.redStatusContainer),
    KpiTone.orange => (context.orangeColor, context.orangeContainer),
    KpiTone.purple => (context.purpleColor, context.purpleContainer),
    KpiTone.teal => (context.cyan, context.cyanContainer),
    KpiTone.pink => (context.redColor, context.redStatusContainer),
  };
}

class AdminKpiRow extends StatelessWidget {
  const AdminKpiRow({super.key, required this.cards, this.compact = false});

  final List<AdminKpiData> cards;

  /// چیدمان ۲×۲ فقط برای تبلت/دیالوگ (عرض پنجره < 1024). روی دسکتاپ نادیده
  /// گرفته می‌شود تا کارت‌ها هرگز زیر هم نروند.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final chip = AdminDesktopLayout.isCompactOf(context);
    final desktop = AdminDesktopLayout.isDesktopOf(context);
    final gap = chip ? 8.0 : 14.0;

    // ۲×۲ فقط وقتی پنجره دسکتاپ نیست (موبایل/تبلت یا دیالوگ باریک).
    if (!desktop && compact && cards.length > 2) {
      final half = (cards.length / 2).ceil();
      return Column(
        children: [
          Row(children: _rowCards(cards.sublist(0, half), chip: false, gap: gap)),
          const SizedBox(height: 12),
          Row(children: _rowCards(cards.sublist(half), chip: false, gap: gap)),
        ],
      );
    }
    return Row(children: _rowCards(cards, chip: chip, gap: gap));
  }

  List<Widget> _rowCards(
    List<AdminKpiData> list, {
    required bool chip,
    required double gap,
  }) =>
      [
        for (int i = 0; i < list.length; i++) ...[
          Expanded(
            child: chip
                ? _AdminKpiChip(data: list[i])
                : AdminKpiCard(data: list[i]),
          ),
          if (i != list.length - 1) SizedBox(width: gap),
        ],
      ];
}

/// چیپ کم‌ارتفاع آمار برای دسکتاپ compact — آیکن + عنوان + عدد در یک خط.
class _AdminKpiChip extends StatelessWidget {
  const _AdminKpiChip({required this.data});

  final AdminKpiData data;

  @override
  Widget build(BuildContext context) {
    final (accent, pale) = data.colors(context);
    final radius = BorderRadius.circular(AdminTokens.radiusSm);
    final chip = Container(
      height: AdminDesktopLayout.compactKpiHeight,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: radius,
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.08),
          context.cardBackground,
        ),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              data.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                11.5,
                FontWeight.w600,
                context.onSurfaceVariant,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (data.value.isNotEmpty)
            Text(
              data.value,
              maxLines: 1,
              style: AdminText.ts(
                16,
                FontWeight.w900,
                context.onSurface,
                height: 1.1,
              ),
            ),
          if (data.note != null && data.note!.isNotEmpty) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: pale,
                borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
              ),
              child: Text(
                data.note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(10, FontWeight.w700, accent, height: 1.1),
              ),
            ),
          ],
        ],
      ),
    );
    if (data.onTap == null) return chip;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: data.onTap,
        borderRadius: radius,
        child: chip,
      ),
    );
  }
}

class AdminKpiCard extends StatelessWidget {
  const AdminKpiCard({super.key, required this.data, this.compact = false});

  final AdminKpiData data;

  /// نسخهٔ جمع‌وجور (فقط دیالوگ‌ها؛ موبایلِ صفحات ادمین KPI نمایش نمی‌دهد).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (accent, pale) = data.colors(context);
    final hasNote = data.note != null && data.note!.isNotEmpty;
    final pad = compact ? 12.0 : 16.0;
    final radius = BorderRadius.circular(AdminTokens.radiusLg);
    // ارتفاع ثابت باید از آیکن+مقدار+نوت جا بدهد؛ ۱۳۶ روی وب با
    // متریک Vazirmatn حدود ۱px کم می‌آورد و BOTTOM OVERFLOW می‌دهد.
    final card = Container(
      height: compact ? 118 : 142,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color.alphaBlend(accent.withValues(alpha: 0.10), context.cardBackground),
            context.cardBackground,
            Color.alphaBlend(accent.withValues(alpha: 0.04), context.cardBackground),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
        boxShadow: AdminTokens.softShadow(context),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // هالهٔ تزئینی گوشه
            PositionedDirectional(
              end: -18,
              top: -22,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.10),
                ),
              ),
            ),
            PositionedDirectional(
              end: 10,
              bottom: -28,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.06),
                ),
              ),
            ),
            // ریل رنگی شروع کارت (RTL-aware)
            PositionedDirectional(
              start: 0,
              top: 14,
              bottom: 14,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accent, accent.withValues(alpha: 0.35)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad + 8, pad, pad, pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: compact ? 32 : 38,
                        height: compact ? 32 : 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [accent, Color.lerp(accent, Colors.black, 0.18)!],
                          ),
                          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                          boxShadow: AdminTokens.liftShadow(context, accent),
                        ),
                        child: Icon(
                          data.icon,
                          size: compact ? 15 : 17,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          data.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            compact ? AdminText.kpiLabel : 12.5,
                            FontWeight.w600,
                            context.onSurfaceVariant,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (data.value.isNotEmpty)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        data.value,
                        maxLines: 1,
                        style: AdminText.ts(
                          compact ? 22 : AdminText.kpiValue + 2,
                          FontWeight.w900,
                          context.onSurface,
                          height: 1.1,
                        ),
                      ),
                    ),
                  if (hasNote) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pale,
                        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
                        border: Border.all(color: accent.withValues(alpha: 0.22)),
                      ),
                      child: Text(
                        data.note!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          compact ? 10.5 : 11.5,
                          FontWeight.w700,
                          accent,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (data.onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: data.onTap,
        borderRadius: radius,
        child: card,
      ),
    );
  }
}

// ============================================================
// 🔎 فیلتربار + اینپوت‌ها — سبک اخبار، تک‌باکس
// ============================================================

class AdminFilterBar extends StatelessWidget {
  const AdminFilterBar({
    super.key,
    required this.children,
    this.narrow = false,
  });

  final List<Widget> children;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // ── موبایل (داخل شلِ موبایلِ AdminPage) ──
        // فقط سرچ + چیپ «فیلتر» آزادانه دیده می‌شوند؛ بقیهٔ کنترل‌ها
        // داخل شیتِ فیلتر می‌نشینند. دکمهٔ primary همچنان ساخته می‌شود
        // (خودش shrink می‌شود) تا در AdminMobileFabScope ثبت شده و
        // پایینِ صفحه شناور شود. دیالوگ‌ها/ستون‌های آزاد این شاخه را
        // نمی‌گیرند چون AdminMobileScrollScope ندارند.
        if (AdminMobileScrollScope.of(context) &&
            c.maxWidth < AdminTokens.mobileBreakpoint) {
          final (search, sheetKids, floating) = _splitMobile(children);
          return Row(
            children: [
              if (search != null)
                Expanded(child: search)
              else if (sheetKids.isNotEmpty)
                const Spacer(),
              if (sheetKids.isNotEmpty) ...[
                const SizedBox(width: 10),
                _AdminFilterChip(
                  onTap: () => _openFilterSheet(context, sheetKids),
                ),
              ],
              ...floating,
            ],
          );
        }
        // ── دسکتاپ / تبلت / دیالوگ ──
        // روی دسکتاپ پنجره (≥1024) همیشه یک ردیف؛ Wrap فقط زیر دسکتاپ.
        final desktopWindow = AdminDesktopLayout.isDesktopOf(context);
        final compact = AdminDesktopLayout.isCompactOf(context);
        final gap = compact ? 8.0 : 12.0;
        final toolbar = desktopWindow || !(narrow || c.maxWidth < 980)
            ? Row(
                children: [
                  for (int i = 0; i < children.length; i++) ...[
                    _toolbarSlot(children[i]),
                    if (i != children.length - 1) SizedBox(width: gap),
                  ],
                ],
              )
            : Wrap(spacing: 12, runSpacing: 12, children: children);

        // compact: بدون باکس جدا — فقط ردیف ابزار.
        if (compact) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: toolbar,
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                Color.alphaBlend(
                  context.primary.withValues(alpha: 0.06),
                  context.cardBackground,
                ),
                context.cardBackground,
              ],
            ),
            border: Border.all(
              color: Color.alphaBlend(
                context.primary.withValues(alpha: 0.10),
                context.outlineVariant,
              ),
            ),
            boxShadow: AdminTokens.softShadow(context),
          ),
          child: toolbar,
        );
      },
    );
  }

  /// اگر صفحه سرچ را Expanded نکرده بود، روی ردیف دسکتاپ Flexible می‌شود.
  static Widget _toolbarSlot(Widget child) {
    if (child is Expanded || child is Flexible || child is Spacer) {
      return child;
    }
    if (child is AdminSearchField) {
      return Flexible(child: child);
    }
    return child;
  }

  /// تفکیک فرزندان برای موبایل: اینپوت جستجو (حتی داخل پوششِ تک‌فرزند،
  /// با عرضِ بازماس‌شده تا داخل Expanded پر شود)، بقیهٔ کنترل‌ها به شیت،
  /// و دکمه‌های primary که باید ساخته شوند تا در FAB ثبت شوند.
  static (AdminSearchField?, List<Widget>, List<Widget>) _splitMobile(
    List<Widget> kids,
  ) {
    AdminSearchField? search;
    final sheet = <Widget>[];
    final floating = <Widget>[];
    for (final w in kids) {
      final field = _unwrapSearch(w);
      if (field != null) {
        search ??= AdminSearchField(
          controller: field.controller,
          hint: field.hint,
          onChanged: field.onChanged,
          onSubmitted: field.onSubmitted,
        );
        continue;
      }
      if (w is AdminButton &&
          (w.kind == AdminButtonKind.primary ||
              (w.mobileFab && w.kind == AdminButtonKind.ghost))) {
        floating.add(w);
        continue;
      }
      sheet.add(w);
    }
    return (search, sheet, floating);
  }

  static AdminSearchField? _unwrapSearch(Widget w) {
    if (w is AdminSearchField) return w;
    if (w is SingleChildRenderObjectWidget) {
      final child = w.child;
      if (child != null) return _unwrapSearch(child);
    }
    return null;
  }

  /// شیتِ فیلتر — همهٔ کنترل‌های فیلتربار داخل یک bottom sheet جمع می‌شوند.
  static void _openFilterSheet(BuildContext context, List<Widget> controls) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: context.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(
                          AdminTokens.radiusSm,
                        ),
                      ),
                      child: Icon(
                        IconsaxPlusLinear.filter,
                        size: 18,
                        color: context.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'فیلترها',
                        style: AdminText.ts(
                          AdminText.sectionTitle,
                          FontWeight.w800,
                          context.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      tooltip: 'بستن',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: context.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < controls.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          controls[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// چیپ «فیلتر» کنارِ سرچ در موبایل — همان سبک لیست پرونده‌ها.
class _AdminFilterChip extends StatelessWidget {
  const _AdminFilterChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBackground,
      borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        child: Container(
          height: AdminTokens.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
            border: Border.all(color: context.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'فیلتر',
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w700,
                  context.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  IconsaxPlusLinear.filter,
                  size: 14,
                  color: context.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// اینپوت جستجو — تک‌باکس: خودِ TextField با decoration بیرونی (مثل اخبار).
class AdminSearchField extends StatelessWidget {
  const AdminSearchField({
    super.key,
    required this.controller,
    this.hint = 'جستجو...',
    this.width,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final double? width;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AdminTokens.radiusSm);
    return SizedBox(
      width: width,
      height: AdminTokens.inputHeight,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: AdminText.ts(
          AdminText.field,
          FontWeight.w500,
          context.onSurface,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: context.cardBackground,
          hintText: hint,
          hintStyle: AdminText.ts(
            AdminText.field,
            FontWeight.w400,
            context.onSurfaceVariant,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: context.primary.withValues(alpha: 0.85),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: context.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: context.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: context.primary, width: 1.6),
          ),
        ),
      ),
    );
  }
}

/// درراپ فیلتر — دکمه/منوی یکسان با اخبار (dropdown_button2).
class AdminDropdown<T> extends StatefulWidget {
  const AdminDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width,
    this.searchable = false,
    this.searchHint = 'جستجو…',
    this.enabled = true,
  });

  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final double? width;

  /// فعال‌سازی جستجوی داخل منو (DropdownButton2).
  final bool searchable;
  final String searchHint;
  final bool enabled;

  @override
  State<AdminDropdown<T>> createState() => _AdminDropdownState<T>();
}

class _AdminDropdownState<T> extends State<AdminDropdown<T>> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final hasValue = items.any((e) => e.$1 == widget.value);
    final display = hasValue
        ? items.firstWhere((e) => e.$1 == widget.value).$2
        : (items.isEmpty ? '' : items.first.$2);
    final labelByValue = {for (final e in items) e.$1: e.$2};
    return DropdownButton2<T>(
      value: hasValue ? widget.value : (items.isEmpty ? null : items.first.$1),
      items: [
        for (final (v, label) in items)
          DropdownMenuItem<T>(
            value: v,
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                context.onSurface,
              ),
            ),
          ),
      ],
      onChanged: widget.enabled ? widget.onChanged : null,
      underline: const SizedBox.shrink(),
      onMenuStateChange: widget.searchable
          ? (open) {
              if (!open) _searchCtrl.clear();
            }
          : null,
      dropdownSearchData: widget.searchable
          ? DropdownSearchData(
              searchController: _searchCtrl,
              searchInnerWidgetHeight: 48,
              searchInnerWidget: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.cardBackground,
                  border: Border(
                    bottom: BorderSide(color: context.outlineVariant),
                  ),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  style: AdminText.ts(
                    AdminText.field,
                    FontWeight.w600,
                    context.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    hintStyle: AdminText.ts(
                      AdminText.field,
                      FontWeight.w500,
                      context.onSurfaceVariant,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: context.onSurfaceVariant,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              searchMatchFn: (item, searchValue) {
                final q = searchValue.trim().toLowerCase();
                if (q.isEmpty) return true;
                final label = labelByValue[item.value] ?? '';
                return label.toLowerCase().contains(q);
              },
            )
          : null,
      customButton: Container(
        width: widget.width,
        height: AdminTokens.inputHeight,
        padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
        decoration: BoxDecoration(
          color: widget.enabled
              ? context.cardBackground
              : context.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Row(
          mainAxisSize:
              widget.width == null ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Expanded(
              child: Text(
                display,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w600,
                  widget.enabled
                      ? context.onSurface
                      : context.onSurfaceVariant,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: context.primary.withValues(alpha: 0.75),
            ),
          ],
        ),
      ),
      dropdownStyleData: DropdownStyleData(
        elevation: 4,
        offset: const Offset(0, 6),
        maxHeight: 280,
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(AdminTokens.radius),
          border: Border.all(color: context.outlineVariant),
          boxShadow: AdminTokens.softShadow(context),
        ),
      ),
      menuItemStyleData: const MenuItemStyleData(
        height: 40,
        padding: EdgeInsets.symmetric(horizontal: 14),
      ),
    );
  }
}

// ============================================================
// 🔘 دکمه‌ها — هاورِ اخبار
// ============================================================

enum AdminButtonKind { primary, ghost, danger }

class AdminButton extends StatefulWidget {
  const AdminButton({
    super.key,
    required this.label,
    this.icon = Icons.add_rounded,
    this.kind = AdminButtonKind.primary,
    this.mobileFab = false,
    this.onPressed,
    this.width,
    this.height = AdminTokens.inputHeight,
  });

  final String label;
  final IconData icon;
  final AdminButtonKind kind;

  /// روی موبایل، دکمهٔ ghost هم کنار دکمهٔ اصلی به نوار شناور برود.
  /// دسکتاپ همان دکمه را در فیلتربار نگه می‌دارد.
  final bool mobileFab;
  final VoidCallback? onPressed;
  final double? width;
  final double height;

  @override
  State<AdminButton> createState() => _AdminButtonState();
}

class _AdminButtonState extends State<AdminButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    // موبایل: دکمهٔ اصلی (و ghost با mobileFab) داخل فیلتربار نمی‌نشیند؛
    // خودش را به شل موبایل ثبت می‌کند تا قرص شناور پایین صفحه شود.
    final fab = AdminMobileFabScope.maybeOf(context);
    final promoteToFab = widget.kind == AdminButtonKind.primary ||
        (widget.mobileFab && widget.kind == AdminButtonKind.ghost);
    if (fab != null && promoteToFab) {
      fab.register(widget.label, widget);
      return const SizedBox.shrink();
    }
    final primary = widget.kind == AdminButtonKind.primary;
    final danger = widget.kind == AdminButtonKind.danger;
    final base = danger ? context.error : context.primary;
    final hover = danger ? context.errorContainer : context.primaryHover;
    final radius = BorderRadius.circular(AdminTokens.radiusSm);
    final box = primary || danger
        ? BoxDecoration(
            color: _hovered ? hover : base,
            borderRadius: radius,
            boxShadow: _hovered
                ? AdminTokens.liftShadow(context, base)
                : const [],
          )
        : BoxDecoration(
            color: _hovered ? context.hoverColor : context.cardBackground,
            borderRadius: radius,
            border: Border.all(
              color: _hovered
                  ? context.primary.withValues(alpha: 0.45)
                  : context.outlineVariant,
            ),
          );
    final fg = primary || danger ? Colors.white : context.onSurface;
    final iconColor = primary || danger ? Colors.white : context.primary;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: AdminTokens.animFast,
        width: widget.width,
        height: widget.height,
        decoration: box,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: widget.width == null
                    ? MainAxisSize.min
                    : MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, size: 18, color: iconColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        AdminText.button,
                        FontWeight.w700,
                        fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// آیکن‌دکمهٔ ردیف جدول — سبک `_ActionButton` اخبار.
class AdminRowActionIcon extends StatelessWidget {
  const AdminRowActionIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.isDelete = false,
    this.enabled = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool isDelete;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          side: BorderSide(color: context.outlineVariant, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          onTap: active ? onTap : null,
          hoverColor: isDelete ? context.errorContainer : context.hoverColor,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 18,
              color: !active
                  ? context.outline
                  : isDelete
                  ? context.error
                  : context.primary,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🍢 سه‌نقطهٔ کارت موبایل — عملیات ردیف زیرمجموعهٔ همین منو
// ============================================================

/// تبدیل آیکن‌دکمهٔ ردیف (که صفحه‌ها دست‌ساز در سلول «عملیات» می‌زنند) به
/// `AdminRowAction` — تا همان دکمه‌ها در موبایل داخل منوی سه‌نقطه بنشینند.
AdminRowAction adminRowActionFromIcon(AdminRowActionIcon iconWidget) =>
    AdminRowAction(
      label: iconWidget.tooltip,
      icon: iconWidget.icon,
      onTap: iconWidget.onTap,
      danger: iconWidget.isDelete,
      enabled: iconWidget.enabled,
    );

/// دکمهٔ سه‌نقطهٔ کارت موبایل: همان منوی `AdminRowActions` با ظاهرِ چیپیِ کیت
/// (۳۶×۳۶، شعاع ۱۲، حاشیهٔ جداکننده) و آیتم‌های آیکن + لیبل فارسی.
class AdminCardMenuButton extends StatelessWidget {
  const AdminCardMenuButton({super.key, required this.actions});

  final List<AdminRowAction> actions;

  static bool usable(AdminRowAction a) => a.enabled && a.onTap != null;

  @override
  Widget build(BuildContext context) {
    final anyUsable = actions.any(usable);
    return PopupMenuButton<int>(
      tooltip: 'عملیات',
      enabled: anyUsable,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      padding: EdgeInsets.zero,
      color: context.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      onSelected: (i) => actions[i].onTap?.call(),
      itemBuilder: (context) => [
        for (var i = 0; i < actions.length; i++)
          PopupMenuItem<int>(
            enabled: usable(actions[i]),
            value: i,
            child: Row(
              children: [
                Icon(
                  actions[i].icon,
                  size: 18,
                  color: !usable(actions[i])
                      ? context.outline
                      : actions[i].danger
                      ? context.error
                      : context.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    actions[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w600,
                      !usable(actions[i])
                          ? context.outline
                          : actions[i].danger
                          ? context.error
                          : context.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: context.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          border: Border.all(
            color: context.primary.withValues(alpha: anyUsable ? 0.18 : 0.08),
          ),
        ),
        child: Icon(
          IconsaxPlusLinear.more,
          size: 18,
          color: anyUsable ? context.primary : context.outline,
        ),
      ),
    );
  }
}

// ============================================================
// 📋 باکس جدول — دقیقاً بدون تایتل داخلی (مثل اخبار)
// ============================================================

class AdminColumn {
  const AdminColumn(this.label, {this.flex = 1, this.alignment});
  final String label;
  final int flex;
  final AlignmentGeometry? alignment;

  AlignmentGeometry get align => alignment ?? AlignmentDirectional.centerStart;
}

/// فیلد کارت موبایل: برچسب + مقدار/ویجت.
class AdminMobileField {
  const AdminMobileField(this.label, this.value, {this.isText = true});
  final String label;
  final Object value; // String یا Widget

  final bool isText;
}

class AdminRowData {
  const AdminRowData({
    required this.cells,
    required this.mobile,
    this.onTap,
    this.dense = false,
    this.actions,
    this.image,
  });

  final List<Widget> cells;
  final List<AdminMobileField> mobile;
  final VoidCallback? onTap;
  final bool dense;

  /// عملیات این ردیف. اگر داده نشود، کیت خودش آن‌ها را از ویجت‌های عملیاتِ
  /// داخل سلول‌ها/فیلدها (`AdminRowActions` یا `AdminRowActionIcon`) می‌خواند
  /// تا در کارت موبایل زیر منوی سه‌نقطه قرار بگیرند.
  final List<AdminRowAction>? actions;

  /// تصویر/تامنیل ردیف (همان ویجتِ ستون «تصویر») — اگر داده شود، کارتِ
  /// موبایل آن را در سرِ کارت، کنارِ عنوان نمایش می‌دهد.
  final Widget? image;
}

class AdminTableBox extends StatelessWidget {
  const AdminTableBox({
    super.key,
    required this.columns,
    required this.rows,
    this.minRowWidth = 1080,
    this.page,
    this.pages,
    this.onPage,
    this.rangeText,
    this.forceDesktop = false,
  });

  final List<AdminColumn> columns;
  final List<AdminRowData> rows;
  final double minRowWidth;
  final int? page;
  final int? pages;
  final ValueChanged<int>? onPage;
  final String? rangeText;

  /// وقتی درست باشد، حتی در عرضِ کم هم چیدمانِ دسکتاپ (جدول با اسکرول افقی)
  /// می‌ماند و به چیدمان موبایلِ `Expanded(ListView)` نمی‌افتد — برای جدول‌های
  /// فشرده‌ای که داخل ارتفاعِ نامحدود (مثل ستون‌های داشبورد) نشسته‌اند.
  final bool forceDesktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, outer) {
        if (!forceDesktop && outer.maxWidth < AdminTokens.mobileBreakpoint) {
          final nestedInScroll = AdminMobileScrollScope.of(context) ||
              !outer.maxHeight.isFinite;
          return _buildMobile(
            context,
            inScroll: nestedInScroll,
          );
        }
        final tableWidth = outer.maxWidth < minRowWidth
            ? minRowWidth
            : outer.maxWidth;
        // ارتفاع محدود (AdminPage → Expanded) ⇒ اسکرول عمودی داخل جدول؛
        // ارتفاع نامحدود (داشبورد / forceDesktop) ⇒ فقط اسکرول افقی، بدون
        // viewport عمودی — تا خطای «Vertical viewport was given unbounded
        // height» پیش نیاید.
        final boundedHeight = outer.maxHeight.isFinite;
        final compact = AdminDesktopLayout.isCompactOf(context);
        final rowExtent = compact
            ? AdminDesktopLayout.compactRowHeight
            : AdminTokens.rowHeight;
        final headerH = compact
            ? AdminDesktopLayout.compactHeaderRowHeight
            : AdminTokens.headerRowHeight;
        final headerMargin = compact
            ? const EdgeInsets.fromLTRB(8, 6, 8, 2)
            : const EdgeInsets.fromLTRB(10, 10, 10, 4);
        final headerPad = compact
            ? const EdgeInsets.symmetric(horizontal: 8)
            : const EdgeInsets.symmetric(horizontal: 12);
        final aurora = Container(
          height: compact ? 2 : 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.primary.withValues(alpha: 0.15),
                context.primary,
                Color.lerp(context.primary, context.brandSecondary, 0.55)!
                    .withValues(alpha: 0.85),
                context.primary.withValues(alpha: 0.15),
              ],
            ),
          ),
        );
        // سرستون بیرون ListView است → در viewport جدول sticky می‌ماند.
        final header = Container(
          height: headerH,
          margin: headerMargin,
          padding: headerPad,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              compact ? AdminTokens.radiusSm : AdminTokens.radius,
            ),
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                Color.alphaBlend(
                  context.primary.withValues(alpha: 0.10),
                  context.tableHeaderBackground,
                ),
                Color.alphaBlend(
                  context.primary.withValues(alpha: 0.03),
                  context.tableHeaderBackground,
                ),
              ],
            ),
            border: Border.all(
              color: context.primary.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            spacing: compact ? 10.0 : AdminTokens.cellSpacing,
            children: [
              for (final c in columns)
                Expanded(
                  flex: c.flex,
                  child: Align(
                    alignment: c.align,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: compact ? 5 : 6,
                          height: compact ? 5 : 6,
                          margin: EdgeInsetsDirectional.only(
                            end: compact ? 5 : 7,
                          ),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.primary.withValues(alpha: 0.55),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(
                              compact ? 12 : 13,
                              FontWeight.w800,
                              context.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );

        final pagination = page != null && pages != null && onPage != null
            ? AdminPaginationBar(
                page: page!,
                pages: pages!,
                onPage: onPage!,
                rangeText: rangeText,
              )
            : null;

        // ردیف‌ها با builder — نه Column از همهٔ رکوردها (اسکرول جدول سنگین).
        Widget rowAt(int r) => _AdminDesktopRow(
              columns: columns,
              row: rows[r],
              zebra: r.isOdd,
              compact: compact,
            );

        Widget rowsList({required bool expand}) {
          final listPad = compact
              ? const EdgeInsets.fromLTRB(4, 0, 4, 4)
              : const EdgeInsets.fromLTRB(6, 0, 6, 6);
          if (expand) {
            return Expanded(
              child: ListView.builder(
                // NestedScrollView در AdminPage compact به primary وصل می‌شود.
                primary: compact,
                itemExtent: rowExtent,
                itemCount: rows.length,
                padding: listPad,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                itemBuilder: (context, r) => rowAt(r),
              ),
            );
          }
          // ارتفاع نامحدود (داشبورد): سقف تا همهٔ ردیف‌ها یکجا layout نشوند.
          final capped =
              (rows.length * rowExtent).clamp(0.0, 420.0).toDouble();
          return SizedBox(
            height: rows.isEmpty ? 0 : capped,
            child: ListView.builder(
              primary: false,
              itemExtent: rowExtent,
              itemCount: rows.length,
              padding: listPad,
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              itemBuilder: (context, r) => rowAt(r),
            ),
          );
        }

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: AdminTokens.ledgerShell(context),
          child: Column(
            mainAxisSize:
                boundedHeight ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              aurora,
              if (boundedHeight)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        primary: false,
                        child: SizedBox(
                          width: tableWidth,
                          height: box.maxHeight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              header,
                              rowsList(expand: true),
                              ?pagination,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  child: SizedBox(
                    width: tableWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        rowsList(expand: false),
                        ?pagination,
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── حالت موبایل (اندروید) — کارت‌به‌کارت (آناتومی «کارت رکورد») ──
  // عملیاتِ ردیف (که در دسکتاپ آیکن‌دکمه‌های انتهای سطرند) روی کارت نمایش
  // داده نمی‌شوند؛ همه زیر منوی سه‌نقطهٔ همان کارت و دکمه‌های پنلِ جزئیات
  // می‌نشینند.
  Widget _buildMobile(BuildContext context, {required bool inScroll}) {
    final list = inScroll
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                _mobileCard(context, rows[i], i),
                if (i != rows.length - 1) const SizedBox(height: 12),
              ],
            ],
          )
        : Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _mobileCard(context, rows[i], i),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        list,
        if (page != null && pages != null && onPage != null)
          AdminPaginationBar(
            page: page!,
            pages: pages!,
            onPage: onPage!,
            rangeText: rangeText,
          ),
      ],
    );
  }

  Widget _mobileCard(BuildContext context, AdminRowData row, int index) {
    // فیلدِ «عملیات» اگر صفحه‌ای دست‌ساز در `mobile` گذاشته باشد حذف می‌شود؛
    // دکمه‌هایش به منوی سه‌نقطه و پنلِ جزئیاتِ کارت منتقل می‌شوند.
    final fields = <AdminMobileField>[
      for (final f in row.mobile)
        if (!(f.value is Widget && _actionsOnly(f.value as Widget))) f,
    ];
    // اگر کارت «onTap» سراسری دارد، اکشنِ مشاهده/جزئیاتِ ردیف دقیقاً
    // تکرارِ همان کار است — از منوی سه‌نقطه و پنل حذف می‌شود تا
    // هیچ‌وقت دو دکمهٔ «مشاهده» روی یک کارت نیفتد.
    final actions = <AdminRowAction>[
      for (final a in _resolveActions(row))
        if (!(row.onTap != null && !a.danger && _isViewAction(a.label))) a,
    ];

    // آناتومی «کارت رکورد» (مرجع: records_page): سرِ کارت = مربعِ شماره/
    // تامبنیل + عنوان و سطرهای کوچک + بجِ وضعیت + سه‌نقطه؛ سه فیلدِ اولِ
    // متا در نوارِ اطلاعاتِ سه‌ستونه و باقیِشان داخل پنلِ «بازکردن
    // اطلاعات» می‌نشینند. همهٔ رنگ‌ها از توکن‌های تم.
    final title = fields.isNotEmpty ? fields.first : null;
    var badgeIndex = -1;
    for (var i = 1; i < fields.length && i <= 2; i++) {
      if (fields[i].value is Widget) {
        badgeIndex = i;
        break;
      }
    }
    final rest = [
      for (var i = 1; i < fields.length; i++)
        if (i != badgeIndex) fields[i],
    ];
    // حداکثر دو فیلدِ متنیِ اول به سرِ کارت می‌روند («شناسه ۱۰۲۴» و
    // سطرِ تاریخِ مات)؛ بقیه در نوارِ اطلاعات/پنلِ جزئیات نمایش داده
    // می‌شوند.
    final headerLines = <AdminMobileField>[];
    for (final f in rest) {
      if (headerLines.length >= 2) break;
      if (f.value is String) headerLines.add(f);
    }
    final meta = [
      for (final f in rest)
        if (!headerLines.contains(f)) f,
    ];

    return _AdminRecordCard(
      index: index,
      onTap: row.onTap,
      image: row.image == null ? null : _mobileThumb(row.image!),
      title: title == null ? null : _mobileValue(context, title, bold: true),
      headerLines: [
        for (var i = 0; i < headerLines.length; i++)
          _mobileHeaderLine(context, headerLines[i], muted: i > 0),
      ],
      badge: badgeIndex > 0 ? fields[badgeIndex].value as Widget : null,
      menu: actions.isEmpty ? null : AdminCardMenuButton(actions: actions),
      stripCells: [for (final f in meta.take(3)) _mobileMetaCell(context, f)],
      overflowCells: [
        for (final f in meta.skip(3)) _mobileMetaCell(context, f),
      ],
      actions: actions,
    );
  }

  /// سطرِ کوچکِ سرِ کارت: «برچسب  مقدار» (مثل «شناسه ۱۰۲۴»). سطرِ دوم
  /// مات‌تر است (تاریخ/ساعتِ آخرین تغییر).
  Widget _mobileHeaderLine(
    BuildContext context,
    AdminMobileField f, {
    bool muted = false,
  }) {
    final labelColor = context.onSurfaceVariant;
    final valueColor = muted ? context.onSurfaceVariant : context.onSurface;
    return Row(
      children: [
        Text(f.label, style: AdminText.ts(12, FontWeight.w500, labelColor)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            f.value.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              muted ? 11.5 : 12.5,
              muted ? FontWeight.w500 : FontWeight.w700,
              valueColor,
            ),
          ),
        ),
      ],
    );
  }

  /// تامبنیلِ کارت موبایل: همان ویجتِ ستون تصویر، در اندازهٔ موبایل
  /// (۸۴×۵۶، برشِ cover) با گوشه‌های گرد.
  Widget _mobileThumb(Widget thumb) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      width: 84,
      height: 56,
      child: FittedBox(fit: BoxFit.cover, child: thumb),
    ),
  );

  /// سلول متای کارت موبایل: آیکن + برچسبِ کوچکِ بالا، مقدار چیپ‌شده پایین.
  Widget _mobileMetaCell(BuildContext context, AdminMobileField f) {
    final value = f.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _mobileMetaIcon(f.label),
              size: 14,
              color: context.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                f.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(
                  12,
                  FontWeight.w500,
                  context.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        if (value is Widget)
          // ویجتِ مقدار (بج/ستون) داخل سلولِ باریکِ نوارِ اطلاعات؛ اگر
          // پهن‌تر از سلول بود به‌جای سرریز، کوچک می‌شود.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(fit: BoxFit.scaleDown, child: value),
          )
        else if (value.toString().contains('/'))
          // تاریخ/ساعت در سلول باریک کوچک می‌شود تا بریده نشود.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value.toString(),
                maxLines: 1,
                softWrap: false,
                style: AdminText.ts(13, FontWeight.w600, context.onSurface),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
              border: Border.all(
                color: context.primary.withValues(alpha: 0.10),
              ),
            ),
            child: Text(
              value.toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(13, FontWeight.w700, context.onSurface),
            ),
          ),
      ],
    );
  }

  /// آیکن متا از روی لیبلِ فارسیِ فیلد حدس زده می‌شود؛ صفحه‌ها چیزی
  /// نمی‌فرستند تا ساختار `AdminMobileField` دست‌نخورده بماند.
  static IconData _mobileMetaIcon(String label) {
    bool has(List<String> keys) => keys.any(label.contains);
    if (has(['تاریخ', 'زمان', 'تغییر', 'انتشار', 'شروع', 'پایان', 'بازه'])) {
      return Icons.calendar_today_rounded;
    }
    if (has(['دسته', 'طبقه'])) return Icons.bookmark_outline_rounded;
    if (has(['کد', 'شناسه', 'شماره'])) {
      return Icons.confirmation_number_outlined;
    }
    if (has(['خریدار', 'کاربر', 'نام', 'فرستنده', 'نویسنده', 'مدرس'])) {
      return Icons.person_outline_rounded;
    }
    if (has([
      'مبلغ',
      'قیمت',
      'جمع',
      'مقدار',
      'بودجه',
      'سقف',
      'پرداخت',
      'بازگشت',
      'درآمد',
      'تخفیف',
      '٪',
    ])) {
      return Icons.sell_outlined;
    }
    if (has(['وضعیت'])) return Icons.badge_outlined;
    return Icons.category_outlined;
  }

  /// فقط ویجت‌های عملیات (بدون هیچ محتوای متنی) → این فیلد داده‌ای نیست.
  static bool _actionsOnly(Widget w) {
    if (w is AdminRowActions) return true;
    if (w is AdminRowActionIcon) return true;
    if (w is SizedBox || w is Spacer) return true;
    if (w is MultiChildRenderObjectWidget) {
      return w.children.every(_actionsOnly);
    }
    if (w is SingleChildRenderObjectWidget) {
      return _actionsOnly(w.child ?? const SizedBox.shrink());
    }
    return false;
  }

  /// اکشن‌های «مشاهده‌محور»: لیبل‌های فارسیِ رایج برای جزئیات/مشاهده.
  static bool _isViewAction(String label) => const [
    'مشاهده',
    'جزئیات',
    'جزییات',
    'بازدید',
    'پیش‌نمایش',
  ].any(label.contains);

  /// عملیات ردیف: یا صریح از `row.actions`، یا از ویجت‌های عملیاتِ داخل
  /// سلول‌ها و فیلدها (`AdminRowActions` / `AdminRowActionIcon`) — تا هیچ
  /// صفحه‌ای برای گرفتن منوی سه‌نقطهٔ موبایل نیاز به تغییر نداشته باشد.
  static List<AdminRowAction> _resolveActions(AdminRowData row) {
    if (row.actions != null) return row.actions!;
    final out = <AdminRowAction>[];
    final seen = <String>{};
    void add(AdminRowAction a) {
      if (seen.add('${a.icon.codePoint}|${a.label}')) out.add(a);
    }

    void visit(Widget? w) {
      if (w == null) return;
      if (w is AdminRowActions) {
        for (final a in w.actions) {
          add(a);
        }
        return;
      }
      if (w is AdminRowActionIcon) {
        add(adminRowActionFromIcon(w));
        return;
      }
      if (w is MultiChildRenderObjectWidget) {
        for (final c in w.children) {
          visit(c);
        }
        return;
      }
      if (w is SingleChildRenderObjectWidget) {
        visit(w.child);
      }
    }

    for (final cell in row.cells) {
      visit(cell);
    }
    for (final f in row.mobile) {
      final v = f.value;
      if (v is Widget) visit(v);
    }
    return out;
  }

  Widget _mobileValue(
    BuildContext context,
    AdminMobileField f, {
    bool bold = false,
  }) {
    if (f.value is Widget) return f.value as Widget;
    return Text(
      f.value.toString(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AdminText.ts(
        bold ? AdminText.cardTitle : AdminText.field,
        bold ? FontWeight.w800 : FontWeight.w500,
        context.onSurface,
      ),
    );
  }
}

/// سطر دسکتاپ — کارت‌ردیف با hover شناور (دفتر شفاف).
class _AdminDesktopRow extends StatefulWidget {
  const _AdminDesktopRow({
    required this.columns,
    required this.row,
    this.zebra = false,
    this.compact = false,
  });

  final List<AdminColumn> columns;
  final AdminRowData row;
  final bool zebra;
  final bool compact;

  @override
  State<_AdminDesktopRow> createState() => _AdminDesktopRowState();
}

class _AdminDesktopRowState extends State<_AdminDesktopRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final compact = widget.compact;
    assert(
      row.cells.length == widget.columns.length,
      'تعداد سلول‌ها (${row.cells.length}) با ستون‌ها '
      '(${widget.columns.length}) برابر نیست',
    );
    final accent = context.primary;
    final bg = _hovered
        ? Color.alphaBlend(accent.withValues(alpha: 0.08), context.cardBackground)
        : widget.zebra
        ? Color.alphaBlend(accent.withValues(alpha: 0.03), context.cardBackground)
        : context.cardBackground;
    final radius = BorderRadius.circular(
      compact ? AdminTokens.radiusSm : AdminTokens.radius,
    );
    final rowH = compact
        ? AdminDesktopLayout.compactRowHeight
        : (row.dense ? 48.0 : AdminTokens.rowHeight);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 2 : 4,
        vertical: compact ? 1 : 3,
      ),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: row.onTap,
            borderRadius: radius,
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: AdminTokens.animFast,
              curve: Curves.easeOutCubic,
              height: rowH - (compact ? 2 : 6),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: compact ? 4 : 8,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: radius,
                border: Border.all(
                  color: _hovered
                      ? accent.withValues(alpha: 0.28)
                      : context.outlineVariant.withValues(alpha: 0.55),
                ),
                boxShadow: _hovered && !compact
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                          spreadRadius: -4,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                spacing: compact ? 10.0 : AdminTokens.cellSpacing,
                children: [
                  AnimatedContainer(
                    duration: AdminTokens.animFast,
                    width: compact ? 3 : 3.5,
                    height: compact ? 22 : (row.dense ? 28 : 34),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _hovered || widget.zebra
                            ? [accent, accent.withValues(alpha: 0.35)]
                            : [
                                accent.withValues(alpha: 0.18),
                                accent.withValues(alpha: 0.05),
                              ],
                      ),
                    ),
                  ),
                  for (var i = 0; i < widget.columns.length; i++)
                    Expanded(
                      flex: widget.columns[i].flex,
                      child: Align(
                        alignment: widget.columns[i].align,
                        child: i < row.cells.length
                            ? row.cells[i]
                            : const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📱 کارت رکورد — کارتِ موبایلِ جدول‌ها (مرجع: records_page)
//    لایهٔ بیرونی رنگ اصلیِ تم = نوارِ تأکیدِ ابتدای کارت؛ سرِ کارت
//    مربعِ شماره (یا تامبنیل) + عنوان + بجِ وضعیت + سه‌نقطه؛ نوارِ
//    اطلاعاتِ سه‌ستونه؛ ردیفِ «بازکردن اطلاعات» (ترکِ پیشرفت + چیونِ
//    دایرهای — جهتِ برعکسِ مرجع اصلاح شد: جمع‌شده رو به راست، باز
//    شده ۹۰° می‌چرخد) و پنلِ جزئیات + دکمه‌های مشاهده/ویرایش/حذف.
//    همهٔ رنگ‌ها از توکن‌های تم؛ هیچ رنگی هاردکد نیست.
// ============================================================
class _AdminRecordCard extends StatefulWidget {
  const _AdminRecordCard({
    required this.index,
    required this.stripCells,
    required this.overflowCells,
    required this.actions,
    required this.headerLines,
    this.onTap,
    this.image,
    this.title,
    this.badge,
    this.menu,
  });

  final int index;
  final VoidCallback? onTap;
  final Widget? image;
  final Widget? title;
  final List<Widget> headerLines;
  final Widget? badge;
  final Widget? menu;
  final List<Widget> stripCells;
  final List<Widget> overflowCells;
  final List<AdminRowAction> actions;

  @override
  State<_AdminRecordCard> createState() => _AdminRecordCardState();
}

class _AdminRecordCardState extends State<_AdminRecordCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    // دکمه‌های پنل: ویرایشِ صریح (یا اولین اکشن اگر کارت onTap ندارد) +
    // اولین اکشنِ حذفی؛ «مشاهده» فقط وقتی نشان داده می‌شود که پیِلِ
    // ویرایش نباشد — وگرنه تپ روی خودِ کارت همان کار را می‌کند و
    // پیِل‌ها هم تکراری نمی‌شوند. بقیهٔ اکشن‌ها در منوی سه‌نقطه می‌مانند.
    AdminRowAction? edit;
    AdminRowAction? fallback;
    for (final a in widget.actions) {
      if (!AdminCardMenuButton.usable(a)) continue;
      if (a.danger) continue;
      fallback ??= a;
      if (edit == null && a.label.contains('ویرایش')) edit = a;
    }
    if (edit == null && widget.onTap == null) edit = fallback;
    final hasButtons = widget.onTap != null || edit != null;
    final hasOverflow = widget.overflowCells.isNotEmpty;
    final radius = BorderRadius.circular(AdminTokens.radiusLg);

    final primary = context.primary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AdminTokens.softShadow(context),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(primary.withValues(alpha: 0.06), context.cardBackground),
            context.cardBackground,
          ],
          stops: const [0, 0.22],
        ),
        border: Border.all(
          color: Color.alphaBlend(
            primary.withValues(alpha: 0.12),
            context.outlineVariant,
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ریل گرادیانی ابتدای کارت (RTL: راست).
              Container(
                width: 4.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      primary,
                      Color.lerp(primary, context.brandSecondary, 0.5)!,
                      primary.withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              widget.image ?? _numberSquare(context),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (widget.title != null) widget.title!,
                                    for (final line in widget.headerLines) ...[
                                      const SizedBox(height: 3),
                                      line,
                                    ],
                                  ],
                                ),
                              ),
                              if (widget.badge != null) ...[
                                const SizedBox(width: 4),
                                widget.badge!,
                              ],
                              if (widget.menu != null) widget.menu!,
                            ],
                          ),
                          if (widget.stripCells.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    primary.withValues(alpha: 0.06),
                                    primary.withValues(alpha: 0.02),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AdminTokens.radiusSm,
                                ),
                                border: Border.all(
                                  color: primary.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Row(
                                children: [
                                  for (var i = 0; i < 3; i++) ...[
                                    if (i > 0 && i < widget.stripCells.length)
                                      _vLine(context),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: i < widget.stripCells.length
                                            ? widget.stripCells[i]
                                            : const SizedBox(height: 34),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          if (hasOverflow) ...[
                            const SizedBox(height: 4),
                            _expandRow(context),
                            AnimatedSize(
                              duration: AdminTokens.animMed,
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: _open
                                  ? _overflowPanel(context)
                                  : const SizedBox.shrink(),
                            ),
                          ],
                          if (hasButtons) ...[
                            const SizedBox(height: 10),
                            _actionFooter(context, edit),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _vLine(BuildContext context) => Container(
    width: 1,
    height: 36,
    color: context.divider.withValues(alpha: 0.9),
  );

  /// مربعِ شمارهٔ سرِ کارت (۰۱، ۲، …) — ارقام فارسی، رنگ از تم.
  Widget _numberSquare(BuildContext context) {
    final label = NumberHelper.toPersian('${widget.index + 1}'.padLeft(2, '0'));
    final accent = context.primary;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.black, 0.16)!,
          ],
        ),
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        boxShadow: AdminTokens.liftShadow(context, accent),
      ),
      child: Text(
        label,
        style: AdminText.ts(15, FontWeight.w800, Colors.white),
      ),
    );
  }

  /// ردیفِ باز/بسته: ترکِ پیشرفت + برچسب + دکمهٔ دایرهایِ چیون.
  Widget _expandRow(BuildContext context) {
    final primary = context.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _open = !_open),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 3,
                child: LayoutBuilder(
                  builder: (context, c) {
                    return Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        AnimatedContainer(
                          duration: AdminTokens.animMed,
                          curve: Curves.easeOutCubic,
                          width: c.maxWidth * (_open ? 1 : 0.28),
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _open ? 'بستن اطلاعات' : 'بازکردن اطلاعات',
              style: AdminText.ts(12.5, FontWeight.w800, primary),
            ),
            const SizedBox(width: 10),
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: AnimatedRotation(
                turns: _open ? 0.25 : 0,
                duration: AdminTokens.animFast,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// پنل overflow: باقی فیلدها در گرید دوستونی.
  Widget _overflowPanel(BuildContext context) {
    final cells = widget.overflowCells;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        border: Border.all(color: context.primary.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cells.length; i += 2)
            Padding(
              padding: EdgeInsets.only(bottom: i + 2 < cells.length ? 10 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cells[i]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < cells.length
                        ? cells[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// فوتر اقدام همیشه روی کارت (بدون نیاز به باز کردن پنل).
  /// اکشن حذفی اینجا نیست — فقط منوی سه‌نقطه.
  Widget _actionFooter(BuildContext context, AdminRowAction? edit) {
    final pills = <Widget>[
      if (widget.onTap != null && edit == null)
        _AdminCardPill(
          label: 'مشاهده',
          icon: Icons.visibility_outlined,
          tone: _PillTone.neutral,
          onTap: widget.onTap,
        ),
      if (edit != null)
        _AdminCardPill(
          label: edit.label,
          icon: edit.icon,
          tone: _PillTone.accent,
          onTap: edit.onTap,
        ),
    ];
    if (pills.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        for (var i = 0; i < pills.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: pills[i]),
        ],
      ],
    );
  }
}

enum _PillTone { neutral, accent, danger }

/// دکمهٔ پنلِ جزئیات (مشاهده/ویرایش/حذف) — تمام‌عرضِ ستونِ خودش،
/// برچسبِ بلند با ellipsis کوتاه می‌شود (بدون سرریزِ افقی).
class _AdminCardPill extends StatelessWidget {
  const _AdminCardPill({
    required this.label,
    required this.icon,
    required this.tone,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final _PillTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AdminTokens.radiusSm);
    final (bg, border, fg) = switch (tone) {
      _PillTone.neutral => (
        context.cardBackground,
        context.outlineVariant,
        context.onSurface,
      ),
      _PillTone.accent => (
        context.primary.withValues(alpha: 0.10),
        context.primary.withValues(alpha: 0.35),
        context.primary,
      ),
      _PillTone.danger => (
        context.error.withValues(alpha: 0.08),
        context.error.withValues(alpha: 0.40),
        context.error,
      ),
    };
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: bg,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(12.5, FontWeight.w700, fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// نوار پیجینیشن — دقیقاً ساختار اخبار: حاشیهٔ بالا، متن «نمایش…» سمت چپ،
/// و ردیف LTR فلش‌ها + چپ‌های شمارهٔ صفحه (۳۶×۳۶، شعاع ۸).
class AdminPaginationBar extends StatelessWidget {
  const AdminPaginationBar({
    super.key,
    required this.page,
    required this.pages,
    required this.onPage,
    this.rangeText,
  });

  final int page;
  final int pages;
  final ValueChanged<int> onPage;
  final String? rangeText;

  List<int> _window({required int size}) {
    var start = page - size ~/ 2;
    if (start < 1) start = 1;
    var end = start + size - 1;
    if (end > pages) {
      end = pages;
      start = (end - size + 1) < 1 ? 1 : end - size + 1;
    }
    return [for (var p = start; p <= end; p++) p];
  }

  @override
  Widget build(BuildContext context) {
    if (pages <= 1) return const SizedBox.shrink();

    final chipRadius = BorderRadius.circular(AdminTokens.radiusSm);

    Widget arrow(IconData icon, bool enabled, VoidCallback onTap) {
      return Material(
        color: enabled
            ? context.cardBackground
            : context.hoverColor.withValues(alpha: 0.35),
        borderRadius: chipRadius,
        child: InkWell(
          borderRadius: chipRadius,
          onTap: enabled ? onTap : null,
          hoverColor: context.primaryContainer,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              border: Border.all(color: context.outlineVariant, width: 1),
              borderRadius: chipRadius,
            ),
            child: Icon(
              icon,
              size: 16,
              color: enabled
                  ? context.onSurface
                  : context.onSurfaceVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
      );
    }

    Widget chip(int p) {
      final active = p == page;
      return Material(
        color: Colors.transparent,
        borderRadius: chipRadius,
        child: InkWell(
          borderRadius: chipRadius,
          hoverColor: active ? context.primaryHover : context.primaryContainer,
          onTap: active ? null : () => onPage(p),
          child: AnimatedContainer(
            duration: AdminTokens.animFast,
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: chipRadius,
              gradient: active
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        context.primary,
                        Color.lerp(context.primary, Colors.black, 0.14)!,
                      ],
                    )
                  : null,
              color: active ? null : context.cardBackground,
              border: active
                  ? null
                  : Border.all(color: context.outlineVariant),
              boxShadow: active
                  ? AdminTokens.liftShadow(context, context.primary)
                  : null,
            ),
            child: Text(
              CommerceFormat.qty(p),
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w800,
                active ? Colors.white : context.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        // موبایل: پنجرهٔ شماره‌ها به ۳ تا کم می‌شود و حاشیه کم‌تر می‌شود تا
        // ردیفِ فلش‌ها عرضِ کارت را سرریز نکند.
        final narrow = c.maxWidth < 520;
        final window = _window(size: narrow ? 3 : 5);
        return Container(
          margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          padding: EdgeInsets.symmetric(
            horizontal: narrow ? 12 : 16,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radius),
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                context.primary.withValues(alpha: 0.07),
                context.primary.withValues(alpha: 0.02),
              ],
            ),
            border: Border.all(color: context.primary.withValues(alpha: 0.10)),
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  rangeText ?? '',
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    13,
                    FontWeight.w600,
                    context.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: narrow ? 8 : 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    arrow(
                      IconsaxPlusLinear.arrow_left_2,
                      page > 1,
                      () => onPage(page - 1),
                    ),
                    const SizedBox(width: 8),
                    for (var i = 0; i < window.length; i++) ...[
                      chip(window[i]),
                      if (i != window.length - 1) const SizedBox(width: 8),
                    ],
                    const SizedBox(width: 8),
                    arrow(
                      IconsaxPlusLinear.arrow_right_2,
                      page < pages,
                      () => onPage(page + 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// 🪹 خالی
// ============================================================

class AdminEmptyState extends StatelessWidget {
  const AdminEmptyState({
    super.key,
    required this.title,
    this.subtitle = '',
    this.icon = IconsaxPlusLinear.search_status,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final accent = context.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 108,
              height: 108,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.06),
                    ),
                  ),
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.16),
                          accent.withValues(alpha: 0.05),
                        ],
                      ),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.cardBackground,
                      boxShadow: AdminTokens.softShadow(context),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Icon(icon, size: 26, color: accent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AdminText.ts(
                AdminText.emptyTitle,
                FontWeight.w800,
                context.onSurface,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AdminText.ts(
                    AdminText.sectionHelp,
                    FontWeight.w500,
                    context.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🏷 سرتیتر / زیرتیتر فیلد (مقیاس مرجع دیالوگ تنظیمات استوری)
// ============================================================

/// سرتیتر بخش یا فیلد + زیرتیتر راهنما — همهٔ فرم‌های ادمین از همین استفاده کنند.
class AdminFieldHeader extends StatelessWidget {
  const AdminFieldHeader(
    this.label, {
    super.key,
    this.help,
    this.padding = const EdgeInsets.only(bottom: 10),
  });

  final String label;
  final String? help;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AdminText.header),
          if (help != null && help!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(help!, style: AdminText.headerHelp),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 🔤 کمکی‌ها
// ============================================================

class AdminLtrText extends StatelessWidget {
  const AdminLtrText(this.data, {super.key, this.style});

  final String data;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        data,
        style:
            style ??
            AdminText.ts(AdminText.field, FontWeight.w600, context.onSurface),
      ),
    );
  }
}

TextStyle adminCellStyle({bool bold = false, Color? color}) => AdminText.ts(
  AdminText.cell,
  bold ? FontWeight.w700 : FontWeight.w500,
  color ?? AdminTokens.ink,
);

TextStyle adminSoftCellStyle() =>
    AdminText.ts(AdminText.caption, FontWeight.w500, AdminTokens.muted);

// ============================================================
// 🎯 انتخاب «اولِ نوع» — کارت‌های گزینه‌دار
// ============================================================

/// یک گزینه برای `AdminChoiceGroup`.
class AdminChoice {
  const AdminChoice({
    required this.label,
    required this.icon,
    this.description = '',
    this.tint,
    this.tintPale,
  });

  final String label;
  final IconData icon;
  final String description;
  final Color? tint;
  final Color? tintPale;

  Color resolveTint(BuildContext context) => tint ?? context.primary;

  Color resolveTintPale(BuildContext context) =>
      tintPale ?? context.primaryContainer;
}

/// ردیفی از گزینه‌های انحصاری (نوع تخفیف، شیوهٔ اعمال، …).
///
/// قانون فرم‌ها: چیزی که بقیهٔ فیلدها را شرط می‌کند **اول** می‌آید؛
/// گروه نوع پس از انتخاب، `onSelected` را با اندیس گزینه صدا می‌زند.
class AdminChoiceGroup extends StatelessWidget {
  const AdminChoiceGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onSelected,
  });

  final List<AdminChoice> options;
  final int value;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: AdminChoiceCard(
              choice: options[i],
              selected: i == value,
              onTap: () => onSelected(i),
            ),
          ),
        ],
      ],
    );
  }
}

class AdminChoiceCard extends StatelessWidget {
  const AdminChoiceCard({
    super.key,
    required this.choice,
    this.selected = false,
    this.onTap,
  });

  final AdminChoice choice;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AdminTokens.radius),
      child: AnimatedContainer(
        duration: AdminTokens.animFast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? choice.resolveTintPale(context)
              : context.cardBackground,
          borderRadius: BorderRadius.circular(AdminTokens.radius),
          border: Border.all(
            color: selected
                ? choice.resolveTint(context)
                : context.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: choice.resolveTint(context).withValues(alpha: 0.14),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: LayoutBuilder(
          builder: (context, inner) {
            final tight = inner.maxWidth < 96;
            return Row(
              children: [
                Container(
                  width: tight ? 28 : 34,
                  height: tight ? 28 : 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: selected ? 0.75 : 1),
                    borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                    border: Border.all(
                      color: selected
                          ? choice.resolveTint(context).withValues(alpha: 0.35)
                          : context.outlineVariant,
                    ),
                  ),
                  child: Icon(
                    choice.icon,
                    size: tight ? 16 : 18,
                    color: choice.resolveTint(context),
                  ),
                ),
                SizedBox(width: tight ? 6 : 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        choice.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          tight ? AdminText.field : AdminText.optionTitle,
                          FontWeight.w800,
                          selected
                              ? choice.resolveTint(context)
                              : context.onSurface,
                        ),
                      ),
                      if (choice.description.isNotEmpty && !tight) ...[
                        const SizedBox(height: 4),
                        Text(
                          choice.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            AdminText.optionDesc,
                            FontWeight.w500,
                            context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!tight)
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: selected
                        ? choice.resolveTint(context)
                        : context.outlineVariant,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
