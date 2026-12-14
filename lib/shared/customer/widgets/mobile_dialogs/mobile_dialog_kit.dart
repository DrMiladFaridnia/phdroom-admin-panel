// lib/app/widgets/mobile_dialogs/mobile_dialog_kit.dart
//
// ============================================================
// 📐 فایل مرجعِ ONE-SOURCE تمام دیالوگ‌های موبایل (Bottom Sheet)
// ============================================================
//
// قانون سفت‌وسخت: هیچ دیالوگ موبایلی حق ندارد استایل مستقل
// (رنگ/سایز فونت/ردیوس/هدر/دکمه) برای خودش بسازد.
// همه‌ی دیالوگ‌ها باید از همین فایل تغذیه شوند:
//
//   • MDialogs    → توکن‌های رنگ، ردیوس، فاصله و تایپوگرافی
//   • MobileDialogSheet → اسکلت مشترک: گوشه‌های گرد بالا،
//     Drag Handle، هدرِ ثابت (بج هم‌سایز Title با رنگِ تم ← Title ←
//     Close بدون بکگراند، Subtitle زیر عنوان)، بدنه‌ی اسکرول با
//     ارتفاعِ اندازه‌ی محتوا
//   • MDialogPrimaryButton / MDialogAlert / MDialogSecurityNote
//     / MDialogPill → اجزای مشترک
//
// فونت: Vazirmatn — رابط فارسی و RTL — آیکون‌ها: Material Rounded
// (یک خانواده، Outline‌-محور، بدون Emoji).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// 🔤 تبدیل ارقام به فارسی
// ============================================================

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

/// «150,000» → «۱۵۰,۰۰۰»
String faNum(String value) {
  final buffer = StringBuffer();
  for (final ch in value.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      buffer.write(_faDigits[code - 48]);
    } else {
      buffer.write(ch);
    }
  }
  return buffer.toString();
}

// ============================================================
// 🎨 توکن‌های Design System دیالوگ‌های موبایل
// ============================================================

abstract final class MDialogs {
  MDialogs._();

  static const String font = 'Vazirmatn';

  // ---------- سطح و متن ----------
  static const Color sheetBg = Color(0xFFFFFFFF); // پس‌زمینه Sheet
  static const Color sheetBgSoft = Color(0xFFFCFDFF); // سفید متمایل به آبی
  static const Color canvas = Color(0xFFEFF2F8); // فضای پشت Sheet (روشن)
  static const Color ink = Color(0xFF091558); // متن اصلی (Navy)
  static const Color inkDeep = Color(0xFF07165A);
  static const Color inkMuted = Color(0xFF6573A2); // متن ثانویه
  static const Color inkSoft = Color(0xFF6675A6);

  // ---------- رنگ‌های برند ----------
  static const Color blue = Color(0xFF0869F9);
  static const Color blueBright = Color(0xFF0875FF);
  static const Color blueAction = Color(0xFF0870F9); // دکمه Primary
  static const Color blueTotal = Color(0xFF0864E8);
  static const Color purple = Color(0xFF7D29E8);
  static const Color purpleDeep = Color(0xFF6527DB);
  static const Color green = Color(0xFF08B775);
  static const Color greenDeep = Color(0xFF08A770);
  static const Color greenSelected = Color(0xFF05B975);
  static const Color red = Color(0xFFF13D62);
  static const Color pink = Color(0xFFE92968);
  static const Color orange = Color(0xFFFF8128);

  // ---------- نگاشت‌های واحد (ساختار مشترک همه دیالوگ‌ها) ----------
  static const Color navy = ink; // عنوان‌ها
  static const Color secondary = inkMuted; // متن ثانویه
  static const Color muted = Color(0xFF8B94AD);
  static const Color sheet = sheetBg;
  static const Color closeInk = Color(0xFF07165A);

  // ---------- گرادیان‌های دکمه/Pill ----------
  static const List<Color> pinkBtnGrad = [Color(0xFFDD1E60), Color(0xFFEB3274)];
  static const List<Color> pinkPillGrad = [
    Color(0xFFEC3475),
    Color(0xFFE94485),
  ];
  static const List<Color> purpleBtnGrad = [
    Color(0xFF5330F6),
    Color(0xFF3828FF),
  ];

  // ---------- 🎪 پالت کمپین/گردونه/کیف‌پول (توکن‌های واحد) ----------
  // طلایی
  static const Color gold = Color(0xFFF4B52C);
  static const Color goldBright = Color(0xFFFFD873);
  static const Color goldDeep = Color(0xFFD99A0C);
  static const Color goldSoft = Color(0xFFB8860B);
  static const Color coinEdge = Color(0xFFC4890A);
  static const Color coinIcon = Color(0xFF9A6B05);

  // سبز (رنگ‌های یکسان‌شده)
  static const Color greenBtn = Color(0xFF0B8F5D); // همه CTAهای سبز
  static const Color greenRim = Color(0xFF118758); // حلقه/سگمنت سبز گردونه
  static const Color pinkWheel = Color(0xFFF06A9B); // سگمنت صورتی روشن گردونه
  static const Color greenBtnGradTop = Color(0xFF14A76F);
  static const Color greenBtnGradBottom = Color(0xFF0A7A50);
  static const Color greenMid = Color(0xFF1FA871);
  static const Color greenDeepEmerald = Color(0xFF159A64);
  static const Color greenLeaf = Color(0xFF2BB673);
  static const Color greenVivid = Color(0xFF35C465);
  static const Color greenPale = Color(0xFF64B58D);
  static const Color greenFill = Color(0xFF09AD73);
  static const Color greenPointer = Color(0xFF0C5E3D);
  static const Color greenTint = Color(
    0xFFEFF9F4,
  ); // همه پس‌زمینه‌های سبزِ خیلی روشن
  static const Color greenTintDeep = Color(0xFFDCF2E8); // مربع آیکن سبز
  static const Color greenBorder = Color(0xFFD3F4E5);
  static const Color progressTrackGreen = Color(0xFFD6EFE5);
  static const Color greenInk = Color(0xFF078B60); // مبالغ/عنوان‌های سبز
  static const Color greenInkSoft = Color(0xFF0A674A);
  static const Color greenInkDeep = Color(0xFF064B37); // متن روی کارت‌های سبز
  static const Color greenMuted = Color(0xFF517A6C);

  // صورتی/قرمز
  static const Color magenta = Color(0xFFE91D57); // درصد تخفیف
  static const Color crimson = Color(0xFFBC2457); // هدر شمارش معکوس
  static const Color wine = Color(0xFF9F153F); // اعداد شمارش معکوس
  static const Color wheelRed = Color(0xFFE5484D);
  static const Color alertRed = Color(0xFFEF3D52);
  static const Color pinkTint = Color(0xFFFFF0F5); // کارت‌های صورتی روشن
  static const Color pinkTintDeep = Color(0xFFFFE5EE); // باکس‌های عدد
  static const Color pinkTintSoft = Color(0xFFFFEAF2); // مربع آیکن صورتی
  static const Color pinkBorder = Color(0xFFF3A9C2); // کادر dashed کد تخفیف

