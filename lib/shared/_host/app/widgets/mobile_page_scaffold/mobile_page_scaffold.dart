// lib/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart
//
// قالب استاندارد صفحه‌ی موبایل مشتری:
//  - هدر بالا ثابت (استیکی) — هنگام اسکرول محتوا در بالا می‌ماند
//  - بدنه‌ی اسکرول‌شونده در وسط
//  - منوی پایین مشتری (فوتر) هم‌سایز در همه‌ی صفحات
//  - عنوان هدر به‌صورت خودکار از مسیر فعلی خوانده می‌شود

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/curved_footer_host.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_courses_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_exams_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_finance_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_header/mobile_page_header.dart';

class MobilePageScaffold extends StatelessWidget {
  const MobilePageScaffold({
    super.key,
    required this.body,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.showBackButton = true,
    this.onBack,
    this.statusBar,
    this.footer = true,
    this.showHeader = true,
    this.topSafeArea = true,
    this.maxBodyWidth = double.infinity,
    this.bodyPadding = EdgeInsets.zero,
    this.fullBleedHorizontal = false,
    this.topGap,
    this.bottomGap,
    this.scrollController,
    this.title,
    this.bottomAction,
    this.extendBody = true,
    this.bodyScrollable = true,
    this.padBodyForKeyboard = true,
  });

  /// محتوای اسکرول‌شونده بدون هدر (ستون/ویجت محتوای صفحه)
  final Widget body;

  final Color backgroundColor;

  /// دکمه بازگشت هدر (پیش‌فرض: pop یا رفتن به داشبورد)
  final bool showBackButton;
  final VoidCallback? onBack;

  /// نوار وضعیتِ طراحی (منطبق بر صفحاتی که _StatusBar دارند)
  final Widget? statusBar;

  /// نمایش منوی پایین مشتری
  final bool footer;

  /// نمایش هدر بالای صفحه (پیش‌فرض: نمایش داده می‌شود)
  final bool showHeader;

  /// حفظ فاصله از نوار وضعیت بالا (پیش‌فرض: بله)
  final bool topSafeArea;

  /// حداکثر عرض بدنه برای مرکزچینی در صفحه‌های بزرگ
  final double maxBodyWidth;

  /// فاصلهٔ ثابتِ بالای بدنه. اگر داده شود، جایگزین قاعدهٔ پیش‌فرض
  /// می‌شود. در اپ نیتیو پیش‌فرض صفر است تا زیر هدر نوار/باکس خالی
  /// نماند؛ صفحه‌هایی که خودشان فاصله می‌خواهند از topGap یا پدینگ
  /// بدنه استفاده کنند. برای هیرو تمام‌عرض صریح topGap: 0 بگذار.
  final double? topGap;

  /// فاصلهٔ پایین بدنه. null = قاعدهٔ شابلون (رزرو فوتر یا ناوبار + تنفس).
  /// صفر برای صفحه‌هایی که پس‌زمینه باید تا کفِ صفحه، پشت ناوبار سیستم،
  /// ادامه یابد و خودِ صفحه اینسِت را فقط روی محتوای تعاملی می‌گذارد —
  /// وگرنه باندِ بومِ شابلون بین محتوا و ناوبار دیده می‌شود.
  final double? bottomGap;

  /// فاصله‌ی داخلی بدنه‌ی اسکرول‌شونده
  final EdgeInsets bodyPadding;

  /// اگر true باشد قاعده‌ی «۱۶ افقی اجباریِ موبایل/تبلت» روی این صفحه
  /// اعمال نمی‌شود و paddingِ افقیِ خودِ bodyPadding (مثلاً صفر) می‌ماند —
  /// برای صفحه‌ای مثل Home جانا که هر سکشن خودش فاصله می‌گیرد ولی
  /// اسلایدر هیرو باید تمام‌عرضِ ویوپورت برود (عین قالب).
  final bool fullBleedHorizontal;

  /// کنترل‌کننده‌ی اسکرول بدنه (اختیاری — برای صفحاتی که به آن نیاز دارند)
  final ScrollController? scrollController;

  /// عنوان صریح هدر (اگر داده نشود، از مسیر فعلی خوانده می‌شود —
  /// برای صفحاتی که با MaterialPageRoute باز می‌شوند لازم است)
  final String? title;

  /// نوار اکشن ثابت بالای منوی پایین (مثل «ادامه یادگیری») — اختیاری
  final Widget? bottomAction;

