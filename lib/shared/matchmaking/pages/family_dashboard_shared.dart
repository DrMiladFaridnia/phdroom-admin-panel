// lib/app/pages/customer/family_dashboard_shared.dart
//
// بخش‌های مشترکِ «داشبورد خانواده احمدی» — نسخه ویندوز (دسکتاپ) و اندروید (موبایل)
// تمام این ویجت‌ها محض و بدون وابستگی به دادهٔ خارجی هستند.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/marriage_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/services/marriage_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';

// مدل پروندهٔ زوج بخشی از API عمومی این فایل است (ویجت‌های داده‌محور از آن
// استفاده می‌کنند)؛ پس بازصادرسی می‌شود تا مصرف‌کننده نیازی به ایمپورت جدا نداشته باشد.
export 'package:smart_admin_app/shared/matchmaking/models/marriage_model.dart';

// ============================================================
// 🎨 سیستم رنگ — توکن‌های تم داینامیک (Theme-driven)
// ============================================================

const String fFamily = 'Vazirmatn';

Color cBrand(BuildContext c) => c.primary;
Color cBrandAlt(BuildContext c) => Color.lerp(c.primary, Colors.white, 0.12)!;
Color cBrandDark(BuildContext c) => c.primary700;
Color cLightGreen(BuildContext c) => c.accentContainer;
Color cXLGreen(BuildContext c) =>
    Color.lerp(c.accentContainer, c.cardBackground, 0.3)!;
Color cQuoteGreen(BuildContext c) =>
    Color.lerp(c.accentContainer, c.cardBackground, 0.3)!;
Color cNavy(BuildContext c) => c.onSurface;
Color cMuted(BuildContext c) => c.onSurfaceVariant;
Color cBorder(BuildContext c) => c.outlineVariant;
Color cBg(BuildContext c) => c.scaffoldBackground;
Color cBlue(BuildContext c) => c.info;
Color cLBlue(BuildContext c) => c.infoContainer;
Color cOrange(BuildContext c) => c.warning;
Color cLOrange(BuildContext c) => c.warningContainer;
Color cPurple(BuildContext c) => c.waiting;
Color cLPurple(BuildContext c) => c.waitingContainer;
Color cPink(BuildContext c) => c.pink;
Color cLPink(BuildContext c) => c.pinkContainer;
Color cPinkText(BuildContext c) => c.pink;
Color cSlate(BuildContext c) => c.onSurfaceVariant;
Color cLine(BuildContext c) => c.primary.withValues(alpha: 0.18);
Color cGreenDot(BuildContext c) => c.success;

List<BoxShadow> cCardShadow(BuildContext c) => [
  BoxShadow(
    color: c.cardShadowColor,
    blurRadius: 8,
    offset: const Offset(0, 4),
  ),
];

// ============================================================
// 🔤 تایپوگرافی
// ============================================================

TextStyle ts(double size, FontWeight weight, Color color, {double? height}) =>
    TextStyle(
      fontFamily: fFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

// ============================================================
// 🖼 تصاویر زوج (پرتره فوتورئال)
// ============================================================

const String kGroomPhotoUrl = 'https://randomuser.me/api/portraits/men/75.jpg';
const String kBridePhotoUrl =
    'https://randomuser.me/api/portraits/women/68.jpg';

class PhotoCircle extends StatelessWidget {
  const PhotoCircle({
    super.key,
    required this.size,
    required this.imageUrl,
    required this.gradient,
    required this.icon,
    this.borderWidth = 4,
  });

  final double size;
  final double borderWidth;
  final String imageUrl;
  final List<Color> gradient;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        border: Border.all(color: context.cardBackground, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: CachedNetImage(
          imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: (size * 2).round(),
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
              ),
              child: Icon(icon, size: size * 0.45, color: Colors.white),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// 💚 HERO — کارت بزرگ خانواده (مشترک دسکتاپ / موبایل)
// ============================================================

class FamilyHero extends StatelessWidget {
  const FamilyHero({
    super.key,
    required this.height,
    this.avatarSize = 110,
    this.avatarBorder = 4,
    this.centerSize = 90,
    this.radius = 22,
    this.nameSize = 18,
    this.badgeHeight,
    this.centerTitleSize = 20,
  });

  final double height;
  final double avatarSize;
  final double avatarBorder;
  final double centerSize;
  final double radius;
  final double nameSize;
  final double? badgeHeight;
  final double centerTitleSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            context.cardBackground,
            Color.lerp(context.cardBackground, cLightGreen(context), 0.6)!,
            cLightGreen(context),
          ],
        ),
        boxShadow: cCardShadow(context),
      ),
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: 0,
              bottom: 0,
              child: FamilyCornerFlowers(left: false),
            ),
            const Positioned(
              right: 0,
              bottom: 0,
              child: FamilyCornerFlowers(left: true),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: -14,
              child: const FamilyBouquet(),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: avatarSize >= 80 ? 26 : 10,
                vertical: avatarSize >= 80 ? 16 : 10,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  FamilyHeroProfile(
                    photoUrl: kBridePhotoUrl,
                    name: 'سارا محمدی',
                    badge: 'عروس',
                    badgeBg: cLPink(context),
                    badgeFg: cPinkText(context),
                    avatarSize: avatarSize,
                    avatarBorder: avatarBorder,
                    nameSize: nameSize,
                    badgeHeight: badgeHeight,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: avatarSize * 0.28),
                      child: FamilyRelationCenter(
                        circleSize: centerSize,
                        titleSize: centerTitleSize,
                      ),
                    ),
                  ),
                  FamilyHeroProfile(
                    photoUrl: kGroomPhotoUrl,
                    name: 'میلاد احمدی',
                    badge: 'داماد',
                    badgeBg: cLightGreen(context),
                    badgeFg: cBrandDark(context),
                    avatarSize: avatarSize,
                    avatarBorder: avatarBorder,
                    nameSize: nameSize,
                    badgeHeight: badgeHeight,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FamilyHeroProfile extends StatelessWidget {
  const FamilyHeroProfile({
    super.key,
    required this.photoUrl,
    required this.name,
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.avatarSize,
    required this.avatarBorder,
    required this.nameSize,
    this.badgeHeight,
  });

  final String photoUrl;
  final String name;
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final double avatarSize;
  final double avatarBorder;
  final double nameSize;
  final double? badgeHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhotoCircle(
          size: avatarSize,
          borderWidth: avatarBorder,
          imageUrl: photoUrl,
          gradient: [const Color(0xFF35C48F), cBrand(context)],
          icon: Icons.person_rounded,
        ),
        SizedBox(height: avatarSize >= 80 ? 12 : 8),
        Text(name, style: ts(nameSize, FontWeight.w700, cNavy(context))),
        const SizedBox(height: 8),
        Container(
          height: badgeHeight ?? (avatarSize >= 80 ? 28 : 24),
          padding: EdgeInsets.symmetric(
            horizontal: avatarSize >= 80 ? 14 : 10,
            vertical: 0,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(badge, style: ts(12, FontWeight.w600, badgeFg)),
        ),
      ],
    );
  }
}

class FamilyRelationCenter extends StatelessWidget {
  const FamilyRelationCenter({
    super.key,
    this.circleSize = 90,
    this.titleSize = 20,
  });

  final double circleSize;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: circleSize,
          height: circleSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cBrand(context),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(cBrand(context), Colors.white, 0.25)!,
                cBrand(context),
                cBrandDark(context),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: cBrand(context).withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.favorite_border_rounded,
            size: 40,
            color: Colors.white,
          ),
        ),
        SizedBox(height: circleSize >= 80 ? 12 : 8),
        Text(
          'زوج شدید',
          style: ts(titleSize, FontWeight.w700, cBrandDark(context)),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: cSlate(context),
            ),
            const SizedBox(width: 6),
            Text('۱۴۰۳/۰۲/۲۰', style: ts(13, FontWeight.w600, cSlate(context))),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// 🌸 تزئینات گل (قسمت پایین Hero)
// ============================================================

class FamilyCornerFlowers extends StatelessWidget {
  const FamilyCornerFlowers({super.key, required this.left});
  final bool left;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(230, 180),
      painter: FamilyCornerFlowersPainter(left: left),
    );
  }
}

class FamilyCornerFlowersPainter extends CustomPainter {
  FamilyCornerFlowersPainter({required this.left});
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final stemPaint = Paint()
      ..color = const Color(0xFF9ED9BC).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final leafPaint = Paint()
      ..color = const Color(0xFFCDEFDE).withValues(alpha: 0.55);
    final petalPaint = Paint()..color = Colors.white.withValues(alpha: 0.6);
    final petalStroke = Paint()
      ..color = const Color(0xFFCCEDDC).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final centerPaint = Paint()
      ..color = const Color(0xFFB9E3CF).withValues(alpha: 0.6);

    final Path stem = Path()
      ..moveTo(left ? w : 0, h)
      ..cubicTo(
        left ? w - 22 : 22,
        h * 0.7,
        left ? w - 20 : 20,
        h * 0.52,
        left ? w - 118 : 118,
        h * 0.42,
      );
    canvas.drawPath(stem, stemPaint);

    _drawFamilyLeaf(
      canvas,
      Offset(left ? w - 176 : 56, h * 0.70),
      1.0,
      leafPaint,
    );
    _drawFamilyLeaf(
      canvas,
      Offset(left ? w - 154 : 78, h * 0.58),
      0.8,
      leafPaint,
    );
    _drawFamilyLeaf(
      canvas,
      Offset(left ? w - 128 : 104, h * 0.47),
      0.7,
      leafPaint,
    );

