// lib/app/pages/customer/smart_match_dashboard/smart_match_kit.dart
//
// کیت مشترک «داشبورد تحلیل همسان‌گزینی» (بازسازی تصویر مرجع 1536×1024)
//  - پالت رنگی لطیف و روشن (بنفش/صورتی/سبز/نارنجی)
//  - مقیاس‌گذاری واکنش‌گرا بر اساس عرض viewport مرجع 1288px
//  - ویجت‌های مشترک: کارت، حلقه پیشرفت، بج، ستاره

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

const String kFont = 'Vazirmatn';

// ============================================================
// 🎨 پالت رنگی (منطبق بر تصویر مرجع)
// ============================================================

// پس‌زمینه صفحه (سفید متمایل به بنفش/خاکستری)
const Color kBg = Color(0xFFF7F7FC);

// متن اصلی (سرمه‌ای تیره)
const Color kInk = Color(0xFF1B2040);

// متن فرعی خاکستری/آبی
const Color kSlate = Color(0xFF64748B);
const Color kSlateLight = Color(0xFF94A3B8);

// مرزها
const Color kBorder = Color(0xFFEEF0F7);
const Color kDivider = Color(0xFFF1F2F8);

// بنفش اصلی (مرد)
const Color kPurple = Color(0xFF7C5CFC);
const Color kPurpleDeep = Color(0xFF5B3DF5);
const Color kPurpleSoft = Color(0xFFF1EEFF);
const Color kPurpleFaint = Color(0xFFF7F5FF);

// صورتی (زن)
const Color kPink = Color(0xFFF2638E);
const Color kPinkDeep = Color(0xFFE5497B);
const Color kPinkSoft = Color(0xFFFDEAF1);
const Color kPinkFaint = Color(0xFFFFF6FA);

// آبی (بج پسر)
const Color kBlue = Color(0xFF3B82F6);
const Color kBlueSoft = Color(0xFFEAF1FE);

// سبز (تطابق خوب)
const Color kGreen = Color(0xFF10B981);
const Color kGreenDeep = Color(0xFF0E9F6E);
const Color kGreenSoft = Color(0xFFE4F7EF);

// نارنجی (تطابق متوسط / اهمیت زیاد)
const Color kOrange = Color(0xFFF59E0B);
const Color kOrangeDeep = Color(0xFFED8936);
const Color kOrangeSoft = Color(0xFFFDF1E0);
const Color kAmberSoft = Color(0xFFFBF3E4);

// ============================================================
// 🎨 نگاشت پالت کیت به پالت پروژه (context.palette)
// ============================================================

extension SmaColors on BuildContext {
  Color get smaInk => palette.onSurface;
  Color get smaSlate => palette.onSurfaceVariant;
  Color get smaSlateLight => palette.onSurfaceVariant.withValues(alpha: 0.7);
  Color get smaBorder => palette.outlineVariant;
  Color get smaDivider => palette.divider;
  Color get smaBg => palette.scaffoldBackground;
  Color get smaPurple => palette.primary500;
  Color get smaPurpleDeep => palette.primary700;
  Color get smaPurpleSoft => palette.primaryContainer;
  Color get smaPurpleFaint => palette.primary50;
  Color get smaPink => kPink;
  Color get smaPinkDeep => kPinkDeep;
  Color get smaPinkSoft => kPinkSoft;
  Color get smaPinkFaint => kPinkFaint;
  Color get smaBlue => palette.info;
  Color get smaBlueSoft => palette.info.withValues(alpha: 0.12);
  Color get smaGreen => palette.success;
  Color get smaGreenDeep => palette.success;
  Color get smaGreenSoft => palette.successContainer;
  Color get smaOrange => palette.warning;
  Color get smaOrangeDeep => palette.warning;
  Color get smaOrangeSoft => palette.warningContainer;
  Color get smaAmberSoft => palette.warningContainer;
  Color get smaCard => palette.cardBackground;
}

// ============================================================
// 🖼 تصاویر پروفایل (پرتره‌های فوتورئال)
// ============================================================

const String kSmaManPhoto = 'assets/images/gender_image/boys.png';
const String kSmaWomanPhoto = 'assets/images/gender_image/girls.png';

// ============================================================
// 📐 مقیاس‌گذاری واکنش‌گرا
// ============================================================

/// مقیاس بر اساس عرض واقعی بدنه — بر اساس عرض مرجع محتوای اصلی (1288px)
double scaleOf(double availWidth) {
  final v = availWidth / 1288;
  return v < 0.5 ? 0.5 : (v > 1.0 ? 1.0 : v);
}

/// تبدیل رقم انگلیسی به فارسی
String faNum(String input) {
  const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  var result = input;
  for (var i = 0; i < en.length; i++) {
    result = result.replaceAll(en[i], fa[i]);
  }
  return result;
}

String faNumFrom(int value) => faNum('$value');

