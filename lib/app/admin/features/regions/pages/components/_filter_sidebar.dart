// lib/app/pages/regions/components/_filter_sidebar.dart
// ساختار اصلی سایدبار موسسه‌ها — ظاهر براق‌شده

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class FilterSidebar extends StatelessWidget {
  const FilterSidebar({
    super.key,
    required this.regions,
    required this.selectedRegionId,
    required this.isLoading,
    this.onRegionSelected,
    this.onAddRegion,
    this.canAdd = false,
    this.onViewAllCenters,
    this.onCreateCenter,
  });

  final List<RegionModel> regions;
  final int selectedRegionId;
  final bool isLoading;
  final void Function(int? regionId)? onRegionSelected;
  final VoidCallback? onAddRegion;
  final bool canAdd;
  final VoidCallback? onViewAllCenters;
  final VoidCallback? onCreateCenter;

  static const List<IconData> _regionIcons = [
    Icons.apartment_rounded,
    Icons.domain_rounded,
    Icons.corporate_fare_rounded,
    Icons.account_balance_rounded,
    Icons.school_rounded,
    Icons.local_hospital_rounded,
    Icons.storefront_rounded,
    Icons.holiday_village_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AdminTokens.surface(context, radius: AdminTokens.radiusLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
            child: Row(
              children: [
                Text(
                  'مؤسسه‌های PhdRoom',
                  style: AdminText.ts(17, FontWeight.w800, context.onSurface),
                ),
                const Spacer(),
                if (canAdd)
                  IconButton(
                    onPressed: onAddRegion,
                    tooltip: 'ایجاد مؤسسه',
                    style: IconButton.styleFrom(
                      backgroundColor: context.primary.withValues(alpha: 0.1),
                      foregroundColor: context.primary,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 20),
                  ),
              ],
            ),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (regions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'مؤسسه‌ای یافت نشد',
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  13.5,
                  FontWeight.w500,
                  context.onSurfaceVariant,
                ),
              ),
            )
          else
            ...List.generate(regions.length, (index) {
              final region = regions[index];
              final selected = selectedRegionId == region.id;
              final accent = _hex(region.primaryColor) ?? context.primary;
              final icon = _regionIcons[index % _regionIcons.length];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                child: Material(
                  color: selected
                      ? context.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                    onTap: () => onRegionSelected?.call(region.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, size: 18, color: accent),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              region.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                13.5,
                                selected ? FontWeight.w800 : FontWeight.w600,
                                selected ? context.primary : context.onSurface,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: selected
                                ? context.primary
                                : context.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          if (!isLoading && regions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              child: Column(
                children: [
                  if (onViewAllCenters != null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onViewAllCenters,
                        icon: const Icon(Icons.grid_view_rounded, size: 18),
                        label: const Text('مشاهده همه مراکز'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.primary,
                          side: BorderSide(
                            color: context.primary.withValues(alpha: 0.45),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AdminTokens.radiusSm),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (onCreateCenter != null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onCreateCenter,
                        icon: const Icon(Icons.add_business_rounded, size: 18),
                        label: const Text('ایجاد مرکز جدید'),
                        style: FilledButton.styleFrom(
                          backgroundColor: context.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AdminTokens.radiusSm),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (canAdd)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onAddRegion,
                        icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                        label: const Text('ایجاد مؤسسه جدید'),
                        style: FilledButton.styleFrom(
                          backgroundColor: context.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AdminTokens.radiusSm),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color? _hex(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return null;
    }
  }
}