    _drawFamilyBlossom(
      canvas,
      Offset(left ? w - 120 : 120, h * 0.40),
      1.0,
      petalPaint,
      petalStroke,
      centerPaint,
    );
    _drawFamilyBlossom(
      canvas,
      Offset(left ? w - 82 : 158, h * 0.62),
      0.9,
      petalPaint,
      petalStroke,
      centerPaint,
    );
    _drawFamilyBlossom(
      canvas,
      Offset(left ? w - 34 : 206, h * 0.52),
      0.85,
      petalPaint,
      petalStroke,
      centerPaint,
    );
    _drawFamilyBlossom(
      canvas,
      Offset(left ? w - 64 : 176, h * 0.26),
      0.8,
      petalPaint,
      petalStroke,
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant FamilyCornerFlowersPainter oldDelegate) =>
      oldDelegate.left != left;
}

class FamilyBouquet extends StatelessWidget {
  const FamilyBouquet({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      size: Size(200, 150),
      painter: FamilyBouquetPainter(),
    );
  }
}

class FamilyBouquetPainter extends CustomPainter {
  const FamilyBouquetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final stemPaint = Paint()
      ..color = const Color(0xFF8ED0AE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final leafPaint = Paint()..color = const Color(0xFFC9ECDB);

    final whitePetal = Paint()..color = Colors.white;
    final whiteStroke = Paint()
      ..color = const Color(0xFFCCEDDC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final whiteCenter = Paint()..color = const Color(0xFFB9E3CF);

    final pinkPetal = Paint()..color = const Color(0xFFFBD9E5);
    final pinkStroke = Paint()
      ..color = const Color(0xFFF3B5C9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final pinkCenter = Paint()..color = const Color(0xFFEE93B0);

    final Path s1 = Path()
      ..moveTo(w * 0.27, h)
      ..cubicTo(w * 0.31, h * 0.8, w * 0.34, h * 0.7, w * 0.39, h * 0.58);
    final Path s2 = Path()
      ..moveTo(w * 0.73, h)
      ..cubicTo(w * 0.69, h * 0.8, w * 0.66, h * 0.7, w * 0.61, h * 0.58);
    final Path s3 = Path()
      ..moveTo(w * 0.50, h)
      ..cubicTo(w * 0.50, h * 0.82, w * 0.50, h * 0.74, w * 0.50, h * 0.64);
    canvas.drawPath(s1, stemPaint);
    canvas.drawPath(s2, stemPaint);
    canvas.drawPath(s3, stemPaint);

    _drawFamilyLeaf(canvas, Offset(w * 0.31, h * 0.78), 0.9, leafPaint);
    _drawFamilyLeaf(canvas, Offset(w * 0.69, h * 0.78), 0.9, leafPaint);
    _drawFamilyLeaf(canvas, Offset(w * 0.50, h * 0.88), 0.9, leafPaint);

    _drawFamilyRose(
      canvas,
      Offset(w * 0.36, h * 0.54),
      1.05,
      whitePetal,
      whiteStroke,
      whiteCenter,
    );
    _drawFamilyRose(
      canvas,
      Offset(w * 0.64, h * 0.52),
      1.05,
      pinkPetal,
      pinkStroke,
      pinkCenter,
    );
    _drawFamilyRose(
      canvas,
      Offset(w * 0.50, h * 0.46),
      0.95,
      whitePetal,
      whiteStroke,
      whiteCenter,
    );
    _drawFamilyRose(
      canvas,
      Offset(w * 0.50, h * 0.64),
      0.85,
      pinkPetal,
      pinkStroke,
      pinkCenter,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void _drawFamilyBlossom(
  Canvas canvas,
  Offset c,
  double scale,
  Paint petal,
  Paint stroke,
  Paint center,
) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(scale);
  for (int i = 0; i < 5; i++) {
    canvas.rotate(2 * math.pi / 5);
    canvas.save();
    canvas.translate(0, -11);
    final Rect r = Rect.fromCenter(center: Offset.zero, width: 14, height: 21);
    canvas.drawOval(r, petal);
    canvas.drawOval(r, stroke);
    canvas.restore();
  }
  canvas.drawCircle(Offset.zero, 5.5, center);
  canvas.restore();
}

void _drawFamilyRose(
  Canvas canvas,
  Offset c,
  double scale,
  Paint petal,
  Paint stroke,
  Paint center,
) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(scale);
  for (int i = 0; i < 5; i++) {
    canvas.rotate(2 * math.pi / 5);
    canvas.save();
    canvas.translate(0, -9);
    final Rect r = Rect.fromCenter(center: Offset.zero, width: 16, height: 22);
    canvas.drawOval(r, petal);
    canvas.drawOval(r, stroke);
    canvas.restore();
  }
  canvas.drawCircle(Offset.zero, 5, center);
  canvas.restore();
}

void _drawFamilyLeaf(Canvas canvas, Offset c, double scale, Paint paint) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(scale);
  final Path p = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(12, -5, 20, 1)
    ..quadraticBezierTo(18, 13, 4, 10)
    ..quadraticBezierTo(-8, 7, 0, 0)
    ..close();
  canvas.drawPath(p, paint);
  canvas.restore();
}

// ============================================================
// 🧭 نوار میانبرهای اصلی (۵ بخش مساوی)
// ============================================================

class FamilyQuickNav extends StatelessWidget {
  const FamilyQuickNav({
    super.key,
    this.height = 104,
    this.iconSize = 24,
    this.labelSize = 12.5,
  });

  final double height;
  final double iconSize;
  final double labelSize;

  static List<(IconData, String, Color)> _items(BuildContext context) => [
    (Icons.groups_outlined, 'مشخصات زوجین', cBrand(context)),
    (Icons.photo_library_outlined, 'گالری خاطرات', cBrand(context)),
    (Icons.chat_bubble_outline_rounded, 'گفتگوی خصوصی', cBlue(context)),
    (Icons.adjust, 'اهداف و برنامه‌ها', cBrand(context)),
    (Icons.calendar_month_outlined, 'تقویم زوجین', cBrand(context)),
  ];

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cBorder(context)),
        boxShadow: cCardShadow(context),
      ),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: height - 52,
                color: context.outlineVariant,
              ),
            Expanded(
              child: _FamilyQuickNavItem(
                icon: items[i].$1,
                label: items[i].$2,
                color: items[i].$3,
                iconSize: iconSize,
                labelSize: labelSize,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FamilyQuickNavItem extends StatelessWidget {
  const _FamilyQuickNavItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconSize,
    required this.labelSize,
  });

  final IconData icon;
  final String label;
  final Color color;
  final double iconSize;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: iconSize + 20,
            height: iconSize + 20,
            decoration: BoxDecoration(
              color: cLightGreen(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: iconSize, color: color),
          ),
          SizedBox(height: iconSize >= 24 ? 8 : 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              label,
              style: ts(labelSize, FontWeight.w600, cNavy(context)),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📈 Timeline — مراحل تشکیل خانواده
// ============================================================

class FamilyStep {
  const FamilyStep(this.icon, this.label, this.bg, this.fg);
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
}

List<FamilyStep> familySteps(BuildContext context) => [
  FamilyStep(
    Icons.groups_outlined,
    'آشنایی',
    cLightGreen(context),
    cBrand(context),
  ),
  FamilyStep(
    Icons.check_circle_outline,
    'جلسه مشاوره',
    cLightGreen(context),
    cBrand(context),
  ),
  FamilyStep(
    Icons.assignment_turned_in_outlined,
    'تایید اولیه',
    cLightGreen(context),
    cBrand(context),
  ),
  FamilyStep(
    Icons.groups_outlined,
    'جلسه مشترک',
    cLightGreen(context),
    cBrand(context),
  ),
  FamilyStep(
    Icons.favorite_rounded,
    'زوج شدن',
    cLPink(context),
    cPink(context),
  ),
  FamilyStep(
    Icons.home_outlined,
    'تشکیل خانواده',
    cLightGreen(context),
    cBrandDark(context),
  ),
];

class FamilyTimeline extends StatelessWidget {
  const FamilyTimeline({
    super.key,
    this.circleSize = 42,
    this.labelSize = 12.5,
    this.lineWidth = 3,
  });

  final double circleSize;
  final double labelSize;
  final double lineWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final steps = familySteps(context);
        final double width = constraints.maxWidth;
        final double division = width / steps.length;
        return SizedBox(
          height: circleSize + 6 + 30,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: division / 2,
                right: division / 2,
                top: circleSize / 2 - lineWidth / 2,
                height: lineWidth,
                child: Container(color: cLine(context)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < steps.length; i++)
                    Expanded(
                      child: _FamilyTimelineStep(
                        step: steps[i],
                        circleSize: circleSize,
                        labelSize: labelSize,
                        emphasized: i == steps.length - 1,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FamilyTimelineStep extends StatelessWidget {
  const _FamilyTimelineStep({
    required this.step,
    required this.circleSize,
    required this.labelSize,
    required this.emphasized,
  });

  final FamilyStep step;
  final double circleSize;
  final double labelSize;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: emphasized ? circleSize + 6 : circleSize,
          height: emphasized ? circleSize + 6 : circleSize,
          decoration: BoxDecoration(
            color: step.bg,
            shape: BoxShape.circle,
            border: emphasized
                ? Border.all(
                    color: cBrand(context).withValues(alpha: 0.4),
                    width: 2,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: cBrand(
                  context,
                ).withValues(alpha: emphasized ? 0.28 : 0.14),
                blurRadius: emphasized ? 16 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(step.icon, size: circleSize * 0.5, color: step.fg),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            step.label,
            style: ts(
              labelSize,
              emphasized ? FontWeight.w700 : FontWeight.w600,
              emphasized ? cBrandDark(context) : cNavy(context),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🔍 نیم‌دایرهٔ پیشرفت جلسات
// ============================================================

class SemiGauge extends StatelessWidget {
  const SemiGauge({
    super.key,
    required this.fraction,
    this.size = 130,
    this.strokeWidth = 14,
    this.color,
    this.trackColor,
  });

  final double fraction;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size / 2),
      painter: _SemiGaugePainter(
        fraction: fraction.clamp(0.0, 1.0),
        size: size,
        strokeWidth: strokeWidth,
        color: color ?? cBrand(context),
        trackColor:
            trackColor ??
            Color.lerp(context.accentContainer, context.cardBackground, 0.35)!,
      ),
    );
  }
}

class _SemiGaugePainter extends CustomPainter {
  _SemiGaugePainter({
    required this.fraction,
    required this.size,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double fraction;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromLTWH(0, 0, this.size, this.size);
    final Paint track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final Paint progress = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // نیم‌دایرهٔ بالا: از سمت چپ (pi) به سمت راست (0) از روی بالا
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    canvas.drawArc(rect, math.pi, math.pi * fraction, false, progress);
  }

  @override
  bool shouldRepaint(covariant _SemiGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.color != color ||
      oldDelegate.size != size;
}

// ============================================================
// 📊 کارت «باقی‌مانده جلسات مشاوره»
// ============================================================

class RemainingSessionsCard extends StatelessWidget {
  const RemainingSessionsCard({
    super.key,
    required this.maxWidth,
    this.titleSize = 14.5,
    this.valueSize = 30,
  });

  final double maxWidth;
  final double titleSize;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    // عرض داخلی کارت پس از Padding داخلی (۱۸px هر طرف)
    final double innerW = maxWidth - 36;
    // گِیج باید همیشه داخل عرض کارت بماند
    final double safeGauge = (innerW - 8).clamp(60.0, 140.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cBorder(context)),
        boxShadow: cCardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'باقی‌مانده جلسات مشاوره',
            style: ts(titleSize, FontWeight.w700, cNavy(context)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 128,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 6,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SemiGauge(fraction: 6 / 12, size: safeGauge),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '۶',
                      style: ts(valueSize, FontWeight.w800, cNavy(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'جلسه',
                      style: ts(12, FontWeight.w500, cMuted(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'از ۱۲ جلسه',
                      style: ts(11, FontWeight.w500, cMuted(context)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.primary.withValues(alpha: 0.3)),
            ),
            child: Text(
              'مشاهده جزئیات',
              style: ts(12.5, FontWeight.w600, cBrandDark(context)),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ❓ کارت نقل‌قول پایین ستون چپ
// ============================================================

class FamilyQuoteCard extends StatelessWidget {
  const FamilyQuoteCard({
    super.key,
    this.fixedHeight,
    this.textSize = 13.5,
    this.compact = false,
  });

  final double? fixedHeight;
  final double textSize;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final double plantScale = compact ? 0.72 : 1.0;
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.format_quote_rounded,
          size: compact ? 32 : 40,
          color: cBrand(context),
        ),
        const SizedBox(height: 6),
        Text(
          'خانواده یعنی دو نفر که\nتصمیم می‌گیرند تا ابد\nکنار هم رشد کنند...',
          style: ts(textSize, FontWeight.w600, cNavy(context), height: 1.8),
        ),
        const SizedBox(height: 6),
        MiniPlantIllustration(scale: plantScale),
      ],
    );

    final BoxDecoration decoration = BoxDecoration(
      color: cQuoteGreen(context),
      borderRadius: BorderRadius.circular(18),
      boxShadow: cCardShadow(context),
    );

    if (fixedHeight != null) {
      return Container(
        height: fixedHeight,
        padding: EdgeInsets.all(compact ? 16 : 20),
        decoration: decoration,
        child: body,
      );
    }
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: decoration,
      child: body,
    );
  }
}

// ============================================================
// 🪴 تصویرسازی گلدان سفید + گیاه + کتاب‌ها
// ============================================================

class MiniPlantIllustration extends StatelessWidget {
  const MiniPlantIllustration({
    super.key,
    this.alignRight = true,
    this.scale = 1.0,
  });

  final bool alignRight;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final Widget art = CustomPaint(
      size: Size(120 * scale, 84 * scale),
      painter: _PlantPainter(),
    );
    if (alignRight) {
      return Align(alignment: Alignment.centerRight, child: art);
    }
    return Align(alignment: Alignment.centerLeft, child: art);
  }
}

class _PlantPainter extends CustomPainter {
  const _PlantPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // کتاب‌ها
    final books = [
      (Color(0xFFFBD9E5), 26.0, 5.0),
      (Color(0xFFFBE3C5), 26.0, 5.5),
      (Color(0xFFCDEFDE), 26.0, 6.0),
    ];
    for (int i = 0; i < books.length; i++) {
      final double left = w * 0.06 + i * 2.5;
      final double bottom = h * 0.12 + i * 6.0;
      final RRect rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, h - books[i].$3 - bottom, books[i].$2, books[i].$3),
        const Radius.circular(2),
      );
      canvas.drawRRect(rr, Paint()..color = books[i].$1);
    }

    // گلدان
    final potBody = Path()
      ..moveTo(w * 0.36, h * 0.34)
      ..lineTo(w * 0.64, h * 0.34)
      ..lineTo(w * 0.58, h * 0.9)
      ..quadraticBezierTo(w * 0.5, h * 0.98, w * 0.42, h * 0.9)
      ..close();
    canvas.drawPath(
      potBody,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      potBody,
      Paint()
        ..color = const Color(0xFFA9D3BC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final potLid = Paint()..color = const Color(0xFFF2FAF5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.33, h * 0.26, w * 0.34, h * 0.1),
        const Radius.circular(4),
      ),
      potLid,
    );

    // ساقه و برگ‌ها
    final stem = Paint()
      ..color = const Color(0xFF8ED0AE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.28), Offset(w * 0.5, h * 0.06), stem);
    final leaf = Paint()..color = const Color(0xFFB9E3CF);
    void leafPath(Offset base, Offset tip, Offset dir, double s) {
      final Path p = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx + dir.dx * s - dir.dy * s * 0.55,
          base.dy + dir.dy * s + dir.dx * s * 0.55,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          base.dx + dir.dx * s * 0.55 + dir.dy * s * 0.55,
          base.dy + dir.dy * s * 0.55 - dir.dx * s,
          base.dx,
          base.dy,
        )
        ..close();
      canvas.drawPath(p, leaf);
    }

    leafPath(
      Offset(w * 0.5, h * 0.26),
      Offset(w * 0.34, h * 0.1),
      Offset(-1, -0.35),
      w * 0.16,
    );
    leafPath(
      Offset(w * 0.5, h * 0.26),
      Offset(w * 0.66, h * 0.1),
      Offset(1, -0.35),
      w * 0.16,
    );
    leafPath(
      Offset(w * 0.5, h * 0.16),
      Offset(w * 0.5, h * 0.04),
      Offset(0, -1),
      w * 0.1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// 💌 تصویرسازی پاکت نامه + گل رز + قلب‌ها
// ============================================================

class EnvelopeIllustration extends StatelessWidget {
  const EnvelopeIllustration({super.key, this.width = 150});

  final double width;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width * 0.74),
      painter: _EnvelopePainter(),
    );
  }
}

class _EnvelopePainter extends CustomPainter {
  const _EnvelopePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final rosePetal = Paint()..color = const Color(0xFFF8A5BD);
    final roseMid = Paint()..color = const Color(0xFFF4728A);
    final roseCenter = Paint()..color = const Color(0xFFE45872);
    final leafPaint = Paint()..color = const Color(0xFFB9E3CF);

    // رزهای کوچک بالای دو طرف
    void rose(Offset c, double r) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.drawCircle(Offset.zero, r * 1.6, rosePetal);
      canvas.drawCircle(Offset(r * 0.6, -r * 0.2), r * 1.15, roseMid);
      canvas.drawCircle(Offset(r * 0.4, r * 0.15), r * 0.7, roseCenter);
      canvas.restore();
    }

    rose(Offset(w * 0.24, h * 0.24), 5.5);
    rose(Offset(w * 0.76, h * 0.24), 5.5);

    // برگ‌ها زیر رزها
    canvas.save();
    canvas.translate(w * 0.24, h * 0.36);
    canvas.rotate(-0.6);
    _leafShape(canvas, leafPaint);
    canvas.restore();
    canvas.save();
    canvas.translate(w * 0.76, h * 0.36);
    canvas.rotate(0.6);
    _leafShape(canvas, leafPaint);
    canvas.restore();

    // بدنهٔ پاکت
    final Rect envelope = Rect.fromLTWH(w * 0.20, h * 0.42, w * 0.60, h * 0.48);
    final RRect body = RRect.fromRectAndRadius(
      envelope,
      const Radius.circular(8),
    );
    canvas.drawRRect(body, Paint()..color = Colors.white);
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFFF3C7D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // درِ پاکت
    final Path flap = Path()
      ..moveTo(envelope.left, envelope.top)
      ..lineTo(envelope.right, envelope.top)
      ..lineTo(envelope.center.dx, envelope.center.dy + envelope.height * 0.34)
      ..close();
    canvas.drawPath(flap, Paint()..color = const Color(0xFFFBE3EC));

    // قلب مرکزی
    canvas.save();
    canvas.translate(
      envelope.center.dx,
      envelope.center.dy + envelope.height * 0.1,
    );
    _heartShape(canvas, 7.0, Paint()..color = const Color(0xFFF4728A));
    canvas.restore();

    // قلب‌های کوچک شناور
    canvas.save();
    canvas.translate(w * 0.14, h * 0.18);
    _heartShape(canvas, 3.4, Paint()..color = const Color(0xFFF9B2C4));
    canvas.restore();
    canvas.save();
    canvas.translate(w * 0.86, h * 0.18);
    _heartShape(canvas, 3.4, Paint()..color = const Color(0xFFF9B2C4));
    canvas.restore();
    canvas.save();
    canvas.translate(w * 0.5, h * 0.06);
    _heartShape(canvas, 4.2, Paint()..color = const Color(0xFFF59CB4));
    canvas.restore();
  }

  void _leafShape(Canvas canvas, Paint paint) {
    final Path p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(10, -4, 17, 1)
      ..quadraticBezierTo(15, 10, 3, 8)
      ..quadraticBezierTo(-6, 6, 0, 0)
      ..close();
    canvas.drawPath(p, paint);
  }

  void _heartShape(Canvas canvas, double s, Paint paint) {
    final Path p = Path()
      ..moveTo(0, s * 0.32)
      ..cubicTo(-s * 0.55, -s * 0.12, -s * 0.25, -s * 0.62, 0, -s * 0.22)
      ..cubicTo(s * 0.25, -s * 0.62, s * 0.55, -s * 0.12, 0, s * 0.32)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// 🎈 عناصر کوچک پرکاربرد: Badge و دکمهٔ outsline سبز
// ============================================================

class FamilyOutlineButton extends StatelessWidget {
  const FamilyOutlineButton({
    super.key,
    required this.label,
    this.onTap,
    this.height = 40,
    this.fontSize = 12.5,
    this.bg,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;
  final Color? bg;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg ?? context.cardBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cBrand(context).withValues(alpha: 0.5)),
          ),
          child: Text(
            label,
            style: ts(fontSize, FontWeight.w600, cBrandDark(context)),
          ),
        ),
      ),
    );
  }
}

