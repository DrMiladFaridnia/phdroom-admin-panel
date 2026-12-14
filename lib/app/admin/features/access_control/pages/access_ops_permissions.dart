// تب‌های فضای کنترل دسترسی — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:audit_trail/audit_trail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AccessOpsTabId {
  roles,
  securityEvents,
}

class AccessOpsTabSpec {
  const AccessOpsTabSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final AccessOpsTabId id;
  final String label;
  final IconData icon;

  /// برای تب نقش‌ها خالی می‌ماند و از PermissionCache مسیر منو استفاده می‌شود.
  final List<String> viewCodes;
  final List<String> manageCodes;
}

const accessOpsTabSpecs = <AccessOpsTabSpec>[
  AccessOpsTabSpec(
    id: AccessOpsTabId.roles,
    label: 'مدیریت نقش‌ها',
    icon: Icons.shield_outlined,
    viewCodes: [],
    manageCodes: [],
  ),
  AccessOpsTabSpec(
    id: AccessOpsTabId.securityEvents,
    label: 'رویدادهای امنیتی',
    icon: Icons.warning_amber_outlined,
    viewCodes: [
      AuditTrailActions.viewSecurityEvents,
      AuditTrailActions.handleSecurityEvents,
    ],
    manageCodes: [AuditTrailActions.handleSecurityEvents],
  ),
];

/// [canViewRolesMenu] از PermissionCache مسیر `/access/roles`.
List<AccessOpsTabSpec> visibleAccessOpsTabs(
  WidgetRef ref, {
  required bool canViewRolesMenu,
}) {
  return [
    for (final tab in accessOpsTabSpecs)
      if (tab.id == AccessOpsTabId.roles
          ? canViewRolesMenu
          : ref.canAnyAction(tab.viewCodes))
        tab,
  ];
}

int accessOpsVisibleIndexFor(
  List<AccessOpsTabSpec> visible,
  AccessOpsTabId prefer,
) {
  if (visible.isEmpty) return 0;
  final i = visible.indexWhere((t) => t.id == prefer);
  return i < 0 ? 0 : i;
}
