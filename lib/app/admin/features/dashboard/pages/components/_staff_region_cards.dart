// کارت‌های موسسه/منطقه زیر KPI — فقط در «مدیریت کل».
// ظاهر نزدیک به کارت KPI است ولی کمی متفاوت: آیکن توخالی + دکمه ورود.
// کلیک = همان مسیر تغییر مرکز هدر.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_fill_grid.dart';


class StaffRegionCards extends StatefulWidget {
  const StaffRegionCards({super.key});

  @override
  State<StaffRegionCards> createState() => _StaffRegionCardsState();
}

class _StaffRegionCardsState extends State<StaffRegionCards> {
  int? _busyId;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final model = dashboard.context;
    if (model == null) return const SizedBox.shrink();
    if (model.scopeMode != 'global') return const SizedBox.shrink();

    final regions = model.filters.regions;
    if (regions.isEmpty) return const SizedBox.shrink();

    List<SelectionOption> regionOptions = const [];
    try {
      final selection = context.watch<CenterSelectionProvider>();
      regionOptions = selection.options.where((o) => o.isRegion).toList();
    } catch (_) {
      regionOptions = const [];
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 24),
      child: Builder(
        builder: (context) {
          final pal = DashPalette.of(context);
          return DashPanel(
        accent: pal.primary,
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DashSectionHeader(
              icon: Icons.apartment_rounded,
              title: 'شبکه موسسه‌ها',
              subtitle: 'ورود سریع به دامنهٔ هر موسسه برای پایش محلی',
              accent: pal.primary,
              trailing: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: pal.softPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${regions.length} موسسه',
                  style: AdminText.ts(
                    11.5,
                    FontWeight.w800,
                    pal.primary,
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final maxColumns = constraints.maxWidth >= 900
                    ? 4
                    : constraints.maxWidth >= 600
                        ? 2
                        : 1;
                return DashboardFillGrid(
                  itemCount: regions.length,
                  maxColumns: maxColumns,
                  itemBuilder: (index) {
                    final region = regions[index];
                    final option = _matchOption(regionOptions, region) ??
                        SelectionOption(
                          id: region.id,
                          regionId: region.id,
                          centerId: -1,
                          title: region.name,
                          type: 'region',
                        );
                    final accent = _tint(option.primaryColor) ??
                        DashPalette.of(context).tone(index);
                    return _RegionKpiLikeCard(
                      name: region.name,
                      accent: accent,
                      busy: _busyId == region.id,
                      onTap: () => _enterRegion(context, option),
                    );
                  },
                );
              },
            ),
          ],
        ),
          );
        },
      ),
    );
  }

  SelectionOption? _matchOption(
    List<SelectionOption> options,
    DashboardScopeOption region,
  ) {
    for (final o in options) {
      if (o.isRegion && o.regionId == region.id) return o;
    }
    return null;
  }

  Future<void> _enterRegion(
    BuildContext context,
    SelectionOption option,
  ) async {
    if (_busyId != null) return;
    setState(() => _busyId = option.regionId);

    final selectionProvider = context.read<CenterSelectionProvider>();
    final centerProvider = context.read<CenterProvider>();
    final themeProvider = context.read<DynamicThemeProvider>();
    final sidebarProvider = context.read<SidebarMenuProvider>();
    final fallback = Theme.of(context).colorScheme.primary;

    try {
      const centerId = -1;
      final regionId = option.regionId;
      final result = await selectionProvider.selectOption(
        option: option,
        nextUrl: '/dashboard',
        centerId: centerId,
        regionId: regionId,
      );

      if (!mounted) return;
      if (result['success'] == true) {
        final token = result['token'];
        centerProvider.setCenter(
          centerId: centerId,
          regionId: regionId,
          token: token,
        );
        final hex = option.primaryColor;
        if (hex == null || hex.isEmpty) {
          themeProvider.resetToDefault();
        } else {
          themeProvider.updatePrimaryColor(_hexColor(hex, fallback));
        }
        await sidebarProvider.loadMenus(
          centerId: centerId,
          regionId: regionId,
        );
        if (!mounted) return;
        final redirectUrl = result['redirect_url'];
        if (redirectUrl != null &&
            redirectUrl.toString().isNotEmpty &&
            redirectUrl != 'options') {
          context.go(redirectUrl.toString());
        } else {
          context.go('/dashboard');
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['error']?.toString() ?? 'خطا در ورود به موسسه',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Color _hexColor(String hex, Color fallback) {
    final normalized = hex.replaceAll('#', '').trim();
    if (normalized.isEmpty) return fallback;
    final digits = normalized.length == 6 ? 'FF$normalized' : normalized;
    final parsed = int.tryParse(digits, radix: 16);
    return parsed == null ? fallback : Color(parsed);
  }

  Color? _tint(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    var hex = raw.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    final value = int.tryParse(hex, radix: 16);
    return value == null ? null : Color(value);
  }
}

/// کارت ورود موسسه — سفید با نوار کناری رنگی (متفاوت از KPI رنگی پاستلی).
class _RegionKpiLikeCard extends StatelessWidget {
  const _RegionKpiLikeCard({
    required this.name,
    required this.accent,
    required this.onTap,
    this.busy = false,
  });

  final String name;
  final Color accent;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(DashTokens.radiusMd),
        child: Ink(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 16, 16, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashTokens.radiusMd),
            border: Border.all(color: accent.withValues(alpha: 0.24)),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                pal.wash(accent, 0.16),
                pal.card,
              ],
            ),
            boxShadow: DashTokens.softLift(context, accent),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      accent,
                      Color.lerp(accent, pal.deep, 0.25)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent,
                      Color.lerp(accent, pal.deep, 0.22)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.apartment_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(13.5, FontWeight.w900, pal.ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'ورود به دامنه موسسه',
                      style: AdminText.ts(11.5, FontWeight.w700, accent),
                    ),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pal.wash(accent, 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.north_west_rounded, color: accent, size: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