class FamilyGreenButton extends StatelessWidget {
  const FamilyGreenButton({
    super.key,
    required this.label,
    this.onTap,
    this.height = 32,
    this.fontSize = 12,
    this.paddingH = 14,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;
  final double paddingH;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cLightGreen(context),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: paddingH),
          alignment: Alignment.center,
          child: Text(
            label,
            style: ts(fontSize, FontWeight.w600, cBrandDark(context)),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧾 ردیف اطلاعات (آیکون + برچسب + مقدار)
// ============================================================

class FamilyInfoRow extends StatelessWidget {
  const FamilyInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.showDot = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cLightGreen(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: cBrand(context)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: ts(12, FontWeight.w500, cMuted(context))),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showDot) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: cGreenDot(context),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      value,
                      style: ts(
                        13.5,
                        FontWeight.w700,
                        valueColor ?? cNavy(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 💚 دکمهٔ بازگشت شناور (بدون ساخت هدر/سایدبار)
// ============================================================

class FloatingBackButton extends StatelessWidget {
  const FloatingBackButton({
    super.key,
    this.onTap,
    this.offset = const Offset(18, 16),
  });

  final VoidCallback? onTap;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: offset.dx,
      top: offset.dy,
      child: Material(
        color: context.cardBackground,
        elevation: 0,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap ?? () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.cardBackground,
              border: Border.all(color: cBorder(context)),
              boxShadow: [
                BoxShadow(
                  color: context.cardShadowColor,
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 20,
              color: cNavy(context),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧬 بخش‌های داده‌محور داشبورد خانواده (بر پایهٔ پروندهٔ زوج)
// ============================================================

/// برچسب تاریخ شمسی کوتاه؛ اگر خالی باشد null.
String? famDateOrNull(DateTime? d) =>
    d == null ? null : DateHelper.toPersianDateShort(d);

/// برچسب تاریخ شمسی کوتاه (متن جایگزین وقتی تاریخ نیست).
String famDate(DateTime? d, {String empty = 'تاریخ ثبت نشده است'}) =>
    famDateOrNull(d) ?? empty;

/// برچسب تاریخ و زمان شمسی؛ اگر خالی باشد null.
String? famDateTimeOrNull(DateTime? d) =>
    d == null ? null : DateHelper.toPersianDateTime(d);

/// برچسب تاریخ و زمان شمسی.
String famDateTime(DateTime? d, {String empty = 'زمان ثبت نشده است'}) =>
    famDateTimeOrNull(d) ?? empty;

/// نام سوئیت پرونده (husband/wife → آقا/خانم).
String famSideLabel(String? side) {
  switch ((side ?? '').toLowerCase()) {
    case 'husband':
      return 'آقا داماد';
    case 'wife':
      return 'عروس خانم';
    default:
      return 'یکی از طرفین';
  }
}

/// نام مکان فقط وقتی واقعاً مقدار مفیدی دارد.
bool famHasPlaceName(String? raw) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return false;
  if (t == '—' || t == '-') return false;
  if (t.contains('بدون مرکز') || t.contains('مرکز سیستمی')) return false;
  return true;
}

String famPersonName(MarriageDetail detail, String? side) {
  if ((side ?? '').toLowerCase() == 'wife') return detail.wifeName;
  if ((side ?? '').toLowerCase() == 'husband') return detail.husbandName;
  return famSideLabel(side);
}

String famScoreFa(num score, {int max = 5}) {
  final text = score % 1 == 0
      ? score.toInt().toString()
      : score.toStringAsFixed(1);
  return '${NumberHelper.toPersian(text)} از ${NumberHelper.toPersian(max)}';
}

/// نگاشت کدهای رسمی مراحل/وضعیت به فارسی (matchmaking/constants.CaseStep
/// و وضعیت‌های جلسه/پرونده) — صفحه نباید هیچ واژهٔ انگلیسی نشان دهد.
const Map<String, String> _kStepFaLabels = {
  'DASHBOARD': 'داشبورد',
  'FORM_COMPLETED': 'تکمیل فرم',
  'AI_REVIEWED': 'بررسی هوش مصنوعی',
  'SECRETARY_PENDING': 'در انتظار منشی',
  'MEDIATOR_PENDING': 'در انتظار واسط',
  'MEDIATOR_DONE': 'تکمیل جلسه واسط',
  'COUNSELOR_PENDING': 'در انتظار مشاور',
  'COUNSELOR_DONE': 'تکمیل جلسه مشاور',
  'CLINICAL_PENDING': 'در انتظار بالینی',
  'CLINICAL_DONE': 'تکمیل بررسی بالینی',
  'PSYCHIATRIC_PENDING': 'در انتظار روانپزشک',
  'PSYCHIATRIC_APPROVED': 'تأیید روانپزشک',
  'SMART_SEARCH': 'جستجوی هوشمند',
  'MEDIATION': 'معرفی',
  'MARRIED': 'ازدواج موفق',
  'CLOSED': 'بسته شده',
  'CANCELLED': 'لغو شده',
  'pending': 'در انتظار',
  'scheduled': 'برنامه‌ریزی‌شده',
  'completed': 'انجام شده',
  'active': 'پایدار',
  'divorced': 'جدایی',
  'annulled': 'فسخ',
  'approved': 'تأیید شده',
  'rejected': 'رد شده',
};

/// کمک‌متنِ فارسی‌ساز: کدهای انگلیسی داخل متن را به برچسب فارسی تبدیل
/// می‌کند و واژه‌های لاتین باقی‌مانده را حذف می‌کند.
String famFa(String text) {
  if (text.trim().isEmpty) return text;
  var out = text;
  for (final e in _kStepFaLabels.entries) {
    out = out.replaceAll(RegExp('\\b${e.key}\\b'), e.value);
  }
  out = out.replaceAll(RegExp(r'[A-Za-z][A-Za-z0-9_\-]*'), '');
  return out.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
}

/// مثل famFa ولی اگر نتیجه خالی شد null می‌دهد (برای فیلدهای اختیاری).
String? famFaOrNull(String text) {
  final s = famFa(text).trim();
  return s.isEmpty ? null : s;
}

/// رنگ متن وضعیت ازدواج (سبز/قرمز/نارنجی).
Color famStatusColor(BuildContext c, String status) {
  switch (status) {
    case 'divorced':
      return c.error;
    case 'annulled':
      return c.warning;
    default:
      return c.success;
  }
}

/// رنگ پس‌زمینهٔ وضعیت ازدواج.
Color famStatusBg(BuildContext c, String status) {
  switch (status) {
    case 'divorced':
      return c.errorContainer;
    case 'annulled':
      return c.warningContainer;
    default:
      return c.successContainer;
  }
}

/// پالت ثابت هر مرحلهٔ پرونده (هم‌تراز با لیست پرونده‌ها).
const Map<String, (Color, Color)> _kFamStepColorMap = {
  'DASHBOARD': (Color(0xFFEAF2FF), Color(0xFF2563EB)),
  'FORM_COMPLETED': (Color(0xFFE7F5F0), Color(0xFF0F9F7A)),
  'AI_REVIEWED': (Color(0xFFF1EAFE), Color(0xFF7C3AED)),
  'SECRETARY_PENDING': (Color(0xFFE0F2FE), Color(0xFF0284C7)),
  'MEDIATOR_PENDING': (Color(0xFFFFF7D6), Color(0xFFCA8A04)),
  'MEDIATOR_DONE': (Color(0xFFFDECEC), Color(0xFFDC2626)),
  'COUNSELOR_PENDING': (Color(0xFFFFF3E2), Color(0xFFD97706)),
  'COUNSELOR_DONE': (Color(0xFFE0F2FE), Color(0xFF0284C7)),
  'CLINICAL_PENDING': (Color(0xFFFCE7F3), Color(0xFFDB2777)),
  'CLINICAL_DONE': (Color(0xFFF5F3FF), Color(0xFF6D28D9)),
  'PSYCHIATRIC_PENDING': (Color(0xFFFEF3C7), Color(0xFFB45309)),
  'PSYCHIATRIC_APPROVED': (Color(0xFFCCFBF1), Color(0xFF0D9488)),
  'SMART_SEARCH': (Color(0xFFFDF2F8), Color(0xFFC026D3)),
  'MEDIATION': (Color(0xFFF0FDF4), Color(0xFF16A34A)),
  'MARRIED': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'CLOSED': (Color(0xFFF1F5F9), Color(0xFF475569)),
  'CANCELLED': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  'pending': (Color(0xFFFFF7D6), Color(0xFFCA8A04)),
  'scheduled': (Color(0xFFE0F2FE), Color(0xFF0284C7)),
  'completed': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'cancelled': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  'approved': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'rejected': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  'active': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'divorced': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  'annulled': (Color(0xFFFEF3C7), Color(0xFFB45309)),
  'continue': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'reject': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
};

/// کد مرحله را از برچسب فارسی (یا خودِ کد) استخراج می‌کند.
String? famStepCode(String? raw) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return null;
  final upper = t.toUpperCase();
  if (_kFamStepColorMap.containsKey(upper)) return upper;
  if (_kFamStepColorMap.containsKey(t)) return t;
  final fa = famFa(t);
  for (final e in _kStepFaLabels.entries) {
    if (e.value == fa || e.key == t || e.key == upper) return e.key;
  }
  return upper;
}

(Color, Color) famStepColors(String? stepOrLabel) {
  final code = famStepCode(stepOrLabel);
  if (code == null) {
    return (const Color(0xFFF8FAFC), const Color(0xFF334155));
  }
  return _kFamStepColorMap[code] ??
      (const Color(0xFFF8FAFC), const Color(0xFF334155));
}

// ---------- اجزای ساخت‌یافته (لیبل / گرید / بج مرحله) ----------

class FamStepBadge extends StatelessWidget {
  const FamStepBadge({super.key, required this.label, this.code});

  final String label;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final text = famFa(label).trim();
    if (text.isEmpty) return const SizedBox.shrink();
    final colors = famStepColors(code ?? label);
    return FamilyChip(label: text, bg: colors.$1, fg: colors.$2);
  }
}

class FamKvCell extends StatelessWidget {
  const FamKvCell({
    super.key,
    required this.label,
    required this.value,
    this.valueWidget,
    this.valueColor,
  });

  final String label;
  final String value;
  final Widget? valueWidget;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(11.5, FontWeight.w500, cMuted(context))),
        const SizedBox(height: 4),
        valueWidget ??
            Text(
              value.isEmpty ? '—' : value,
              softWrap: true,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: ts(
                13,
                FontWeight.w700,
                valueColor ?? cNavy(context),
                height: 1.35,
              ),
            ),
      ],
    );
  }
}

class FamKvGrid extends StatelessWidget {
  const FamKvGrid({super.key, required this.children, this.columns = 2});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        // عرض تنگ (موبایل / داخل ستون مسیر): تک‌ستونه تا متن عمودی نشود
        final cols = constraints.maxWidth < 320 ? 1 : columns;
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          final slice = children.sublist(
            i,
            i + cols > children.length ? children.length : i + cols,
          );
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < cols; j++) ...[
                    if (j > 0) const SizedBox(width: 12),
                    Expanded(
                      child: j < slice.length
                          ? Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: context.palette.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: cBorder(context)),
                              ),
                              child: slice[j],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + cols < children.length) {
            rows.add(const SizedBox(height: 8));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

class FamMetricTile extends StatelessWidget {
  const FamMetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.bg,
    this.fg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? bg;
  final Color? fg;

  @override
  Widget build(BuildContext context) {
    final Color accent = fg ?? cBrand(context);
    final Color surface = bg ?? cLightGreen(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cBorder(context).withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 8),
          Text(
            value,
            style: ts(16, FontWeight.w800, cNavy(context)),
          ),
          const SizedBox(height: 2),
          Text(label, style: ts(11.5, FontWeight.w600, cMuted(context))),
        ],
      ),
    );
  }
}

