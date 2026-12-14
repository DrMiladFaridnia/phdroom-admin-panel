// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_quick_insights_card.dart
//
// کارت «جمع‌بندی سریع» — جملهٔ آماده با عدد و رنگ هشدار.
//
// قرارداد: عدد در `value` است، `detail` فقط متن بدون رقم (فارسی کار کلاینت)،
// و `tone` (`info`/`warning`) رنگ زمینه و لبه را تعیین می‌کند.
//
// هیچ مقدار ساختگی اینجا تولید نمی‌شود — هر قلم یا داده دارد یا کلاً حذف شده.

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart' show ResponsiveGridCol;

import 'package:smart_admin_app/app/core/helpers/responsive/responsive_value_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

/// یک سکشن افقی از کاشی‌های Insight بر پایهٔ `/api/v1/dashboard/insights/`.
class DashboardQuickInsights extends StatelessWidget {
  const DashboardQuickInsights({super.key, required this.items});

  final List<QuickInsightItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final padding = responsiveValue<double>(context, xs: 16, lg: 24) / 2.5;

    // دو فیلتر بالای همهٔ کارت‌ها — مرکز و منطقه؛ همان global_filters رجیستری.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(top: padding),
          child: Text(
            'جمع‌بندی سریع',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(top: padding / 2),
          child: Wrap(
            spacing: padding,
            runSpacing: padding,
            children: [
              for (final item in items)
                ResponsiveGridCol(
                  lg: width < 1000 ? 12 : 6,
                  md: width < 768 ? 12 : 6,
                  xs: 12,
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(padding),
                    child: GestureDetector(
                      onTap: null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _cardColorFor(item.tone, isDark),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _borderColorFor(item.tone),
                            width: 1.5,
                          ),
                        ),
                        padding: EdgeInsetsDirectional.all(padding / 1.5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.periodLabel,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: _labelColorFor(item.tone),
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _labelColorFor(item.tone).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.tone == 'warning' ? Icons.warning_rounded : Icons.info_rounded,
                                    size: 18,
                                    color: _labelColorFor(item.tone),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Text(
                                    NumberHelper.toPersian(item.value),
                                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: _numberColorFor(item.tone),
                                        ),
                                  ),
                                ),
                                if (item.valueKind == 'percent')
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '%',
                                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.detail.isNotEmpty ? item.detail : notRecorded,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                                  ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static Color _cardColorFor(String tone, bool isDark) => switch (tone) {
        'warning' => isDark ? const Color(0x1AFF6F00) : const Color(0xFFFDF2E8),
        _ => isDark ? const Color(0x1A1976D2) : const Color(0xFFEBF4FF),
      };

  static Color _labelColorFor(String tone) => switch (tone) {
        'warning' => const Color(0xFFFF6F00),
        _ => const Color(0xFF1976D2),
      };

  static Color _numberColorFor(String tone) => switch (tone) {
        'warning' => const Color(0xFFCC4A00),
        _ => const Color(0xFF1565C0),
      };

  static Color _borderColorFor(String tone) => switch (tone) {
        'warning' => const Color(0xFFFFB74D),
        _ => const Color(0xFF1976D2),
      };
}