// ============================================================
// 🔤 تایپوگرافی
// ============================================================

TextStyle st(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

// ============================================================
// 🧩 کارت سفید با سایه نرم
// ============================================================

List<BoxShadow> cardShadow({Color color = const Color(0x16000000)}) => [
      BoxShadow(
        color: color,
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];

// ============================================================
// 💍 حلقه پیشرفت دایره‌ای
// ============================================================

class MatchRing extends StatelessWidget {
  const MatchRing({
    super.key,
    required this.fraction,
    required this.value,
    required this.color,
    this.size = 64,
    this.stroke = 5,
    this.valueSize = 16,
    this.trackColor = const Color(0xFFF0F1F7),
  });

  final double fraction;
  final String value;
  final Color color;
  final double size;
  final double stroke;
  final double valueSize;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              strokeWidth: stroke,
              strokeCap: StrokeCap.round,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            value,
            style: st(valueSize, FontWeight.w800, context.smaInk),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ⭐ ستاره امتیاز
// ============================================================

class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    this.size = 13,
    this.spacing = 4,
    this.color = kPink,
    this.count = 5,
  });

  final double size;
  final double spacing;
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < count; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          Icon(Icons.star_rounded, size: size, color: color),
        ],
      ],
    );
  }
}

// ============================================================
// 🏷 بج کپسولی/گرد
// ============================================================

class MatchBadge extends StatelessWidget {
  const MatchBadge({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
    this.height = 27,
    this.fontSize = 11.5,
    this.paddingH = 12,
    this.iconSize = 14,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;
  final double height;
  final double fontSize;
  final double paddingH;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: paddingH),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: iconSize, color: fg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: st(fontSize, FontWeight.w600, fg),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🫀 خط منحنی تزئینی با قلب
// ============================================================

class ConnectorCurve extends StatelessWidget {
  const ConnectorCurve({
    super.key,
    this.color = kPink,
    this.heartColor,
    this.size = 78,
  });

  final Color color;
  final Color? heartColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ConnectorPainter(color: color, heartColor: heartColor ?? color),
      size: Size.square(size),
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  _ConnectorPainter({required this.color, required this.heartColor});

  final Color color;
  final Color heartColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final line = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final Path curve = Path()
      ..moveTo(0, h * 0.62)
      ..cubicTo(w * 0.3, h * 0.5, w * 0.28, h * 0.24, w * 0.55, h * 0.14)
      ..cubicTo(w * 0.72, h * 0.08, w * 0.88, h * 0.1, w, h * 0.2);
    canvas.drawPath(curve, line);

    final double cx = w * 0.46;
    final double cy = h * 0.36;
    final double s = 8.5;
    final Path heart = Path()
      ..moveTo(cx, cy + s * 0.34)
      ..cubicTo(cx - s * 0.6, cy - s * 0.12, cx - s * 0.28, cy - s * 0.66, cx,
          cy - s * 0.24)
      ..cubicTo(cx + s * 0.28, cy - s * 0.66, cx + s * 0.6, cy - s * 0.12, cx,
          cy + s * 0.34)
      ..close();
    final heartPaint = Paint()
      ..color = heartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(heart, heartPaint);
  }

  @override
  bool shouldRepaint(covariant _ConnectorPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.heartColor != heartColor;
}

// ============================================================
// 👁 دکمه سفید با آیکون چشم (مشاهده پروفایل کامل)
// ============================================================

class ProfileOutlineButton extends StatelessWidget {
  const ProfileOutlineButton({
    super.key,
    required this.label,
    required this.borderColor,
    required this.textColor,
    this.onTap,
    this.height = 35,
    this.fontSize = 12.5,
    this.iconSize = 16,
  });

  final String label;
  final Color borderColor;
  final Color textColor;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.smaCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.visibility_outlined,
                      size: iconSize, color: textColor),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: st(fontSize, FontWeight.w600, textColor),
                  ),
                ],
              ),
            ),
          ),
      ),
    );
  }
}

// ============================================================
// 🏞 عکس دایره‌ای پروفایل
// ============================================================

class MatchAvatar extends StatelessWidget {
  const MatchAvatar({
    super.key,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.fallbackGradient,
    this.size = 101,
  });

  final String imageUrl;
  final IconData fallbackIcon;
  final List<Color> fallbackGradient;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.smaCard, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipOval(
        child: imageUrl.startsWith('assets/')
            ? SmartImage.asset(
                imageUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _fallback(context),
              )
            : CachedNetImage(
                imageUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _fallback(context),
              ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fallbackGradient,
        ),
      ),
      child: Icon(fallbackIcon, size: size * 0.45, color: Colors.white),
    );
  }
}

// ============================================================
// 📏 مقیاس‌دهنده ساده برای عناصر داخلی
// ============================================================

double sval(double scale, double px) => px * scale;
