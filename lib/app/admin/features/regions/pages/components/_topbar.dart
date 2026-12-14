// lib/app/pages/regions/components/_topbar.dart
// فیلتر/جستجوی ساختار اصلی — ظاهر براق

import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/app/core/helpers/fuctions/_overlay_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/helpers.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class Topbar extends StatefulWidget {
  const Topbar({
    super.key,
    required this.scaffoldKey,
    this.showDesktop = true,
    this.perPage = 10,
    this.onPerpageChange,
    this.filterId = 1,
    this.onFilterChange,
    this.onSearchChanged,
    this.statusFilter = 'active',
    this.onStatusFilterChange,
    this.onMenuTap,
  });

  final GlobalKey<ScaffoldState> scaffoldKey;
  final bool showDesktop;
  final int perPage;
  final void Function(int? value)? onPerpageChange;
  final int filterId;
  final void Function(int? value)? onFilterChange;
  final void Function(String value)? onSearchChanged;
  final String statusFilter;
  final void Function(String value)? onStatusFilterChange;

  /// باز کردن فهرست موسسه‌ها. دراورِ اسکفلدِ تودرتو داخل شل باز نمی‌ماند.
  final VoidCallback? onMenuTap;

  @override
  State<Topbar> createState() => _TopbarState();
}

class _TopbarState extends State<Topbar> {
  late final FocusNode searchFieldFocus = FocusNode();
  late final TextEditingController searchController = TextEditingController();

  bool get showSearch =>
      searchFieldFocus.hasPrimaryFocus || searchController.text.isNotEmpty;

  List<String> get filterList => [
        'مرتب‌سازی پیش‌فرض',
        'بر اساس نام (الفبا)',
        'بر اساس نام (برعکس)',
        'بر اساس شناسه',
      ];

  List<String> get statusFilterList => ['همه مراکز', 'فقط فعال', 'فقط غیرفعال'];

  int get statusFilterIndex {
    switch (widget.statusFilter) {
      case 'all':
        return 0;
      case 'inactive':
        return 2;
      case 'active':
      default:
        return 1;
    }
  }

  @override
  void dispose() {
    searchFieldFocus.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overlayHelper = OverlayHelper(context);

    return CompositedTransformTarget(
      link: overlayHelper.layerLink,
      child: Container(
        constraints: BoxConstraints.loose(const Size.fromHeight(56)),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: context.cardBackground,
          border: Border(
            bottom: BorderSide(
              color: context.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
        ),
        child: Row(
          children: [
            if (!widget.showDesktop)
              IconButton(
                onPressed: () {
                  final openPanel = widget.onMenuTap;
                  if (openPanel != null) {
                    openPanel();
                    return;
                  }
                  widget.scaffoldKey.currentState?.openDrawer();
                },
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'موسسه‌ها',
              ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: widget.showDesktop
                    ? IntrinsicWidth(child: _buildBasicFilter(context))
                    : OutlinedButton.icon(
                        onPressed: () {
                          if (overlayHelper.overlayEntry == null) {
                            overlayHelper.showOverlay(
                              offset: const Offset(0, 4),
                              child: _buildMobileFilter(context),
                            );
                          } else {
                            overlayHelper.hideOverlay();
                          }
                        },
                        label: const Text('فیلتر'),
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AdminTokens.radiusSm),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      controller: searchController,
      focusNode: searchFieldFocus,
      autofocus: true,
      onChanged: widget.onSearchChanged,
      style: AdminText.ts(13.5, FontWeight.w500, context.onSurface),
      decoration: InputDecoration(
        hintText: 'جستجو...',
        hintStyle: AdminText.ts(13.5, FontWeight.w500, context.onSurfaceVariant),
        filled: true,
        fillColor: context.scaffoldBackground,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildBasicFilter(BuildContext context) {
    return Row(
      children: [
        if (showSearch) Flexible(child: _buildSearchField(context)),
        IconButton(
          onPressed: () {
            if (!showSearch) {
              FocusScope.of(context).requestFocus(searchFieldFocus);
              setState(() {});
            }
          },
          icon: const Icon(Icons.search_rounded),
          iconSize: 20,
        ),
        ..._buildDropdownFilters(context),
      ],
    );
  }

  List<Widget> _buildDropdownFilters(BuildContext context) {
    final dropdownStyle = AcnooDropdownStyle(context);
    return [
      Flexible(
        child: DropdownButton2<int>(
          iconStyleData: dropdownStyle.iconStyle.copyWith(iconSize: 16),
          dropdownStyleData:
              dropdownStyle.dropdownStyle.copyWith(useRootNavigator: true),
          menuItemStyleData: dropdownStyle.menuItemStyle,
          underline: const SizedBox.shrink(),
          selectedItemBuilder: (ctx) => filterList
              .map(
                (filter) => Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    filter,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(12.5, FontWeight.w600, context.onSurface),
                  ),
                ),
              )
              .toList(),
          isExpanded: true,
          value: widget.filterId,
          items: filterList
              .asMap()
              .entries
              .map(
                (f) => DropdownMenuItem<int>(
                  value: f.key + 1,
                  child: Text(f.value),
                ),
              )
              .toList(),
          onChanged: widget.onFilterChange,
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: DropdownButton2<String>(
          iconStyleData: dropdownStyle.iconStyle.copyWith(iconSize: 16),
          dropdownStyleData:
              dropdownStyle.dropdownStyle.copyWith(useRootNavigator: true),
          menuItemStyleData: dropdownStyle.menuItemStyle,
          underline: const SizedBox.shrink(),
          selectedItemBuilder: (ctx) => statusFilterList
              .map(
                (filter) => Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    filter,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(12.5, FontWeight.w600, context.onSurface),
                  ),
                ),
              )
              .toList(),
          isExpanded: true,
          value: statusFilterList[statusFilterIndex],
          items: statusFilterList
              .map(
                (filter) => DropdownMenuItem<String>(
                  value: filter,
                  child: Text(filter),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            final statusValue = switch (value) {
              'همه مراکز' => 'all',
              'فقط غیرفعال' => 'inactive',
              _ => 'active',
            };
            widget.onStatusFilterChange?.call(statusValue);
          },
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: DropdownButton2(
          iconStyleData: dropdownStyle.iconStyle.copyWith(iconSize: 16),
          dropdownStyleData:
              dropdownStyle.dropdownStyle.copyWith(useRootNavigator: true),
          menuItemStyleData: dropdownStyle.menuItemStyle,
          underline: const SizedBox.shrink(),
          value: widget.perPage,
          items: List<DropdownMenuItem<int>>.generate(10, (index) {
            final item = (index + 1) * 10;
            return DropdownMenuItem<int>(
              value: item,
              child: Text('نمایش $item'),
            );
          }),
          onChanged: widget.onPerpageChange,
        ),
      ),
    ];
  }

  Widget _buildMobileFilter(BuildContext context) {
    return Material(
      color: context.cardBackground,
      elevation: 8,
      borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSearchField(context),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: Row(
                children: _buildDropdownFilters(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
