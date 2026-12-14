// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_dashboard_toolbar.dart
//
// نوار بالای داشبورد: انتخاب دامنه + فیلترهای سراسری.
//
// گزینه‌های دامنه و مرکز فقط از همان چیزی ساخته می‌شود که سرور در /context/
// اعلام کرده (available_contexts / available_filters) — کلاینت دامنهٔ تازه‌ای
// اختراع نمی‌کند، پس فیلتر هرگز Security Scope را گسترش نمی‌دهد.
//
// درراپ‌ها همان FilterDropdownButton تمپلیت‌اند تا فیلتر سراسری و فیلترِ ویجت
// یک کنترل واحد داشته باشند.

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/app/core/helpers/responsive/responsive_value_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

class DashboardToolbar extends StatelessWidget {
  const DashboardToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final model = provider.context;
    if (model == null) return const SizedBox.shrink();

    final filters = model.filters;
    return Padding(
      padding: EdgeInsetsDirectional.all(
        responsiveValue<double>(context, xs: 4, lg: 6) / 2,
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _ScopeChip(label: provider.scopeLabel),
          if (model.availableContexts.length > 1)
            _ContextPicker(options: model.availableContexts),
          if (filters.regionSelectable && filters.regions.isNotEmpty)
            _RegionPicker(regions: filters.regions),
          if (filters.centerSelectable && provider.centerOptions.isNotEmpty)
            _CenterPicker(centers: provider.centerOptions),
          if (filters.dateRange) const _DateRangeField(),
          if (provider.isNarrowedToCenter || provider.isNarrowedToRegion)
            AdminButton(
              label: 'دامنهٔ کامل',
              icon: Icons.filter_alt_off_outlined,
              kind: AdminButtonKind.ghost,
              onPressed: provider.clearNarrowing,
            ),
          AdminButton(
            label: 'نوسازی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: provider.refreshAll,
          ),
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.public_rounded,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContextPicker extends StatelessWidget {
  const _ContextPicker({required this.options});

  final List<DashboardContextOption> options;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    return SizedBox(
      key: ValueKey('toolbar-context=${provider.centerId}/${provider.regionId}'),
      width: 190,
      child: FilterDropdownButton<String>(
        value: _key(
          DashboardContextOption(
            centerId: provider.centerId,
            regionId: provider.regionId,
            label: '',
            scope: '',
          ),
        ),
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: _key(option),
              child: Text('${option.label} — ${_scopeName(option.scope)}'),
            ),
        ],
        onChanged: (value) {
          if (value == null) return;
          final match = options.where((o) => _key(o) == value);
          if (match.isNotEmpty) provider.switchContext(match.first);
        },
      ),
    );
  }

  static String _key(DashboardContextOption o) => '${o.regionId}/${o.centerId}';

  static String _scopeName(String scope) => switch (scope) {
    'global' => 'سراسری',
    'region' => 'موسسه‌ای',
    'center' => 'مرکزی',
    _ => scope,
  };
}

/// فیلتر منطقه — فقط از regions همان چیزی که سرور در دامنهٔ فعلی اعلام کرده.
class _RegionPicker extends StatelessWidget {
  const _RegionPicker({required this.regions});

  final List<DashboardScopeOption> regions;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    return SizedBox(
      key: ValueKey('toolbar-region=${provider.viewRegionId}'),
      width: 170,
      child: FilterDropdownButton<int?>(
        value: provider.viewRegionId,
        items: [
          const DropdownMenuItem(value: null, child: Text('همه موسسه‌ها')),
          for (final r in regions)
            DropdownMenuItem(value: r.id, child: Text(r.name)),
        ],
        onChanged: provider.selectRegion,
      ),
    );
  }
}

class _CenterPicker extends StatelessWidget {
  const _CenterPicker({required this.centers});

  final List<DashboardScopeOption> centers;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final value = provider.isNarrowedToCenter ? provider.centerId : null;
    return SizedBox(
      key: ValueKey('toolbar-center=$value'),
      width: 170,
      child: FilterDropdownButton<int?>(
        value: value,
        items: [
          const DropdownMenuItem(value: null, child: Text('بدون فیلتر مرکز')),
          for (final c in centers)
            DropdownMenuItem(value: c.id, child: Text(c.name)),
        ],
        onChanged: (id) {
          if (id == null) {
            provider.clearCenterNarrowing();
          } else {
            provider.narrowToCenter(id);
          }
        },
      ),
    );
  }
}

/// بازهٔ تاریخ شمسی؛ همان چیزی که بک‌اند می‌خواند: date_from/date_to.
class _DateRangeField extends StatefulWidget {
  const _DateRangeField();

  @override
  State<_DateRangeField> createState() => _DateRangeFieldState();
}

class _DateRangeFieldState extends State<_DateRangeField> {
  Future<void> _pick({required bool isFrom}) async {
    final provider = context.read<DashboardProvider>();
    final current = isFrom ? provider.dateFrom : provider.dateTo;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: jalaliKeyToDate(current),
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    final key = dateToJalaliKey(picked);
    if (isFrom) {
      await provider.setDateRange(from: key, to: provider.dateTo);
    } else {
      await provider.setDateRange(from: provider.dateFrom, to: key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DateButton(
          label: 'از',
          value: provider.dateFrom,
          onTap: () => _pick(isFrom: true),
        ),
        const SizedBox(width: 8),
        _DateButton(
          label: 'تا',
          value: provider.dateTo,
          onTap: () => _pick(isFrom: false),
        ),
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminButton(
      label: value.isEmpty ? label : '$label ${value.toPersianDigit()}',
      icon: Icons.calendar_month_outlined,
      kind: AdminButtonKind.ghost,
      width: 138,
      onPressed: onTap,
    );
  }
}

/// کلید شمسی ASCII (yyyy-MM-dd) ← DateTime میلادی.
String dateToJalaliKey(DateTime date) {
  final j = date.toJalali();
  return '${j.year}-${j.month.toString().padLeft(2, '0')}'
      '-${j.day.toString().padLeft(2, '0')}';
}

/// کلید شمسی ASCII → DateTime میلادی (null اگر خالی یا نامعتبر).
DateTime? jalaliKeyToDate(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  try {
    return Jalali(y, m, d).toDateTime();
  } catch (_) {
    return null;
  }
}

/// دامنهٔ اولیه را از CenterProvider می‌گیرد و یک‌بار context را بار می‌کند.
class DashboardScopeBootstrap extends StatefulWidget {
  const DashboardScopeBootstrap({super.key, required this.child});

  final Widget child;

  @override
  State<DashboardScopeBootstrap> createState() =>
      _DashboardScopeBootstrapState();
}

class _DashboardScopeBootstrapState extends State<DashboardScopeBootstrap> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final center = context.read<CenterProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DashboardProvider>().load(
        centerId: center.centerId,
        regionId: center.regionId,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