  // بنفش/آبی/کرم
  static const Color violetWheel = Color(0xFF8B5CF6);
  static const Color lavenderWheel = Color(0xFFC7B4F5);
  static const Color purpleTint = Color(0xFFF8F0FF);
  static const Color goldTint = Color(0xFFFFF4E5);
  static const Color goldTintSoft = Color(0xFFFEF6DF);
  static const Color orangeTint = Color(0xFFFFF1E3);
  static const Color cream = Color(0xFFF7E9C9);

  // خاکستری/خطوط/متن
  static const Color hairline = Color(0xFFF0F2F6);
  static const Color iconGray = Color(0xFFF5F6FB);
  static const Color fieldBg = Color(0xFFFAFAFB);
  static const Color arrowSoft = Color(0xFFAAB5D3);
  static const Color darkInk = Color(0xFF111A31);
  static const Color slateInk = Color(0xFF38446F);
  static const Color stepMuted = Color(0xFF7C87A5);

  // پالت‌های سگمنت گردونه (تصویرسازی — دادهٔ طراحی، منبع واحد)
  static const List<Color> pinkWheelSegments = [
    Color(0xFFF06A9B),
    violetWheel,
    lavenderWheel,
    wheelRed,
    cream,
    Color(0xFFED2C78),
    Color(0xFF7A4FE8),
    gold,
  ];
  static const List<Color> lostWheelSegments = [
    cream, // سگمنت مرکزی (کرم)
    Color(0xFF118758),
    greenPale,
    Color(0xFF118758),
    greenPale,
    Color(0xFF118758),
    greenPale,
    Color(0xFF118758),
  ];
  static const List<Color> emeraldWheelSegments = [
    greenMid,
    Color(0xFFFFFFFF),
    greenDeepEmerald,
    cream,
    greenMid,
    Color(0xFFFFFFFF),
    greenDeepEmerald,
    greenMid,
  ];

  // ---------- خطوط و سطح‌های روشن ----------
  static const Color border = Color(0xFFE3E9F4);
  static const Color borderSoft = Color(0xFFE7ECF5);
  static const Color handle = Color(0xFFD8DEEA);
  static const Color closeBg = Color(0xFFF1F4FA);
  static const Color stepLine = Color(0xFFD7DEEE);
  static const Color stepInactive = Color(0xFF6D78A1);
  static const Color lightBlue = Color(0xFFEEF5FF);
  static const Color lightBlueAlert = Color(0xFFF0F6FF);
  static const Color lightGreen = Color(0xFFECFAF5);
  static const Color lightPink = Color(0xFFFFF0F4);
  static const Color lightPurple = Color(0xFFF5EEFF);
  static const Color lightOrange = Color(0xFFFFF3E8);
  static const Color alertBorder = Color(0xFFBED9FF);

  // ---------- تینت‌های ثبت‌شدهٔ بخش دوره/گواهینامه ----------
  static const Color mintTint = Color(0xFFE4F8F0);
  static const Color mintInk = Color(0xFF0E9F78);
  static const Color azureInk = Color(0xFF2E7CF6);
  static const Color violetInk = Color(0xFF8B5CF6);
  static const Color amberInk = Color(0xFFF08A1D);
  static const Color roseInk = Color(0xFFF05B7A);
  static const Color emeraldInk = Color(0xFF16A34A);

  // ---------- پلن‌ها ----------
  static const Color goldBg = Color(0xFFFFF6DF);
  static const Color goldBorder = Color(0xFFF3DA9A);
  static const Color goldInk = Color(0xFF8B4A00);
  static const Color goldCircle = Color(0xFFFFE6A9);
  static const Color goldPill = Color(0xFFFFF0C4);
  static const Color vipBgTop = Color(0xFFF8F0FF);
  static const Color vipBgBottom = Color(0xFFEEDFFF);
  static const Color vipBorder = Color(0xFFDABCFD);

  // ---------- اشتراک/سهمیه/گرادیان‌های فرعی ----------
  static const Color radioIdle = Color(0xFFC8D2E3);
  static const Color blueTintSoft = Color(0xFFEDF5FF);
  static const Color blueTintBorder = Color(0xFFD5E6FF);
  static const Color trackGray = Color(0xFFE7EBF2);
  static const Color navyIcon = Color(0xFF243A78);
  static const Color stepRing = Color(0xFFDCEBFF);
  static const Color purpleTintDeep = Color(0xFFE9DAFF);
  static const Color navyArrow = Color(0xFF0A2D82);
  static const List<Color> greenSelGrad = [
    Color(0xFFF1FFF9),
    Color(0xFFF7FFFC),
  ];
  static const List<Color> blueSelGrad = [Color(0xFFEAF3FF), Color(0xFFF5FAFF)];
  static const List<Color> blueGrad = [Color(0xFF2E8BFF), blueBright];

  // ---------- Radius ----------
  static const double sheetRadius = 32; // گوشه بالای Sheet
  static const double cardRadius = 16;
  static const double tileRadius = 14;
  static const double innerRadius = 13;
  static const double boxRadius = 13;
  static const double buttonRadius = 14; // شعاع یکسان همه دکمه‌ها
  static const double pillRadius = 999;
  static const double accentRail = 3;

  // ---------- Spacing ----------
  static const double pageGap = 20; // فاصله افقی محتوا در Sheet
  static const double sectionGap = 22;
  static const double blockGap = 16;
  static const double innerGap = 12;

  // ---------- تایپوگرافی (اندازه‌ها فقط از همین‌جا) ----------
  // سرتیتر/زیرتیتر دیالوگ هم‌تراز مرجع ادمین؛ labelSize برای برچسب‌های ریز فرم است.
  static const double titleSize = 24;
  static const double subtitleSize = 13;
  static const double cardTitleSize = 16;
  static const double planNameSize = 26;
  static const double bodySize = 14.5;
  static const double labelSize = 13;
  static const double microSize = 12;
  static const double priceSize = 20;
  static const double totalSize = 22;
  static const double statSize = 22;
  static const double percentSize = 28;
  static const double buttonSize = 18;
  static const double securitySize = 13;
  static const double sectionTitleSize = 16.5;

  static const double ctaHeight = 58;
  static const double handleW = 44;
  static const double handleH = 5;
  static const double bodyBottomPadding = 28;