class FamRecordCard extends StatelessWidget {
  const FamRecordCard({
    super.key,
    required this.child,
    this.leading,
    this.trailing,
    this.isLast = false,
  });

  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cBorder(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (leading != null || trailing != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (leading != null) Expanded(child: leading!),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

// ---------- تصویر دایره‌ای یک نفر (عکس واقعی یا آیکون) ----------

class FamilyPersonPhoto extends StatelessWidget {
  const FamilyPersonPhoto({
    super.key,
    required this.size,
    required this.photo,
    required this.male,
    this.borderWidth = 4,
  });

  final double size;
  final String? photo;
  final bool male;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradient = male
        ? [cBrand(context), cBrandDark(context)]
        : [cPink(context), Color.lerp(cPink(context), Colors.white, 0.25)!];
    final String url = (photo ?? '').trim();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        border: Border.all(color: context.cardBackground, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: url.isEmpty
            ? _fallback(male)
            : CachedNetImage(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * 2).round(),
                errorBuilder: (context, error, stack) => _fallback(male),
              ),
      ),
    );
  }

  Widget _fallback(bool male) {
    // تصویر جانشین مثل لیست ازدواج‌کرده‌ها: عکس جنسیتی (پسر/دختر)
    final String asset = male
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';
    return SmartImage.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        child: Icon(
          male ? Icons.male_rounded : Icons.female_rounded,
          size: size * 0.46,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ---------- HERO داده‌محور: دو نفر + وضعیت + تاریخ ----------

class CoupleHeroCard extends StatelessWidget {
  const CoupleHeroCard({
    super.key,
    required this.detail,
    this.height = 260,
    this.avatarSize = 112,
    this.avatarBorder = 4,
    this.centerSize = 90,
    this.radius = 22,
    this.nameSize = 18,
    this.badgeHeight,
    this.centerTitleSize = 18,
  });

  final MarriageDetail detail;
  final double height;
  final double avatarSize;
  final double avatarBorder;
  final double centerSize;
  final double radius;
  final double nameSize;
  final double? badgeHeight;
  final double centerTitleSize;

  @override
  Widget build(BuildContext context) {
    final big = avatarSize >= 80;
    final wife = detail.wife;
    final husband = detail.husband;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            context.cardBackground,
            Color.lerp(context.cardBackground, cLightGreen(context), 0.6)!,
            cLightGreen(context),
          ],
        ),
        boxShadow: cCardShadow(context),
      ),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            // تزئینات فقط بصری — IgnorePointer تا از hit-test خارج باشند
            Positioned(
              left: 0,
              bottom: 0,
              child: IgnorePointer(child: FamilyCornerFlowers(left: false)),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IgnorePointer(child: FamilyCornerFlowers(left: true)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(child: const FamilyBouquet()),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: big ? 26 : 10,
                vertical: big ? 16 : 10,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: big ? 860 : 640),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _HeroSideProfile(
                        photo: wife?.photo,
                        name: detail.wifeName,
                        badge: 'عروس',
                        male: false,
                        badgeBg: cLPink(context),
                        badgeFg: cPinkText(context),
                        avatarSize: avatarSize,
                        avatarBorder: avatarBorder,
                        nameSize: nameSize,
                        badgeHeight: badgeHeight,
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: avatarSize * 0.28),
                          child: _RelationBadge(
                            circleSize: centerSize,
                            titleSize: centerTitleSize,
                            statusLabel: famFa(detail.statusLabel).isEmpty
                                ? 'زوج'
                                : famFa(detail.statusLabel),
                            dateLabel: famDateOrNull(detail.marriedAt) ??
                                'تاریخ ازدواج ثبت نشده است',
                            statusColor: famStatusColor(context, detail.status),
                            statusBg: famStatusBg(context, detail.status),
                          ),
                        ),
                      ),
                      _HeroSideProfile(
                        photo: husband?.photo,
                        name: detail.husbandName,
                        badge: 'داماد',
                        male: true,
                        badgeBg: cLightGreen(context),
                        badgeFg: cBrandDark(context),
                        avatarSize: avatarSize,
                        avatarBorder: avatarBorder,
                        nameSize: nameSize,
                        badgeHeight: badgeHeight,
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

class _HeroSideProfile extends StatelessWidget {
  const _HeroSideProfile({
    required this.photo,
    required this.name,
    required this.badge,
    required this.male,
    required this.badgeBg,
    required this.badgeFg,
    required this.avatarSize,
    required this.avatarBorder,
    required this.nameSize,
    this.badgeHeight,
  });

  final String? photo;
  final String name;
  final String badge;
  final bool male;
  final Color badgeBg;
  final Color badgeFg;
  final double avatarSize;
  final double avatarBorder;
  final double nameSize;
  final double? badgeHeight;

  @override
  Widget build(BuildContext context) {
    final big = avatarSize >= 80;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FamilyPersonPhoto(
          size: avatarSize,
          borderWidth: avatarBorder,
          photo: photo,
          male: male,
        ),
        SizedBox(height: big ? 12 : 8),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: big ? 150 : 110),
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(nameSize, FontWeight.w700, cNavy(context)),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: badgeHeight ?? (big ? 28 : 24),
          padding: EdgeInsets.symmetric(horizontal: big ? 14 : 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(badge, style: ts(12, FontWeight.w600, badgeFg)),
        ),
      ],
    );
  }
}

