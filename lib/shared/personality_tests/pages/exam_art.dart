// lib/app/pages/customer/exam_art.dart
//
// تصویر آزمون با گرادینت پس‌زمینه - Counseling Dashboard Design

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';

/// تصویر آزمون + گرادینت پس‌زمینه (وقتی image لود نمی‌شه).
class ExamArt extends StatelessWidget {
  const ExamArt({
    super.key,
    required this.illustration,
    required this.gradient,
    this.badge,
    this.rounded = true,
  });

  final String illustration;
  final LinearGradient gradient;
  final Widget? badge;
  final bool rounded;

  /// فقط رسانهٔ سرور (`/media/…` یا http) درخواست شبکه می‌سازد؛ مسیر asset یا
  /// نام خام فایل نباید شبکه را درگیر کند (تست‌ها هیچ سروری ندارند).
  static String? imageUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    final isMedia =
        value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('/media/') ||
        value.startsWith('media/');
    return isMedia ? MediaUrl.resolve(value) : null;
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl(illustration);
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: rounded
            ? BorderRadius.circular(ExamSizes.artRadius)
            : null,
      ),
      clipBehavior: rounded ? Clip.antiAlias : Clip.none,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Positioned.fill تا تصویر واقعاً باکس را پر کند (Image بدون
          // اندازهٔ صریح فقط به intrinsic خودش می‌چسبد و داخل باکس خالی می‌ماند).
          Positioned.fill(
            child: url != null && url.isNotEmpty
                ? CachedNetImage(
                    url,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stack) =>
                        const _FallbackArt(),
                  )
                : const _FallbackArt(),
          ),
          if (badge != null)
            PositionedDirectional(
              top: ExamSizes.artBadgeTop,
              start: ExamSizes.artBadgeInset,
              child: badge!,
            ),
        ],
      ),
    );
  }
}

/// طرح جایگزین: دایره‌های نیمه‌شفاف روی همان گرادینت.
class _FallbackArt extends StatelessWidget {
  const _FallbackArt();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: -26,
          right: 62,
          child: _ArtBlob(size: 74, opacity: .28),
        ),
        Positioned(
          bottom: -34,
          left: 34,
          child: _ArtBlob(size: 96, opacity: .18),
        ),
        Positioned(top: 26, left: -18, child: _ArtBlob(size: 58, opacity: .22)),
      ],
    );
  }
}

class _ArtBlob extends StatelessWidget {
  const _ArtBlob({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

/// نشان وضعیت روی تصویر.
class ExamArtBadge extends StatelessWidget {
  const ExamArtBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: ExamSizes.artBadgeHeight,
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: ExamSizes.artBadgeMinWidth / 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(ExamSizes.artBadgeHeight / 2),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: ExamSizes.badgeIconSize, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: ExamSizes.badgeTextSize,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
