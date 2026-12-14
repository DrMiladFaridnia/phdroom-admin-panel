// lib/app/pages/system/components/delivery_category_chart.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class DeliveryCategoryChart extends StatefulWidget {
  const DeliveryCategoryChart({super.key});

  @override
  State<DeliveryCategoryChart> createState() => _DeliveryCategoryChartState();
}

class _DeliveryCategoryChartState extends State<DeliveryCategoryChart>
    with TickerProviderStateMixin {
  int selectedIndex = 0;

  final Map<String, String> vehiclesInfo = {
    'دوچرخه': 'assets/images/widget_images/delivery_dashboard_icons/bike.svg',
    'بایسکل':
        'assets/images/widget_images/delivery_dashboard_icons/bicycle.svg',
    'ماشین': 'assets/images/widget_images/delivery_dashboard_icons/car.svg',
  };

  final Map<int, List<FlSpot>> lineChartData = {
    0: [
      FlSpot(1, 20000),
      FlSpot(2, 60000),
      FlSpot(3, 30000),
      FlSpot(4, 35000),
      FlSpot(5, 20000),
      FlSpot(6, 30000),
      FlSpot(7, 20500),
      FlSpot(8, 62000),
      FlSpot(9, 32000),
      FlSpot(10, 35000),
      FlSpot(11, 20000),
      FlSpot(12, 0),
    ],
    1: [
      FlSpot(1, 15000),
      FlSpot(2, 55000),
      FlSpot(3, 25000),
      FlSpot(4, 30000),
      FlSpot(5, 18000),
      FlSpot(6, 27000),
      FlSpot(7, 19000),
      FlSpot(8, 60000),
      FlSpot(9, 30000),
      FlSpot(10, 34000),
      FlSpot(11, 18000),
      FlSpot(12, 0),
    ],
    2: [
      FlSpot(1, 10000),
      FlSpot(2, 50000),
      FlSpot(3, 20000),
      FlSpot(4, 28000),
      FlSpot(5, 15000),
      FlSpot(6, 25000),
      FlSpot(7, 18000),
      FlSpot(8, 58000),
      FlSpot(9, 29000),
      FlSpot(10, 32000),
      FlSpot(11, 16000),
      FlSpot(12, 0),
    ],
  };

  late final TabController _tabController;

  @override
  void initState() {
    _tabController = TabController(length: vehiclesInfo.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        selectedIndex = _tabController.index;
      });
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _mqSize = MediaQuery.sizeOf(context);

    final _titles = {
      1: 'فروردین',
      2: 'اردیبهشت',
      3: 'خرداد',
      4: 'تیر',
      5: 'مرداد',
      6: 'شهریور',
      7: 'مهر',
      8: 'آبان',
      9: 'آذر',
      10: 'دی',
      11: 'بهمن',
      12: 'اسفند',
    };

    return LayoutBuilder(
      builder: (_, constraints) {
        final _size = constraints.biggest;
        return Column(
          children: [
            TabBar(
              controller: _tabController,
              dividerColor: Colors.transparent,
              tabAlignment: TabAlignment.center,
              isScrollable: true,
              indicatorColor: _theme.colorScheme.primary,
              tabs: vehiclesInfo.entries.map((entry) {
                final index = vehiclesInfo.keys.toList().indexOf(entry.key);
                final isSelected = selectedIndex == index;
                return Tab(
                  icon: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          child: SvgPicture.asset(
                            entry.value,
                            colorFilter: ColorFilter.mode(
                              isSelected
                                  ? _theme.colorScheme.primary
                                  : _theme.colorScheme.onTertiary,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                        TextSpan(
                          text: " ${entry.key}",
                          style: _theme.textTheme.titleSmall?.copyWith(
                            color: isSelected
                                ? _theme.colorScheme.primary
                                : _theme.colorScheme.onTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'مجموع '),
                  TextSpan(
                    text: "۲,۴۵۰ ",
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const TextSpan(text: 'تحویل'),
                ],
              ),
              style: _theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Flexible(
              child: LineChart(
                LineChartData(
                  minX: 1,
                  maxX: 12,
                  minY: 0,
                  maxY: 80100,
                  gridData: FlGridData(
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: _theme.colorScheme.outline,
                      dashArray: [10, 5],
                    ),
                    getDrawingVerticalLine: (value) {
                      if (value / value.toInt() != 1) {
                        return FlLine(color: Colors.transparent);
                      }
                      return FlLine(
                        strokeWidth: (_size.width / 12) * 0.40,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.3, 0.7],
                          colors: [
                            _theme.colorScheme.outline.withOpacity(0.12),
                            if (value.toInt() - 1 == selectedIndex)
                              _theme.colorScheme.primary.withOpacity(0.2)
                            else
                              _theme.colorScheme.outline.withOpacity(0.2),
                          ],
                        ),
                      );
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    getTouchedSpotIndicator: (barData, spotIndexes) {
                      return spotIndexes.map((item) {
                        selectedIndex = item;
                        return TouchedSpotIndicatorData(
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
                        );
                      }).toList();
                    },
                    touchTooltipData: LineTouchTooltipData(
                      maxContentWidth: 240,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((item) {
                          final _value = NumberFormat.compactCurrency(
                            decimalDigits: 4,
                            symbol: '',
                            locale: 'en_US',
                          ).format(item.bar.spots[item.spotIndex].y);

                          return LineTooltipItem(
                            "",
                            _theme.textTheme.bodySmall!,
                            textAlign: TextAlign.start,
                            children: [
                              TextSpan(
                                text: ' ${_titles[item.spotIndex + 1]} ۱۴۰۴\n',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              TextSpan(
                                text: '● ',
                                style: TextStyle(color: item.bar.color),
                              ),
                              TextSpan(
                                text: "تحویل:",
                                style: TextStyle(
                                  color: _isDark
                                      ? _theme.colorScheme.onPrimaryContainer
                                      : const Color(0xff667085),
                                ),
                              ),
                              TextSpan(
                                text: " $_value",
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
                    LineChartBarData(
                      shadow: Shadow(
                        color: _isDark
                            ? const Color(0xff1C1C1E).withOpacity(0.8)
                            : _theme.colorScheme.onPrimaryContainer.withOpacity(
                                0.2,
                              ),
                        offset: const Offset(0, 30),
                        blurRadius: 8,
                      ),
                      spots: lineChartData[selectedIndex] ?? [],
                      isCurved: true,
                      barWidth: 6,
                      dotData: const FlDotData(show: false),
                      color: _theme.colorScheme.primary,
                    ),
                  ],
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: 20000,
                        getTitlesWidget: (value, titleMeta) {
                          const titlesMap = {
                            0: '۰',
                            20000: '۲۰k',
                            40000: '۴۰k',
                            60000: '۶۰k',
                            80000: '۸۰k',
                          };
                          return Text(
                            titlesMap[value.toInt()] ?? '',
                            style: _theme.textTheme.bodyMedium?.copyWith(
                              color: _theme.colorScheme.onTertiary,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 28,
                        getTitlesWidget: (value, titleMeta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Transform.rotate(
                              angle: _mqSize.width < 480
                                  ? (-45 * (3.1416 / 180))
                                  : 0,
                              child: Text(
                                _titles[value.toInt()] ?? '',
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
            ),
          ],
        );
      },
    );
  }
}
