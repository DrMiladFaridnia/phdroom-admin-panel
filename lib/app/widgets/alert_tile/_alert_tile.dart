// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:responsive_grid/responsive_grid.dart';

/// سبک بصری آلرت
enum AcnooAlertVariant { solid, soft, outline }

/// آلرت مدرن و واکنش‌گرا — مناسب موبایل و دسکتاپ
///
/// سه کارخانهٔ نام‌دار برای سازگاری: [AcnooAlertTile.solid] /
/// [AcnooAlertTile.border] / [AcnooAlertTile.outline]
class AcnooAlertTile extends StatelessWidget {
  const AcnooAlertTile({
    super.key,
    required this.message,
    required this.color,
    this.title,
    this.icon,
    this.variant = AcnooAlertVariant.soft,
    this.onClose,
    this.action,
    this.dense = false,
  });

  final String message;
  final String? title;
  final Color color;
  final IconData? icon;
  final AcnooAlertVariant variant;
  final VoidCallback? onClose;
  final Widget? action;
  final bool dense;

  // ── Named factories (API سازگار با نسخهٔ قبل) ──────────────────────────

  AcnooAlertTile.solid(
    String alertText, {
    Key? key,
    IconData? icon,
    IconAlignment iconAlignment = IconAlignment.start,
    Color? backgroundColor,
    Color? foregroundColor,
    VoidCallback? onClose,
    String? title,
    Widget? action,
  }) : this(
          key: key,
          message: alertText,
          title: title,
          color: backgroundColor ?? const Color(0xFF1A95BD),
          icon: icon,
          variant: AcnooAlertVariant.solid,
          onClose: onClose,
          action: action,
        );

  AcnooAlertTile.border(
    String alertText, {
    Key? key,
    IconData? icon,
    IconAlignment iconAlignment = IconAlignment.start,
    Color? backgroundColor,
    Color? foregroundColor,
    VoidCallback? onClose,
    String? title,
    Widget? action,
  }) : this(
          key: key,
          message: alertText,
          title: title,
          color: backgroundColor ?? const Color(0xFF1A95BD),
          icon: icon,
          variant: AcnooAlertVariant.soft,
          onClose: onClose,
          action: action,
        );

  AcnooAlertTile.outline(
    String alertText, {
    Key? key,
    IconData? icon,
    IconAlignment iconAlignment = IconAlignment.start,
    Color? backgroundColor,
    Color? foregroundColor,
    VoidCallback? onClose,
    String? title,
    Widget? action,
  }) : this(
          key: key,
          message: alertText,
          title: title,
          color: backgroundColor ?? const Color(0xFF1A95BD),
          icon: icon,
          variant: AcnooAlertVariant.outline,
          onClose: onClose,
          action: action,
        );

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSolid = variant == AcnooAlertVariant.solid;
    final isOutline = variant == AcnooAlertVariant.outline;
    final resolvedIcon = icon ?? _inferIcon(color);

    final padH = responsiveValue<double>(
      context,
      xs: 12,
      sm: 14,
      md: 16,
      lg: dense ? 14 : 18,
    );
    final padV = responsiveValue<double>(
      context,
      xs: dense ? 10 : 12,
      sm: dense ? 11 : 13,
      md: dense ? 12 : 14,
      lg: dense ? 12 : 16,
    );
    final iconBox = responsiveValue<double>(
      context,
      xs: dense ? 32 : 36,
      sm: dense ? 34 : 38,
      md: 40,
      lg: dense ? 38 : 44,
    );
    final iconSize = responsiveValue<double>(
      context,
      xs: dense ? 16 : 18,
      sm: 18,
      md: 19,
      lg: dense ? 18 : 20,
    );
    final titleSize = responsiveValue<double>(
      context,
      xs: 13,
      sm: 13.5,
      md: 14,
      lg: 14.5,
    );
    final bodySize = responsiveValue<double>(
      context,
      xs: 12,
      sm: 12.5,
      md: 13,
      lg: 13.5,
    );

    final fg = isSolid ? Colors.white : color;
    final mutedFg = isSolid
        ? Colors.white.withValues(alpha: 0.88)
        : theme.colorScheme.onSurface.withValues(alpha: 0.72);