class _RelationBadge extends StatelessWidget {
  const _RelationBadge({
    required this.circleSize,
    required this.titleSize,
    required this.statusLabel,
    required this.dateLabel,
    required this.statusColor,
    required this.statusBg,
  });

  final double circleSize;
  final double titleSize;
  final String statusLabel;
  final String dateLabel;
  final Color statusColor;
  final Color statusBg;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: circleSize,
          height: circleSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(statusColor, Colors.white, 0.25)!,
                statusColor,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: statusColor.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.favorite_rounded,
            size: 40,
            color: Colors.white,
          ),
        ),
        SizedBox(height: circleSize >= 80 ? 12 : 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            statusLabel,
            style: ts(titleSize, FontWeight.w700, statusColor),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: cSlate(context),
            ),
            const SizedBox(width: 6),
            Text(
              dateLabel,
              style: ts(13, FontWeight.w600, cSlate(context)),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------- کارت عمومی با هدر (آیکون + عنوان) ----------

class FamilyDashCard extends StatelessWidget {
  const FamilyDashCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
    this.radius = 18,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 20),
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: cBorder(context)),
        boxShadow: cCardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cLightGreen(context),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: cBrand(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: ts(15, FontWeight.w700, cNavy(context)),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ---------- برچسب کوچک (chip) ----------

class FamilyChip extends StatelessWidget {
  const FamilyChip({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: ts(11.5, FontWeight.w600, fg)),
    );
  }
}