  /// اگر false باشد، بدنه پشتِ نوارِ پایین نمی‌رود و کفِ ناحیهٔ اسکرول دقیقاً
  /// بالای همان نوار تمام می‌شود (مثل گفتگوی تیکت که آخرین پیام نباید زیرِ
  /// اینپوت پنهان بماند).
  final bool extendBody;

  /// اگر false باشد، بدنه اسکرولِ عمومی ندارد و تمامِ ارتفاعِ ناحیه را
  /// می‌گیرد؛ خودِ صفحه اسکرول را مدیریت می‌کند — برای صفحه‌هایی که باید
  /// از آخرین آیتم شروع شوند (گفتگو با لیست معکوس).
  final bool bodyScrollable;

  /// اگر false باشد پدینگ کیبورد به بدنه اضافه نمی‌شود — صفحه خودش
  /// اینپوت را بالای کیبورد می‌برد (مثل چت دستیار).
  final bool padBodyForKeyboard;

  void _defaultBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    // pop واقعی (Navigator/روتر) و اگر تاریخچه‌ی سفر بود همان صفحه‌ی قبلی؛
    // هیچ‌وقت مستقیم داشبورد قدیمی نه — مشتری انتظار برگشت به صفحه‌ای دارد
    // که از آن آمده.
    customerHeaderBack(context);
  }

  @override
  Widget build(BuildContext context) {
    // ── فاصله‌ی افقی یکسان برای همه‌ی صفحات در موبایل و تبلت ──
    // در عرض‌های کمتر از ۱۰۲۴ (موبایل/تبلت) فاصله‌ی چپ/راست بدنه به اندازه‌ی
    // لبه‌های هدر (۱۶) یکسان می‌شود تا محتوای همهٔ صفحات دقیقاً روی یک خط
    // با هدر تراز شود.
    final double screenW = MediaQuery.sizeOf(context).width;
    final bool isCompact = screenW < 1024;

    // ── یکسان‌سازی عمودی ──
    // پدینگ صفحه‌ایِ bodyPadding دیگر دست‌کم در اپ اعتبار ندارد؛
    // شابلون خودش فاصله را تعیین می‌کند:
    //  • بالا: در اپ نیتیو صفر — فاصلهٔ ثابت زیر هدر یک نوار/باکس
    //    خالی می‌ساخت (عین باگ فاصلهٔ ۱۲ شل که صفر شد).
    //  • پایین: فوتر curved با Stack روی بدنه می‌نشیند (نه slot
    //    bottomNavigationBar)؛ ارتفاع باند (برجستگی ۳۲ + کارت ۶۴ +
    //    فاصله ۱۲) را خودمان به پدینگ پایین اضافه می‌کنیم + ۱۶ تنفس
    //    آخر. اگر فوتر نیست همین‌جا اینسستِ ناوبار سیستمی اضافه می‌شود.
    // ✅ سفیدیِ بکگراند فقط مختص اپ نصب‌شده است. تقریباً همهٔ صفحات موبایل
    //    (و پیش‌فرض همین شابلون) سفیدِ خالص را به‌عنوان بکگراند می‌خواهند؛
    //    این سفید باید در اپ نیتیو سفید بماند ولی در مرورگر/وب به ته‌رنگِ تم
    //    تبدیل شود. `context.scaffoldBackground` خود همین تصمیم را می‌گیرد:
    //    در اپ نیتیو سفید و در وب primary50. رنگِ سفارشیِ غیرسفید
    //    (صفحاتی با بکگراند رنگیِ عامدانه) دست‌نخورده می‌ماند.
    final Color effectiveBackground = backgroundColor == const Color(0xFFFFFFFF)
        ? context.scaffoldBackground
        : backgroundColor;

    // وقتی نوار اکشن ثابت (ثبت‌نام/پرداخت/…) هست، فوتر curved را زیرش
    // نمی‌کشیم — ترکیب‌شان ارتفاع اضافه و باند سفیدِ بی‌خودی زیر دکمه
    // می‌ساخت (صفحهٔ جزئیات دوره و مشابه). خودِ اکشن SafeArea دارد.
    // کیبورد باز: فوتر بالای کیبورد نپرد — فقط Offstage می‌شود تا State
    // زنده بماند و حباب منو با mount/unmount دوباره انیمه نشود.
    // اینسِت واقعی از KeyboardOcclusion می‌آید چون شل viewInsets را صفر کرده.
    final double keyboardInset = KeyboardOcclusion.of(context);
    final bool keyboardOpen = keyboardInset > 0;
    // واجد شرایط بودن فوتر را به کیبورد وابسته نکن — وگرنه با هر باز/بسته
    // شدن کیبورد درخت عوض می‌شود و منو می‌پرد.
    final bool clusterFooterEligible = footer && bottomAction == null;
    final bool examsFooterEligible =
        clusterFooterEligible && customerExamsFooterShowsOn(context);
    final bool financeFooterEligible =
        clusterFooterEligible && customerFinanceFooterShowsOn(context);
    final bool coursesFooterEligible =
        clusterFooterEligible && customerCoursesFooterShowsOn(context);
    final bool mainFooterEligible =
        clusterFooterEligible && customerFooterShowsOn(context);
    // خوشهٔ مشتری: آزمون → مالی → دوره → اصلی.
    final bool clusterFooterEligibleAny =
        examsFooterEligible ||
        financeFooterEligible ||
        coursesFooterEligible ||
        mainFooterEligible;
    // فوتر ادمین را شل رسم می‌کند؛ اینجا فقط ارتفاع اسکرول را رزرو می‌کنیم.
    final bool adminFooterClearance =
        !clusterFooterEligibleAny && adminFooterShowsOn(context);
    final bool needsFooterClearance =
        clusterFooterEligibleAny || adminFooterClearance;
    // viewPadding = اینسِت خام سیستم (ناوبار/ژست)؛ برخلاف padding با
    // SafeArea/اسلات اسکفولد صفر نمی‌شود و محتوا زیر دکمه‌های اندروید
    // نمی‌رود (تناقض‌یابی و صفحات بدون فوتر curved).
    final double bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final double stdTop =
        topGap ?? (appChromeModeOf(context) ? 0 : bodyPadding.top);
    final double footerClearance = examsFooterEligible
        ? CustomerExamsFooterNav.bodyClearance
        : financeFooterEligible
        ? CustomerFinanceFooterNav.bodyClearance
        : coursesFooterEligible
        ? CustomerCoursesFooterNav.bodyClearance
        : adminFooterClearance
        ? AdminFooterNav.bodyClearance
        : CustomerFooterNav.bodyClearance;
    // با bottomAction خودِ نوار SafeArea دارد و اسکفولد بدنه را بالای
    // آن تمام می‌کند؛ فقط تنفس ۱۶/bodyPadding — نه دوباره bottomSafe.
    final bool hasBottomAction = bottomAction != null;
    final double breath =
        appChromeModeOf(context) ? 16 : bodyPadding.bottom;
    // رزرو فوتر حتی با کیبورد باز ثابت می‌ماند تا اسکرول الکی نپرد؛
    // فقط اختلاف ارتفاع کیبورد نسبت به فوتر به پدینگ اضافه می‌شود.
    final double reservedBottom =
        bottomGap ??
        (needsFooterClearance
            ? footerClearance + bottomSafe + breath
            : hasBottomAction
            ? breath
            : bottomSafe + breath);
    final double keyboardPad = (padBodyForKeyboard && keyboardOpen)
        ? (needsFooterClearance
              ? math.max(0.0, keyboardInset - footerClearance)
              : keyboardInset)
        : 0.0;
    final double stdBottom = reservedBottom + keyboardPad;
    final EdgeInsets effectivePadding = EdgeInsets.only(
      top: stdTop,
      bottom: stdBottom,
      left: isCompact && !fullBleedHorizontal ? 16 : bodyPadding.left,
      right: isCompact && !fullBleedHorizontal ? 16 : bodyPadding.right,
    );

    final Widget footerWidget = examsFooterEligible
        ? const CustomerExamsFooterNav()
        : financeFooterEligible
        ? const CustomerFinanceFooterNav()
        : coursesFooterEligible
        ? const CustomerCoursesFooterNav()
        : const CustomerFooterNav();

    // اکشن ثابت → bottomNavigationBar اسکفولد.
    // فوتر curved → Overlay روی بدنه (Stack)؛ اگر در bottomNavigationBar
    // برود Scaffold یک مستطیل توپُر پشت کارت می‌کشد (باگ گزارش‌شده).
    final Widget? actionBar = bottomAction;
    // با نوار اکشن، بدنه نباید زیر دکمه برود (جزئیات دوره / ادامه یادگیری).
    final bool effectiveExtendBody = actionBar != null ? false : extendBody;
    // فقط فوتر خوشهٔ مشتری؛ فوتر ادمین مال شل است.
    // Offstage با کیبورد: پنهان بدون dispose تا انیمیشن تب‌ها دوباره نزند.
    final Widget? curvedBar = clusterFooterEligibleAny
        ? Offstage(
            offstage: keyboardOpen,
            child: IgnorePointer(
              ignoring: keyboardOpen,
              child: RepaintBoundary(child: footerWidget),
            ),
          )
        : null;

    // اگر شل، هدر کاستومر را خودش کشیده باشد (نشانک ShellMobileHeaderScope)
    // هدر داخلی رسم نمی‌شود؛ وگرنه همان هدر دو بار تکرار می‌شد.
    final bool headerFromShell = ShellMobileHeaderScope.isProvided(context);

    // هدر مخصوص کاستومر است؛ سمت ادمین (حتی اگر صفحه MobilePageScaffold
    // داشته باشد، مثل تقویم/داشبورد موبایل مشاور) رسم نمی‌شود — ادمین
    // تاپ‌بار شل را دارد.
    final bool customerScope = ((Provider.of<AuthProvider>(
      context,
      listen: false,
    )).userType == 'customer');

    // MobilePageHeader حالا یک AppBar واقعی است (عین AppTopBar قالب) و
    // نوارِ وضعیت بالای toolbar را خودش رزرو و با رنگش می‌پوشاند — آنجا
    // هیچ سیاهی‌ای نمی‌ماند. پس هدری که رسم می‌شود (داخلی یا کشیده‌شده
    // توسط شل با نشانک ShellMobileHeaderScope) اینسِت بالا را مصرف کرده؛
    // SafeArea(top) بیرونی باید خاموش بماند وگرنه یک باند سفید خالی
    // به‌اندازهٔ نوار وضعیت بالای محتوا اضافه می‌شود (هدر دو برابر قد).
    // ادمین: هدر کاستومر نیست؛ باند وضعیت را تاپ‌بار شل مصرف کرده
    // (removePadding در شل)، پس اینجا هم SafeArea(top) خاموش می‌ماند.
    final bool headerDrawnHere =
        customerScope &&
        appChromeModeOf(context) &&
        showHeader &&
        !headerFromShell;
    final bool statusBandConsumed =
        headerDrawnHere || (customerScope && headerFromShell) || !customerScope;

    final Widget pageBody = Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: topSafeArea && !statusBandConsumed,
        bottom: false,
        child: Column(
          children: [
            ?statusBar,
            if (customerScope && showHeader && !headerFromShell)
              MobilePageHeader(
                title: title,
                showBackButton: showBackButton,
                onBack: () => _defaultBack(context),
              ),
            Expanded(
              child: _withKeyboardViewInsets(
                context,
                // اگر خودمان پدینگ کیبورد می‌گذاریم، viewInsets را برنگردان —
                // وگرنه TextField با showOnScreen دوباره اسکرول می‌دهد و صفحه می‌پرد.
                // صفحات با padBodyForKeyboard:false (مثل چت) خودشان جایشان را می‌خواهند.
                padBodyForKeyboard ? 0 : keyboardInset,
                bodyScrollable
                    // فیزیک از ScrollBehavior سراسری (main.dart) — در اندروید
                    // Clamping تا هیچ صفحه‌ای پایین‌تر از آخرین محتوا تا ابد
                    // اسکرول نکند؛ لرزانه فقط مختص iOS است.
                    // پدینگ اسکرول = رزرو فوتر؛ ویوپورت تا کف می‌آید تا
                    // محتوا از حاشیهٔ شفافِ کارت فوتر دیده شود (عین پروفایل).
                    ? SingleChildScrollView(
                        controller: scrollController,
                        padding: effectivePadding,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxBodyWidth),
                            child: body,
                          ),
                        ),
                      )
                    // اسکرول را خودِ صفحه مدیریت می‌کند. فاصله فقط داخل
                    // اسکرول inject می‌شود؛ ویوپورت تا کف (بدون باند خاکستری).
                    : _FooterAwareBody(
                        needsFooterClearance: needsFooterClearance,
                        padding: effectivePadding,
                        maxBodyWidth: maxBodyWidth,
                        child: body,
                      ),
              ),
            ),
          ],
        ),
      ),
    );

    final scaffold = Scaffold(
      backgroundColor: effectiveBackground,
      // فوتر curved دیگر در bottomNavigationBar نیست؛ با bottomAction
      // بدنه بالای نوار تمام می‌شود تا محتوا زیر CTA نرود.
      // false: اسکفولد با اینسِت کیبورد جمع نشود و نوار پایین را بالا نبرد.
      resizeToAvoidBottomInset: false,
      extendBody: effectiveExtendBody,
      bottomNavigationBar: actionBar,
      body: curvedBar == null
          ? pageBody
          : curvedFooterOverlay(
              context: context,
              body: pageBody,
              footer: curvedBar,
            ),
    );

    // 📌 هدر را شل رسم می‌کند: بازگشتِ صفحه (سفارشی یا پیش‌فرض) را به
    // کنترلرِ هدرِ شل وصل کن تا فلشِ بالا روی همهٔ صفحات کار کند — نه فقط
    // وقتی onBack سفارشی داده شده.
    if (headerFromShell) {
      return _ShellHeaderBackBinder(
        onBack: () => _defaultBack(context),
        child: scaffold,
      );
    }
    return scaffold;
  }
}