  // ---------- TextStyles ----------
  static TextStyle text(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
  }) => TextStyle(
    fontFamily: font,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: 0,
  );

  static TextStyle get title =>
      text(titleSize, FontWeight.w800, ink, height: 1.3);
  static TextStyle get sectionTitle =>
      text(sectionTitleSize, FontWeight.w800, navy, height: 1.4);
  static TextStyle get subtitle =>
      text(subtitleSize, FontWeight.w500, inkSoft, height: 1.4);
  static TextStyle get body =>
      text(bodySize, FontWeight.w500, ink, height: 1.6);
  static TextStyle get bodyMuted =>
      text(subtitleSize, FontWeight.w500, inkMuted, height: 1.4);
  static TextStyle get label => text(labelSize, FontWeight.w500, inkMuted);
  static TextStyle get micro => text(microSize, FontWeight.w600, inkMuted);
  static TextStyle get money => text(priceSize, FontWeight.w800, ink);

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: const Color(0xFF09165A).withValues(alpha: 0.07),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: const Color(0xFF09165A).withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get buttonShadow => [
    BoxShadow(
      color: blueAction.withValues(alpha: 0.32),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> tintLift(Color tint) => [
    BoxShadow(
      color: tint.withValues(alpha: 0.18),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];

  // ---------- 📐 اندازه‌شناسی شیت (کیبورد + ناومنطقه) ----------
  // از Flutter 3.32 به بعد خودِ `showModalBottomSheet` دیگر
  // `MediaQuery.viewInsets` را جبران نمی‌کند (در bottom_sheet.dart هیچ
  // ارجاعی به viewInsets نمانده). پس هر شیتی که فیلد ورودی دارد باید
  // خودش کیبورد را از ارتفاع کم کند و به بالا برود؛ وگرنه شیت زیر
  // کیبورد می‌ماند، فیلدِ در حال تایپ دیده نمی‌شود و چیدمان «به هم
  // ریخته» به‌نظر می‌رسد.

  /// ارتفاعِ اشغال‌شده توسط کیبوردِ باز (۰ = کیبورد بسته).
  static double keyboardInset(BuildContext context) =>
      MediaQuery.viewInsetsOf(context).bottom;

  /// حداکثر ارتفاعِ مجاز شیت — از فضای *دیده‌شده* محاسبه می‌شود،
  /// نه از کل ارتفاع صفحه.
  static double sheetMaxHeight(BuildContext context, {double ratio = 0.92}) {
    final visible = MediaQuery.sizeOf(context).height - keyboardInset(context);
    // کفِ ۲۴۰px: روی صفحه‌های کوتاهِ افقی شیت آن‌قدر کوچک نشود که
    // هدر+یک فیلد هم جا نشود.
    return math.max(240.0, visible * ratio);
  }

  /// فاصلهٔ پایین (Home Indicator) — وقتی کیبورد بالاست صفر می‌شود تا
  /// زیرِ دکمهٔ CTA فاصلهٔ مرده ایجاد نکند.
  static double bottomSafeInset(BuildContext context) =>
      keyboardInset(context) > 0
          ? 0
          : MediaQuery.viewPaddingOf(context).bottom;
}

// ============================================================
// 🧱 اسکلت مشترک Bottom Sheet
// ============================================================

/// پل تصمیمِ ساختارِ دیالوگ‌های مشتری — عدد دقیقاً همان
/// DialogKit.desktopShellBreakpoint (۱۱۰۰) است؛ اینجا فقط برای پرهیز از
/// ایمپورتِ چرخ‌دار (DialogKit همین فایل را ایمپورت می‌کند) محلی تعریف
/// شده. ≥۱۱۰۰px → Modal مرکزی دسکتاپ | کمتر → Bottom Sheet از پایین.
const double _kDesktopBreakpoint = 1100;

/// رنگِ Overlay پشتِ Modal دسکتاپ — همان DialogKit.barrier.
const Color _kDesktopBarrier = Color(0xB005122C);

/// هندسهٔ پیش‌فرضِ Modal دسکتاپِ دیالوگ‌های مشتری.
const double _kDesktopSheetWidth = 560;
const double _kDesktopSheetRadius = 22;

bool _isDesktopShell(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= _kDesktopBreakpoint;

/// نمایش واقعیِ دیالوگ از پایینِ همین صفحه (بدون رفتن به صفحه‌ی دیگر).
/// عرض = تمام‌عرض موبایل؛ ارتفاع = اندازه‌ی محتوا.
///
/// دسکتاپ (≥۱۱۰۰px): به‌جای شیت، یک Modal مرکزی روی Overlay تیره باز می‌شود
/// — درست مثل دیالوگ‌های پنل/تخفیفِ ادمین (KitModal) — و موبایل رفتارِ فعلی
/// (شیت از پایین) را نگه می‌دارد. خودِ دیالوگ تصمیم می‌گیرد کدام حالت را
/// بکشد؛ نگاه کنید به [MobileDialogSheet.build].
///
/// `useRootNavigator: true` عمدی است: صفحه‌های پنل داخل `ShellRoute` روی
/// ناوبرِ تودرتو نشسته‌اند، ولی بدنهٔ دیالوگ‌های کیت ادمین خودشان را با
/// `Navigator.of(context, rootNavigator: true)` می‌بندند. اگر شیت روی ناوبر
/// شل می‌ماند، آن pop به‌جای بستنِ شیت خودِ صفحه را از ریشه می‌انداخت
/// (صفحهٔ سفید و ازکارافتاده روی موبایل).
Widget _wrapDismissOnEscape(BuildContext context, Widget dialog) {
  return CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () {
        Navigator.of(context, rootNavigator: true).maybePop();
      },
    },
    child: Focus(
      autofocus: true,
      child: dialog,
    ),
  );
}

/// دیالوگ را بالای کیبورد می‌نشاند و viewInsets را یک‌بار مصرف می‌کند.
/// بدون این، Dialog/شیت دوباره inset می‌گیرند، نوار خاکستریِ ModalBarrier
/// روی فیلدها می‌افتد و ورودی از دید خارج می‌شود.
Widget placeDialogAboveKeyboard(BuildContext context, Widget child) {
  final inset = MediaQuery.viewInsetsOf(context).bottom;
  final size = MediaQuery.sizeOf(context);
  final visibleHeight = math.max(160.0, size.height - inset);
  return Padding(
    padding: EdgeInsets.only(bottom: inset),
    child: MediaQuery.removeViewInsets(
      removeBottom: true,
      context: context,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: size.width,
          maxHeight: visibleHeight,
        ),
        child: child,
      ),
    ),
  );
}

Future<T?> showMobileDialog<T>(BuildContext context, Widget dialog) {
  if (_isDesktopShell(context)) {
    return showDialog<T>(
      context: context,
      useRootNavigator: true,
      barrierColor: _kDesktopBarrier,
      // باگ ۵۱ — Escape و کلیک بیرون مودال را ببندد
      barrierDismissible: true,
      builder: (dialogContext) => placeDialogAboveKeyboard(
        dialogContext,
        _wrapDismissOnEscape(dialogContext, dialog),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: const Color(0x3D09165A),
    // هندل پیش‌فرضِ خودِ BottomSheet (بیرونِ باکس سفید) حذف می‌شود؛
    // تنها هندلِ مجاز همان است که داخلِ [MobileDialogSheet] کشیده می‌شود.
    showDragHandle: false,
    builder: (sheetContext) => placeDialogAboveKeyboard(
      sheetContext,
      _wrapDismissOnEscape(sheetContext, dialog),
    ),
  );
}

/// فقط برای باز شدن مستقیم URL: همین صفحه به‌محض باز شدن، دیالوگ را
/// از پایین باز می‌کند و با بستن دیالوگ، صفحه هم بسته می‌شود.
class MobileDialogOpenerPage extends StatefulWidget {
  const MobileDialogOpenerPage({super.key, required this.dialog});

  final Widget dialog;

  @override
  State<MobileDialogOpenerPage> createState() => _MobileDialogOpenerPageState();
}

class _MobileDialogOpenerPageState extends State<MobileDialogOpenerPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showMobileDialog(context, widget.dialog);
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MDialogs.canvas,
      body: const SizedBox.expand(),
    );
  }
}