// ---------- حالت خالی داخل کارت ----------

class FamilyEmptyHint extends StatelessWidget {
  const FamilyEmptyHint({super.key, required this.text, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          Icon(
            icon ?? Icons.inbox_outlined,
            size: 30,
            color: cMuted(context).withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          Text(text, style: ts(12.5, FontWeight.w500, cMuted(context))),
        ],
      ),
    );
  }
}

// ============================================================
// 📥 بارگذاری دادهٔ پروندهٔ زوج (مشترک دسکتاپ/موبایل)
// ============================================================

class FamilyDashboardData {
  const FamilyDashboardData({
    required this.isLoading,
    required this.error,
    required this.detail,
    required this.retry,
  });
  final bool isLoading;
  final String? error;
  final MarriageDetail? detail;
  final VoidCallback retry;
}

/// یک اسکوپِ صرفاً بارگذار: با [marriageId] جزئیات را از [MarriageService]
/// می‌گیرد و به‌صورت لودینگ/خطا/داده به [builder] می‌دهد. منطق یکسان برای
/// هر دو نسخه تا دسکتاپ و موبایل دقیقاً یک اطلاعات نمایش دهند.
class FamilyDashboardScope extends StatefulWidget {
  const FamilyDashboardScope({
    super.key,
    required this.marriageId,
    required this.builder,
  });

  final int? marriageId;
  final Widget Function(BuildContext context, FamilyDashboardData data) builder;

  @override
  State<FamilyDashboardScope> createState() => _FamilyDashboardScopeState();
}

class _FamilyDashboardScopeState extends State<FamilyDashboardScope> {
  final MarriageService _service = MarriageService();
  bool _isLoading = true;
  String? _error;
  MarriageDetail? _detail;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    final scopeReady = await waitForConcreteCenterScope(context);
    if (!mounted) return;
    if (!scopeReady) {
      setState(() {
        _isLoading = false;
        _error =
            'دامنهٔ مرکز هنوز آماده نیست. تلاش مجدد بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
      });
      return;
    }
    final center = Provider.of<CenterProvider>(context, listen: false);
    final id = widget.marriageId;
    if (id == null) {
      setState(() {
        _isLoading = false;
        _error = 'شناسهٔ پروندهٔ زوج مشخص نیست.';
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    // دوباره بعد از wait بخوان — ممکن است هیدریت همین لحظه دامنه را عوض کرده باشد.
    final centerId = center.centerId;
    final regionId = center.regionId;
    if (centerId == -1 && regionId == -1) {
      setState(() {
        _isLoading = false;
        _error =
            'دامنهٔ مرکز هنوز آماده نیست. تلاش مجدد بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
      });
      return;
    }
    final result = await _service.getMarriageDetail(
      marriageId: id,
      centerId: centerId,
      regionId: regionId,
    );
    if (!mounted) return;
    final ok = result['success'] == true;
    final detail = ok ? result['data'] as MarriageDetail? : null;
    setState(() {
      _isLoading = false;
      _detail = detail;
      _error = ok && detail != null
          ? null
          : (result['error']?.toString() ??
              'امکان بارگذاری اطلاعات این زوج وجود ندارد.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(
      context,
      FamilyDashboardData(
        isLoading: _isLoading,
        error: _error,
        detail: _detail,
        retry: _load,
      ),
    );
  }
}

/// حالت لودینگ/خطای مشترک برای هر دو نسخه.
class FamilyDashboardMessage extends StatelessWidget {
  const FamilyDashboardMessage({
    super.key,
    required this.icon,
    required this.text,
    this.onRetry,
    this.busy = false,
  });

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              CircularProgressIndicator(color: cBrand(context))
            else
              Icon(icon, size: 56, color: cMuted(context).withValues(alpha: 0.6)),
            const SizedBox(height: 18),
            Text(
              text,
              textAlign: TextAlign.center,
              style: ts(14, FontWeight.w600, cNavy(context)),
            ),
            if (onRetry != null && !busy) ...[
              const SizedBox(height: 16),
              FamilyOutlineButton(label: 'تلاش مجدد', onTap: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🗃 کارت «اطلاعات مهم» داده‌محور
// ============================================================

class ImportantFamilyCard extends StatelessWidget {
  const ImportantFamilyCard({super.key, required this.detail, this.compact = false});
  final MarriageDetail detail;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    void addRow(Widget row) {
      if (rows.isNotEmpty) {
        rows.add(Divider(height: 1, color: cBorder(context)));
      }
      rows.add(row);
    }

    if (detail.coupleNumber.trim().isNotEmpty) {
      addRow(
        FamilyInfoRow(
          icon: Icons.tag_rounded,
          label: 'شمارهٔ زوج',
          value: detail.coupleNumber.trim(),
        ),
      );
    }

    final married = famDateOrNull(detail.marriedAt);
    if (married != null) {
      addRow(
        FamilyInfoRow(
          icon: Icons.calendar_month_outlined,
          label: 'تاریخ ازدواج',
          value: married,
        ),
      );
    }

    final status = famFa(detail.statusLabel).trim();
    if (status.isNotEmpty) {
      addRow(
        FamilyInfoRow(
          icon: Icons.badge_outlined,
          label: 'وضعیت پرونده',
          value: status,
          valueColor: famStatusColor(context, detail.status),
          showDot: true,
        ),
      );
    }

    if (famHasPlaceName(detail.centerName)) {
      addRow(
        FamilyInfoRow(
          icon: Icons.apartment_outlined,
          label: 'مرکز همسان‌گزینی',
          value: detail.centerName!.trim(),
        ),
      );
    }

    if (!compact && famHasPlaceName(detail.regionName)) {
      addRow(
        FamilyInfoRow(
          icon: Icons.location_city_outlined,
          label: 'موسسه',
          value: detail.regionName!.trim(),
        ),
      );
    }

    final report = famFaOrNull(detail.reportText);
    if (report != null) {
      if (rows.isNotEmpty) {
        rows.add(Divider(height: 1, color: cBorder(context)));
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.palette.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cBorder(context)),
            ),
            child: FamKvCell(label: 'گزارش ازدواج', value: report),
          ),
        ),
      );
    }

    return FamilyDashCard(
      title: 'اطلاعات مهم',
      icon: Icons.info_outline_rounded,
      child: rows.isEmpty
          ? const FamilyEmptyHint(
              text: 'هنوز اطلاعات مهمی برای این پرونده ثبت نشده است.',
              icon: Icons.info_outline_rounded,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
    );
  }
}

// ============================================================
// 📈 کارت «مسیر طی‌شده» (ورک‌فلو) — دو ستون: راست خانم (صورتی)، چپ آقا
// ============================================================

class WorkflowHistoryCard extends StatelessWidget {
  const WorkflowHistoryCard({super.key, required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final events = List<MarriageTimelineEvent>.of(detail.timeline)
      ..sort((a, b) => (a.changedAt ?? DateTime(1900))
          .compareTo(b.changedAt ?? DateTime(1900)));
    final wifePath = events
        .where((e) => (e.caseSide ?? '').toLowerCase() == 'wife')
        .toList();
    final husbandPath = events
        .where((e) => (e.caseSide ?? '').toLowerCase() != 'wife')
        .toList();

    return FamilyDashCard(
      title: 'مسیر طی‌شده',
      icon: Icons.alt_route_rounded,
      trailing: Text(
        NumberHelper.toPersian(events.length),
        style: ts(13, FontWeight.w800, cBrand(context)),
      ),
      child: events.isEmpty
          ? const FamilyEmptyHint(
              text: 'هنوز مرحله‌ای از مسیر پرونده برای این زوج ثبت نشده است.',
              icon: Icons.timeline_outlined,
            )
          : Builder(
              builder: (context) {
                final wife = _PathColumn(
                  title: 'مسیر خانم',
                  icon: Icons.female_rounded,
                  pink: true,
                  events: wifePath,
                );
                final husband = _PathColumn(
                  title: 'مسیر آقا',
                  icon: Icons.male_rounded,
                  pink: false,
                  events: husbandPath,
                );
                // بدون LayoutBuilder — در اسکرول شل گاهی size=MISSING می‌ماند.
                final narrow = MediaQuery.sizeOf(context).width < 720;
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      wife,
                      const SizedBox(height: 18),
                      husband,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: wife),
                    const SizedBox(width: 14),
                    Expanded(child: husband),
                  ],
                );
              },
            ),
    );
  }
}

class _PathColumn extends StatelessWidget {
  const _PathColumn({
    required this.title,
    required this.icon,
    required this.pink,
    required this.events,
  });

  final String title;
  final IconData icon;
  final bool pink;
  final List<MarriageTimelineEvent> events;

