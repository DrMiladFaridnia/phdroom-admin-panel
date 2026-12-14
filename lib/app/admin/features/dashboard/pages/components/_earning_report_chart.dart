// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:fl_chart/fl_chart.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';

/// یک سری روی نمودار — برچسب، رنگ و مقدار به ازای هر برچسب محوری.
///
/// هیچ مقداری داخل این ویجت ساخته نمی‌شود: ورودی‌ها دقیقاً همان bucket های
/// /analytics/ اند (سری‌های اعلام‌شدهٔ سرور).
class ChartSeries {
  const ChartSeries({
    required this.label,
    required this.color,
    required this.values,
  });

  final String label;
  final Color color;
  final List<double> values;

  double get total => values.fold(0, (sum, v) => sum + v);
}

/// نمودار خطی/سطحی تمپلیت («گزارش درآمد») با دادهٔ واقعی.
///
/// آراستن عین تمپلیت است (انحنا، گرادیان زیر نمودار، خطوط‌چینی افقی،
/// tooltip با نقطهٔ رنگی)؛ فقط مقادیر ساختگی حذف شده‌اند.
///
/// سه پارامتر اختیاری پیش‌فرضِ همان تمپلیت را حفظ می‌کنند (خط منحنی، بی‌نقطه،
/// عدد ساده) تا «گزارش درآمد» دست‌نخورده بماند؛ کارت نرخ درصدی همان‌جا
/// `curved: false, showDots: true, percent: true` می‌گیرد — خط شکستهٔ
/// وصل‌کنندهٔ نقاط با محور درصدی.
class EarningReportChart extends StatelessWidget {
  const EarningReportChart({
    super.key,
    required this.labels,
    required this.series,
    this.curved = true,
    this.showDots = false,
    this.percent = false,
  });

  final List<String> labels;
  final List<ChartSeries> series;
  final bool curved;
  final bool showDots;
  final bool percent;

  static const int _maxTicks = 12;

  /// عدد با واحدِ همان معیار: درصد ⇒ «۴۰ ٪»، وگرنه همان عدد فارسی.
  String _value(double v) =>
      percent ? '${faNumber(v.round())} ٪' : faNumber(v.round());

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _mqSize = MediaQuery.sizeOf(context);
    if (labels.isEmpty || series.isEmpty) {
      return const SizedBox.shrink();
    }
    final _maxY = _axisMax(series, percent: percent);