/// ساختار ثابتِ همهٔ دیالوگ‌های مشتری (ONE-SOURCE):
///
/// • موبایل (<۱۱۰۰px): Bottom Sheet از پایین — Drag Handle ← هدر (بج +
///   Title + Subtitle در راست، Close در چپ) ← بدنهٔ اسکرول. ارتفاع دقیقاً
///   به اندازهٔ محتواست (حداکثر ۹۲٪ صفحه) تا دکمهٔ CTA در انتهای همان
///   محتوا پایین قرار بگیرد. هیچ Home Indicator / صفحهٔ مستقلی ساخته نمی‌شود.
/// • دسکتاپ (≥۱۱۰۰px): Modal مرکزی هم‌سانِ دیالوگ‌های پنل (KitModal) —
///   کارتِ تمام‌گوشه‌گرد، هدرِ آیکن‌دار + Close، همان بدنه و همان توکن‌ها.
///
/// خودِ شیت رویِ پایهٔ [DialogKit.isDesktopShell] تصمیم می‌گیرد؛ هیچ
/// دیالوگی برای دسکتاپ نسخهٔ جدا نمی‌سازد.
class MobileDialogSheet extends StatelessWidget {
  const MobileDialogSheet({
    super.key,
    required this.headerIcon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.onClose,
    this.desktopWidth = _kDesktopSheetWidth,
  }) : plain = false;

  /// نسخه بدون هدرِ Title — برای دیالوگ‌هایی که سربند اختصاصی
  /// (Hero/گرافیک/عنوان وسط‌چین) دارند؛ همان شیت، همان هندل،
  /// همان Close و همان قوانین ارتفاع/اسکرول.
  const MobileDialogSheet.plain({
    super.key,
    required this.children,
    this.onClose,
    this.desktopWidth = _kDesktopSheetWidth,
  }) : plain = true,
       headerIcon = null,
       title = null,
       subtitle = null;

  /// آیکن هدر — بجِ هم‌سایزِ متن Title و چسبیده کنارش؛
  /// رنگش از تم پروژه می‌آید (Primary + AccentContainer)
  final IconData? headerIcon;
  final String? title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onClose;
  final bool plain;

  /// حداکثر عرضِ Modal در حالت دسکتاپ (≥۱۱۰۰px). پیش‌فرض یکسان برای
  /// همهٔ دیالوگ‌هاست؛ دیالوگ‌های پهن‌تر می‌توانند بزرگ‌تر بدهند.
  final double desktopWidth;

