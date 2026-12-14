// lib/app/features/subscription/presentation/subscription_design.dart
//
// توکن‌های ظاهر صفحه «اشتراک من» (چیدمان از Counseling، رنگ از Acnoo).
// همه رنگ‌ها از پالت فعال گرفته می‌شوند تا با تم پروژه و تغییر مرکز عوض شوند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';

const String kSubFont = 'Vazirmatn';

/// وضعیت‌هایی که اشتراک «در جریان» حساب می‌شود (تمدید/ارتقا ممکن است).
const List<String> kActiveSubStatuses = ['ACTIVE', 'TRIAL', 'GRACE'];

bool subIsActive(SubscriptionModel s) => kActiveSubStatuses.contains(s.status);

/// عرض ستون محتوای صفحه. داخل شل، سایدبار از پنجره کم می‌کند، پس اگر
/// `SubLayout` بالا باشد همان عرض واقعی را می‌گیریم و در غیر این صورت پنجره.
class SubLayout extends InheritedWidget {
  const SubLayout({super.key, required this.width, required super.child});

  final double width;

  static double? maybeWidth(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SubLayout>()?.width;

  @override
  bool updateShouldNotify(SubLayout old) => old.width != width;
}

double subScreenWidth(BuildContext context) {
  final laid = SubLayout.maybeWidth(context);
  if (laid != null && laid.isFinite) return laid;
  return MediaQuery.sizeOf(context).width;
}

/// چیدمان فشرده (ستونی) زیر ۷۲۰ پیکسل.
bool subIsCompact(BuildContext context) => subScreenWidth(context) < 720;

/// دسکتاپ از آستانه‌ی صفحه قبلی (۱۱۰۰) به بالا.
bool subIsDesktop(BuildContext context) =>
    subScreenWidth(context) >= SubSizes.desktopBreakpoint;

/// عرض هر کارت پلن: یک‌سوم ستون منظر فاصله‌ها، بین [220, 360].
/// حد بالا باعث می‌شود ردیف در پنجرهٔ خیلی پهن کشیده نشود و مرکزچین بماند؛
/// اگر ستون آن‌قدر تنگ باشد که کارت به ۲۲۰ هم نمی‌رسد، Wrap خود به دو
/// کارت در ردیف می‌شکند (باز هم مرکزچین).
double subPlanCardWidth(BuildContext context) {
  final gaps = (SubSizes.plansPerRow - 1) * SubSizes.planGap;
  final third = (subScreenWidth(context) - gaps) / SubSizes.plansPerRow;
  return third
      .clamp(SubSizes.minPlanCardWidth, SubSizes.maxPlanCardWidth)
      .toDouble();
}

TextStyle subTs(double size, FontWeight w, Color c, {double? height}) =>
    TextStyle(
      fontFamily: kSubFont,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

/// اندازه‌های ثابت صفحه.
abstract final class SubSizes {
  static const double cardRadius = 20;
  static const double chipRadius = 12;
  static const double buttonRadius = 12;

  static const double cardPadding = 18;
  static const double sectionGap = 20;
  static const double planGap = 12;

  static const double statusHeight = 126;
  static const double statusCircle = 76;
  static const double pillHeight = 24;
  static const double progressHeight = 8;

  static const double planBubble = 52;
  static const double planButtonHeight = 46;

  static const double tableHeadingHeight = 56;
  static const double tableRow = 40;
  static const double tableIconBubble = 30;

  static const double bannerHeight = 104;

  /// آستانه‌ی دسکتاپ — همان عدد صفحه قبلی.
  static const double desktopBreakpoint = 1100;

  /// سه کارت در هر ردیف — عرض کارت از پهنای ستون حساب می‌شود (`subPlanCardWidth`)
  /// تا همیشه سه‌تا کنار هم جا شوند؛ ردیف مرکزچین است، نه چپ‌چین.
  static const int plansPerRow = 3;
  static const double minPlanCardWidth = 220;
  static const double maxPlanCardWidth = 360;
  static const double minFeatureColumn = 168;
  static const double minPlanColumn = 116;
}

/// رنگ‌های صفحه، گرفته‌شده از تم فعال.
abstract final class SubColors {
  static Color page(BuildContext c) => c.scaffoldBackground;
  static Color card(BuildContext c) => c.cardBackground;
  static Color cardTop(BuildContext c) => c.primaryContainer;
  static Color cardBottom(BuildContext c) => c.surfaceContainerLow;
  static Color divider(BuildContext c) => c.outlineVariant;

  static Color ink(BuildContext c) => c.onSurface;
  static Color muted(BuildContext c) => c.onSurfaceVariant;

  static Color accent(BuildContext c) => c.primary;
  static Color accentSoft(BuildContext c) => c.accentContainer;
  static Color onAccent(BuildContext c) => c.onPrimary;

  static Color success(BuildContext c) => c.success;
  static Color warning(BuildContext c) => c.warning;
  static Color danger(BuildContext c) => c.error;
  static Color info(BuildContext c) => c.info;

  static Color cardShadow(BuildContext c) => c.cardShadowColor;
}

/// استایل‌های متنی صفحه.
abstract final class SubText {
  static TextStyle pageTitle(BuildContext c) =>
      subTs(22, FontWeight.w800, SubColors.ink(c));

  static TextStyle pageSubtitle(BuildContext c) =>
      subTs(13, FontWeight.w400, SubColors.muted(c));

  static TextStyle sectionTitle(BuildContext c) =>
      subTs(17, FontWeight.w700, SubColors.ink(c));

  static TextStyle cardTitle(BuildContext c) =>
      subTs(15, FontWeight.w700, SubColors.ink(c));

  static TextStyle tierName(BuildContext c) =>
      subTs(19, FontWeight.w800, SubColors.ink(c));

  static TextStyle planName(BuildContext c) =>
      subTs(15.5, FontWeight.w800, SubColors.ink(c));

  static TextStyle caption(BuildContext c) =>
      subTs(11.5, FontWeight.w500, SubColors.muted(c));

  static TextStyle body(BuildContext c) =>
      subTs(13, FontWeight.w400, SubColors.muted(c), height: 1.6);

  static TextStyle price(BuildContext c) =>
      subTs(26, FontWeight.w900, SubColors.accent(c), height: 1.05);

  static TextStyle unit(BuildContext c) =>
      subTs(11, FontWeight.w500, SubColors.muted(c));

  static TextStyle button(BuildContext c) =>
      subTs(13.5, FontWeight.w700, SubColors.onAccent(c));

  static TextStyle pill(BuildContext c) =>
      subTs(11, FontWeight.w700, SubColors.onAccent(c));

  static TextStyle tableHeading(BuildContext c) =>
      subTs(14, FontWeight.w700, SubColors.ink(c));

  static TextStyle tableHeaderCell(BuildContext c) =>
      subTs(13.5, FontWeight.w700, SubColors.ink(c));

  static TextStyle tableCell(BuildContext c) =>
      subTs(12.5, FontWeight.w600, SubColors.ink(c));

  static TextStyle featureLabel(BuildContext c) =>
      subTs(13.5, FontWeight.w600, SubColors.ink(c));

  static TextStyle featureHint(BuildContext c) =>
      subTs(11, FontWeight.w400, SubColors.muted(c));

  static TextStyle bannerTitle(BuildContext c) =>
      subTs(15.5, FontWeight.w800, SubColors.accent(c));

  static TextStyle guide(BuildContext c) =>
      subTs(13, FontWeight.w500, SubColors.ink(c), height: 1.7);
}

/// ارقام فارسی با جداکننده هزارگان: ۱,۶۹۰,۰۰۰
const List<String> _faDigits = [
  '۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'
];

String faNumber(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  final remainder = digits.length % 3;
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (i - remainder) % 3 == 0) buffer.write(',');
    buffer.write(_faDigits[digits.codeUnitAt(i) - 0x30]);
  }
  return buffer.toString();
}
