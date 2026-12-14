// lib/app/pages/regions/components/_menu_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) — Accessible menu tree.
// ساختار یکسان با discounts_admin_dialogs: شل مشترک + لیست درختی منوها.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

/// بازکردن دیالوگ درخت منوهای قابل دسترس روی شل مشترک.
/// هنگام انتخاب یک آیتمِ قابل‌کلیک، دیالوگ بسته شده و [onMenuItemSelected]
/// با منوی انتخاب‌شده صدا زده می‌شود.
Future<void> showAccessibleMenuDialog(
  BuildContext context, {
  required List<MenuModel> menuTree,
  required void Function(MenuModel menu) onMenuItemSelected,
  String title = 'منوهای قابل دسترس',
}) {
  return showAdminDialog<void>(
    context,
    title: title,
    subtitle: 'منویی را برای ورود انتخاب کنید',
    icon: Icons.menu_rounded,
    width: 480,
    height: 620,
    body: _MenuTree(
      menuTree: menuTree,
      onMenuItemSelected: (menu) {
        Navigator.of(context, rootNavigator: true).pop();
        onMenuItemSelected(menu);
      },
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _MenuTree extends StatelessWidget {
  const _MenuTree({
    required this.menuTree,
    required this.onMenuItemSelected,
  });

  final List<MenuModel> menuTree;
  final void Function(MenuModel menu) onMenuItemSelected;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 4),
      children: menuTree
          .map((menu) => _buildMenuItem(context, menu))
          .toList(),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    MenuModel menu, {
    int level = 0,
  }) {
    final theme = Theme.of(context);
    final hasChildren = menu.children.isNotEmpty;

    final leading = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        menu.iconData ?? Icons.menu,
        color: theme.colorScheme.primary,
        size: level == 0 ? 20 : 18,
      ),
    );

    if (hasChildren) {
      return Padding(
        padding: EdgeInsets.only(right: level * 18.0),
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            childrenPadding: EdgeInsets.zero,
            iconColor: theme.colorScheme.primary,
            collapsedIconColor: theme.colorScheme.onTertiaryContainer
                .withOpacity(.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            leading: leading,
            title: Text(
              menu.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: DialogKit.font,
                fontWeight: FontWeight.w600,
                fontSize: level == 0 ? 15 : 14,
              ),
            ),
            children: [
              Container(
                margin: const EdgeInsets.only(right: 18),
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(
                      color: theme.colorScheme.outline.withOpacity(.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  children: menu.children
                      .map(
                        (child) => _buildMenuItem(
                          context,
                          child,
                          level: level + 1,
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(right: level * 18.0),
      child: ListTile(
        leading: leading,
        title: Text(
          menu.title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: DialogKit.font,
            fontWeight: FontWeight.w500,
            fontSize: level == 0 ? 15 : 14,
            color: level == 0
                ? null
                : theme.colorScheme.onSurface.withOpacity(.85),
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        hoverColor: theme.colorScheme.primary.withOpacity(.05),
        onTap: menu.isClickable
            ? () => onMenuItemSelected(menu)
            : null,
      ),
    );
  }
}
