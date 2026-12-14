import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class ProgressRow extends StatelessWidget {
  const ProgressRow({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.progress,
    this.color,
    this.caption,
  });

  final String label;
  final String valueLabel;
  final double progress;
  final Color? color;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? TabanTheme.primary;
    final t = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
                ),
              ),
              const SizedBox(width: 8),
              Text(valueLabel, style: TabanTheme.ts(12, FontWeight.w700, tone)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: t,
              minHeight: 6,
              color: tone,
              backgroundColor: TabanTheme.border,
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              style: TabanTheme.ts(10, FontWeight.w500, TabanTheme.muted),
            ),
          ],
        ],
      ),
    );
  }
}