    return Column(
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final item in series)
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '● ',
                      style: TextStyle(color: item.color),
                    ),
                    TextSpan(
                      text: '${item.label}: ',
                      style: TextStyle(
                        color: _isDark
                            ? _theme.colorScheme.onPrimaryContainer
                            : const Color(0xff667085),
                      ),
                    ),
                    TextSpan(
                      // جمع درصدها معنا ندارد؛ برای معیار درصدی میانگین
                      // ماه‌ها نشان داده می‌شود.
                      text: percent
                          ? _value(_average(item.values))
                          : faNumber(item.total.round()),
                      style: TextStyle(
                        color: _isDark
                            ? _theme.colorScheme.onPrimaryContainer
                            : const Color(0xff344054),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Flexible(
          child: LineChart(
            LineChartData(
              minX: 1,
              maxX: labels.length.toDouble(),
              minY: 0,
              maxY: _maxY,
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: _maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: _theme.colorScheme.outline,
                  dashArray: [10, 5],
                ),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                getTouchedSpotIndicator: (barData, spotIndexes) {
                  return spotIndexes
                      .map(
                        (item) => TouchedSpotIndicatorData(
                          const FlLine(color: Colors.transparent),
                          FlDotData(
                            getDotPainter: (p0, p1, p2, p3) {
                              return FlDotCirclePainter(
                                color: Colors.white,
                                strokeWidth: 2.5,
                                strokeColor: p2.color ?? Colors.transparent,
                              );
                            },
                          ),
                        ),
                      )
                      .toList();
                },
                touchTooltipData: LineTouchTooltipData(
                  maxContentWidth: 240,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((item) {
                      final _index = (item.x - 1).round();
                      final _label = _index >= 0 && _index < labels.length
                          ? labels[_index]
                          : '';
                      return LineTooltipItem(
                        "",
                        _theme.textTheme.bodySmall!,
                        textAlign: TextAlign.start,
                        children: [
                          TextSpan(
                            text: ' $_label\n',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),

                          /// نقطهٔ رنگی با TextSpan شبیه‌سازی می‌شود:
                          /// LineTooltipItem ویجت قبول نمی‌کند.
                          TextSpan(
                            text: '● ',
                            style: TextStyle(color: item.bar.color),
                          ),
                          TextSpan(
                            text: "${series[item.barIndex].label}: ",
                            style: TextStyle(
                              color: _isDark
                                  ? _theme.colorScheme.onPrimaryContainer
                                  : const Color(0xff667085),
                            ),
                          ),
                          TextSpan(
                            text: _value(item.y),
                            style: TextStyle(
                              color: _isDark
                                  ? _theme.colorScheme.onPrimaryContainer
                                  : const Color(0xff344054),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    }).toList();
                  },
                  tooltipBorderRadius: BorderRadius.circular(4),
                  getTooltipColor: (touchedSpot) {
                    return _isDark
                        ? _theme.colorScheme.tertiaryContainer
                        : Colors.white;
                  },
                ),
              ),
              lineBarsData: [
                for (final item in series)
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < item.values.length; i++)
                        FlSpot((i + 1).toDouble(), item.values[i]),
                    ],
                    isCurved: curved,
                    barWidth: 2,
                    // خط شکستهٔ نرخ: نقاط روی داده باشند تا هر ماه خوانده شود.
                    dotData: FlDotData(
                      show: showDots,
                      getDotPainter: (spot, percentOfLine, bar, index) =>
                          FlDotCirclePainter(
                            radius: 3.5,
                            color: bar.color ?? Colors.transparent,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          ),
                    ),
                    color: item.color,
                    belowBarData: BarAreaData(
                      show: series.length == 1,
                      applyCutOffY: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.8],
                        tileMode: TileMode.decal,
                        colors: [
                          item.color.withValues(alpha: 0.075),
                          Colors.white,
                        ],
                      ),
                    ),
                  ),
              ],
              titlesData: FlTitlesData(
                topTitles: _axisTitles(show: false),
                rightTitles: _axisTitles(show: false),
                leftTitles: _axisTitles(
                  reservedSize: percent ? 52 : 40,
                  interval: _maxY / 4,
                  getTitlesWidget: (value, titleMeta) {
                    if (value < 0) return const SizedBox.shrink();
                    return Text(
                      _value(value),
                      style: _theme.textTheme.bodyMedium?.copyWith(
                        color: _theme.colorScheme.onTertiary,
                      ),
                    );
                  },
                ),
                bottomTitles: _axisTitles(
                  interval: _tickInterval(labels.length),
                  reservedSize: 28,
                  getTitlesWidget: (value, titleMeta) {
                    final _index = value.round() - 1;
                    if (_index < 0 || _index >= labels.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 8,
                        end: 24,
                      ),
                      child: Transform.rotate(
                        angle: _mqSize.width < 480 ? (-45 * (3.1416 / 180)) : 0,
                        child: Text(
                          labels[_index],
                          style: _theme.textTheme.bodyMedium?.copyWith(
                            color: _theme.colorScheme.onTertiary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// سقف محور از خود داده، با کمی فاصلهٔ بالایی؛ صفرِ مطلق خط را می‌چسباند.
  /// معیار درصدی هرگز از ۱۰۰٪ بالاتر نمی‌رود و روی صفر هم محور بی‌سقف نمی‌شود.
  static double _axisMax(List<ChartSeries> series, {bool percent = false}) {
    var max = 0.0;
    for (final item in series) {
      for (final value in item.values) {
        if (value > max) max = value;
      }
    }
    if (percent) {
      return max <= 0 ? 100 : (max * 1.15).clamp(0.0, 100.0);
    }
    return max <= 0 ? 1 : max * 1.15;
  }

  /// میانگین همان سری — تنها جمعِ معنادار برای یک معیار درصدی.
  static double _average(List<double> values) {
    if (values.isEmpty) return 0;
    var sum = 0.0;
    for (final v in values) {
      sum += v;
    }
    return sum / values.length;
  }

  /// حداکثر _maxTicks برچسب محوری — سطل‌های ماهانهٔ پرتعداد شلوغ نمی‌شوند.
  static double _tickInterval(int count) {
    if (count <= 1) return 1;
    return (count / _maxTicks).ceilToDouble();
  }

  AxisTitles _axisTitles({
    bool show = true,
    Widget Function(double value, TitleMeta titleMeta)? getTitlesWidget,
    double reservedSize = 22,
    double? interval,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: show,
        getTitlesWidget: getTitlesWidget ?? _defaultTitle,
        reservedSize: reservedSize,
        interval: interval,
      ),
    );
  }

  Widget _defaultTitle(double value, TitleMeta meta) => const SizedBox.shrink();
}