  @override
  Widget build(BuildContext context) {
    final Color accent = pink ? cPink(context) : cBrand(context);
    final Color accentBg = pink ? cLPink(context) : cLightGreen(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accentBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(title, style: ts(12.5, FontWeight.w800, accent)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          Text(
            'برای این سمت هنوز مرحله‌ای در مسیر پرونده ثبت نشده است.',
            textAlign: TextAlign.center,
            style: ts(11.5, FontWeight.w500, cMuted(context)),
          )
        else
          for (int i = 0; i < events.length; i++)
            _PathStepTile(
              event: events[i],
              pink: pink,
              isLast: i == events.length - 1,
            ),
      ],
    );
  }
}

class _PathStepTile extends StatelessWidget {
  const _PathStepTile({
    required this.event,
    required this.pink,
    required this.isLast,
  });

  final MarriageTimelineEvent event;
  final bool pink;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color accent = pink ? cPink(context) : cBrand(context);
    final from = famFa(
      event.fromStepLabel.isNotEmpty ? event.fromStepLabel : '',
    ).trim();
    final to = famFa(
      event.toStepLabel.isNotEmpty ? event.toStepLabel : event.toStep,
    ).trim();
    final who = event.personName.trim().isEmpty
        ? (pink ? 'عروس خانم' : 'آقا داماد')
        : event.personName.trim();
    final when = famDateTimeOrNull(event.changedAt);
    final note = famFaOrNull(event.note);
    final toColors = famStepColors(event.toStep.isNotEmpty ? event.toStep : to);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: toColors.$2,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.cardBackground, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: toColors.$2.withValues(alpha: 0.35),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: toColors.$1,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: toColors.$1.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: toColors.$2.withValues(alpha: 0.22)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (from.isNotEmpty)
                          FamStepBadge(label: from, code: famStepCode(from)),
                        if (from.isNotEmpty && to.isNotEmpty)
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: accent,
                          ),
                        if (to.isNotEmpty)
                          FamStepBadge(
                            label: to,
                            code: event.toStep.isNotEmpty ? event.toStep : to,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FamKvGrid(
                      children: [
                        FamKvCell(label: 'فرد', value: who),
                        FamKvCell(
                          label: 'زمان',
                          value: when ?? '—',
                        ),
                      ],
                    ),
                    if (note != null) ...[
                      const SizedBox(height: 8),
                      FamKvCell(label: 'یادداشت', value: note),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🗓 کارت «جلسات» — داده‌محور
// ============================================================

class SessionsHistoryCard extends StatelessWidget {
  const SessionsHistoryCard({super.key, required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final sessionCards = <Widget>[
      for (int i = 0; i < detail.sessions.length; i++)
        _SessionRecordTile(
          session: detail.sessions[i],
          isLast: i == detail.sessions.length - 1 && detail.meetings.isEmpty,
        ),
      for (int i = 0; i < detail.meetings.length; i++)
        _MeetingRecordTile(
          meeting: detail.meetings[i],
          isLast: i == detail.meetings.length - 1,
        ),
    ];
    final count = detail.sessions.length + detail.meetings.length;

    return FamilyDashCard(
      title: 'جلسات واسط، مشاور و آشنایی',
      icon: Icons.groups_outlined,
      trailing: Text(
        NumberHelper.toPersian(count),
        style: ts(13, FontWeight.w800, cBrand(context)),
      ),
      child: sessionCards.isEmpty
          ? const FamilyEmptyHint(
              text: 'تا کنون جلسه‌ای برای این زوج ثبت نشده است.',
              icon: Icons.event_busy_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: sessionCards,
            ),
    );
  }
}

class _SessionRecordTile extends StatelessWidget {
  const _SessionRecordTile({required this.session, required this.isLast});
  final MarriageSession session;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final type = famFa(
      session.sessionTypeLabel.isEmpty ? 'جلسه' : session.sessionTypeLabel,
    ).trim();
    final who = session.personName.trim().isEmpty
        ? famSideLabel(session.caseSide)
        : session.personName.trim();
    final heldBy = (session.heldBy ?? '').trim();
    final when = famDateTimeOrNull(session.heldAt ?? session.scheduledAt);
    final status = famFa(session.statusLabel).trim();
    final note = famFaOrNull(session.note);
    final colors = famStepColors(session.status);
    final place = famFaOrNull(session.location);

    return FamRecordCard(
      isLast: isLast,
      leading: Text(type, style: ts(13.5, FontWeight.w800, cNavy(context))),
      trailing: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          FamilyChip(
            label: famSideLabel(session.caseSide),
            bg: cLightGreen(context),
            fg: cBrand(context),
          ),
          if (status.isNotEmpty)
            FamilyChip(label: status, bg: colors.$1, fg: colors.$2),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(label: 'فرد', value: who),
              FamKvCell(label: 'زمان', value: when ?? '—'),
              if (heldBy.isNotEmpty)
                FamKvCell(label: 'برگزارکننده', value: heldBy),
              if (place != null) FamKvCell(label: 'محل', value: place),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'یادداشت', value: note),
          ],
        ],
      ),
    );
  }
}

class _MeetingRecordTile extends StatelessWidget {
  const _MeetingRecordTile({required this.meeting, required this.isLast});
  final MarriageMeeting meeting;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final when = famDateTimeOrNull(meeting.scheduledAt ?? meeting.createdAt);
    final status = famFa(meeting.statusLabel).trim();
    final place = famFaOrNull(meeting.location);
    final note = famFaOrNull(meeting.note);
    final colors = famStepColors(meeting.status);

    return FamRecordCard(
      isLast: isLast,
      leading: Text(
        'آشنایی حضوری',
        style: ts(13.5, FontWeight.w800, cNavy(context)),
      ),
      trailing: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          FamilyChip(
            label: 'هر دو نفر',
            bg: cLBlue(context),
            fg: cBlue(context),
          ),
          if (status.isNotEmpty)
            FamilyChip(label: status, bg: colors.$1, fg: colors.$2),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(label: 'زمان', value: when ?? '—'),
              FamKvCell(label: 'محل', value: place ?? '—'),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'یادداشت', value: note),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 🤝 کارت «معرفی‌ها» — داده‌محور
// ============================================================

class IntroductionsHistoryCard extends StatelessWidget {
  const IntroductionsHistoryCard({super.key, required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final items = detail.introductions;
    return FamilyDashCard(
      title: 'درخواست‌های معرفی',
      icon: Icons.handshake_outlined,
      trailing: Text(
        NumberHelper.toPersian(items.length),
        style: ts(13, FontWeight.w800, cBrand(context)),
      ),
      child: items.isEmpty
          ? const FamilyEmptyHint(
              text: 'تا کنون درخواست معرفی‌ای بین این دو نفر ثبت نشده است.',
              icon: Icons.person_search_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < items.length; i++)
                  _IntroductionRecordTile(
                    detail: detail,
                    item: items[i],
                    isLast: i == items.length - 1,
                  ),
              ],
            ),
    );
  }
}

class _IntroductionRecordTile extends StatelessWidget {
  const _IntroductionRecordTile({
    required this.detail,
    required this.item,
    required this.isLast,
  });

  final MarriageDetail detail;
  final MarriageIntroduction item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final from = item.fromName.trim().isEmpty
        ? famPersonName(detail, item.fromSide)
        : item.fromName.trim();
    final to = item.toName.trim().isEmpty
        ? famPersonName(detail, item.toSide)
        : item.toName.trim();
    final created = famDateTimeOrNull(item.createdAt);
    final decided = famDateTimeOrNull(item.decidedAt);
    final status = famFa(item.statusLabel).trim();
    final by = item.createdByName.trim();
    final decider = item.decidedByName.trim();
    final note = famFaOrNull(item.note) ?? famFaOrNull(item.decisionNote);
    final colors = famStepColors(item.status);