/// شل `viewInsets` را صفر کرده تا اسکفولد جمع نشود؛ اینجا فقط برای بدنه
/// مقدار واقعی را برمی‌گردانیم تا TextField با ensureVisible بالای کیبورد بیاید.
Widget _withKeyboardViewInsets(
  BuildContext context,
  double keyboardInset,
  Widget child,
) {
  // ⚠ همیشه همان MediaQuery را برگردان — حتی وقتی کیبورد بسته است (اینسِت ۰).
  // قبلاً با اینسِت ۰ خودِ child برمی‌گشت و با باز شدن کیبورد یک MediaQuery
  // دورش اضافه می‌شد؛ تغییر نوع ویجت والد کل بدنه (و TextField چت) را
  // unmount/mount می‌کرد → فوکوس از دست می‌رفت → کیبورد بسته می‌شد → اینسِت ۰
  // → دوباره ساخته می‌شد: حلقهٔ «کیبورد می‌پرد و نمی‌شود تایپ کرد».
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(
      viewInsets: mq.viewInsets.copyWith(bottom: keyboardInset),
    ),
    child: child,
  );
}

/// بدنهٔ غیر‌اسکرولِ شابلون — ویوپورت تا کف می‌ماند تا حاشیهٔ شفاف فوتر
/// محتوا را نشان بدهد (بدون باند خاکستری). فاصلهٔ پایین داخل اسکرول
/// inject می‌شود تا آخرین آیتم زیر کارت سفید نرود.
class _FooterAwareBody extends StatelessWidget {
  const _FooterAwareBody({
    required this.needsFooterClearance,
    required this.padding,
    required this.maxBodyWidth,
    required this.child,
  });