  void _close(BuildContext context) {
    if (onClose != null) {
      onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    // ≥۱۱۰۰px: مثل دیالوگ‌های پنل/تخفیفِ ادمین، Modal مرکزی دسکتاپ؛
    // کمتر از آن: همان Bottom Sheet از پایین (رفتارِ فعلی موبایل).
    if (_isDesktopShell(context)) return _buildDesktop(context);
    return _buildMobile(context);
  }

  /// حالت موبایل: شیتِ استاندارد از پایین صفحه.
  Widget _buildMobile(BuildContext context) {
    final keyboard = MDialogs.keyboardInset(context);
    final bottomInset = MDialogs.bottomSafeInset(context);
    final accent = context.primary;

    return Directionality(
      textDirection: TextDirection.rtl,
      // کیبورد شیت را بالا نمی‌آورد (viewInsets دیگر در route جبران
      // نمی‌شود)؛ این پدینگ همان کار را می‌کند و ارتفاع هم به فضای
      // دیده‌شده محدود می‌شود تا هدر شیت زیر نوار وضعیت نرود.
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 28, end: 0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (context, dy, child) => Transform.translate(
            offset: Offset(0, dy),
            child: Opacity(
              opacity: (1 - dy / 28).clamp(0.0, 1.0),
              child: child,
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MDialogs.sheetMaxHeight(context),
            ),
            child: Material(
              color: MDialogs.sheetBg,
              elevation: 16,
              shadowColor: const Color(0xFF06122E).withValues(alpha: 0.28),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MDialogs.sheetRadius),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!plain)
                    _MobileBrandHeader(
                      icon: headerIcon!,
                      title: title!,
                      subtitle: subtitle,
                      onClose: () => _close(context),
                      accent: accent,
                    )
                  else ...[
                    Container(
                      height: MDialogs.accentRail,
                      color: accent,
                    ),
                    Container(
                      width: MDialogs.handleW,
                      height: MDialogs.handleH,
                      margin: const EdgeInsets.only(top: 10, bottom: 4),
                      decoration: BoxDecoration(
                        color: MDialogs.handle,
                        borderRadius:
                            BorderRadius.circular(MDialogs.pillRadius),
                      ),
                    ),
                  ],
                  Flexible(
                    child: ColoredBox(
                      color: const Color(0xFFF3F6FB),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          plain ? 0 : MDialogs.pageGap,
                          plain ? 8 : 16,
                          plain ? 0 : MDialogs.pageGap,
                          MDialogs.bodyBottomPadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final child in children) child,
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: bottomInset),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// حالت دسکتاپ (≥۱۱۰۰px): به‌جای شیتِ پایین، یک Modal مرکزی با
  /// زبانِ بصریِ دیالوگ‌های پنل (KitModal): کارتِ تمام‌گوشه‌گرد،
  /// هدرِ آیکن‌دار + Title/Subtitle + Close و بدنه‌ی اسکرول.
  /// محتوای دیالوگ (children) دست‌نخورده باقی می‌ماند تا یک منبع
  /// (ONE-SOURCE) برای هر دو پلتفرم حفظ شود.
  Widget _buildDesktop(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.94, end: 1),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) => Opacity(
            opacity: ((scale - 0.94) / 0.06).clamp(0.0, 1.0),
            child: Transform.scale(scale: scale, child: child),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: desktopWidth,
              maxHeight: MediaQuery.sizeOf(context).height * 0.9,
            ),
            child: Material(
              color: const Color(0xFFF3F6FB),
              elevation: 22,
              shadowColor: const Color(0xFF06122E).withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(_kDesktopSheetRadius),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!plain) ...[
                    _DesktopSheetHeader(
                      icon: headerIcon,
                      title: title,
                      subtitle: subtitle,
                      onClose: () => _close(context),
                    ),
                    Flexible(child: _desktopBody()),
                  ] else
                    Flexible(
                      child: Stack(
                        children: [
                          _desktopBody(),
                          MDialogCloseButton(onClose: () => _close(context)),
                        ],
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

  /// بدنه‌ی اسکرولِ حالت دسکتاپ — همان children، با پدینگِ هم‌خانواده‌ی
  /// شیت موبایل (تا محتوا روی هر دو پلتفرم یکی به‌نظر برسد).
  Widget _desktopBody() => SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    padding: EdgeInsets.fromLTRB(
      plain ? 0 : MDialogs.pageGap,
      plain ? 0 : 14,
      plain ? 0 : MDialogs.pageGap,
      MDialogs.bodyBottomPadding,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

// ============================================================
// 📱 هدر رنگی جامد موبایل — هم‌زبان با KitModal
// ============================================================

class _MobileBrandHeader extends StatelessWidget {
  const _MobileBrandHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onClose,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ریل اکسنت
            Container(
              height: MDialogs.accentRail,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    accent,
                    Color.lerp(accent, const Color(0xFF38BDF8), 0.5)!,
                    accent.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.35, 1.0],
                ),
              ),
            ),
            Container(
              width: MDialogs.handleW,
              height: MDialogs.handleH,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: MDialogs.handle,
                borderRadius: BorderRadius.circular(MDialogs.pillRadius),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 12, 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(accent, const Color(0xFF38BDF8), 0.15)!,
                          Color.lerp(accent, const Color(0xFF0A2A6E), 0.28)!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: MDialogs.tintLift(accent),
                    ),
                    child: Icon(icon, size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MDialogs.text(
                            20,
                            FontWeight.w800,
                            MDialogs.ink,
                          ).copyWith(letterSpacing: -0.2),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MDialogs.subtitle,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          width: 32,
                          height: 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            gradient: LinearGradient(
                              colors: [
                                accent,
                                accent.withValues(alpha: 0.15),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _MCloseChip(onClose: onClose),
                ],
              ),
            ),
            Container(height: 1, color: MDialogs.border.withValues(alpha: 0.7)),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🖥 هدرِ حالت دسکتاپ — هم‌سانِ هدرِ KitModal دیالوگ‌های پنل
// ============================================================

/// مربعِ آیکنِ رنگی (Primary) + Title + Subtitle و Close در گوشه‌ی چپ.
/// ساختارِ هدر دقیقاً هم‌خانواده‌ی KitModal است تا دیالوگِ مشتری روی
/// دسکتاپ، مثل دیالوگِ ادمین دیده شود.
class _DesktopSheetHeader extends StatelessWidget {
  const _DesktopSheetHeader({
    this.icon,
    this.title,
    this.subtitle,
    required this.onClose,
  });

  final IconData? icon;
  final String? title;
  final String? subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final hasTitle = title != null && title!.isNotEmpty;
    final primary = context.palette.primary500;
    return Container(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: MDialogs.accentRail,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  primary,
                  Color.lerp(primary, const Color(0xFF38BDF8), 0.5)!,
                  primary.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(primary, const Color(0xFF38BDF8), 0.15)!,
                          Color.lerp(primary, const Color(0xFF0A2A6E), 0.28)!,
                        ],
                      ),
                      boxShadow: MDialogs.tintLift(primary),
                    ),
                    child: Icon(icon, size: 24, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasTitle)
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MDialogs.text(
                            20,
                            FontWeight.w800,
                            MDialogs.ink,
                          ).copyWith(letterSpacing: -0.25),
                        ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MDialogs.text(
                            13,
                            FontWeight.w500,
                            MDialogs.inkMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: LinearGradient(
                            colors: [
                              primary,
                              primary.withValues(alpha: 0.15),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _MCloseChip(onClose: onClose),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧩 اجزای مشترک
// ============================================================

/// اکسنت داینامیک — از تم پروژه (با تغییر تم، همه دیالوگ‌ها عوض می‌شوند)
Color mAccent(BuildContext c) => c.primary;
Color mAccentSoft(BuildContext c) => c.accentContainer;

/// چیپ دایره‌ای بستن — مشترک موبایل و هدر دسکتاپ شیت.
class _MCloseChip extends StatelessWidget {
  const _MCloseChip({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final accent = context.primary;
    return Material(
      color: MDialogs.closeBg,
      shape: CircleBorder(
        side: BorderSide(color: MDialogs.border.withValues(alpha: 0.9)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onClose,
        splashColor: accent.withValues(alpha: 0.12),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.close_rounded,
            size: 20,
            color: MDialogs.inkDeep,
          ),
        ),
      ),
    );
  }
}

/// Pill کوچک برچسب‌مانند (اختیاری: آیکون leading / گرادیان).
class MDialogPill extends StatelessWidget {
  const MDialogPill({
    super.key,
    required this.text,
    this.color = Colors.white,
    this.background = MDialogs.lightBlue,
    this.colors,
    this.icon,
    this.borderColor,
    this.fontSize = 12,
  });

  final String text;
  final Color background;
  final Color color;
  final List<Color>? colors;
  final IconData? icon;
  final Color? borderColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize > 13 ? 15 : 10,
        vertical: fontSize > 13 ? 8 : 5,
      ),
      decoration: BoxDecoration(
        color: colors == null ? background : null,
        gradient: colors == null
            ? null
            : LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: colors!,
              ),
        borderRadius: BorderRadius.circular(MDialogs.pillRadius),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1),
        boxShadow: colors != null
            ? [
                BoxShadow(
                  color: colors!.first.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 4, color: color),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: Text(
              text,
              style: MDialogs.text(fontSize, FontWeight.w700, color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// دکمه Primary مشترکِ همه دیالوگ‌ها — همیشه فول‌عرض،
/// یک هندسه (ارتفاع ۶۴ / شعاع ۱۲ / فونت ۲۱) و رنگ از تم داینامیک.
/// آیکن اختیاری است؛ دکمه‌های ثبت/پرداخت آیکن «+» ندارند.
class MDialogPrimaryButton extends StatelessWidget {
  const MDialogPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.height = MDialogs.ctaHeight,
    this.background,
    this.gradientColors,
    this.textColor = Colors.white,
    this.borderColor,
    this.fontSize = 21,
    this.radius = MDialogs.buttonRadius,
    this.leadingIcon = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color? background;
  final List<Color>? gradientColors;
  final Color textColor;
  final Color? borderColor;
  final double fontSize;
  final double radius;
  final bool leadingIcon;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? context.primary;
    final baseColor = gradientColors?.first ?? bg;
    final deep = Color.lerp(baseColor, const Color(0xFF061A4A), 0.26)!;
    final mid = Color.lerp(baseColor, const Color(0xFF38BDF8), 0.12)!;
    final isOutline = borderColor != null;
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: GestureDetector(
        onTap: onPressed ?? () {},
        child: Container(
          width: double.infinity,
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: isOutline && gradientColors == null ? bg : null,
            gradient: isOutline
                ? (gradientColors == null
                      ? null
                      : LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: gradientColors!,
                        ))
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradientColors ?? [mid, bg, deep],
                    stops: gradientColors == null
                        ? const [0.0, 0.45, 1.0]
                        : null,
                  ),
            borderRadius: BorderRadius.circular(radius),
            border: isOutline
                ? Border.all(color: borderColor!, width: 1.5)
                : null,
            boxShadow: isOutline || disabled
                ? null
                : [
                    BoxShadow(
                      color: baseColor.withValues(alpha: 0.34),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: baseColor.withValues(alpha: 0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: icon == null
              ? Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: MDialogs.text(fontSize, FontWeight.w800, textColor)
                      .copyWith(letterSpacing: -0.15),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leadingIcon) ...[
                      Icon(icon, size: fontSize + 4, color: textColor),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MDialogs.text(
                          fontSize,
                          FontWeight.w800,
                          textColor,
                        ).copyWith(letterSpacing: -0.15),
                      ),
                    ),
                    if (!leadingIcon) ...[
                      const SizedBox(width: 10),
                      Icon(icon, size: fontSize + 4, color: textColor),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// دکمه Secondary خطیِ یکسان — بدون آیکن «+»، فول‌عرض، همان هندسه.
class MDialogSecondaryButton extends StatelessWidget {
  const MDialogSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.height = MDialogs.ctaHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MDialogPrimaryButton(
      label: label,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: icon,
      leadingIcon: false,
      background: Colors.white,
      borderColor: context.primary,
      textColor: context.primary,
      height: height,
    );
  }
}

/// Alert آبی «اطلاع‌رسانی» مشترک.
class MDialogAlert extends StatelessWidget {
  const MDialogAlert({
    super.key,
    required this.text,
    this.background,
    this.borderColor,
    this.textColor,
    this.iconColor,
    this.icon = Icons.info_outline_rounded,
    this.fontSize = MDialogs.labelSize,
  });

  final String text;
  final Color? background;
  final Color? borderColor;
  final Color? textColor;
  final Color? iconColor;
  final IconData icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? context.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(MDialogs.boxRadius),
      child: Container(
        decoration: BoxDecoration(
          color: background ?? context.accentContainer,
          borderRadius: BorderRadius.circular(MDialogs.boxRadius),
          border: Border.all(color: borderColor ?? context.primaryBorder),
          boxShadow: MDialogs.softShadow,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: MDialogs.accentRail,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accent, accent.withValues(alpha: 0.45)],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Icon(icon, size: 18, color: accent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: MDialogs.text(
                            fontSize,
                            FontWeight.w500,
                            textColor ?? context.onSurfaceVariant,
                            height: 1.7,
                          ),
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

/// یادداشت امنیتی زیر دکمه (Shield / Lock + متن وسط‌چین).
class MDialogSecurityNote extends StatelessWidget {
  const MDialogSecurityNote({
    super.key,
    required this.text,
    this.icon = Icons.shield_outlined,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FC),
        borderRadius: BorderRadius.circular(MDialogs.boxRadius),
        border: Border.all(color: MDialogs.borderSoft),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECF6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: const Color(0xFF6976A1)),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: MDialogs.text(
                MDialogs.securitySize,
                FontWeight.w500,
                const Color(0xFF6976A1),
              ),
              maxLines: 2,
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}

/// کارت سفید مشترک با Border یکسان.
class MDialogCard extends StatelessWidget {
  const MDialogCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MDialogs.innerGap + 2),
    this.background = MDialogs.sheetBg,
    this.borderColor = MDialogs.border,
    this.border,
    this.gradient,
    this.radius = MDialogs.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;
  final Color borderColor;
  final Border? border;
  final Gradient? gradient;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: border ??
            Border.all(color: borderColor.withValues(alpha: 0.95)),
        boxShadow: gradient == null ? MDialogs.softShadow : null,
      ),
      child: child,
    );
  }
}

// ============================================================
// 🧱 اجزای مشترک دیالوگ‌های کمپین/کیف‌پول (همان ساختار، همان توکن‌ها)
// ============================================================

/// Close بدون بکگراند — گوشه بالا سمت چپ. تنها Close مجاز همه دیالوگ‌ها.
class MDialogCloseButton extends StatelessWidget {
  const MDialogCloseButton({super.key, this.onClose, this.padded = true});

  final VoidCallback? onClose;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topEnd,
      child: Padding(
        padding: padded
            ? const EdgeInsets.fromLTRB(14, 10, MDialogs.pageGap - 4, 0)
            : EdgeInsets.zero,
        child: _MCloseChip(
          onClose: onClose ?? () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

/// Square روشنِ آیکن (هدر بخش‌ها، ردیف جزئیات و…)
class MDialogIconSquare extends StatelessWidget {
  const MDialogIconSquare({
    super.key,
    required this.icon,
    required this.background,
    required this.color,
    this.size = 40,
    this.iconSize = 21,
    this.radius = 11,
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
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// ردیف «آیکن + برچسب ← مقدار» — کدهای لاتین (RF/ORD/START20) خودکار LTR
class MDialogFieldRow extends StatelessWidget {
  const MDialogFieldRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.iconBg = const Color(0xFFF5F6FB),
    this.iconColor,
    this.valueColor,
    this.valueWidget,
    this.showIcon = true,
    this.showDivider = true,
    this.valueMaxLines = 1,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color iconBg;
  final Color? iconColor;
  final Color? valueColor;
  final Widget? valueWidget;
  final bool showIcon;
  final bool showDivider;
  final int valueMaxLines;

  @override
  Widget build(BuildContext context) {
    final isLatinCode = RegExp(r'^[A-Za-z0-9۰-۹\-/:,.]+$').hasMatch(value);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              if (showIcon && icon != null) ...[
                MDialogIconSquare(
                  icon: icon!,
                  background: iconBg,
                  color: iconColor ?? MDialogs.secondary,
                  size: 34,
                  iconSize: 18,
                  radius: 9,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  label,
                  style: MDialogs.text(14, FontWeight.w500, MDialogs.secondary),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child:
                    valueWidget ??
                    Text(
                      value,
                      maxLines: valueMaxLines,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      textDirection: isLatinCode ? TextDirection.ltr : null,
                      style: MDialogs.text(
                        14.5,
                        FontWeight.w700,
                        valueColor ?? MDialogs.navy,
                        height: 1.8,
                      ),
                    ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, thickness: 1, color: Color(0xFFF0F2F6)),
      ],
    );
  }
}

/// باکس شمارش معکوس
class MDialogCountdownBox extends StatelessWidget {
  const MDialogCountdownBox({
    super.key,
    required this.value,
    required this.label,
    this.background = const Color(0xFFFFE5EE),
    this.valueColor = const Color(0xFF9F153F),
    this.width = 72,
    this.height = 66,
  });

  final String value;
  final String label;
  final Color background;
  final Color valueColor;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: MDialogs.text(25, FontWeight.w800, valueColor)),
          const SizedBox(height: 1),
          Text(
            label,
            style: MDialogs.text(
              12,
              FontWeight.w500,
              valueColor.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

/// دایره شماره‌دار مرحله
class MDialogStepCircle extends StatelessWidget {
  const MDialogStepCircle({
    super.key,
    required this.number,
    required this.background,
    required this.textColor,
    this.size = 34,
    this.ringColor,
  });

  final String number;
  final Color background;
  final Color textColor;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background,
        border: ringColor == null
            ? null
            : Border.all(color: ringColor!, width: 2),
      ),
      child: Text(number, style: MDialogs.text(15, FontWeight.w800, textColor)),
    );
  }
}

/// دایره با تیک (موفقیت)
class MDialogCircleCheck extends StatelessWidget {
  const MDialogCircleCheck({super.key, this.size = 40, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? context.success,
      ),
      child: Icon(Icons.check_rounded, size: size * 0.55, color: Colors.white),
    );
  }
}

/// Progress bar گرد مشترک
class MDialogProgressBar extends StatelessWidget {
  const MDialogProgressBar({
    super.key,
    required this.factor,
    this.height = 10,
    this.track = const Color(0xFFD6EFE5),
    this.fillColors = const [Color(0xFF09AD73), Color(0xFF09AD73)],
  });

  final double factor;
  final double height;
  final Color track;
  final List<Color> fillColors;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: track),
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: factor.clamp(0.0, 1.0),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: fillColors,
                ),
                borderRadius: BorderRadius.circular(height),
                boxShadow: [
                  BoxShadow(
                    color: fillColors.first.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧾 اجزای فرم مشترک (متن/انتخاب/سوییچ) — همان توکن‌ها
// ============================================================

/// لیبل فیلد (بالای اینپوت/گروه) — اختیاری: ستارهٔ الزامی + آیکن
class MDialogFieldLabel extends StatelessWidget {
  const MDialogFieldLabel({
    super.key,
    required this.text,
    this.required = false,
    this.icon,
  });

  final String text;
  final bool required;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: MDialogs.secondary),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              style: MDialogs.text(
                MDialogs.labelSize,
                FontWeight.w700,
                MDialogs.navy,
              ),
            ),
          ),
          if (required)
            Text(
              ' *',
              style: MDialogs.text(
                MDialogs.labelSize,
                FontWeight.w800,
                MDialogs.red,
              ),
            ),
        ],
      ),
    );
  }
}

/// اینپوت استاندارد دیالوگ‌های موبایل — کد لاتین خودکار LTR
/// حالت‌ها: idle / focused / error / disabled
class MDialogTextField extends StatefulWidget {
  const MDialogTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.label,
    this.required = false,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.keyboardType,
    this.maxLines = 1,
    this.errorText,
    this.suffix,
    this.ltr = false,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final String? label;
  final bool required;

  /// آیکنِ داخل باکسِ رنگ‌خوردهٔ ابتدای فیلد — ساختار یکسان با
  /// KitTextField دسکتاپ (همان شکل آیکن).
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;

  final TextInputType? keyboardType;
  final int maxLines;
  final String? errorText;
  final Widget? suffix;
  final bool ltr;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  State<MDialogTextField> createState() => _MDialogTextFieldState();
}

class _MDialogTextFieldState extends State<MDialogTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final err = context.error;
    final accent = hasError ? err : context.primary;
    final borderColor = hasError
        ? err
        : _focused
            ? accent
            : MDialogs.border;
    final fill = !widget.enabled
        ? const Color(0xFFF0F3F8)
        : hasError
            ? const Color(0xFFFFF1F2)
            : _focused
                ? Colors.white
                : MDialogs.fieldBg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null)
          MDialogFieldLabel(text: widget.label!, required: widget.required),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(MDialogs.boxRadius),
            border: Border.all(
              color: borderColor,
              width: _focused || hasError ? 1.5 : 1,
            ),
            boxShadow: _focused && !hasError
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.16),
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                    BoxShadow(
                      color: accent.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: const Color(0xFF09165A).withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Focus(
            onFocusChange: (v) => setState(() => _focused = v),
            child: Row(
              children: [
                if (widget.icon != null) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      child: MDialogIconSquare(
                        icon: widget.icon!,
                        background: widget.iconBackground ??
                            accent.withValues(alpha: _focused ? 0.14 : 0.09),
                        color: widget.iconColor ?? accent,
                        size: 34,
                        iconSize: 18,
                        radius: 9,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Directionality(
                    textDirection:
                        widget.ltr ? TextDirection.ltr : TextDirection.rtl,
                    child: TextField(
                      controller: widget.controller,
                      enabled: widget.enabled,
                      keyboardType: widget.keyboardType,
                      maxLines: widget.maxLines,
                      textAlign: TextAlign.start,
                      style: MDialogs.text(
                        MDialogs.bodySize,
                        FontWeight.w600,
                        widget.enabled ? MDialogs.ink : MDialogs.muted,
                        height: 1.7,
                      ),
                      onChanged: widget.onChanged,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        hintText: widget.hint,
                        hintStyle: MDialogs.text(
                          MDialogs.bodySize,
                          FontWeight.w400,
                          MDialogs.muted,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                if (widget.suffix != null) ...[
                  const SizedBox(width: 8),
                  widget.suffix!,
                  const SizedBox(width: 12),
                ],
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 14, color: err),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: MDialogs.text(
                    MDialogs.microSize,
                    FontWeight.w500,
                    err,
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

/// ردیف فیلدهای فرم — روی بسترِ پهن (Modal دسکتاپ) چندستونه، روی شیت
/// باریک موبایل پشت‌سرهم.
///
/// بدنهٔ دیالوگ‌های ادمین یک‌بار نوشته و روی هر دو پلتفرم استفاده می‌شود؛
/// اگر همان `Row` خام با `Expanded` بماند، دو فیلدِ طراحی‌شده برای
/// Modal ۶۶۰–۹۶۰px داخل شیت ۳۶۰pxی به ~۱۵۰px می‌افتند (لیبل و آیکنِ ۴۴pxی
/// اینپوت تقریباً کل عرض را می‌گیرند) و چیدمان فرم «به هم می‌ریزد».
/// این ویجت همان ردیف را زیر [breakpoint] به ستون تبدیل می‌کند.
class MFormRow extends StatelessWidget {
  const MFormRow({
    super.key,
    required this.children,
    this.gap = 10,
    this.breakpoint = 460,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.trailing,
  });

  /// ویجت‌های خام (بدون Expanded) — خودش روی دسکتاپ آن‌ها را Expanded و
  /// روی موبایل تمام‌عرض می‌کند.
  final List<Widget> children;

  /// فاصلهٔ بین فیلدها (افقی روی دسکتاپ، عمودی روی موبایل).
  final double gap;

  /// زیر این عرض، ردیف به ستون تبدیل می‌شود. عرض مفید شیت موبایل
  /// ≈ صفحه منهای دو pageGap است؛ ۴۶۰ یعنی هر ردیفِ چندستونهٔ
  /// دیالوگ‌های ادمین روی موبایل تک‌ستون شود.
  final double breakpoint;

  /// هم‌ترازی ستونیِ ردیف روی دسکتاپ (فیلدها با خطای اعتبارسنجی،
  /// ارتفاع متفاوت دارند → [CrossAxisAlignment.end] رایج است).
  final CrossAxisAlignment crossAxisAlignment;

  /// ویجتی که همیشه کنار ردیف می‌ماند (مثلاً دکمهٔ حذفِ سطر).
  /// روی موبایل، بعد از ستونِ فیلدها و چسبیده به انتهای خط قرار
  /// می‌گیرد؛ بر خلاف بقیهٔ بچه‌ها هرگز Expanded نمی‌شود.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: crossAxisAlignment,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                Expanded(child: children[i]),
                if (i != children.length - 1) SizedBox(width: gap),
              ],
              if (trailing != null) ...[
                SizedBox(width: gap),
                trailing!,
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1) SizedBox(height: gap),
            ],
            if (trailing != null) ...[
              SizedBox(height: gap),
              Align(alignment: AlignmentDirectional.centerEnd, child: trailing!),
            ],
          ],
        );
      },
    );
  }
}

/// ردیف چیپ‌های انتخاب تکی (جایگزین استاندارد dropdown در شیت)
class MDialogOptionChips extends StatelessWidget {
  const MDialogOptionChips({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.accentColor,
    this.accentBg,
  });

  final List<(String, String)> options; // (value, label)
  final String value;
  final ValueChanged<String> onChanged;
  final Color? accentColor;
  final Color? accentBg;

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? context.primary;
    final accentBgColor = accentBg ?? context.accentContainer;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label) in options)
          GestureDetector(
            onTap: () => onChanged(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: v == value ? accentBgColor : MDialogs.sheetBg,
                borderRadius: BorderRadius.circular(MDialogs.pillRadius),
                border: Border.all(
                  color: v == value ? accent : MDialogs.border,
                  width: v == value ? 1.5 : 1,
                ),
                boxShadow: v == value ? MDialogs.tintLift(accent) : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (v == value) ...[
                    Icon(Icons.check_rounded, size: 15, color: accent),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: MDialogs.text(
                      MDialogs.labelSize,
                      FontWeight.w700,
                      v == value ? accent : MDialogs.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// ردیف «متن ← سوییچ» برای گزینه‌های روشن/خاموش
class MDialogToggleRow extends StatelessWidget {
  const MDialogToggleRow({
    super.key,
    required this.text,
    required this.value,
    required this.onChanged,
    this.icon,
    this.activeColor,
  });

  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: MDialogs.secondary),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                text,
                style: MDialogs.text(
                  MDialogs.bodySize,
                  FontWeight.w600,
                  MDialogs.navy,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value
                    ? (activeColor ?? context.success)
                    : MDialogs.border,
                borderRadius: BorderRadius.circular(MDialogs.pillRadius),
                boxShadow: value
                    ? MDialogs.tintLift(activeColor ?? context.success)
                    : null,
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🎁 تصویرسازی‌های برداری مشترک (Wheel / Gift / Coin / Confetti)
// ============================================================

class MWheel extends StatelessWidget {
  const MWheel({
    super.key,
    this.size = 240,
    this.segments = MDialogs.pinkWheelSegments,
    this.rimColor = const Color(0xFFE93475),
    this.innerRimColor = const Color(0xFF7A4FE8),
    this.hubColor = const Color(0xFFF4B52C),
  });

  final double size;
  final List<Color> segments;
  final Color rimColor;
  final Color? innerRimColor;
  final Color hubColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MWheelPainter(
          segments: segments,
          rimColor: rimColor,
          innerRimColor: innerRimColor,
          hubColor: hubColor,
        ),
      ),
    );
  }
}

class _MWheelPainter extends CustomPainter {
  const _MWheelPainter({
    required this.segments,
    required this.rimColor,
    required this.innerRimColor,
    required this.hubColor,
  });

  final List<Color> segments;
  final Color rimColor;
  final Color? innerRimColor;
  final Color hubColor;

  static void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * rad;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final body = r - 12;
    final sweep = 2 * math.pi / segments.length;
    const start = -math.pi / 2;

    for (var i = 0; i < segments.length; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: body),
        start + i * sweep,
        sweep,
        true,
        Paint()..color = segments[i],
      );
      // تیغه‌ها (spokes) از مرکز تا لبه
      final a = start + i * sweep;
      canvas.drawLine(
        center,
        center + Offset(math.cos(a), math.sin(a)) * body,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..strokeWidth = 2,
      );
      // نشان جایزه وسط هر سگمنت: ستاره / گردی متناوب
      final mid = start + i * sweep + sweep / 2;
      final at = center + Offset(math.cos(mid), math.sin(mid)) * (body * 0.62);
      if (i.isEven) {
        _star(
          canvas,
          at,
          r * 0.055,
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
      } else {
        canvas.drawCircle(
          at,
          r * 0.038,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawCircle(at, r * 0.016, Paint()..color = Colors.white);
      }
    }

    // حلقه بیرونی
    canvas.drawCircle(
      center,
      r - 6,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12,
    );
    if (innerRimColor != null) {
      canvas.drawCircle(
        center,
        body - 1,
        Paint()
          ..color = innerRimColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // لامپ‌های طلایی یکنواخت روی حلقه (چراغ‌گردونه)
    final bulbs = segments.length * 2;
    for (var i = 0; i < bulbs; i++) {
      final a = start + (2 * math.pi / bulbs) * i;
      final p = center + Offset(math.cos(a), math.sin(a)) * (r - 6);
      canvas.drawCircle(
        p,
        r * 0.028 + 1.4,
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        p,
        r * 0.028,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFFFE08A)
              : const Color(0xFFF4B52C),
      );
    }

    // هاب مرکزی
    canvas.drawCircle(center, r * 0.2, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      r * 0.2,
      Paint()
        ..color = hubColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    _star(canvas, center, r * 0.09, Paint()..color = hubColor);
  }

  @override
  bool shouldRepaint(covariant _MWheelPainter old) => false;
}

/// Pointer بالای گردونه
class MWheelPointer extends StatelessWidget {
  const MWheelPointer({
    super.key,
    this.size = 40,
    this.color = const Color(0xFFF4B52C),
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MPointerPainter(color),
    );
  }
}

class _MPointerPainter extends CustomPainter {
  const _MPointerPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(size.width * 0.12, size.height * 0.1)
      ..quadraticBezierTo(
        size.width / 2,
        -size.height * 0.1,
        size.width * 0.88,
        size.height * 0.1,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _MPointerPainter old) => old.color != color;
}

/// جعبه کادو (بدنه + در + روبان + پاپیون)
class MGiftBox extends StatelessWidget {
  const MGiftBox({
    super.key,
    this.size = 110,
    this.color = MDialogs.pink,
    this.ribbon = const Color(0xFFF4B52C),
  });

  final double size;
  final Color color;
  final Color ribbon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: 0,
            left: size * 0.06,
            right: size * 0.06,
            height: size * 0.6,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.07),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: 0.18),
                      color,
                    ),
                    Color.alphaBlend(
                      Colors.black.withValues(alpha: 0.12),
                      color,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: size / 2 - size * 0.07,
            width: size * 0.14,
            height: size * 0.6,
            child: Container(color: ribbon),
          ),
          Positioned(
            bottom: size * 0.56,
            left: 0,
            right: 0,
            height: size * 0.16,
            child: Container(
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  Colors.white.withValues(alpha: 0.24),
                  color,
                ),
                borderRadius: BorderRadius.circular(size * 0.05),
              ),
            ),
          ),
          Positioned(
            bottom: size * 0.56,
            left: size / 2 - size * 0.08,
            width: size * 0.16,
            height: size * 0.16,
            child: Container(color: ribbon),
          ),
          Positioned(
            bottom: size * 0.7,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(angle: 0.5, child: _MBow(size * 0.24, ribbon)),
                Transform.rotate(
                  angle: -0.5,
                  child: _MBow(size * 0.24, ribbon),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MBow extends StatelessWidget {
  const _MBow(this.s, this.color);
  final double s;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: s,
      height: s * 0.7,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(s),
          bottomEnd: Radius.circular(s),
        ),
      ),
    );
  }
}

/// سکه طلایی
class MCoin extends StatelessWidget {
  const MCoin({
    super.key,
    this.size = 100,
    this.icon = Icons.card_giftcard_rounded,
  });

  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Color(0xFFFFE08A), Color(0xFFF4B52C), Color(0xFFD99A0C)],
        ),
        border: Border.all(color: const Color(0xFFC4890A), width: size * 0.06),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF4B52C).withValues(alpha: 0.35),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.42, color: const Color(0xFF9A6B05)),
    );
  }
}

/// بارش کاغذرنگی deterministic
class MConfetti extends StatelessWidget {
  const MConfetti({
    super.key,
    this.colors = const [
      MDialogs.pink,
      MDialogs.purple,
      MDialogs.orange,
      Color(0xFFF4B52C),
      Color(0xFFED2C78),
    ],
    this.count = 34,
    this.seed = 7,
  });

  final List<Color> colors;
  final int count;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _MConfettiPainter(colors, count, seed),
    );
  }
}

class _MConfettiPainter extends CustomPainter {
  const _MConfettiPainter(this.colors, this.count, this.seed);
  final List<Color> colors;
  final int count;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final w = 4 + rnd.nextDouble() * 6;
      final h = w * (0.4 + rnd.nextDouble() * 0.5);
      final p = Paint()..color = colors[i % colors.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rnd.nextDouble() * math.pi);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, w / 2, p);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(2),
          ),
          p,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MConfettiPainter old) => false;
}
