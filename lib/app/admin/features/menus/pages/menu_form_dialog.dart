// lib/app/pages/menus/menu_form_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) — Create/Edit Menu.
// ساختار یکسان با discounts_admin_dialogs: KitTextField + KitToggle + AdminPrimaryButton.
// dropdown های جستجو‌دار حفظ شده‌اند (DropdownButtonFormField2 + AcnooDropdownStyle).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/field_styles/field_styles.dart';
import 'package:smart_admin_app/app/core/helpers/icon_mapper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';

Future<bool?> showMenuFormDialog(
  BuildContext context, {
  MenuModel? menu,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_MenuFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: menu == null ? 'ایجاد منوی جدید' : 'ویرایش منو',
    subtitle: menu == null ? 'اطلاعات منوی جدید را وارد کنید' : menu.title,
    icon: menu == null ? Icons.add_rounded : Icons.edit_rounded,
    width: 620,
    height: 720,
    body: _MenuForm(
      key: formKey,
      busy: busy,
      menu: menu,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: menu == null ? 'ایجاد منو' : 'ذخیره تغییرات',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _MenuForm extends StatefulWidget {
  const _MenuForm({
    super.key,
    required this.busy,
    this.menu,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final MenuModel? menu;
  final VoidCallback? onSuccess;

  @override
  State<_MenuForm> createState() => _MenuFormState();
}

class _MenuFormState extends State<_MenuForm> {
  final _menuService = MenuService();

  final _titleController = TextEditingController();
  final _orderController = TextEditingController();

  final _urlSearchController = TextEditingController();
  final _iconSearchController = TextEditingController();
  final _parentSearchController = TextEditingController();
  final _moduleSearchController = TextEditingController();

  String? _selectedUrl;
  String? _selectedIcon;
  String? _selectedModule;
  int? _selectedParent;
  bool _isActive = true;
  bool get _isEdit => widget.menu != null;

  String? _titleErr;

  List<PathChoice> _pathChoices = [];
  List<ParentChoice> _parentChoices = [];
  List<Map<String, String>> _iconChoices = [];
  List<Map<String, String>> _moduleChoices = [];

  @override
  void initState() {
    super.initState();
    _loadChoices();

    final m = widget.menu;
    if (m != null) {
      _titleController.text = m.title;
      _selectedUrl = m.url;
      _selectedIcon = m.icon;
      _selectedModule = m.moduleName;
      _selectedParent = m.parentId;
      _orderController.text = m.order.toString();
      _isActive = m.isActive;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _orderController.dispose();
    _urlSearchController.dispose();
    _iconSearchController.dispose();
    _parentSearchController.dispose();
    _moduleSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final paths = await _menuService.getPathChoices();
    final parents = await _menuService.getParentChoices(
      excludeId: widget.menu?.id,
    );
    final icons = await _menuService.getIconChoices();
    final modules = await _menuService.getModuleChoices();

    if (mounted) {
      setState(() {
        // DropdownButton مقدار هر آیتم را یکتا می‌خواهد؛ سرور ممکن است چند مسیر
        // با یک value (مثلاً /blog/management) برگرداند ⇒ dedupe بر اساس value.
        _pathChoices = _dedupeBy(paths, (p) => p.value);
        _parentChoices = _dedupeBy(parents, (p) => p.id);
        _iconChoices = _dedupeBy(icons, (i) => i['value'] ?? '');
        _moduleChoices = _dedupeBy(modules, (m) => m['value'] ?? '');

        // اگر مقدار فعلی منو در فهرست انتخاب‌ها نبود (مثلاً مسیر با عمق بیشتر
        // از ۲ مثل /wheels/admin/results/ یا آیکن/والدِ حذف‌شده)، آن را با
        // برچسب «مقدار فعلی» اضافه کن؛ وگرنه DropdownButton روی «صفر آیتم
        // هم‌ارزش» assert می‌کند (همان باگ ویرایش منو).
        final url = _selectedUrl;
        if (url != null && url.isNotEmpty && !_pathChoices.any((p) => p.value == url)) {
          _pathChoices = [
            ..._pathChoices,
            PathChoice(value: url, label: '$url (مقدار فعلی)'),
          ];
        }
        final icon = _selectedIcon;
        if (icon != null && icon.isNotEmpty && !_iconChoices.any((i) => i['value'] == icon)) {
          _iconChoices = [
            ..._iconChoices,
            {'value': icon, 'label': '$icon (مقدار فعلی)'},
          ];
        }
        final module = _selectedModule;
        if (module != null && module.isNotEmpty && !_moduleChoices.any((m) => m['value'] == module)) {
          _moduleChoices = [
            ..._moduleChoices,
            {'value': module, 'label': '$module (مقدار فعلی)'},
          ];
        }
        final parentId = _selectedParent;
        if (parentId != null && !_parentChoices.any((p) => p.id == parentId)) {
          _parentChoices = [
            ..._parentChoices,
            ParentChoice(id: parentId, title: 'مقدار فعلی', label: 'والد قبلی (مقدار فعلی)'),
          ];
        }
      });
    }
  }

  /// آیتم‌های تکراری (بر اساس کلید) را حذف می‌کند و اولین رخداد را نگه می‌دارد.
  List<T> _dedupeBy<T>(List<T> items, Object? Function(T) keyOf) {
    final seen = <Object?>{};
    final result = <T>[];
    for (final item in items) {
      final key = keyOf(item);
      if (seen.add(key)) result.add(item);
    }
    return result;
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleErr = 'عنوان منو الزامی است');
      return;
    }
    if (_selectedUrl == null || _selectedUrl!.isEmpty) {
      ToastService().showErrorGlobal('لطفاً یک مسیر انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final menu = MenuCreateModel(
      title: _titleController.text.trim(),
      url: _selectedUrl ?? '',
      moduleName: _selectedModule,
      icon: _selectedIcon,
      parent: _selectedParent,
      order: int.tryParse(_orderController.text) ?? 0,
      isActive: _isActive,
    );

    Map<String, dynamic> result;

    try {
      if (_isEdit && widget.menu != null) {
        result = await _menuService.updateMenu(
          widget.menu!.id,
          menu,
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        );
      } else {
        result = await _menuService.createMenu(
          menu,
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        );
      }
    } catch (e) {
      widget.busy.value = false;
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
      return;
    }

    widget.busy.value = false;

    if (result['success']) {
      if (mounted) {
        ToastService().showSuccessGlobal(
          result['message'] ?? 'منو با موفقیت ذخیره شد',
        );
        widget.onSuccess?.call();
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop(true);
        }
      }
    } else {
      if (mounted) {
        final rawError = result['error'];
        String errorMessage = 'خطا در ذخیره منو';

        if (rawError is String && rawError.trim().isNotEmpty) {
          errorMessage = rawError;
        } else if (rawError is Map) {
          if (rawError['message'] is String &&
              (rawError['message'] as String).trim().isNotEmpty) {
            errorMessage = rawError['message'] as String;
          }

          final errorsMap = result['errors'] ?? rawError['errors'];
          if (errorsMap is Map && errorsMap.isNotEmpty) {
            final titleErrors = errorsMap['title'];
            if (titleErrors is List && titleErrors.isNotEmpty) {
              errorMessage = titleErrors.first.toString();
            } else {
              for (final entry in errorsMap.entries) {
                final value = entry.value;
                if (value is List && value.isNotEmpty) {
                  errorMessage = value.first.toString();
                  break;
                } else if (value is String && value.trim().isNotEmpty) {
                  errorMessage = value;
                  break;
                }
              }
            }
          }
        }

        ToastService().showErrorGlobal(errorMessage);
      }
    }
  }

  // ============================================================
  // 📌 ویجت‌های فرم (Dialog Kit)
  // ============================================================

  bool _matchesSearch(String? text, String search) {
    if (text == null) return false;
    return text.toLowerCase().contains(search.toLowerCase());
  }

  Widget _buildDropdownSearchField({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: DialogKit.inputBorder, width: 1),
        ),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 13,
          color: DialogKit.labelDark,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            color: DialogKit.muted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 18,
            color: DialogKit.muted,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildUrlDropdown(BuildContext context) {
    final dropdownStyle = AcnooDropdownStyle(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('مسیر URL', required: true),
        DropdownButtonFormField2<String>(
          isExpanded: true,
          value: _selectedUrl,
          hint: const Text('انتخاب مسیر...'),
          items: _pathChoices.map((item) {
            return DropdownMenuItem(
              value: item.value,
              child: Text(
                item.label,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedUrl = value),
          onMenuStateChange: (isOpen) {
            if (!isOpen) _urlSearchController.clear();
          },
          dropdownSearchData: DropdownSearchData<String>(
            searchController: _urlSearchController,
            searchInnerWidgetHeight: 48,
            searchInnerWidget: _buildDropdownSearchField(
              controller: _urlSearchController,
              hint: 'جستجوی مسیر...',
            ),
            searchMatchFn: (item, search) {
              final choice = _pathChoices.cast<PathChoice?>().firstWhere(
                    (p) => p!.value == item.value,
                    orElse: () => null,
                  );
              return _matchesSearch(choice?.label, search) ||
                  _matchesSearch(item.value, search);
            },
          ),
          buttonStyleData: dropdownStyle.buttonStyle,
          menuItemStyleData: dropdownStyle.menuItemStyle,
          iconStyleData: dropdownStyle.iconStyle,
          dropdownStyleData: dropdownStyle.dropdownStyle,
          decoration: kitInputDecoration(context, hintText: 'انتخاب مسیر...'),
        ),
      ],
    );
  }

  Widget _buildModuleDropdown(BuildContext context) {
    final dropdownStyle = AcnooDropdownStyle(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('ماژول'),
        DropdownButtonFormField2<String>(
          isExpanded: true,
          value: _selectedModule,
          hint: const Text('خودکار (بر اساس مسیر)'),
          items: _moduleChoices.map((item) {
            return DropdownMenuItem(
              value: item['value'],
              child: Text(
                item['label'] ?? '',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedModule = value),
          onMenuStateChange: (isOpen) {
            if (!isOpen) _moduleSearchController.clear();
          },
          dropdownSearchData: DropdownSearchData<String>(
            searchController: _moduleSearchController,
            searchInnerWidgetHeight: 48,
            searchInnerWidget: _buildDropdownSearchField(
              controller: _moduleSearchController,
              hint: 'جستجوی ماژول...',
            ),
            searchMatchFn: (item, search) {
              final choice = _moduleChoices.firstWhere(
                (m) => m['value'] == item.value,
                orElse: () => const {},
              );
              return _matchesSearch(choice['label'], search) ||
                  _matchesSearch(choice['value'], search);
            },
          ),
          buttonStyleData: dropdownStyle.buttonStyle,
          menuItemStyleData: dropdownStyle.menuItemStyle,
          iconStyleData: dropdownStyle.iconStyle,
          dropdownStyleData: dropdownStyle.dropdownStyle,
          decoration: kitInputDecoration(
            context,
            hintText: 'خودکار (بر اساس مسیر)',
          ),
        ),
      ],
    );
  }

  Widget _buildIconDropdown(BuildContext context) {
    final dropdownStyle = AcnooDropdownStyle(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('آیکن'),
        DropdownButtonFormField2<String>(
          isExpanded: true,
          value: _selectedIcon,
          hint: const Text('آیکن را انتخاب کنید'),
          items: _iconChoices.map((item) {
            final iconData = IconMapper.getIcon(item['value']);
            return DropdownMenuItem(
              value: item['value'],
              child: Row(
                children: [
                  if (iconData != null)
                    Icon(iconData, size: 18, color: DialogKit.title),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item['label'] ?? '',
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedIcon = value),
          onMenuStateChange: (isOpen) {
            if (!isOpen) _iconSearchController.clear();
          },
          dropdownSearchData: DropdownSearchData<String>(
            searchController: _iconSearchController,
            searchInnerWidgetHeight: 48,
            searchInnerWidget: _buildDropdownSearchField(
              controller: _iconSearchController,
              hint: 'جستجوی آیکن...',
            ),
            searchMatchFn: (item, search) {
              final choice = _iconChoices.firstWhere(
                (i) => i['value'] == item.value,
                orElse: () => const {},
              );
              return _matchesSearch(choice['label'], search) ||
                  _matchesSearch(choice['value'], search);
            },
          ),
          buttonStyleData: dropdownStyle.buttonStyle,
          menuItemStyleData: dropdownStyle.menuItemStyle,
          iconStyleData: dropdownStyle.iconStyle,
          dropdownStyleData: dropdownStyle.dropdownStyle,
          decoration:
              kitInputDecoration(context, hintText: 'آیکن را انتخاب کنید'),
        ),
      ],
    );
  }

  Widget _buildParentDropdown(BuildContext context) {
    final dropdownStyle = AcnooDropdownStyle(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('والد (اختیاری)'),
        DropdownButtonFormField2<int?>(
          isExpanded: true,
          value: _selectedParent,
          hint: const Text('— بدون والد —'),
          items: _parentChoices.map((item) {
            return DropdownMenuItem<int?>(
              value: item.id,
              child: Text(
                item.label,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedParent = value),
          onMenuStateChange: (isOpen) {
            if (!isOpen) _parentSearchController.clear();
          },
          dropdownSearchData: DropdownSearchData<int?>(
            searchController: _parentSearchController,
            searchInnerWidgetHeight: 48,
            searchInnerWidget: _buildDropdownSearchField(
              controller: _parentSearchController,
              hint: 'جستجوی منو...',
            ),
            searchMatchFn: (item, search) {
              final choice = _parentChoices.cast<ParentChoice?>().firstWhere(
                    (p) => p!.id == item.value,
                    orElse: () => null,
                  );
              return _matchesSearch(choice?.title, search) ||
                  _matchesSearch(choice?.label, search);
            },
          ),
          buttonStyleData: dropdownStyle.buttonStyle,
          menuItemStyleData: dropdownStyle.menuItemStyle,
          iconStyleData: dropdownStyle.iconStyle,
          dropdownStyleData: dropdownStyle.dropdownStyle,
          decoration: kitInputDecoration(context, hintText: '— بدون والد —'),
        ),
      ],
    );
  }

  Widget _sw(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 build اصلی
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final permissionProvider = PermissionCacheProvider.of(context);

    if (permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _titleController,
            label: 'عنوان منو',
            hint: 'مثال: مدیریت کاربران',
            icon: Icons.title_rounded,
            required: true,
            errorText: _titleErr,
            onChanged: (_) {
              if (_titleErr != null) setState(() => _titleErr = null);
            },
          ),
          const SizedBox(height: 12),
          _buildUrlDropdown(context),
          const SizedBox(height: 12),
          _buildModuleDropdown(context),
          const SizedBox(height: 12),
          _buildIconDropdown(context),
          const SizedBox(height: 12),
          _buildParentDropdown(context),
          const SizedBox(height: 16),
          _sw('فعال', _isActive, (v) => setState(() => _isActive = v)),
        ],
      ),
    );
  }
}