  final bool needsFooterClearance;
  final EdgeInsets padding;
  final double maxBodyWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget boxed = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBodyWidth),
        child: child,
      ),
    );

    if (!needsFooterClearance) {
      return Padding(padding: padding, child: boxed);
    }

    final edge = EdgeInsets.only(
      top: padding.top,
      left: padding.left,
      right: padding.right,
    );
    final double inset = padding.bottom;
    final mq = MediaQuery.of(context);

    return MediaQuery(
      data: mq.copyWith(
        padding: mq.padding.copyWith(bottom: inset),
      ),
      child: Padding(
        padding: edge,
        child: hatefInjectFooterScrollInset(boxed, inset),
      ),
    );
  }
}

/// ویجتِ کوچکِ چسبان: تا وقتی صفحه‌ی داخلِ شل زنده است، `onBack` را در
/// کنترلرِ هدرِ شل ثبت و موقع خروج پاک می‌کند. dispatch پایدار نگه داشته
/// می‌شود تا rebuildهای صفحه ثبت/پاکِ مکرر نسازد و شناسهٔ پاک‌کردن بخورد.
class _ShellHeaderBackBinder extends StatefulWidget {
  const _ShellHeaderBackBinder({required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  State<_ShellHeaderBackBinder> createState() => _ShellHeaderBackBinderState();
}

class _ShellHeaderBackBinderState extends State<_ShellHeaderBackBinder> {
  ShellHeaderBackController? _controller;
  late final VoidCallback _dispatch;

  @override
  void initState() {
    super.initState();
    _dispatch = () => widget.onBack();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ShellMobileHeaderScope.controllerOf(context);
    if (!identical(next, _controller)) {
      _detach();
      _controller = next;
      _controller?.callback = _dispatch;
    }
  }

  void _detach() {
    final c = _controller;
    if (c != null && identical(c.callback, _dispatch)) c.callback = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
