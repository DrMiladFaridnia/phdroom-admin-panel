import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class FunnelStageData {
  const FunnelStageData({required this.label, required this.count});

  final String label;
  final int count;
}

class FunnelChart extends StatelessWidget {
  const FunnelChart({
    super.key,
    required this.stages,
    this.conversions = const [],
  });

  final List<FunnelStageData> stages;
  final List<int> conversions;

  @override
  Widget build(BuildContext context) {
    if (stages.isEmpty) return const SizedBox.shrink();
    var maxCount = 1;
    for (final stage in stages) {
      if (stage.count > maxCount) maxCount = stage.count;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                i - 1 < conversions.length
                    ? '${faNum(conversions[i - 1])}٪ تبدیل'
                    : '',
                textAlign: TextAlign.center,
                style: TabanTheme.ts(10, FontWeight.w600, TabanTheme.muted),
              ),
            ),
          _Stage(
            label: stages[i].label,
            count: stages[i].count,
            factor: (stages[i].count / maxCount).clamp(0.46, 1.0),
            color:
                Color.lerp(
                  TabanTheme.deep,
                  TabanTheme.mint,
                  stages.length == 1 ? 0 : i / (stages.length - 1),
                ) ??
                TabanTheme.primary,
          ),
        ],
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.label,
    required this.count,
    required this.factor,
    required this.color,
  });

  final String label;
  final int count;
  final double factor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      child: FractionallySizedBox(
        widthFactor: factor,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            '$label   ${faNum(count)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(13, FontWeight.w800, Colors.white),
          ),
        ),
      ),
    );
  }
}
