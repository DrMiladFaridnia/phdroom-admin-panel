// lib/app/pages/customer/applicants_browse_metrics.dart
//
// شاخص‌های مشترک کارت/ردیف متقاضی — همان اجزای کارت «لیست پرونده‌ها»
// (pages/matchmaking/views/case_files_list_view.dart) با ظاهر یکسان:
//  - آواتار: تصویر پروفایل (اگر بک‌اند فرستاده) وگرنه تصویر جنسیت
//  - حلقهٔ «شاخص سخت‌گیری» (۰..۱۰۰) — اندازهٔ ۷۲ عین جدول پرونده‌ها
//  - کاشی‌های رنگی «اولویت‌های مهم» (۷ بخش رجیستری سخت‌گیری) — ۴۰×۴۰
//    با برچسب و تولتیپ درصد اهمیت، دقیقاً مثل ستون اولویت جدول پرونده‌ها
// هیچ اطلاعات هویتی (نام/نام‌خانوادگی) در هیچ‌کدام از این اجزا نیست.

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

const String _kFont = 'Vazirmatn';
const _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(int value) {
  final buf = StringBuffer();
  for (final ch in value.toString().split('')) {
    final code = ch.codeUnitAt(0) - 0x30;
    buf.write((code >= 0 && code <= 9) ? _faDigits[code] : ch);
  }
  return buf.toString();
}

String _faNumDouble(double value) => _faNum(value.round());

// ============================================================
// 🎨 دسته‌های اولویت — همان ۷ گروه پنل پرونده‌ها
// ============================================================

class ApplicantPriorityCategory {
  const ApplicantPriorityCategory(
    this.key,
    this.label,
    this.icon, {
    required this.bg,
    required this.fg,
  });

  final String key;
  final String label;
  final IconData icon;
  final Color Function(BuildContext context) bg;
  final Color Function(BuildContext context) fg;
}

final List<ApplicantPriorityCategory> kApplicantPriorityCategories = [
  ApplicantPriorityCategory('faith', 'دین', IconsaxPlusLinear.moon,
      bg: (c) => c.accentContainer, fg: (c) => c.primary),
  ApplicantPriorityCategory('job', 'شغل', IconsaxPlusLinear.briefcase,
      bg: (c) => c.warningContainer, fg: (c) => c.warning),
  ApplicantPriorityCategory('education', 'تحصیلات', IconsaxPlusLinear.teacher,
      bg: (c) => c.infoContainer, fg: (c) => c.info),
  ApplicantPriorityCategory('income', 'درآمد', IconsaxPlusLinear.money_3,
      bg: (c) => c.successContainer, fg: (c) => c.success),
  ApplicantPriorityCategory('appearance', 'ظاهر', IconsaxPlusLinear.color_swatch,
      bg: (c) => c.errorContainer, fg: (c) => c.error),
  ApplicantPriorityCategory('family', 'خانواده', IconsaxPlusLinear.profile_2user,
      bg: (c) => c.waitingContainer, fg: (c) => c.waiting),
  ApplicantPriorityCategory('health', 'سلامت', IconsaxPlusLinear.health,
      bg: (c) => c.featContainer, fg: (c) => c.feat),
];

/// نگاشت کلیدهای بک‌اند (strictness_service.SECTION_FIELDS) → دسته.
List<ApplicantPriorityCategory> applicantPriorityCategoriesOf(ApplicantRow row) {
  final byKey = {for (final c in kApplicantPriorityCategories) c.key: c};
  return [
    for (final k in row.priorityCategories)
      if (byKey[k] != null) byKey[k]!,
  ];
}

/// رنگ مقدار بر اساس بازه — همان نردبان پنل پرونده‌ها.
Color applicantScoreColor(BuildContext context, double value) {
  if (value >= 75) return context.primary;
  if (value >= 60) return context.info;
  if (value >= 45) return context.warning;
  if (value >= 30) return context.waiting;
  return context.error;
}

// ============================================================
// 🖼 آواتار متقاضی — تصویر پروفایل یا تصویر جنسیت
// ============================================================

class ApplicantAvatar extends StatelessWidget {
  const ApplicantAvatar({super.key, required this.row, this.size = 60});

  final ApplicantRow row;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photoUrl = MediaUrl.resolve(row.photo);
    final bg = (row.isMale ? context.primary : context.error)
        .withValues(alpha: 0.12);
    final fg = row.isMale ? context.primary : context.error;
    final genderAsset = row.isMale
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';

