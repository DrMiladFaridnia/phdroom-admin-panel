// lib/app/pages/users/widgets/select_manager_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// انتخاب مرکز/منطقه برای مدیریت.
// ساختار بر اساس discounts_admin_dialogs و سایر دیالوگ‌های ادمین.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';

/// نتیجهٔ انتخاب در showSelectManagerDialog.
class ManagerSelectionResult {
  const ManagerSelectionResult({
    required this.entityId,
    required this.entityName,
    required this.isRegion,
    this.currentManagerName,
  });

  final int entityId;
  final String entityName;
  final bool isRegion;
  final String? currentManagerName;

  Map<String, dynamic> toMap() => {
        'entityId': entityId,
        'entityName': entityName,
        'isRegion': isRegion,
        'currentManagerName': currentManagerName,
      };
}

Future<ManagerSelectionResult?> showSelectManagerDialog(
  BuildContext context, {
  String entityName = '',
}) {
  final formKey = GlobalKey<_SelectManagerBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<ManagerSelectionResult>(
    context,
    title: 'انتخاب مرکز / موسسه برای مدیریت',
    subtitle: 'آیتم مورد نظر را برای مدیریت انتخاب کنید',
    icon: Icons.admin_panel_settings_rounded,
    width: 620,
    height: 640,
    body: _SelectManagerBody(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'انتخاب',
        onPressed: () => formKey.currentState?.confirmSelection(),
      ),
    ],
  );
}

