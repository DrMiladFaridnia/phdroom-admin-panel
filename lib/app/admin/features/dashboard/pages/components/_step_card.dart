// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/_step_card.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class StepCard extends StatelessWidget {
  final String title;
  final String value;
  final String imagePath;
  final Color color;
  final double progress; // 0.0 تا 1.0
  final bool isActive;

  const StepCard({
    super.key,
    required this.title,
    required this.value,
    required this.imagePath,
    required this.color,
    this.progress = 0.0,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDark ? color.withValues(alpha: 0.2) : color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: _theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _isDark ? Colors.white : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: _theme.textTheme.bodyLarge?.copyWith(
                      color: _isDark ? Colors.white : null,
                    ),
                  ),
                ],
              ),
              SmartImage.asset(
                imagePath,
                height: 48,
                width: 48,
                color: _isDark ? Colors.white : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // خط پیشرفت
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: _isDark
                  ? Colors.white.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.6),
              valueColor: AlwaysStoppedAnimation<Color>(
                isActive
                    ? AcnooAppColors.kPrimary500
                    : _isDark
                    ? Colors.white
                    : AcnooAppColors.kPrimary500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
