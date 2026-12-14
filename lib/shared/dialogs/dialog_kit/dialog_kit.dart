// lib/app/shared/dialogs/dialog_kit/dialog_kit.dart
//
// Design System مشترک دیالوگ‌های پنل (Modal دسکتاپ RTL)
// همهٔ دیالوگ‌های جدید باید از همین توکن‌ها و ویجت‌ها پیروی کنند تا
// فونت، رنگ (تم)، ابعاد، Header/Body/Footer و دکمه‌ها یکسان بمانند.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, TextInputFormatter;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

// ============================================================
// 📐 توکن‌ها
// ============================================================

abstract final class DialogKit {
  static const String font = 'Vazirmatn';

  // Overlay پشت Modal — عمق بیشتر برای جدا شدن مودال از پنل
  static const Color barrier = Color(0xB005122C);

  // رنگ‌های ساختاری از تم (context.palette) خوانده می‌شوند؛
  // این‌ها ثابت‌های مکمل اسپک هستند (زبان «Ink Azure»):
  static const Color close = Color(0xFF1E3A7A);
  static const Color title = Color(0xFF0B1B4D);
  static const Color subtitle = Color(0xFF6B7A9E);
  static const Color labelDark = Color(0xFF0F1F52);
  static const Color labelMuted = Color(0xFF3F5078);
  static const Color muted = Color(0xFF8491B0);
  static const Color required = Color(0xFFE11D48);

  static const Color inputBorder = Color(0xFFD5DEEE);
  static const Color inputBorderHover = Color(0xFFB8C6E0);
  static const Color inputFill = Color(0xFFF6F8FC);
  static const Color inputFillFocused = Color(0xFFFFFFFF);
  static const Color inputFillDisabled = Color(0xFFF0F3F8);
  static const Color cardBorder = Color(0xFFE2E8F2);
  static const Color cancelBg = Color(0xFFF0F4FC);
  static const Color cancelText = Color(0xFF15306E);

  static const Color toggleOn = Color(0xFF059669);
  static const Color toggleOff = Color(0xFF9AA3B5);

  static const Color noticeBg = Color(0xFFEFF6FF);
  static const Color noticeBorder = Color(0xFFCDE0FF);
  static const Color noticeText = Color(0xFF1D4ED8);

