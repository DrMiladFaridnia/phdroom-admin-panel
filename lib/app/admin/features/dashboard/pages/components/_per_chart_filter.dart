// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_per_chart_filter.dart
//
// فیلتر اختصاصی هر نمودار — دو درراپ کوچک (منطقه، مرکز) که فقط روی widget
// خودش اثر داره. مقدار در DashboardProvider.setChartScope ذخیره می‌شه.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

class ChartFilterBar extends StatelessWidget {
  const ChartFilterBar({super.key, required this.widgetKey});

  final String widgetKey;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final model = provider.context;
    if (model == null) return const SizedBox.shrink();

    final filters = model.filters;
    final scope = provider.chartScope(widgetKey);
    final regions = filters.regions;
    final centers = provider.centerOptions;

    if (!filters.regionSelectable && !filters.centerSelectable) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (filters.regionSelectable && regions.isNotEmpty) ...[
          SizedBox(
            width: 130,
            child: FilterDropdownButton<int?>(
              value: scope.regionId,
              items: [
                const DropdownMenuItem(value: null, child: Text('همه موسسه‌ها')),
                for (final r in regions)
                  DropdownMenuItem(value: r.id, child: Text(r.name)),
              ],
              onChanged: (v) {
                if (v == null) {
                  provider.setChartScope(
                    widgetKey,
                    clearRegion: true,
                    clearCenter: true,
                  );
                } else {
                  provider.setChartScope(
                    widgetKey,
                    regionId: v,
                    clearCenter: true,
                  );
                }
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
        if (filters.centerSelectable && centers.isNotEmpty)
          SizedBox(
            width: 130,
            child: FilterDropdownButton<int?>(
              value: scope.centerId,
              items: [
                const DropdownMenuItem(value: null, child: Text('همه مراکز')),
                for (final c in centers)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) {
                if (v == null) {
                  provider.setChartScope(widgetKey, clearCenter: true);
                } else {
                  provider.setChartScope(widgetKey, centerId: v);
                }
              },
            ),
          ),
      ],
    );
  }
}