    return FamRecordCard(
      isLast: isLast,
      leading: Text(
        'درخواست معرفی',
        style: ts(13.5, FontWeight.w800, cNavy(context)),
      ),
      trailing: status.isEmpty
          ? null
          : FamilyChip(label: status, bg: colors.$1, fg: colors.$2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(label: 'از طرف', value: from),
              FamKvCell(label: 'به‌سوی', value: to),
              FamKvCell(label: 'ثبت', value: created ?? '—'),
              FamKvCell(label: 'تصمیم', value: decided ?? '—'),
              if (by.isNotEmpty) FamKvCell(label: 'ثبت‌کننده', value: by),
              if (decider.isNotEmpty)
                FamKvCell(label: 'تصمیم‌گیرنده', value: decider),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'یادداشت', value: note),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 📝 کارت «نظرسنجی‌ها / نظرات» — داده‌محور
// ============================================================

class SurveysHistoryCard extends StatelessWidget {
  const SurveysHistoryCard({super.key, required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final items = detail.surveys;
    final assessments = detail.assessments;
    final result = detail.result;
    final resultReport =
        result == null ? null : famFaOrNull(result.reportText);
    final totalCount = items.length + assessments.length;

    return FamilyDashCard(
      title: 'نظرسنجی‌ها و نظرات تخصصی',
      icon: Icons.rate_review_outlined,
      trailing: Text(
        NumberHelper.toPersian(totalCount),
        style: ts(13, FontWeight.w800, cBrand(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (items.isEmpty && assessments.isEmpty && resultReport == null)
            const FamilyEmptyHint(
              text: 'تا کنون نظرسنجی یا نظر تخصصی برای این زوج ثبت نشده است.',
              icon: Icons.chat_bubble_outline_rounded,
            ),
          for (int i = 0; i < assessments.length; i++)
            _AssessmentTile(
              assessment: assessments[i],
              isLast: i == assessments.length - 1 &&
                  items.isEmpty &&
                  resultReport == null,
            ),
          for (int i = 0; i < items.length; i++)
            _SurveyTile(
              survey: items[i],
              isLast: i == items.length - 1 && resultReport == null,
            ),
          if (result != null && resultReport != null) ...[
            if (items.isNotEmpty || assessments.isNotEmpty)
              const SizedBox(height: 4),
            FamRecordCard(
              isLast: true,
              leading: Text(
                'گزارش نهایی آشنایی',
                style: ts(13.5, FontWeight.w800, cNavy(context)),
              ),
              trailing: famFa(result.statusLabel).trim().isEmpty
                  ? null
                  : FamStepBadge(
                      label: famFa(result.statusLabel),
                      code: result.status,
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FamKvGrid(
                    children: [
                      FamKvCell(
                        label: 'تاریخ تصمیم',
                        value: famDateTime(result.decidedAt, empty: '—'),
                      ),
                      FamKvCell(
                        label: 'وضعیت',
                        value: famFa(result.statusLabel).trim().isEmpty
                            ? '—'
                            : famFa(result.statusLabel),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FamKvCell(label: 'متن گزارش', value: resultReport),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssessmentTile extends StatelessWidget {
  const _AssessmentTile({required this.assessment, required this.isLast});
  final MarriageAssessment assessment;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final who = assessment.personName.trim().isEmpty
        ? famSideLabel(assessment.caseSide)
        : assessment.personName.trim();
    final when = famDateTimeOrNull(assessment.createdAt);
    final by = (assessment.completedBy ?? '').trim();
    final kind = famFa(assessment.kindLabel).trim().isEmpty
        ? 'نظر تخصصی'
        : famFa(assessment.kindLabel).trim();
    final status = famFa(assessment.statusLabel).trim();
    final summary = famFaOrNull(assessment.summary);
    final note = famFaOrNull(assessment.note);
    final isCounselor = assessment.kind == 'counselor';

    return FamRecordCard(
      isLast: isLast,
      leading: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isCounselor ? cLPurple(context) : cLBlue(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isCounselor
                  ? Icons.psychology_alt_outlined
                  : Icons.handshake_outlined,
              size: 17,
              color: isCounselor ? cPurple(context) : cBlue(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(kind, style: ts(13.5, FontWeight.w800, cNavy(context))),
          ),
        ],
      ),
      trailing: status.isEmpty
          ? null
          : FamStepBadge(label: status, code: status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(label: 'فرد', value: who),
              FamKvCell(label: 'تاریخ', value: when ?? '—'),
              if (by.isNotEmpty) FamKvCell(label: 'ثبت‌کننده', value: by),
              FamKvCell(
                label: 'سمت',
                value: famSideLabel(assessment.caseSide),
              ),
            ],
          ),
          if (summary != null) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'جمع‌بندی', value: summary),
          ],
          if (note != null && note != summary) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'یادداشت', value: note),
          ],
        ],
      ),
    );
  }
}

class _SurveyTile extends StatelessWidget {
  const _SurveyTile({required this.survey, required this.isLast});
  final MarriageSurvey survey;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final bool accept = survey.decision == 'continue';
    final who = survey.personName.trim().isEmpty
        ? (survey.role == 'girl' ? 'عروس خانم' : 'آقا داماد')
        : survey.personName.trim();
    final when = famDateTimeOrNull(survey.createdAt);
    final decision = famFa(survey.decisionLabel).trim().isEmpty
        ? (accept ? 'تمایل به ادامه' : 'عدم تمایل')
        : famFa(survey.decisionLabel).trim();
    final note = famFaOrNull(survey.note);
    final decisionColors = famStepColors(survey.decision);

    return FamRecordCard(
      isLast: isLast,
      leading: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accept ? cLightGreen(context) : cErrorBg(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              accept ? Icons.thumb_up_alt_outlined : Icons.thumb_down_outlined,
              size: 17,
              color: accept ? cBrand(context) : cErrorText(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'نظرسنجی پس از آشنایی',
              style: ts(13.5, FontWeight.w800, cNavy(context)),
            ),
          ),
        ],
      ),
      trailing: FamilyChip(
        label: decision,
        bg: decisionColors.$1,
        fg: decisionColors.$2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(label: 'فرد', value: who),
              FamKvCell(label: 'تاریخ', value: when ?? '—'),
              FamKvCell(
                label: 'میانگین امتیاز',
                value: famScoreFa(survey.totalScore, max: survey.scoreMax),
                valueColor: cOrange(context),
              ),
              FamKvCell(label: 'تصمیم', value: decision),
            ],
          ),
          if (survey.answers.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'جزئیات امتیازها',
              style: ts(11.5, FontWeight.w600, cMuted(context)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in survey.answers)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: cLOrange(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cOrange(context).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      '${famFa(a.label)}: ${famScoreFa(a.score, max: a.scoreMax)}',
                      style: ts(11.5, FontWeight.w700, cOrange(context)),
                    ),
                  ),
              ],
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 8),
            FamKvCell(label: 'یادداشت', value: note),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 📊 کارت «خلاصهٔ فعالیت‌ها» — داده‌محور
// ============================================================

class FamilyStatsCard extends StatelessWidget {
  const FamilyStatsCard({super.key, required this.detail});
  final MarriageDetail detail;

  @override
  Widget build(BuildContext context) {
    final s = detail.stats;
    final metrics = <FamMetricTile>[
      FamMetricTile(
        label: 'مراحل مسیر',
        value: NumberHelper.toPersian(s.timelineSteps),
        icon: Icons.alt_route_rounded,
        bg: const Color(0xFFEAF2FF),
        fg: const Color(0xFF2563EB),
      ),
      FamMetricTile(
        label: 'جلسات',
        value: NumberHelper.toPersian(s.sessions),
        icon: Icons.groups_outlined,
        bg: const Color(0xFFE7F5F0),
        fg: const Color(0xFF0F9F7A),
      ),
      FamMetricTile(
        label: 'جلسات تکمیل‌شده',
        value: NumberHelper.toPersian(s.completedSessions),
        icon: Icons.task_alt_rounded,
        bg: const Color(0xFFD1FAE5),
        fg: const Color(0xFF059669),
      ),
      FamMetricTile(
        label: 'آشنایی حضوری',
        value: NumberHelper.toPersian(s.meetings),
        icon: Icons.event_available_outlined,
        bg: const Color(0xFFFFF3E2),
        fg: const Color(0xFFD97706),
      ),
      FamMetricTile(
        label: 'درخواست معرفی',
        value: NumberHelper.toPersian(s.introductions),
        icon: Icons.handshake_outlined,
        bg: const Color(0xFFF1EAFE),
        fg: const Color(0xFF7C3AED),
      ),
      FamMetricTile(
        label: 'نظرسنجی / ارزیابی',
        value: NumberHelper.toPersian(s.surveys + s.assessments),
        icon: Icons.rate_review_outlined,
        bg: const Color(0xFFFCE7F3),
        fg: const Color(0xFFDB2777),
      ),
    ];

    final wifeStep = famFa(
      detail.wifeCase?.currentStepLabel ?? '',
    ).trim();
    final husbandStep = famFa(
      detail.husbandCase?.currentStepLabel ?? '',
    ).trim();
    final status = famFa(detail.statusLabel).trim();

    return FamilyDashCard(
      title: 'خلاصهٔ پرونده',
      icon: Icons.dashboard_customize_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FamKvGrid(
            children: [
              FamKvCell(
                label: 'وضعیت ازدواج',
                value: status.isEmpty ? '—' : status,
                valueColor: famStatusColor(context, detail.status),
                valueWidget: status.isEmpty
                    ? null
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FamilyChip(
                          label: status,
                          bg: famStatusBg(context, detail.status),
                          fg: famStatusColor(context, detail.status),
                        ),
                      ),
              ),
              FamKvCell(
                label: 'تاریخ ازدواج',
                value: famDate(detail.marriedAt, empty: '—'),
              ),
              if (wifeStep.isNotEmpty)
                FamKvCell(
                  label: 'مرحلهٔ خانم',
                  value: wifeStep,
                  valueWidget: FamStepBadge(
                    label: wifeStep,
                    code: detail.wifeCase?.currentStep,
                  ),
                ),
              if (husbandStep.isNotEmpty)
                FamKvCell(
                  label: 'مرحلهٔ آقا',
                  value: husbandStep,
                  valueWidget: FamStepBadge(
                    label: husbandStep,
                    code: detail.husbandCase?.currentStep,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth < 280 ? 1 : 2;
              final rows = <Widget>[];
              for (var i = 0; i < metrics.length; i += cols) {
                final slice = metrics.sublist(
                  i,
                  i + cols > metrics.length ? metrics.length : i + cols,
                );
                rows.add(
                  Row(
                    children: [
                      for (var j = 0; j < cols; j++) ...[
                        if (j > 0) const SizedBox(width: 8),
                        Expanded(
                          child: j < slice.length
                              ? slice[j]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                );
                if (i + cols < metrics.length) {
                  rows.add(const SizedBox(height: 8));
                }
              }
              return Column(children: rows);
            },
          ),
        ],
      ),
    );
  }
}

// ---------- رنگ‌های خطا (متن/پس‌زمینه) برای چیپ رد ----------
Color cErrorText(BuildContext c) => c.error;
Color cErrorBg(BuildContext c) => c.errorContainer;

// ============================================================
// 🧩 بخش‌های تاریخچه (یکسان برای دسکتاپ و موبایل)
// ============================================================

/// ترتیبِ یکسانِ کارت‌های تاریخچه تا هر دو نسخه یک اطلاعات بدهند.
List<Widget> familyDashboardHistorySections(
  BuildContext context,
  MarriageDetail detail,
) => [
  WorkflowHistoryCard(detail: detail),
  const SizedBox(height: 16),
  SessionsHistoryCard(detail: detail),
  const SizedBox(height: 16),
  IntroductionsHistoryCard(detail: detail),
  const SizedBox(height: 16),
  SurveysHistoryCard(detail: detail),
];
