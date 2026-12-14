// lib/app/features/subscription/presentation/widgets/subscription_comparison_section.dart
//
// جدول «مقایسه امکانات پلن‌ها».
// سطرها = کلیدهای قابلیت واقعی موجود در آیتم‌های پلن‌ها (از /subscriptions/plans/)؛
// خانه‌ها = مقدار/نامحدود/ندارد. چیزی از خود UI ساخته نمی‌شود.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_primitives.dart';

/// عنوان فارسی کلید قابلیت — همان واژگان صفحه قبلی.
const Map<String, String> kFeatureTitles = {
  'matchmaking.smart_search': 'جستجوی هوشمند',
  'matchmaking.match_request': 'درخواست معرفی',
  'matchmaking.ai_compare': 'مقایسه AI',
};

const Map<String, String> kFeatureTitlesByLeaf = {
  'smart_search': 'جستجوی هوشمند',
  'match_request': 'درخواست معرفی',
  'ai_compare': 'مقایسه AI',
};

String featureTitle(String key) {
  final leaf = key.split('.').last;
  return kFeatureTitles[key] ?? kFeatureTitlesByLeaf[leaf] ?? leaf;
}

/// یک سطر مقایسه: برچسب + خانه به‌ازای هر پلن.
class _CompareRow {
  const _CompareRow(this.label, this.cells);
  final String label;
  final List<_CompareCell> cells;
}

class _CompareCell {
  const _CompareCell.none()
      : text = null,
        has = false;
  const _CompareCell.yes()
      : text = null,
        has = true;
  const _CompareCell.value(this.text)
      : has = true;

  final String? text;
  final bool has;
}

/// جدول مقایسه؛ در عرض کم با اسکرول افقی.
class SubscriptionComparisonSection extends StatelessWidget {
  const SubscriptionComparisonSection({super.key, required this.plans});

  final List<PlanModel> plans;

  /// هر کلید قابلیت که در هیچ پلنی نباشد → سطر نمی‌سازیم.
  List<_CompareRow> _rows() {
    final keys = <String>{};
    for (final p in plans) {
      for (final i in p.items) {
        if (i.itemType == 'FEATURE' && i.featureKey.isNotEmpty) keys.add(i.featureKey);
      }
    }
    final ordered = keys.toList()..sort();
    return [
      for (final key in ordered)
        _CompareRow(
          featureTitle(key),
          [
            for (final p in plans)
              () {
                final item =
                    p.items.where((i) => i.featureKey == key).firstOrNull;
                if (item == null) return const _CompareCell.none();
                if (item.isUnlimited) return const _CompareCell.value('نامحدود');
                if (item.valueBoolean == true) return const _CompareCell.yes();
                final v = (item.valueNumber ?? 0).toInt();
                if (v == 0) return const _CompareCell.none();
                return _CompareCell.value(NumberHelper.toPersian(v));
              }(),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    if (plans.isEmpty || rows.isEmpty) return const SizedBox.shrink();

    final accent = SubColors.accent(context);

    return SubCard(
      padding: const EdgeInsets.all(SubSizes.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مقایسه امکانات پلن‌ها', style: SubText.sectionTitle(context)),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ستون برچسب‌ها
                SizedBox(
                  width: SubSizes.minFeatureColumn,
                  child: Column(
                    children: [
                      SizedBox(
                        height: SubSizes.tableHeadingHeight,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('امکانات',
                              style: SubText.tableHeading(context)),
                        ),
                      ),
                      for (final r in rows)
                        SizedBox(
                          height: SubSizes.tableRow,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(r.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SubText.featureLabel(context)),
                          ),
                        ),
                    ],
                  ),
                ),
                // ستون هر پلن
                for (final (col, p) in plans.indexed)
                  SizedBox(
                    width: SubSizes.minPlanColumn,
                    child: Column(
                      children: [
                        SizedBox(
                          height: SubSizes.tableHeadingHeight,
                          child: Center(
                            child: Text(
                              p.title,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: SubText.tableHeaderCell(context),
                            ),
                          ),
                        ),
                        for (final r in rows)
                          SizedBox(
                            height: SubSizes.tableRow,
                            child: Center(
                              child: _CellView(
                                cell: r.cells[col],
                                accent: accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CellView extends StatelessWidget {
  const _CellView({required this.cell, required this.accent});

  final _CompareCell cell;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (!cell.has) {
      return Icon(Icons.close_rounded,
          size: 16, color: SubColors.muted(context));
    }
    if (cell.text == null) {
      return Icon(Icons.check_circle_outline_rounded, size: 18, color: accent);
    }
    return Text(
      cell.text!,
      style: subTs(12.5, FontWeight.w700, accent),
    );
  }
}
