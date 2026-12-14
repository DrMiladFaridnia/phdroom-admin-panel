// lib/core/widgets/dialog/components/dialog_header.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class DialogHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final DialogType type;
  final IconData? icon;
  final bool showCloseButton;
  final VoidCallback? onClose;

  const DialogHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.type = DialogType.confirm,
    this.icon,
    this.showCloseButton = true,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ✅ رنگ اصلی از Primary
    final primaryColor = colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        // ✅ گرادیانت مانند CenterSelectionDialog
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, primaryColor.withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ✅ آیکون با پس‌زمینه سفید شفاف مانند CenterSelectionDialog
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon ?? type.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),

          // ✅ عنوان و زیرعنوان
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.8),
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ✅ دکمه بستن مانند CenterSelectionDialog
          if (showCloseButton)
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