    final decoration = _buildDecoration(isSolid: isSolid, isOutline: isOutline);

    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: decoration,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: Stack(
            children: [
              // هالهٔ تزئینی گوشه
              PositionedDirectional(
                end: -28,
                top: -36,
                child: IgnorePointer(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          (isSolid ? Colors.white : color)
                              .withValues(alpha: isSolid ? 0.16 : 0.10),
                          (isSolid ? Colors.white : color)
                              .withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // نوار تاکیدی شروع (soft / outline)
              if (!isSolid)
                PositionedDirectional(
                  start: 0,
                  top: 10,
                  bottom: 10,
                  child: Container(
                    width: 3.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          color.withValues(alpha: 0.35),
                          color,
                          color.withValues(alpha: 0.35),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.35),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  padH + (isSolid ? 0 : 6),
                  padV,
                  padH - 2,
                  padV,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // آیکن پاد
                    _IconPod(
                      size: iconBox,
                      iconSize: iconSize,
                      icon: resolvedIcon,
                      color: color,
                      solid: isSolid,
                    ),
                    SizedBox(width: padH * 0.7),
                    // متن
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(top: 1),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (title != null && title!.trim().isNotEmpty) ...[
                              Text(
                                title!,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                  letterSpacing: -0.1,
                                  color: fg,
                                ),
                              ),
                              const SizedBox(height: 3),
                            ],
                            Text(
                              message,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: title == null ? titleSize : bodySize,
                                fontWeight: title == null
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                height: 1.45,
                                color: title == null ? fg : mutedFg,
                              ),
                            ),
                            if (action != null) ...[
                              const SizedBox(height: 10),
                              action!,
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (onClose != null) ...[
                      const SizedBox(width: 4),
                      _CloseButton(
                        onPressed: onClose!,
                        color: isSolid
                            ? Colors.white.withValues(alpha: 0.92)
                            : color.withValues(alpha: 0.75),
                        hoverFill: isSolid
                            ? Colors.white.withValues(alpha: 0.16)
                            : color.withValues(alpha: 0.10),
                        size: iconSize + 2,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const double _radius = 14;

  BoxDecoration _buildDecoration({
    required bool isSolid,
    required bool isOutline,
  }) {
    if (isSolid) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            Color.lerp(color, Colors.black, 0.06)!,
            color,
            Color.lerp(color, Colors.white, 0.12)!,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      );
    }

    if (isOutline) {
      return BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }

    // soft (ex-border)
    return BoxDecoration(
      borderRadius: BorderRadius.circular(_radius),
      gradient: LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [
          color.withValues(alpha: 0.14),
          color.withValues(alpha: 0.06),
          color.withValues(alpha: 0.03),
        ],
      ),
      border: Border.all(
        color: color.withValues(alpha: 0.18),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.07),
          blurRadius: 14,
          offset: const Offset(0, 5),
          spreadRadius: -2,
        ),
      ],
    );
  }

  static IconData _inferIcon(Color c) {
    final v = c.toARGB32();
    // تطبیق تقریبی با پالت وضعیت
    if (_near(v, 0xFF00B243) || _near(v, 0xFF18A879)) {
      return Icons.check_circle_rounded;
    }
    if (_near(v, 0xFFFD7F0B) || _near(v, 0xFFF5A623)) {
      return Icons.warning_amber_rounded;
    }
    if (_near(v, 0xFFE40F0F) || _near(v, 0xFFF0445E)) {
      return Icons.error_rounded;
    }
    if (_near(v, 0xFF1D4ED8) || _near(v, 0xFF1769E0)) {
      return Icons.info_rounded;
    }
    if (_near(v, 0xFF1A95BD) || _near(v, 0xFF1DA5D2)) {
      return Icons.notifications_active_rounded;
    }
    return Icons.campaign_rounded;
  }

  static bool _near(int a, int b) {
    final ar = (a >> 16) & 0xFF, ag = (a >> 8) & 0xFF, ab = a & 0xFF;
    final br = (b >> 16) & 0xFF, bg = (b >> 8) & 0xFF, bb = b & 0xFF;
    final dr = ar - br, dg = ag - bg, db = ab - bb;
    return dr * dr + dg * dg + db * db < 900; // ≈ √900 ≈ 30
  }
}

// ── Icon pod ─────────────────────────────────────────────────────────────

class _IconPod extends StatelessWidget {
  const _IconPod({
    required this.size,
    required this.iconSize,
    required this.icon,
    required this.color,
    required this.solid,
  });

  final double size;
  final double iconSize;
  final IconData icon;
  final Color color;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: solid
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.10),
                ],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0.10),
                ],
              ),
        border: Border.all(
          color: solid
              ? Colors.white.withValues(alpha: 0.28)
              : color.withValues(alpha: 0.22),
        ),
        boxShadow: [
          if (!solid)
            BoxShadow(
              color: color.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: solid ? Colors.white : color,
      ),
    );
  }
}

// ── Close ────────────────────────────────────────────────────────────────

class _CloseButton extends StatefulWidget {
  const _CloseButton({
    required this.onPressed,
    required this.color,
    required this.hoverFill,
    required this.size,
  });

  final VoidCallback onPressed;
  final Color color;
  final Color hoverFill;
  final double size;

  @override
  State<_CloseButton> createState() => _CloseButtonState();
}

class _CloseButtonState extends State<_CloseButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: MaterialLocalizations.of(context).closeButtonTooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: widget.size + 14,
              height: widget.size + 14,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _hover ? widget.hoverFill : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.close_rounded,
                size: widget.size,
                color: widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// دکمهٔ اکشن فشرده برای داخل آلرت
class AcnooAlertAction extends StatelessWidget {
  const AcnooAlertAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.filled = false,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    if (filled) {
      return TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.white.withValues(alpha: 0.22),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
        child: Text(label),
      );
    }
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: c,
        backgroundColor: c.withValues(alpha: 0.10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
      child: Text(label),
    );
  }
}