  static const Color successBg = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);
  static const Color successText = Color(0xFF047857);

  static const Color warningBg = Color(0xFFFFF7ED);
  static const Color warningBorder = Color(0xFFFED7AA);
  static const Color warningText = Color(0xFFC2410C);

  static const Color dangerBg = Color(0xFFFFF1F2);
  static const Color dangerBorder = Color(0xFFFECDD3);
  static const Color dangerText = Color(0xFFBE123C);

  // تایپوگرافی سرتیتر/زیرتیتر
  static const double titleSize = 22;
  static const double subtitleSize = 13;
  static const double fieldLabelSize = 14.5;
  static const double fieldHelpSize = 12.5;
  static const double optionTitleSize = 16;
  static const double optionDescSize = 13;

  // اسکلت: هدر سفیدِ جزئیات‌دار، بدنه tint ملایم، شعاع بزرگ
  static const double modalRadius = 28;
  static const double cardRadius = 16;
  static const double fieldRadius = 14;
  static const double headerHeight = 100;
  static const double footerHeight = 84;
  static const double bodyPadding = 22;
  static const double inputHeight = 52;
  static const double inputHeightSm = 46;
  static const double gap = 14;
  static const double accentRail = 3;

  /// پس‌زمینهٔ بدنه — کمی گرم‌تر از هدر سفید تا لایه‌ها جدا شوند
  static const Color bodyWash = Color(0xFFF5F7FB);

  static const BoxShadow modalShadow = BoxShadow(
    color: Color(0x66040E24),
    blurRadius: 64,
    offset: Offset(0, 32),
    spreadRadius: -6,
  );

  static const BoxShadow modalAmbient = BoxShadow(
    color: Color(0x28040E24),
    blurRadius: 20,
    offset: Offset(0, 6),
  );

  static List<BoxShadow> softLift([Color? tint]) => [
        BoxShadow(
          color: (tint ?? const Color(0xFF0B1B4D)).withValues(alpha: 0.06),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: (tint ?? const Color(0xFF0B1B4D)).withValues(alpha: 0.03),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> focusGlow(Color accent) => [
        BoxShadow(
          color: accent.withValues(alpha: 0.18),
          blurRadius: 0,
          spreadRadius: 3,
        ),
        BoxShadow(
          color: accent.withValues(alpha: 0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static const EdgeInsets modalInset = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 20,
  );

  /// پل تصمیمِ ساختار دیالوگ‌های مشترک پنل/موبایل:
  /// ≥1100px → Modal دسکتاپ (KitModal) | کمتر → Bottom Sheet (MobileDialogSheet)
  static const double desktopShellBreakpoint = 1100;

  static bool isDesktopShell(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopShellBreakpoint;

  /// ارقام فارسی
  static String fa(Object value) => value
      .toString()
      .replaceAll('0', '۰')
      .replaceAll('1', '۱')
      .replaceAll('2', '۲')
      .replaceAll('3', '۳')
      .replaceAll('4', '۴')
      .replaceAll('5', '۵')
      .replaceAll('6', '۶')
      .replaceAll('7', '۷')
      .replaceAll('8', '۸')
      .replaceAll('9', '۹');

  /// بازکردن Modal روی Overlay تیرهٔ استاندارد
  /// روی ناوبرِ ریشه (useRootNavigator: true) — هماهنگ با دکمههای دیالوگ که
  /// خودشان را با `Navigator.of(context, rootNavigator: true)` میبندند.
  /// barrierDismissible روشن است تا اگر محتوای مودال نیاید، صفحه با کلیک
  /// بیرون / Escape قفل نماند (باگ هالهٔ تقویم و مشابه).
  static Future<T?> show<T>(BuildContext context, WidgetBuilder builder) {
    return showDialog<T>(
      context: context,
      useRootNavigator: true,
      barrierColor: barrier,
      barrierDismissible: true,
      builder: (dialogContext) => placeDialogAboveKeyboard(
        dialogContext,
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () {
              Navigator.of(dialogContext, rootNavigator: true).maybePop();
            },
          },
          child: Focus(
            autofocus: true,
            child: Builder(builder: builder),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧱 صفحهٔ میزبان — بک‌گراند پنل + بازکردن خودکار Modal
// ============================================================

/// الگوی ثابت صفحات دیالوگ‌دار داخل شل:
/// Scaffold RTL، پدینگ ۱۶ (هم‌تراز role_list)، کارت سفید با هدر عنوان
/// و دکمهٔ اقدام، و باز شدن خودکار Modal در فریم اول.
class KitPanelPage extends StatefulWidget {
  const KitPanelPage({
    super.key,
    required this.title,
    required this.dialog,
    required this.child,
    this.subtitle,
    this.icon,
    this.actionLabel = 'افزودن',
    this.successMessage,
    this.onSuccess,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final String actionLabel;

  /// سازندهٔ محتوای Modal؛ باید Dialog برگرداند و با pop(bool) نتیجه بدهد.
  final WidgetBuilder dialog;

  /// پیام Toast وقتی Modal با نتیجهٔ true بسته شود.
  final String? successMessage;

  /// فراخوانی بعد از موفقیت Modal (مثلاً refresh بک‌گراند).
  final VoidCallback? onSuccess;

  /// محتوای بک‌گراند (معمولاً جدول).
  final Widget child;

  @override
  State<KitPanelPage> createState() => _KitPanelPageState();
}

class _KitPanelPageState extends State<KitPanelPage> {
  bool _shownOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_shownOnce) {
        _shownOnce = true;
        _open();
      }
    });
  }

  Future<void> _open() async {
    final result = await DialogKit.show<bool>(context, widget.dialog);
    if (!mounted || result != true) return;
    if (widget.successMessage != null) {
      ToastService().showSuccessGlobal(widget.successMessage!);
    }
    widget.onSuccess?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final isMobileScreen = MediaQuery.sizeOf(context).width < 576;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.scaffoldBackground,
        body: Padding(
          padding: EdgeInsets.fromLTRB(16, isMobileScreen ? 16 : 0, 16, 16),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (widget.icon != null) ...[
                        KitLeadingIcon(
                          icon: widget.icon!,
                          size: 44,
                          iconSize: 22,
                          radius: 12,
                          filled: false,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontFamily: DialogKit.font,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (widget.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: DialogKit.font,
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _open,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(
                          widget.actionLabel,
                          style: const TextStyle(fontFamily: DialogKit.font),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.primary500,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          textStyle: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.outlineVariant),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🪟 میزبان deep-link دسکتاپ — فقط برای باز شدن مستقیم URL
// ============================================================

/// مثل MobileDialogOpenerPage اما برای Modal دسکتاپ:
/// در فریم اول DialogKit.show را باز می‌کند و با بسته‌شدن، خودِ
/// صفحه هم از پشته خارج می‌شود. برای لینک مستقیم /customer-dashboard/…
class DesktopDialogHostPage extends StatefulWidget {
  const DesktopDialogHostPage({super.key, required this.dialog});

  /// سازندهٔ محتوای Modal (باید Dialog برگرداند).
  final WidgetBuilder dialog;

  @override
  State<DesktopDialogHostPage> createState() => _DesktopDialogHostPageState();
}

class _DesktopDialogHostPageState extends State<DesktopDialogHostPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await DialogKit.show(context, widget.dialog);
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.palette.scaffoldBackground,
        body: const SizedBox.expand(),
      ),
    );
  }
}

// ============================================================
// 🪟 میزبان اعلامیِ دیالوگ — جایگزین امن برای مسیرهای بیرون از Shell
// ============================================================

/// نسخهٔ **اعلامی** [DesktopDialogHostPage]؛ فقط برای مسیرهایی که **بیرون از
/// ShellRoute** و روی ناوبر ریشه تعریف شده‌اند (مثل
/// `/customer-dashboard/info-details` و مسیرهای گواهینامه).
///
/// چرا لازم است؟ [DesktopDialogHostPage] یک Scaffold خالی (صفحهٔ سفید)
/// می‌سازد و در فریم اول با `showDialog(useRootNavigator: true)` یک Route
/// **دستوری** روی همان ناوبری می‌گذارد که go_router آن را به‌صورت **اعلامی**
/// (`pages:`) مدیریت می‌کند. وقتی کاربر دکمهٔ بکِ مرورگر را می‌زند، go_router
/// صفحهٔ میزبان را اعلامی حذف می‌کند در حالی که Route دستوریِ دیالوگ هنوز
/// بالای آن است؛ همین ناهمگامیِ declarative/imperative باعث assert در
/// `framework.dart` (`element._lifecycleState == _ElementLifecycle.inactive`)
/// روی GlobalKey اسکلِ شل می‌شود و صفحه سفید می‌ماند.
/// این ویجت همان دیالوگ را **بدون** `showDialog` و بدون خود‌pop مستقیماً
/// داخل خودِ مسیر روتر رسم می‌کند؛ پس فقط یک Route وجود دارد و بک، همان یک
/// Route را تمیز pop می‌کند. بستنِ دیالوگ (دکمهٔ ✕ / Esc) همان
/// `Navigator.maybePop()` است که خودِ صفحهٔ روتر را می‌بندد.
class DeclarativeDialogPage extends StatelessWidget {
  const DeclarativeDialogPage({super.key, required this.dialog});

  /// سازندهٔ محتوای Modal (باید Dialog برگرداند).
  final WidgetBuilder dialog;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          // پس‌زمینهٔ میزبان + اسکرین تیرهٔ مودال؛ همان ظاهر دیالوگ قبلی،
          // ولی اعلامی و بدون هیچ Route دستوری روی ناوبر ریشه.
          Positioned.fill(
            child: ColoredBox(color: context.palette.scaffoldBackground),
          ),
          const Positioned.fill(child: ColoredBox(color: DialogKit.barrier)),
          dialog(context),
        ],
      ),
    );
  }
}

// ============================================================
// 🪟 فریم استاندارد Modal (Header / Body / Footer)
// ============================================================

class KitModal extends StatelessWidget {
  const KitModal({
    super.key,
    required this.title,
    required this.onClose,
    required this.body,
    required this.footer,
    this.subtitle,
    this.headerLeading,
    this.width = 971,
    this.height = 895,
    this.headerHeight = DialogKit.headerHeight,
    this.footerHeight = DialogKit.footerHeight,
    this.bodyPadding = const EdgeInsets.all(DialogKit.bodyPadding),
    this.footerPadding = const EdgeInsets.symmetric(horizontal: 16),
    this.titleFontSize = DialogKit.titleSize,
    this.titleColor,
    this.titleFontWeight,
  });

  final String title;
  final String? subtitle;
  final Widget? headerLeading;
  final VoidCallback onClose;
  final Widget body;
  final Widget footer;
  final double width;
  final double height;
  final double headerHeight;
  final double footerHeight;
  final EdgeInsetsGeometry bodyPadding;
  final EdgeInsetsGeometry footerPadding;
  final double titleFontSize;
  final Color? titleColor;
  final FontWeight? titleFontWeight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ink = titleColor ?? DialogKit.title;

    return Dialog(
      insetPadding: DialogKit.modalInset,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.92, end: 1),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Opacity(
          opacity: ((scale - 0.92) / 0.08).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Clamp to viewport so laptop screens never clip the modal.
            final view = MediaQuery.sizeOf(context);
            final modalWidth = math.min(
              width,
              math.min(constraints.maxWidth, view.width * 0.92),
            );
            final modalHeight = math.min(
              height,
              math.min(constraints.maxHeight, view.height * 0.88),
            );
            // Empty footer (SizedBox.shrink) must NOT reserve the 84px white bar.
            final showFooter = !_isBlankFooter(footer);
            return Container(
              width: modalWidth,
              height: modalHeight,
              decoration: BoxDecoration(
                color: DialogKit.bodyWash,
                borderRadius: BorderRadius.circular(DialogKit.modalRadius),
                border: Border.all(
                  color: palette.outlineVariant.withValues(alpha: 0.55),
                ),
                boxShadow: const [
                  DialogKit.modalShadow,
                  DialogKit.modalAmbient,
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(DialogKit.modalRadius),
                child: Column(
                  children: [
                    // ══ هدر سفید ساده — بدون دایرهٔ شبتاب / نقطه / glow کنار ✕ ══
                    SizedBox(
                      height: headerHeight,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Colors.white),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: DialogKit.accentRail,
                              color: palette.primary500,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 18, 60, 14),
                            child: Row(
                              children: [
                                if (headerLeading != null) ...[
                                  headerLeading!,
                                  const SizedBox(width: 14),
                                ],
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: TextStyle(
                                          fontFamily: DialogKit.font,
                                          fontSize: titleFontSize,
                                          fontWeight: titleFontWeight ??
                                              FontWeight.w800,
                                          color: ink,
                                          height: 1.35,
                                          letterSpacing: -0.25,
                                        ),
                                      ),
                                      if (subtitle != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle!,
                                          style: const TextStyle(
                                            fontFamily: DialogKit.font,
                                            fontSize: DialogKit.subtitleSize,
                                            fontWeight: FontWeight.w500,
                                            color: DialogKit.subtitle,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PositionedDirectional(
                            top: 14,
                            end: 14,
                            child: _KitCloseChip(onClose: onClose),
                          ),
                        ],
                      ),
                    ),
                    const KitDivider(),
                    Expanded(
                      child: ColoredBox(
                        color: DialogKit.bodyWash,
                        child: Padding(padding: bodyPadding, child: body),
                      ),
                    ),
                    if (showFooter)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(
                              color: palette.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0B1B4D).withValues(
                                alpha: 0.05,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: _footerSlot(constraints.maxWidth),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// `SizedBox.shrink()` / empty Row → no footer chrome (avoids stray white bar).
  static bool _isBlankFooter(Widget footer) {
    if (footer is SizedBox) {
      final box = footer;
      if (box.child != null) return false;
      final h = box.height ?? 0;
      final w = box.width ?? 0;
      return h <= 0 && w <= 0;
    }
    if (footer is Row) return footer.children.isEmpty;
    return false;
  }

  /// فوترِ باریک: ردیفِ دکمه‌های فوتر با عرضِ ثابت برای میزِ دسکتاپ نوشته
  /// شده، ولی چند دیالوگ (ویزارد پلن، انتخاب رویداد…) شاخهٔ موبایل ندارند و
  /// همین Modal مرکزی را روی گوشیِ ۳۲۰–۴۳۰px می‌کشند؛ آن‌جا جمعِ عرضِ دکمه‌ها
  /// از فوتر رد می‌شد و اورفلوی افقی می‌داد. روی عرضِ باریک همان بچه‌ها
  /// ستونی و فول‌عرض می‌شوند (Spacer و فاصله‌های SizedBox(width) دور ریخته
  /// می‌شوند)؛ روی دسکتاپ هیچ چیزی عوض نمی‌شود.
  /// ⚠️ مبنای تشخیص، عرضِ واقعیِ پنجره (constraints.maxWidth) است نه عرضِ
  /// خودِ مودال — دیالوگ‌های عمداً کم‌عرض (مثل ویرایشگر فیلد ۴۶۰px) روی
  /// میزِ کار باید همان ردیف افقی دکمه‌ها را حفظ کنند.
  static const double _kFooterStackMaxWidth = 600;

  Widget _footerSlot(double modalWidth) {
    if (modalWidth >= _kFooterStackMaxWidth || footer is! Row) {
      return SizedBox(
        height: footerHeight,
        child: Padding(
          padding: footerPadding,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: footer,
          ),
        ),
      );
    }
    final items = <Widget>[];
    for (final a in (footer as Row).children) {
      if (a is Spacer) continue;
      if (a is SizedBox && a.width != null && a.height == null) continue;
      items.add(
        SizedBox(width: double.infinity, child: a is Expanded ? a.child : a),
      );
      items.add(const SizedBox(height: 8));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    items.removeLast();
    // ارتفاع فوتر با محتوا بزرگ می‌شود؛ بدنه Flexible جا را کم می‌کند و
    // اسکرولِ خودش را دارد، پس باز هم اورفلو نمی‌گیریم.
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: footerHeight),
      child: Padding(
        padding: footerPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: items,
        ),
      ),
    );
  }
}

class KitDivider extends StatelessWidget {
  const KitDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final line = context.palette.outlineVariant.withValues(alpha: 0.55);
    return SizedBox(
      height: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [
              line.withValues(alpha: 0.0),
              line,
              line,
              line.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.12, 0.88, 1.0],
          ),
        ),
      ),
    );
  }
}

/// دکمهٔ بستن روی هدر سفید.
class _KitCloseChip extends StatefulWidget {
  const _KitCloseChip({required this.onClose});

  final VoidCallback onClose;

  @override
  State<_KitCloseChip> createState() => _KitCloseChipState();
}

class _KitCloseChipState extends State<_KitCloseChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.08 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Material(
          color: _hovered
              ? palette.primary500.withValues(alpha: 0.10)
              : const Color(0xFFF3F6FB),
          shape: CircleBorder(
            side: BorderSide(
              color: _hovered
                  ? palette.primary500.withValues(alpha: 0.22)
                  : palette.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onClose,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                Icons.close_rounded,
                size: 20,
                color: _hovered
                    ? palette.primary500
                    : DialogKit.close.withValues(alpha: 0.88),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// آیکون استاندارد ابتدای هدر همهٔ Modalها —
/// • filled (پیش‌فرض): باکسِ مربعیِ رنگ‌خورده با ردیوس، بک‌گراند primary،
///   آیکن سفید + حلقهٔ نرم.
/// • filled: false — باکس سفید با حاشیه، آیکن primary (برای ردیف‌های لیست).
class KitLeadingIcon extends StatelessWidget {
  const KitLeadingIcon({
    super.key,
    required this.icon,
    this.size = 52,
    this.iconSize = 26,
    this.radius = 14,
    this.circle = false,
    this.filled = true,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final bool circle;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
        color: filled ? null : palette.dialogBackground,
        gradient: filled
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(palette.primary500, const Color(0xFF38BDF8), 0.18)!,
                  Color.lerp(palette.primary500, const Color(0xFF0A2A6E), 0.32)!,
                ],
              )
            : null,
        border: filled
            ? Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1,
              )
            : Border.all(color: palette.outlineVariant),
        boxShadow: filled
            ? [
                BoxShadow(
                  color: palette.primary500.withValues(alpha: 0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: palette.primary500.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: filled ? Colors.white : palette.primary500,
      ),
    );
  }
}

// ============================================================
// 🔘 دکمه‌ها
// ============================================================

class KitPrimaryButton extends StatelessWidget {
  const KitPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon = false,
    this.width = 170,
    this.height = 50,
    this.radius = 6,
    this.fontSize = 14.5,
    this.loading = false,
    this.background,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool trailingIcon;
  final double width;
  final double height;
  final double radius;
  final double fontSize;
  final bool loading;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? context.palette.primary500;
    final deep = Color.lerp(bg, const Color(0xFF061A4A), 0.26)!;
    final mid = Color.lerp(bg, const Color(0xFF38BDF8), 0.12)!;
    final r = radius <= 6 ? 12.0 : radius;
    final disabled = loading || onPressed == null;
    final button = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: disabled && !loading ? 0.55 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [mid, bg, deep],
            stops: const [0.0, 0.45, 1.0],
          ),
          boxShadow: disabled
              ? null
              : [
                  BoxShadow(
                    color: bg.withValues(alpha: 0.34),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: bg.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: ElevatedButton.icon(
          onPressed: loading ? null : onPressed,
          icon: loading
              ? SizedBox(
                  width: fontSize + 2,
                  height: fontSize + 2,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : icon == null
              ? const SizedBox.shrink()
              : Icon(icon, size: fontSize + 4),
          label: Text(
            label,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
          iconAlignment: trailingIcon ? IconAlignment.end : IconAlignment.start,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r),
            ),
            padding: EdgeInsets.symmetric(horizontal: icon == null ? 18 : 14),
          ),
        ),
      ),
    );
    if (width <= 0) {
      return SizedBox(height: height, child: button);
    }
    return SizedBox(width: width, height: height, child: button);
  }
}

class KitSecondaryButton extends StatelessWidget {
  const KitSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon = false,
    this.width = 115,
    this.height = 50,
    this.radius = 6,
    this.fontSize = 14,
    this.foregroundColor,
    this.background,
    this.borderColor,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool trailingIcon;
  final double width;
  final double height;
  final double radius;
  final double fontSize;
  final Color? foregroundColor;
  final Color? background;
  final Color? borderColor;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final fg = foregroundColor ?? DialogKit.cancelText;
    final r = radius <= 6 ? 12.0 : radius;
    final button = TextButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? SizedBox(
              width: fontSize + 2,
              height: fontSize + 2,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
            )
          : icon == null
          ? const SizedBox.shrink()
          : Icon(icon, size: fontSize + 4, color: fg),
      label: Text(
        label,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
      iconAlignment: trailingIcon ? IconAlignment.end : IconAlignment.start,
      style: TextButton.styleFrom(
        backgroundColor: background ?? DialogKit.cancelBg,
        foregroundColor: fg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r),
          side: BorderSide(
            color: borderColor ?? const Color(0xFFCDD8EC),
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: icon == null ? 14 : 10),
      ),
    );
    if (width <= 0) {
      return SizedBox(height: height, child: button);
    }
    return SizedBox(width: width, height: height, child: button);
  }
}

