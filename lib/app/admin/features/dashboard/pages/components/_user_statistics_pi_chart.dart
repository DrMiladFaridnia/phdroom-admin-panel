// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:fl_chart/fl_chart.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';

/// دونات بدون نوشته روی برش — برچسب‌ها فقط در ستون راهنما کنار دایره.
class UserStatisticsPiChart extends StatefulWidget {
  const UserStatisticsPiChart({
    super.key,
    required this.data,
    this.centerValue = '',
    this.centerLabel = '',
    this.showLegend = true,
  });

  final List<PiChartData> data;
  final String centerValue;
  final String centerLabel;
  final bool showLegend;

  @override
  State<UserStatisticsPiChart> createState() => _UserStatisticsPiChartState();
}

class _UserStatisticsPiChartState extends State<UserStatisticsPiChart> {
  int touchedIndex = -1;

  List<PiChartData> get _list => widget.data;

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 280.0;
        // حلقهٔ ضخیم، وسط کارت؛ راهنما جمع‌وجور زیر دایره (نه ردیف کشیده).
        final pieSize = (maxH * 0.68).clamp(150.0, 240.0);
        final ring = pieSize * 0.28;

        final pie = SizedBox.square(
          dimension: pieSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: pieSize * 0.36,
                  startDegreeOffset: -90,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      final valid = event.isInterestedForInteractions &&
                          response?.touchedSection != null;
                      final idx = valid
                          ? response!.touchedSection!.touchedSectionIndex
                          : -1;
                      if (idx != touchedIndex) {
                        setState(() => touchedIndex = idx);
                      }
                    },
                  ),
                  sections: [
                    for (var i = 0; i < _list.length; i++)
                      PieChartSectionData(
                        value: _list[i].value,
                        color: Color.lerp(
                              _list[i].color,
                              Colors.white,
                              i == touchedIndex ? 0.08 : 0.0,
                            ) ??
                            _list[i].color,
                        title: '',
                        showTitle: false,
                        radius: ring * (i == touchedIndex ? 1.12 : 1.0),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 2.4,
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.centerValue.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.centerValue,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          pieSize < 160 ? 15 : 20,
                          FontWeight.w800,
                          context.onSurface,
                        ),
                      ),
                      if (widget.centerLabel.isNotEmpty)
                        Text(
                          widget.centerLabel,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            11,
                            FontWeight.w600,
                            context.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );

        final legend = Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _list.length; i++)
              InkWell(
                onTap: () => setState(() => touchedIndex = i),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _list[i].color.withValues(
                      alpha: i == touchedIndex ? 0.18 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _list[i].color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_list[i].label} ${faNumber(_list[i].value)}',
                        style: AdminText.ts(
                          12,
                          FontWeight.w700,
                          AdminTokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );

        if (!widget.showLegend) {
          return Center(child: pie);
        }
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            pie,
            const SizedBox(height: 14),
            legend,
          ],
        );
      },
    );
  }
}

class Indicator extends StatelessWidget {
  final Color color;
  final String text;

  const Indicator({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class PiChartData {
  final Color color;
  final String label;
  final double value;
  final String? sliceTitle;

  const PiChartData({
    required this.color,
    required this.label,
    required this.value,
    this.sliceTitle,
  });
}
