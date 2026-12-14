// سازگاری با ایمپورت‌های قدیمی — UI اصلی در role_access_detail_view است
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/menu_permission_table.dart';

class RoleMenuAccessCard extends StatefulWidget {
  final int cardId;
  final String title;
  final bool isSelected;
  final List<MenuPermissionItem> menus;
  final VoidCallback onToggleSelection;
  final void Function(int menuId, String permission, bool value)
      onMenuPermissionChanged;
  final void Function(bool value) onToggleAllPermissions;

  const RoleMenuAccessCard({
    super.key,
    required this.cardId,
    required this.title,
    required this.isSelected,
    required this.menus,
    required this.onToggleSelection,
    required this.onMenuPermissionChanged,
    required this.onToggleAllPermissions,
  });

  @override
  State<RoleMenuAccessCard> createState() => _RoleMenuAccessCardState();
}

class _RoleMenuAccessCardState extends State<RoleMenuAccessCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final accent =
        widget.cardId == 0 ? const Color(0xFFE11D48) : context.primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: context.cardBackground,
        border: Border.all(
          color: widget.isSelected ? accent : context.outlineVariant,
          width: widget.isSelected ? 1.6 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: widget.onToggleSelection,
            title: Text(
              widget.title,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
            trailing: IconButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(
                _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.all(12),
              child: MenuPermissionTable(
                menus: widget.menus,
                onPermissionChanged: widget.onMenuPermissionChanged,
                onToggleAll: (_, value) =>
                    widget.onToggleAllPermissions(value),
              ),
            ),
        ],
      ),
    );
  }
}
