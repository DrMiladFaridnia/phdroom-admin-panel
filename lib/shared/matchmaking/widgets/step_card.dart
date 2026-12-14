// lib/app/widgets/matchmaking/common/step_card.dart
//
// کارت مراحل ویزارد — با شماره فارسی و نوار پیشرفت
// (خودش عدد فارسی را مستقیم نمایش می‌دهد؛ برخلاف OverviewTileWidget که دوباره انگلیسی می‌کرد)

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/helper_functions.dart';

class StepCard extends StatelessWidget {
  final String title;
  final num value;
  final Widget? icon;
  final Color color;
  final Color? iconColor;
  final double progress;
  final bool isActive;
  final bool isCompleted;
  final VoidCallback? onTap;

  const StepCard({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    required this.color,
    this.iconColor,
    this.progress = 0.0,
    this.isActive = false,
    this.isCompleted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    // شماره فارسی
    final _persianValue = convertToPersianNumber(value.toString());

    // رنگ خط پیشرفت
    Color _progressColor;
    if (isCompleted) {
      _progressColor = AcnooAppColors.kSuccess;
    } else if (isActive) {
      _progressColor = color.withOpacity(0.5);
    } else {
      _progressColor = _isDark
          ? Colors.white.withOpacity(0.2)
          : AcnooAppColors.kNeutral300;
    }

    // آیکون با رنگ مشخص
    Widget _finalIcon = icon ?? const SizedBox.shrink();
    final _icon = icon;
    final iconData = _icon is Icon ? _icon.icon : null;
    if (iconData != null && iconColor != null) {
      _finalIcon = Icon(
        iconData,
        size: 32,
        color: iconColor,
        weight: 700,
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: _isDark ? 0.2 : 1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                // آیکون
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: _finalIcon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _persianValue,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: _isDark ? Colors.white : AcnooAppColors.kNeutral900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _isDark
                              ? Colors.white.withOpacity(0.7)
                              : _theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: _isDark
                  ? Colors.white.withOpacity(0.1)
                  : AcnooAppColors.kNeutral200,
              valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
            ),
          ),
        ],
      ),
    );
  }
}