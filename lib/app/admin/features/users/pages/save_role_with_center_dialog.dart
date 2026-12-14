// lib/app/pages/users/widgets/save_role_with_center_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// انتخاب مرکز/منطقه برای نقش دارای set_center.
// ساختار یکسان با discounts_admin_dialogs: AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/field_styles/field_styles.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';

Future<bool?> showSaveRoleWithCenterDialog(
  BuildContext context, {
  required String mode,
  required String nationalCode,
  required int roleId,
  required int userId,
}) {
  final formKey = GlobalKey<_SaveRoleWithCenterBodyState>();
  final busy = ValueNotifier<bool>(false);
  final isRegion = mode == 'region';
  return showAdminDialog<bool>(
    context,
    title: isRegion ? 'انتخاب موسسه' : 'انتخاب مرکز',
    subtitle: isRegion
        ? 'نقش انتخاب شده نیاز به تعیین موسسه دارد'
        : 'نقش انتخاب شده نیاز به تعیین مرکز دارد',
    icon: isRegion ? Icons.map_rounded : Icons.storefront_rounded,
    width: 600,
    height: 520,
    body: _SaveRoleWithCenterBody(
      key: formKey,
      busy: busy,
      mode: mode,
      nationalCode: nationalCode,
      roleId: roleId,
      userId: userId,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _SaveRoleWithCenterBody extends StatefulWidget {
  const _SaveRoleWithCenterBody({
    super.key,
    required this.busy,
    required this.mode,
    required this.nationalCode,
    required this.roleId,
    required this.userId,
  });

  final ValueNotifier<bool> busy;
  final String mode;
  final String nationalCode;
  final int roleId;
  final int userId;

  @override
  State<_SaveRoleWithCenterBody> createState() =>
      _SaveRoleWithCenterBodyState();
}

class _SaveRoleWithCenterBodyState extends State<_SaveRoleWithCenterBody> {
  final CloudService _cloudService = CloudService();
  final TextEditingController _searchController = TextEditingController();

  int? _selectedId;
  bool _isLoading = false;

  List<RegionModel> _regions = [];
  List<RegionModel> _filteredRegions = [];

  List<CenterModel> _centers = [];
  List<CenterModel> _filteredCenters = [];

  bool get _isRegionMode => widget.mode == 'region';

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

    if (_isRegionMode) {
      final result = await _cloudService.getRegions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (result['success']) {
        final regions = result['results'] as List<RegionModel>? ?? [];
        setState(() {
          _regions = regions;
          _filteredRegions = regions;
        });
      } else {
        ToastService().showErrorGlobal(
          result['error'] ?? 'خطا در دریافت موسسه‌ها',
        );
      }
    } else {
      final result = await _cloudService.getCenters(
        centerId: centerProvider.centerId,
        regionContextId: centerProvider.regionId,
      );

      if (result['success']) {
        final centers = result['results'] as List<CenterModel>? ?? [];
        setState(() {
          _centers = centers;
          _filteredCenters = centers;
        });
      } else {
        ToastService().showErrorGlobal(
          result['error'] ?? 'خطا در دریافت مراکز',
        );
      }
    }

    setState(() => _isLoading = false);
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        if (_isRegionMode) {
          _filteredRegions = _regions;
        } else {
          _filteredCenters = _centers;
        }
      } else {
        final q = query.toLowerCase();
        if (_isRegionMode) {
          _filteredRegions = _regions.where((region) {
            return region.name.toLowerCase().contains(q);
          }).toList();
        } else {
          _filteredCenters = _centers.where((center) {
            return center.name.toLowerCase().contains(q);
          }).toList();
        }
      }
    });
  }

  String _getItemName(dynamic item) {
    if (_isRegionMode) {
      return (item as RegionModel).name;
    } else {
      return (item as CenterModel).name;
    }
  }

  int _getItemId(dynamic item) {
    if (_isRegionMode) {
      return (item as RegionModel).id;
    } else {
      return (item as CenterModel).id;
    }
  }

  dynamic _getItemById(int id) {
    if (_isRegionMode) {
      return _filteredRegions.cast<dynamic>().firstWhere(
        (item) => _getItemId(item) == id,
        orElse: () =>
            _filteredRegions.isNotEmpty ? _filteredRegions.first : null,
      );
    } else {
      return _filteredCenters.cast<dynamic>().firstWhere(
        (item) => _getItemId(item) == id,
        orElse: () =>
            _filteredCenters.isNotEmpty ? _filteredCenters.first : null,
      );
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_selectedId == null) {
      ToastService().showErrorGlobal(
        _isRegionMode
            ? 'لطفاً یک موسسه انتخاب کنید'
            : 'لطفاً یک مرکز انتخاب کنید',
      );
      return;
    }

    widget.busy.value = true;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final result = await userProvider.saveRoleWithCenter(
      mode: widget.mode,
      nationalCode: widget.nationalCode,
      roleId: widget.roleId,
      userId: widget.userId,
      selectedRegion: _isRegionMode ? _selectedId : null,
      selectedCenter: !_isRegionMode ? _selectedId : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (result['success']) {
      if (!mounted) return;
      ToastService().showSuccessGlobal(
        result['message'] ?? 'نقش با موفقیت اضافه شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      final error = result['error'];
      if (error is Map) {
        final messages = error['errors'] ?? error;
        if (messages is Map) {
          final firstError = messages.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            ToastService().showErrorGlobal(firstError.first.toString());
          } else {
            ToastService().showErrorGlobal(firstError.toString());
          }
        } else {
          ToastService().showErrorGlobal(messages.toString());
        }
      } else {
        ToastService().showErrorGlobal(error ?? 'خطا در ذخیره نقش');
      }
    }
  }

  // ============================================================
  // 📌 Dropdown با جستجو — استایل مشترک (AcnooDropdownStyle)
  // ============================================================
  Widget _buildSearchableDropdown() {
    final dropdownStyle = AcnooDropdownStyle(context);
    final isRegion = _isRegionMode;

    final items = isRegion ? _filteredRegions : _filteredCenters;
    final hintText = isRegion ? 'انتخاب موسسه...' : 'انتخاب مرکز...';

    return DropdownButtonFormField2<int?>(
      isExpanded: true,
      value: _selectedId,
      hint: Text(hintText),
      items: items.map((item) {
        final id = isRegion
            ? (item as RegionModel).id
            : (item as CenterModel).id;
        final name = isRegion
            ? (item as RegionModel).name
            : (item as CenterModel).name;

        return DropdownMenuItem<int?>(
          value: id,
          child: Text(
            name,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedId = value),
      onMenuStateChange: (isOpen) {
        if (!isOpen) {
          _searchController.clear();
          _filterItems('');
        }
      },
      dropdownSearchData: DropdownSearchData(
        searchController: _searchController,
        searchInnerWidgetHeight: 100,
        searchInnerWidget: _buildDropdownSearchField(
          hint: isRegion ? 'جستجوی موسسه...' : 'جستجوی مرکز...',
        ),
        searchMatchFn: (item, searchValue) {
          final name = _getItemName(_getItemById(item.value ?? -1));
          return name.toLowerCase().contains(searchValue.toLowerCase());
        },
      ),
      buttonStyleData: dropdownStyle.buttonStyle,
      menuItemStyleData: dropdownStyle.menuItemStyle,
      iconStyleData: dropdownStyle.iconStyle,
      dropdownStyleData: dropdownStyle.dropdownStyle,
      decoration: kitInputDecoration(context, hintText: hintText),
    );
  }

  /// فیلد جستجوی داخل دراپ‌داون.
  Widget _buildDropdownSearchField({required String hint}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: KitTextField(
        controller: _searchController,
        label: 'جستجو',
        icon: Icons.search,
        hint: hint,
        onChanged: _filterItems,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRegion = _isRegionMode;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isRegion
                ? 'موسسه مورد نظر را انتخاب کنید'
                : 'مرکز مورد نظر را انتخاب کنید',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              color: context.palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _buildSearchableDropdown(),
        ],
      ),
    );
  }
}