// ============================================================
// 🏷 لیبل و اینپوت
// ============================================================

class KitFieldLabel extends StatelessWidget {
  const KitFieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.help = false,
    this.hint,
  });

  final String text;
  final bool required;
  final bool help;

  /// زیرتیتر راهنما زیر سرتیتر فیلد (هم‌سبک دیالوگ مرجع).
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final label = Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: DialogKit.fieldLabelSize,
            fontWeight: FontWeight.w800,
            color: DialogKit.labelDark,
            height: 1.35,
            letterSpacing: -0.15,
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (constraints.hasBoundedWidth)
                    Flexible(child: label)
                  else
                    label,
                  if (required)
                    const Text(
                      ' *',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: DialogKit.fieldLabelSize,
                        fontWeight: FontWeight.w800,
                        color: DialogKit.required,
                        height: 1.35,
                        letterSpacing: 0,
                      ),
                    ),
                  if (help) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.help_outline_rounded,
                      size: 15,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              if (hint != null && hint!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  hint!,
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.fieldHelpSize,
                    fontWeight: FontWeight.w500,
                    color: DialogKit.subtitle,
                    height: 1.45,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// حالت بصری اینپوت — برای فوکوس/خطا/غیرفعال/موفق
enum KitFieldTone { idle, focused, error, disabled, success }

InputDecoration kitInputDecoration(
  BuildContext context, {
  double radius = DialogKit.fieldRadius,
  String? hintText,
  KitFieldTone tone = KitFieldTone.idle,
  String? errorText,
}) {
  final palette = context.palette;
  final err = context.error;
  Color borderColor;
  double borderWidth = 1;
  Color fill = DialogKit.inputFill;

  switch (tone) {
    case KitFieldTone.focused:
      borderColor = palette.primary500;
      borderWidth = 1.7;
      fill = DialogKit.inputFillFocused;
    case KitFieldTone.error:
      borderColor = err;
      borderWidth = 1.5;
      fill = DialogKit.dangerBg.withValues(alpha: 0.35);
    case KitFieldTone.disabled:
      borderColor = DialogKit.inputBorder.withValues(alpha: 0.7);
      fill = DialogKit.inputFillDisabled;
    case KitFieldTone.success:
      borderColor = DialogKit.successText;
      borderWidth = 1.4;
      fill = DialogKit.successBg.withValues(alpha: 0.45);
    case KitFieldTone.idle:
      borderColor = DialogKit.inputBorder;
  }

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: fill,
    hintText: hintText,
    errorText: errorText,
    hintStyle: TextStyle(
      fontFamily: DialogKit.font,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: palette.onSurfaceVariant.withValues(alpha: 0.72),
    ),
    errorStyle: TextStyle(
      fontFamily: DialogKit.font,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: err,
      height: 1.3,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(borderColor, borderWidth),
    focusedBorder: border(
      tone == KitFieldTone.error ? err : palette.primary500,
      1.7,
    ),
    errorBorder: border(err, 1.5),
    focusedErrorBorder: border(err, 1.7),
    disabledBorder: border(DialogKit.inputBorder.withValues(alpha: 0.7)),
    border: border(borderColor, borderWidth),
  );
}

/// اینپوت «لخت» داخل باکس از پیش کشیده‌شده (متن چندخطی، ادیتور و…)
/// هیچ جعبه/بک‌گراند دوم‌ای نمی‌سازد؛ فقط خودِ متن و placeholder.
InputDecoration kitBareInputDecoration(
  BuildContext context, {
  String? hintText,
  EdgeInsetsGeometry contentPadding = EdgeInsets.zero,
}) {
  return InputDecoration(
    isDense: true,
    filled: false,
    fillColor: Colors.transparent,
    hintStyle: TextStyle(
      fontFamily: DialogKit.font,
      fontSize: 12.5,
      color: context.palette.onSurfaceVariant.withValues(alpha: 0.75),
    ),
    hintText: hintText,
    contentPadding: contentPadding,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
  );
}

/// متن کانتر «۰/۵۰» داخل انتهای اینپوت
Widget kitCounter(String text) => Text(
  text,
  style: const TextStyle(
    fontFamily: DialogKit.font,
    fontSize: 12,
    color: DialogKit.muted,
    fontWeight: FontWeight.w500,
  ),
);

/// اینپوت استاندارد دیالوگ‌های دسکتاپ — لیبل بالای فیلد + آیکن داخل
/// باکسِ رنگ‌خورده. همهٔ دیالوگ‌ها برای ساختار یکسانِ اینپوت‌ها باید
/// از این ویجت استفاده کنند (جانشینِ TextField خام + kitInputDecoration).
/// حالت‌ها: idle / focused (حلقهٔ نور) / error / disabled / success.
class KitTextField extends StatefulWidget {
  const KitTextField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.hint,
    this.required = false,
    this.help = false,
    this.keyboardType,
    this.maxLines = 1,
    this.ltr = false,
    this.enabled = true,
    this.onChanged,
    this.errorText,
    this.success = false,
    this.suffixText,
    this.inputFormatters,
    this.obscureText = false,
    this.onToggleObscure,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final String? hint;
  final bool required;
  final bool help;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool ltr;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final bool success;
  final String? suffixText;
  final List<TextInputFormatter>? inputFormatters;

  /// رمز عبور — متن مخفی می‌ماند. با [onToggleObscure] آیکن نمایش/مخفی می‌آید.
  final bool obscureText;
  final VoidCallback? onToggleObscure;

  @override
  State<KitTextField> createState() => _KitTextFieldState();
}

class _KitTextFieldState extends State<KitTextField> {
  bool _focused = false;

  KitFieldTone get _tone {
    if (!widget.enabled) return KitFieldTone.disabled;
    if (widget.errorText != null && widget.errorText!.isNotEmpty) {
      return KitFieldTone.error;
    }
    if (widget.success) return KitFieldTone.success;
    if (_focused) return KitFieldTone.focused;
    return KitFieldTone.idle;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final errColor = context.error;
    final tone = _tone;
    final accent = hasError
        ? errColor
        : widget.success
            ? DialogKit.successText
            : palette.primary500;

    Color fillFor(KitFieldTone t) => switch (t) {
          KitFieldTone.focused => DialogKit.inputFillFocused,
          KitFieldTone.error => DialogKit.dangerBg.withValues(alpha: 0.28),
          KitFieldTone.disabled => DialogKit.inputFillDisabled,
          KitFieldTone.success => DialogKit.successBg.withValues(alpha: 0.4),
          KitFieldTone.idle => DialogKit.inputFill,
        };

    final field = Focus(
      onFocusChange: (v) => setState(() => _focused = v),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          color: fillFor(tone),
          border: Border.all(
            color: hasError
                ? errColor
                : _focused
                    ? accent
                    : widget.success
                        ? DialogKit.successText
                        : DialogKit.inputBorder,
            width: _focused || hasError ? 1.7 : 1.2,
          ),
          boxShadow: (_focused && !hasError)
              ? DialogKit.focusGlow(accent)
              : DialogKit.softLift(),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 4,
                color: _focused || hasError || widget.success
                    ? accent
                    : accent.withValues(alpha: 0.35),
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  enabled: widget.enabled,
                  obscureText: widget.obscureText,
                  enableSuggestions: !widget.obscureText,
                  autocorrect: !widget.obscureText,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  maxLines: widget.obscureText ? 1 : widget.maxLines,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: widget.enabled
                        ? DialogKit.labelDark
                        : DialogKit.muted,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: palette.onSurfaceVariant.withValues(alpha: 0.72),
                    ),
                    suffixText: widget.suffixText,
                    suffixIcon: widget.onToggleObscure == null
                        ? null
                        : IconButton(
                            onPressed: widget.onToggleObscure,
                            icon: Icon(
                              widget.obscureText
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: DialogKit.muted,
                            ),
                          ),
                    suffixStyle: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: DialogKit.muted,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: widget.icon == null
                        ? null
                        : Container(
                            width: 40,
                            height: 40,
                            margin: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: _focused ? 0.16 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(widget.icon, size: 20, color: accent),
                          ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 46,
                      minHeight: 46,
                    ),
                  ),
                  onChanged: widget.onChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(
          widget.label,
          required: widget.required,
          help: widget.help,
        ),
        Directionality(
          textDirection: widget.ltr ? TextDirection.ltr : TextDirection.rtl,
          child: widget.maxLines == 1
              ? SizedBox(height: DialogKit.inputHeight, child: field)
              : field,
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 14, color: errColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: errColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ============================================================
// 🎛 کنترل‌ها
// ============================================================

class KitToggle extends StatelessWidget {
  const KitToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.onColor = DialogKit.toggleOn,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? onColor : DialogKit.toggleOff,
          borderRadius: BorderRadius.circular(999),
          boxShadow: value
              ? [
                  BoxShadow(
                    color: onColor.withValues(alpha: 0.38),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          alignment: value ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KitRadioDot extends StatelessWidget {
  const KitRadioDot({
    super.key,
    required this.selected,
    this.color,
    this.size = 18,
  });

  final bool selected;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final active = color ?? context.palette.primary500;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? active.withValues(alpha: 0.12) : Colors.transparent,
        border: Border.all(
          color: selected ? active : const Color(0xFFB7C2D9),
          width: selected ? 2 : 1.6,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: active.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: selected
          ? Center(
              child: Container(
                width: size * 0.42,
                height: size * 0.42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active,
                ),
              ),
            )
          : null,
    );
  }
}

// ============================================================
// 📦 کارت و النت
// ============================================================

class KitCard extends StatelessWidget {
  const KitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.background = Colors.white,
    this.borderColor = DialogKit.cardBorder,
    this.radius = DialogKit.cardRadius,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;
  final Color borderColor;
  final double radius;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor.withValues(alpha: 0.85)),
        boxShadow: DialogKit.softLift(),
      ),
      child: child,
    );
    if (!clip) return card;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: card,
    );
  }
}

