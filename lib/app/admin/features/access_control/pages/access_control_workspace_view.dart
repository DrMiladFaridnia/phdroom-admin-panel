// Admin · کاربران و کنترل دسترسی — شل دو تب
// (مدیریت نقش‌ها | رویدادهای امنیتی) + دکمهٔ نگاشت نقش‌های مرکز

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/audit_trail/pages/security_events_view.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/access_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/center_role_mapping_dialog.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_list_view.dart';

class AccessControlWorkspaceView extends ConsumerStatefulWidget {
  const AccessControlWorkspaceView({
    super.key,
    this.initialTab = 0,
  });

  /// 0 = مدیریت نقش‌ها، 1 = رویدادهای امنیتی
  final int initialTab;

  @override
  ConsumerState<AccessControlWorkspaceView> createState() =>
      _AccessControlWorkspaceViewState();
}

class _AccessControlWorkspaceViewState
    extends ConsumerState<AccessControlWorkspaceView> {
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, accessOpsTabSpecs.length - 1);
  }

  @override
  void didUpdateWidget(covariant AccessControlWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = widget.initialTab.clamp(0, accessOpsTabSpecs.length - 1);
    }
  }

  bool get _canViewRolesMenu {
    final perms = p.Provider.of<PermissionCacheProvider>(context);
    if (!perms.isLoaded) return false;
    return perms.canView('/access/roles');
  }

  bool get _canMapRoles {
    final perms = p.Provider.of<PermissionCacheProvider>(context, listen: false);
    if (!perms.isLoaded) return false;
    return perms.canEdit('/access/roles') || perms.canAdd('/access/roles');
  }

  Future<void> _openRoleMapping() async {
    await showCenterRoleMappingDialog(context, canManage: _canMapRoles);
  }

  Widget _tabBody(AccessOpsTabSpec tab) {
    return switch (tab.id) {
      AccessOpsTabId.roles => const RoleListView(),
      AccessOpsTabId.securityEvents => const SecurityEventsView(),
    };
  }

  Widget _noAccess() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AdminTokens.border),
              boxShadow: AdminTokens.softShadow(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: AdminTokens.blue.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 14),
                Text(
                  'دسترسی ندارید',
                  style: AdminText.ts(18, FontWeight.w900, AdminTokens.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  'برای مدیریت نقش‌ها یا رویدادهای امنیتی مجوزی ندارید.',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleTabs = visibleAccessOpsTabs(
      ref,
      canViewRolesMenu: _canViewRolesMenu,
    );
    if (visibleTabs.isEmpty) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: _noAccess(),
      );
    }

    final prefer = _tab == 1 ? AccessOpsTabId.securityEvents : AccessOpsTabId.roles;
    var visibleIndex = accessOpsVisibleIndexFor(visibleTabs, prefer);
    final activeId = visibleTabs[visibleIndex].id;
    final activeOriginal = activeId == AccessOpsTabId.securityEvents ? 1 : 0;
    if (_tab != activeOriginal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tab != activeOriginal) setState(() => _tab = activeOriginal);
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AdminFilterBar(
            narrow: true,
            children: [
              for (var i = 0; i < visibleTabs.length; i++)
                _TabPill(
                  label: visibleTabs[i].label,
                  icon: visibleTabs[i].icon,
                  selected: visibleIndex == i,
                  onTap: () => setState(() {
                    _tab = visibleTabs[i].id == AccessOpsTabId.securityEvents
                        ? 1
                        : 0;
                  }),
                ),
              if (activeId == AccessOpsTabId.roles &&
                  _canMapRoles &&
                  isTabanCenter(
                    p.Provider.of<CenterProvider>(context, listen: true)
                        .centerId,
                  ))
                AdminButton(
                  label: 'نگاشت نقش‌های مرکز',
                  icon: Icons.account_tree_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: _openRoleMapping,
                ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: visibleIndex,
            children: [
              for (final tab in visibleTabs) _tabBody(tab),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AdminTokens.blue : AdminTokens.muted;
    final bg = selected ? AdminTokens.bluePale : Colors.transparent;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
            border: Border.all(
              color: selected
                  ? AdminTokens.blue.withValues(alpha: 0.35)
                  : AdminTokens.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: AdminText.ts(13.5, FontWeight.w700, fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