    Widget iconFallback() => ColoredBox(
          color: bg,
          child: Icon(
            row.isMale ? Icons.male : Icons.female,
            size: size * 0.5,
            color: fg,
          ),
        );

    // Image.asset محلی — PNG شفاف روی پس‌زمینهٔ رنگی؛ سیاه دیده نمی‌شود
    Widget genderImage() => SmartImage.asset(
          genderAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => iconFallback(),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: context.outlineVariant, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: photoUrl != null
          ? CachedNetworkImage(
              imageUrl: photoUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              memCacheWidth:
                  (size * MediaQuery.devicePixelRatioOf(context)).round(),
              memCacheHeight:
                  (size * MediaQuery.devicePixelRatioOf(context)).round(),
              placeholder: (_, _) => genderImage(),
              errorWidget: (_, _, _) => genderImage(),
            )
          : genderImage(),
    );
  }
}

// ============================================================
// ⭕ حلقهٔ شاخص سخت‌گیری — کپی طرح _StrictnessRing پنل پرونده‌ها
// ============================================================

class ApplicantStrictnessRing extends StatelessWidget {
  const ApplicantStrictnessRing({
    super.key,
    required this.value,
    this.size = 56,
  });

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = applicantScoreColor(context, value);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: (value.clamp(0, 100)) / 100,
          color: color,
          emptyColor: context.outlineVariant,
          strokeWidth: 7 * size / 72,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _faNum(value.round()),
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 17 * size / 72,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                  height: 1,
                ),
              ),
              Text(
                'از ۱۰۰',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11 * size / 72,
                  fontWeight: FontWeight.w700,
                  color: context.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.emptyColor,
    this.strokeWidth = 7,
  });
  final double progress;
  final Color color;
  final Color emptyColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: offset, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = emptyColor;
    canvas.drawArc(rect, 0, 2 * math.pi, false, base);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

// ============================================================
// ⭕ حلقهٔ شاخص سخت‌گیری — همان اندازه و همان پرینتر جدول پرونده‌ها
// (سایز ۷۲؛ موبایل از نسخهٔ ۵۶ِ بالا استفاده می‌کند)
// ============================================================

class ApplicantStrictnessRingTable extends StatelessWidget {
  const ApplicantStrictnessRingTable({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    const size = 72.0;
    final color = applicantScoreColor(context, value);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: (value.clamp(0, 100)) / 100,
          color: color,
          emptyColor: context.outlineVariant,
          strokeWidth: 7,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _faNum(value.round()),
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                  height: 1,
                ),
              ),
              Text(
                'از ۱۰۰',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.outline,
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
// 🟦 کاشی‌های اولویت‌های مهم — کپی طرح _MobilePriorityTile
// ============================================================

class ApplicantPriorityTiles extends StatelessWidget {
  const ApplicantPriorityTiles({
    super.key,
    required this.categories,
    this.tileSize = 26,
    this.onEmptyLabel = '—',
  });

  final List<ApplicantPriorityCategory> categories;
  final double tileSize;
  final String onEmptyLabel;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Text(
        onEmptyLabel,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: context.outline,
        ),
      );
    }
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [
        for (final c in categories)
          Tooltip(
            message: c.label,
            child: Container(
              width: tileSize,
              height: tileSize,
              decoration: BoxDecoration(
                color: c.bg(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(c.icon, size: tileSize * 0.55, color: c.fg(context)),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// 🟦 ستون اولویت‌های جدول — کپی دقیق _PriorityListCell پنل پرونده‌ها:
// کاشی ۴۰×۴۰ + برچسب زیر آن + تولتیپ «بخش — اهمیت: X٪»
// ============================================================

class ApplicantPriorityListCell extends StatelessWidget {
  const ApplicantPriorityListCell({
    super.key,
    required this.categories,
    this.strictnessSections = const {},
  });

  final List<ApplicantPriorityCategory> categories;
  final Map<String, double> strictnessSections;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Text(
        '—',
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 13,
          color: context.outline,
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: categories
          .map(
            (it) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Tooltip(
                message:
                    '${it.label} — اهمیت: ${_faNumDouble(strictnessSections[it.key] ?? 0)}٪',
                waitDuration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                textStyle: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                decoration: BoxDecoration(
                  color: it.fg(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: it.bg(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        it.icon,
                        size: 18,
                        color: it.fg(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      it.label,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