class _SelectManagerBody extends StatefulWidget {
  const _SelectManagerBody({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  State<_SelectManagerBody> createState() => _SelectManagerBodyState();
}

class _SelectManagerBodyState extends State<_SelectManagerBody> {
  final CloudService _cloudService = CloudService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _items = [];
  List<dynamic> _filteredItems = [];
  bool _isLoading = true;
  dynamic _selectedItem;

  final Map<int, bool> _expandedMap = {};
  Map<int, List<CenterModel>> _centersByRegion = {};

  bool _isExpanded(int id) => _expandedMap[id] ?? false;

  void _toggleExpanded(int id) {
    setState(() {
      _expandedMap[id] = !_isExpanded(id);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final currentRegionId = centerProvider.regionId;
    final currentCenterId = centerProvider.centerId;

    List<dynamic> allItems = [];

    if (currentRegionId == 0 && currentCenterId == -1) {
      final regionsResult = await _cloudService.getRegions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (regionsResult['success']) {
        final regions = regionsResult['results'] as List<RegionModel>;
        allItems.addAll(regions);

        final allCentersResult = await _cloudService.getCenters(
          centerId: centerProvider.centerId,
          regionContextId: centerProvider.regionId,
        );

        if (allCentersResult['success']) {
          final allCenters = allCentersResult['results'] as List<CenterModel>;
          final Map<int, List<CenterModel>> centersByRegion = {};
          for (final center in allCenters) {
            if (center.regionId != null) {
              centersByRegion
                  .putIfAbsent(center.regionId!, () => [])
                  .add(center);
            }
          }
          _centersByRegion = centersByRegion;
        }
      }
    } else if (currentRegionId > 0 && currentCenterId == -1) {
      final centersResult = await _cloudService.getRegionCenters(
        regionId: currentRegionId,
        centerId: centerProvider.centerId,
        regionContextId: centerProvider.regionId,
      );

      if (centersResult['success']) {
        final centers = centersResult['results'] as List<CenterModel>;
        allItems.addAll(centers);
      }
    } else {
      setState(() => _isLoading = false);
      ToastService().showErrorGlobal(
        'شما دسترسی لازم برای تغییر مدیر را ندارید',
      );
      Navigator.of(context, rootNavigator: true).pop();
      return;
    }

    if (!mounted) return;
    setState(() {
      _items = allItems;
      _filteredItems = allItems;
      _isLoading = false;
    });
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = _items;
      } else {
        final q = query.toLowerCase();
        _filteredItems = _items.where((item) {
          final name = item is CenterModel
              ? item.name
              : item is RegionModel
              ? item.name
              : '';
          return name.toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  void _selectItem(dynamic item) {
    setState(() {
      _selectedItem = item;
    });
  }

  String _getItemName(dynamic item) {
    if (item is CenterModel) return item.name;
    if (item is RegionModel) return item.name;
    return '';
  }

  int _getItemId(dynamic item) {
    if (item is CenterModel) return item.id;
    if (item is RegionModel) return item.id;
    return 0;
  }

  String? _getItemManagerName(dynamic item) {
    if (item is CenterModel) return item.managerName;
    if (item is RegionModel) return item.managerName;
    return null;
  }

  bool _isRegionItem(dynamic item) => item is RegionModel;

  void confirmSelection() {
    if (_selectedItem == null) {
      ToastService().showErrorGlobal('لطفاً یک آیتم انتخاب کنید');
      return;
    }

    Navigator.of(context, rootNavigator: true).pop(
      ManagerSelectionResult(
        entityId: _getItemId(_selectedItem),
        entityName: _getItemName(_selectedItem),
        isRegion: _isRegionItem(_selectedItem),
        currentManagerName: _getItemManagerName(_selectedItem),
      ),
    );
  }

  // ============================================================
  // 📌 بدنه دیالوگ
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (_items.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.business_center_rounded,
              size: 40,
              color: palette.onSurfaceVariant,
            ),
            const SizedBox(height: 10),
            Text(
              'هیچ آیتمی برای انتخاب وجود ندارد',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHintText(context),
        const SizedBox(height: 12),
        KitTextField(
          controller: _searchController,
          label: 'جستجو',
          icon: Icons.search,
          hint: 'جستجو...',
          onChanged: _filterItems,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.business_center_rounded,
                        size: 40,
                        color: palette.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'هیچ آیتمی یافت نشد',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(scrollbars: false),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    physics: const BouncingScrollPhysics(),
                    children: _filteredItems.map((item) {
                      final isSelected = _selectedItem == item;
                      final itemName = _getItemName(item);
                      final currentManagerName = _getItemManagerName(item);
                      final primaryColor = palette.primary500;

                      if (_isRegionItem(item)) {
                        return _buildRegionTile(
                          context,
                          item: item,
                          itemName: itemName,
                          currentManagerName: currentManagerName,
                          isSelected: isSelected,
                          primaryColor: primaryColor,
                        );
                      } else {
                        return _buildItemTile(
                          context,
                          item: item,
                          itemName: itemName,
                          currentManagerName: currentManagerName,
                          isSelected: isSelected,
                          primaryColor: primaryColor,
                        );
                      }
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildHintText(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DialogKit.noticeBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: DialogKit.noticeText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'برای انتخاب، روی آیتم مورد نظر کلیک کنید',
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: DialogKit.fieldHelpSize,
                fontWeight: FontWeight.w500,
                color: DialogKit.noticeText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(
    BuildContext context, {
    required dynamic item,
    required String itemName,
    required String? currentManagerName,
    required bool isSelected,
    required Color primaryColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: () => _selectItem(item),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected ? Border.all(color: primaryColor, width: 2) : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.storefront_rounded,
                size: 20,
                color: primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: itemName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? primaryColor
                                : colorScheme.onSurface,
                          ),
                        ),
                        TextSpan(
                          text: ' (مرکز)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (currentManagerName != null)
                    Text(
                      'مدیر فعلی: $currentManagerName',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: primaryColor, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildRegionTile(
    BuildContext context, {
    required dynamic item,
    required String itemName,
    required String? currentManagerName,
    required bool isSelected,
    required Color primaryColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final id = _getItemId(item);
    final isExpanded = _isExpanded(id);
    final centers = _centersByRegion[id] ?? [];
    final hasCenters = centers.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _selectItem(item),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? primaryColor.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: primaryColor, width: 2)
                  : null,
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (hasCenters) {
                      _toggleExpanded(id);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.map_rounded,
                      size: 20,
                      color: primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _selectItem(item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: itemName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? primaryColor
                                      : colorScheme.onSurface,
                                ),
                              ),
                              TextSpan(
                                text: ' (موسسه)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (currentManagerName != null)
                          Text(
                            'مدیر فعلی: $currentManagerName',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (hasCenters)
                  GestureDetector(
                    onTap: () => _toggleExpanded(id),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 24,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (isSelected)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasCenters)
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(
                      left: 32,
                      right: 8,
                      top: 4,
                      bottom: 4,
                    ),
                    child: Column(
                      children: centers.map((center) {
                        final isCenterSelected = _selectedItem == center;
                        final centerName = center.name;
                        final centerManagerName = center.managerName;
                        final centerPrimaryColor = primaryColor;

                        return InkWell(
                          onTap: () => _selectItem(center),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isCenterSelected
                                  ? centerPrimaryColor.withValues(alpha: 0.08)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: isCenterSelected
                                  ? Border.all(
                                      color: centerPrimaryColor,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: centerPrimaryColor
                                        .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    Icons.storefront_rounded,
                                    size: 16,
                                    color: centerPrimaryColor,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: centerName,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: isCenterSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                    fontSize: 13,
                                                    color: isCenterSelected
                                                        ? centerPrimaryColor
                                                        : colorScheme.onSurface,
                                                  ),
                                            ),
                                            TextSpan(
                                              text: ' (مرکز)',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    fontSize: 12,
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontWeight: FontWeight.w400,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (centerManagerName != null)
                                        Text(
                                          'مدیر فعلی: $centerManagerName',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontSize: 12,
                                                color: primaryColor,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (isCenterSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: centerPrimaryColor,
                                    size: 16,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
