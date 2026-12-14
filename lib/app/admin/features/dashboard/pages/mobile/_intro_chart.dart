// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_intro_chart.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';

/// کارت «نمودار معرفی‌ها» — Toggle هفته/ماه/سال + Line Chart سبز
class MobileIntroductionsChart extends StatefulWidget {
  const MobileIntroductionsChart({super.key});

  @override
  State<MobileIntroductionsChart> createState() =>
      _MobileIntroductionsChartState();
}

class _MobileIntroductionsChartState extends State<MobileIntroductionsChart> {
  int _period = 1; // 0=هفته 1=ماه 2=سال

  static const List<String> _labels = [
    '۱ اردیبهشت',
    '۸ اردیبهشت',
    '۱۵ اردیبهشت',
    '۲۲ اردیبهشت',
    '۲۹ اردیبهشت',
  ];
  static const List<double> _values = [4, 6, 5, 8, 11];

  @override
  Widget build(BuildContext context) {
    return MobileAdvisorCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                IconsaxPlusLinear.chart_2,
                size: 16,
                color: MobileAdvisorColors.textPrimary(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'نمودار معرفی‌ها',
                  style: MobileAdvisorTextStyles.bodyStrong(context, 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: _PeriodToggle(
              options: const ['هفته', 'ماه', 'سال'],
              index: _period,
              onChanged: (i) => setState(() => _period = i),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LineChart(
              _chartData(context),
              duration: const Duration(milliseconds: 300),
            ),
          ),
        ],
      ),
    );
  }

  LineChartData _chartData(BuildContext context) {
    return LineChartData(
      minX: 0,
      maxX: (_labels.length - 1).toDouble(),
      minY: 0,
      maxY: 12,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 3,
        getDrawingHorizontalLine: (v) => FlLine(
          color: MobileAdvisorColors.border(context),
          strokeWidth: 1,
          dashArray: [3, 3],
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > _labels.length - 1) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  MobileAdvisorTextStyles.fa(_labels[value.toInt()]),
                  style: TextStyle(
                    fontFamily: MobileAdvisorTextStyles.fontFamily,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w400,
                    color: MobileAdvisorColors.textSecondary(context),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => MobileAdvisorColors.textPrimary(context),
          tooltipBorderRadius: BorderRadius.circular(6),
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          getTooltipItems: (spots) => spots
              .map(
                (s) => LineTooltipItem(
                  MobileAdvisorTextStyles.fa(s.y.toInt()),
                  const TextStyle(
                    fontFamily: MobileAdvisorTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              )
              .toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < _values.length; i++)
              FlSpot(i.toDouble(), _values[i]),
          ],
          isCurved: true,
          curveSmoothness: 0.3,
          color: MobileAdvisorColors.green(context),
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) {
              final isLast = index == _values.length - 1;
              return FlDotCirclePainter(
                radius: isLast ? 4 : 2.5,
                color: context.cardBackground,
                strokeWidth: isLast ? 2.5 : 1.5,
                strokeColor: MobileAdvisorColors.green(context),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Toggle کوچک هفته | ماه | سال
class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({
    required this.options,
    required this.index,
    required this.onChanged,
  });

  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: MobileAdvisorColors.soft(
          context,
          MobileAdvisorColors.textPrimary(context),
          alpha: 0.04,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: i == index
                        ? MobileAdvisorColors.soft(
                            context,
                            MobileAdvisorColors.blue(context),
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    options[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: MobileAdvisorTextStyles.fontFamily,
                      fontSize: 10.5,
                      fontWeight: i == index
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: i == index
                          ? MobileAdvisorColors.blue(context)
                          : MobileAdvisorColors.textSecondary(context),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
