import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/sparkline.dart';

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.deltaText,
    this.deltaGood = true,
    this.spark = const [],
    this.sparkColor,
    this.foot,
    this.accent,
  });

  final String label;
  final String value;
  final String? unit;
  final String? deltaText;
  final bool deltaGood;
  final List<num> spark;
  final Color? sparkColor;
  final String? foot;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accent ?? TabanTheme.primary;
    final deltaColor = deltaGood ? TabanTheme.primary : TabanTheme.red;
    return DashCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: value,
                          style: TabanTheme.ts(
                            22,
                            FontWeight.w800,
                            TabanTheme.text,
                            height: 1.1,
                          ),
                        ),
                        if (unit != null)
                          TextSpan(
                            text: ' $unit',
                            style: TabanTheme.ts(
                              11,
                              FontWeight.w600,
                              TabanTheme.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (deltaText != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: deltaColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    deltaText!,
                    style: TabanTheme.ts(11, FontWeight.w700, deltaColor),
                  ),
                ),
              ],
            ],
          ),
          if (spark.isNotEmpty) ...[
            const SizedBox(height: 8),
            Sparkline(values: spark, color: tone, height: 32),
          ],
          if (foot != null && foot!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              foot!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
            ),
          ],
        ],
      ),
    );
  }
}