/// لحن اعلان — info / success / warning / danger
enum KitNoticeTone { info, success, warning, danger }

class KitNotice extends StatelessWidget {
  const KitNotice({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.info_outline_rounded,
    this.tone = KitNoticeTone.info,
  });

  final String title;
  final String? message;
  final IconData icon;
  final KitNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, border, ink, fallbackIcon) = switch (tone) {
      KitNoticeTone.info => (
          DialogKit.noticeBg,
          DialogKit.noticeBorder,
          DialogKit.noticeText,
          Icons.info_outline_rounded,
        ),
      KitNoticeTone.success => (
          DialogKit.successBg,
          DialogKit.successBorder,
          DialogKit.successText,
          Icons.check_circle_outline_rounded,
        ),
      KitNoticeTone.warning => (
          DialogKit.warningBg,
          DialogKit.warningBorder,
          DialogKit.warningText,
          Icons.warning_amber_rounded,
        ),
      KitNoticeTone.danger => (
          DialogKit.dangerBg,
          DialogKit.dangerBorder,
          DialogKit.dangerText,
          Icons.error_outline_rounded,
        ),
    };
    final resolvedIcon = icon == Icons.info_outline_rounded &&
            tone != KitNoticeTone.info
        ? fallbackIcon
        : icon;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
          boxShadow: DialogKit.softLift(ink),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: DialogKit.accentRail,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [ink, ink.withValues(alpha: 0.45)],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: ink.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: ink.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Icon(resolvedIcon, size: 17, color: ink),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: ink,
                                height: 1.55,
                              ),
                            ),
                            if (message != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                message!,
                                style: TextStyle(
                                  fontFamily: DialogKit.font,
                                  fontSize: 12,
                                  color: ink.withValues(alpha: 0.88),
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🗂 دیالوگ‌های نمایش اطلاعات — کارت‌ها و ردیف‌های مشترک
// (الگوبرداری‌شده از InfoDetailsDialog — برای همهٔ دیالوگ‌های
//  جزئیات/اطلاعات؛ هم در KitModal دسکتاپ و هم MobileDialogSheet)
// ============================================================

/// مربع/دایرهٔ آیکن با بک‌گراند رنگ‌خورده — برای هدر کارت‌ها،
/// ردیف‌های جزئیات، تاریخچه و کارت‌های خلاصه. (radius=999 → دایره)
class KitIconBox extends StatelessWidget {
  const KitIconBox({
    super.key,
    required this.icon,
    required this.background,
    required this.color,
    this.size = 40,
    this.iconSize = 20,
    this.radius = 10,
  });

  final IconData icon;
  final Color background;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// دادهٔ کارت خلاصه (KPI) — ردیف کارت‌های بالای دیالوگ اطلاعات.
class KitSummaryItem {
  const KitSummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
    required this.iconBg,
    required this.iconColor,
    this.dot,
    this.ltr = false,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final IconData icon;

  /// پس‌زمینهٔ روشنِ خودِ کارت
  final Color tint;

  /// پس‌زمینهٔ مربع آیکن
  final Color iconBg;
  final Color iconColor;

  /// نقطهٔ رنگی کنار مقدار (مثلاً فقط کارت وضعیت)
  final Color? dot;

  /// کدهای لاتین مثل ID-4587 باید LTR رندر شوند
  final bool ltr;

  /// برای تاریخ/متن بلند — بیش از ۱ خط بدون سه‌نقطهٔ اجباری
  final int maxLines;
}

class KitSummaryCard extends StatelessWidget {
  const KitSummaryCard({super.key, required this.item});

  final KitSummaryItem item;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              item.tint,
              Color.lerp(item.tint, Colors.white, 0.35)!,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: item.iconColor.withValues(alpha: 0.14)),
          boxShadow: DialogKit.softLift(item.iconColor),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: DialogKit.accentRail,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      item.iconColor,
                      item.iconColor.withValues(alpha: 0.4),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MDialogs.text(
                                12,
                                FontWeight.w600,
                                palette.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.dot != null) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: item.dot,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: item.dot!.withValues(
                                            alpha: 0.5,
                                          ),
                                          blurRadius: 7,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: Text(
                                    item.value,
                                    maxLines: item.maxLines,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection:
                                        item.ltr ? TextDirection.ltr : null,
                                    style: MDialogs.text(
                                      item.maxLines > 1 ? 14 : 17,
                                      FontWeight.w800,
                                      palette.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.iconBg,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: item.iconColor.withValues(alpha: 0.16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: item.iconColor.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: item.iconColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// کارت بخش اطلاعاتی — هدر رنگی (آیکن + عنوان) روی بک‌گراند روشن +
/// محتوای زیر آن. تقسیم‌بندی ستون‌بندیِ دیالوگ‌های جزئیات.
class KitSectionCard extends StatelessWidget {
  const KitSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.headerHeight = 46,
    this.radius = 12,
    this.padding = EdgeInsets.zero,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final double headerHeight;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // کپی‌دقیق _sectionCard از InfoDetailsDialog (بدون تغییر).
    return MDialogCard(
      padding: padding,
      background: palette.dialogBackground,
      borderColor: palette.outlineVariant,
      radius: radius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_cardHeader(context, icon, title), child],
      ),
    );
  }

  /// هدر داخلی کارت — شست نرم + آیکن کپسول؛ عنوان Expanded برای عرض کم.
  Widget _cardHeader(BuildContext context, IconData icon, String title) {
    final palette = context.palette;

    return Container(
      height: headerHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            palette.primary500.withValues(alpha: 0.09),
            palette.primary500.withValues(alpha: 0.02),
            palette.surfaceContainerLow,
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        border: Border(
          bottom: BorderSide(
            color: palette.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.accentContainer,
                  palette.primary500.withValues(alpha: 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: palette.primary500.withValues(alpha: 0.14),
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.primary500.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 17, color: palette.primary500),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MDialogs.text(
                DialogKit.fieldLabelSize,
                FontWeight.w800,
                palette.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// متنِ مقدار در ردیف جزئیات (استفاده در KitDetailRow).
class KitValueText extends StatelessWidget {
  const KitValueText(
    this.text, {
    super.key,
    this.ltr = false,
    this.maxLines = 1,
  });

  final String text;
  final bool ltr;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Text(
      text,
      maxLines: maxLines,
      overflow: maxLines == 1 ? TextOverflow.ellipsis : null,
      textDirection: ltr ? TextDirection.ltr : null,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: palette.onSurface,
      ),
    );
  }
}

/// ردیف «لیبل ← مقدار» — ستون لیبل عرض ثابت دارد تا مقدارها زیر هم
/// ردیف شوند؛ مقدار Widget است تا Badge/Tag/متن همه جایگزین شوند.
/// `last: true` روی ردیف پایانی هر کارت divisor نمی‌کشد (همان رفتار
/// InfoDetailsDialog._detailRow).
class KitDetailRow extends StatelessWidget {
  const KitDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth = 116,
    this.labelGap = 16,
    this.divider = true,
    this.last = false,
  });

  final String label;
  final Widget value;
  final double labelWidth;
  final double labelGap;
  final bool divider;

  /// ردیف پایانی بخش — divider بعد از آن کشیده نمی‌شود.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: labelGap),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: value,
                ),
              ),
            ],
          ),
        ),
        if (divider && !last)
          Divider(
            height: 1,
            thickness: 1,
            color: palette.outlineVariant.withValues(alpha: 0.6),
          ),
      ],
    );
  }
}

/// ردیف تاریخچه/فعالیت — آیکن دایره‌ای + شرح + زمان.
class KitHistoryRow extends StatelessWidget {
  const KitHistoryRow({
    super.key,
    required this.icon,
    required this.text,
    required this.time,
    this.iconColor,
    this.iconBackground,
  });

  final IconData icon;
  final String text;
  final String time;
  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final ink = iconColor ?? palette.primary500;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBackground ?? palette.accentContainer,
              shape: BoxShape.circle,
              border: Border.all(color: ink.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: ink.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 16, color: ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              time,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge وضعیت — نقطهٔ رنگی + متن روی پس‌زمینهٔ رنگی.
class KitStatusBadge extends StatelessWidget {
  const KitStatusBadge({
    super.key,
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}
