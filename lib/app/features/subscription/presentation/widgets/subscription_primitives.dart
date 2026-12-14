// lib/app/features/subscription/presentation/widgets/subscription_primitives.dart
//
// اجزای نمایشی مشترک صفحه «اشتراک من» — رنگ‌ها از تم Acnoo گرفته می‌شوند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';

/// رنگ هر پلن؛ فقط لایه‌ی نمایش، جدا از داده بک‌اند.
class PlanStyle {
  const PlanStyle(this._context);
  final BuildContext _context;

  Color get diamond => SubColors.info(_context);
  Color get gold => SubColors.warning(_context);
  Color get basic => SubColors.accent(_context);

  Color get diamondTint => SubColors.info(_context).withValues(alpha: .10);
  Color get goldTint => SubColors.warning(_context).withValues(alpha: .10);
  Color get basicTint => SubColors.accent(_context).withValues(alpha: .10);
}

/// کارت با گوشه گرد و پس‌زمینه یکدست یا گرادیانی.
class SubCard extends StatelessWidget {
  const SubCard({
    super.key,
    required this.child,
    this.padding,
    this.height,
    this.radius = SubSizes.cardRadius,
    this.color,
    this.gradient,
    this.border,
    this.clip = false,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final BoxBorder? border;
  final bool clip;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final radiusV = BorderRadius.circular(radius);
    final decorated = Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? SubColors.card(context)) : null,
        gradient: gradient,
        border: border ?? Border.all(color: SubColors.divider(context)),
        borderRadius: radiusV,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: SubColors.cardShadow(context),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );
    if (!clip) return decorated;
    return ClipRRect(borderRadius: radiusV, child: decorated);
  }
}

/// حباب رنگی آیکون (دایره یا مربع گرد).
class SubIconBubble extends StatelessWidget {
  const SubIconBubble({
    super.key,
    required this.icon,
    required this.size,
    required this.color,
    required this.background,
    this.circle = true,
  });

  final IconData icon;
  final double size;
  final Color color;
  final Color background;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(SubSizes.chipRadius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * .5, color: color),
    );
  }
}

/// برچسب کوچک (پیل) با حاشیه یا پس‌زمینه رنگی.
class SubPill extends StatelessWidget {
  const SubPill({
    super.key,
    required this.label,
    required this.color,
    this.filled = false,
    this.height = SubSizes.pillHeight,
  });

  final String label;
  final Color color;
  final bool filled;
  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(SubSizes.chipRadius),
        border: Border.all(color: color.withValues(alpha: filled ? 1 : .55)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Center(
            child: Text(
              label,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: subTs(
                11,
                FontWeight.w700,
                filled ? Colors.white : color,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// مدال گرد با حلقه رنگی برای آیکون تاج.
class SubMedallion extends StatelessWidget {
  const SubMedallion({
    super.key,
    required this.size,
    required this.icon,
    required this.iconColor,
  });

  final double size;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final ring = SubColors.warning(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ring.withValues(alpha: .18),
            ring.withValues(alpha: .34),
          ],
        ),
        border: Border.all(color: ring.withValues(alpha: .55), width: size * .045),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * .46, color: iconColor),
    );
  }
}

/// دکمه اصلی با رنگ تم.
class SubGradientButton extends StatelessWidget {
  const SubGradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.height,
    required this.onPressed,
    this.enabled = true,
  });

  final String label;
  final IconData? icon;
  final double height;
  final VoidCallback? onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(SubSizes.buttonRadius);
    final accent = SubColors.accent(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent,
            Color.alphaBlend(accent.withValues(alpha: .25), Colors.black),
          ],
        ),
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: Colors.white),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subTs(13.5, FontWeight.w700, Colors.white),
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

/// نوار پیشرفت دوره.
class SubProgressBar extends StatelessWidget {
  const SubProgressBar({super.key, required this.value, this.height = 8});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final accent = SubColors.accent(context);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final filled =
              (constraints.maxWidth * value.clamp(0, 1)).round().toDouble();
          return Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: filled,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      accent,
                      Color.alphaBlend(accent.withValues(alpha: .3), Colors.black),
                    ]),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
