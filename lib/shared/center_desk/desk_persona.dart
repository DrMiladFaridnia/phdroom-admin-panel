import 'package:centers/centers.dart';

import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';

enum DeskPersona { manager, receptionist, counselor }

DeskPersona resolveDeskPersona(
  Iterable<RoleModel> roles, {
  Iterable<CenterRoleMappingRow> mappings = const [],
}) {
  final roleIds = roles.map((r) => r.id).toSet();
  final codes = roles.map((r) => r.code.toLowerCase()).toSet();

  int? mappedId(String operational) {
    for (final m in mappings) {
      if (m.operationalCode == operational && m.roleId != null) {
        return m.roleId;
      }
    }
    return null;
  }

  final counselorMapped = mappedId('counselor');
  final receptionMapped = mappedId('receptionist');
  final financeMapped = mappedId('finance_manager');
  final supervisorMapped = mappedId('supervisor');

  if (counselorMapped != null &&
      roleIds.contains(counselorMapped) &&
      !codes.contains('center_admin') &&
      !codes.contains('org_admin')) {
    return DeskPersona.counselor;
  }
  if (receptionMapped != null && roleIds.contains(receptionMapped)) {
    return DeskPersona.receptionist;
  }
  if (financeMapped != null && roleIds.contains(financeMapped)) {
    return DeskPersona.manager;
  }
  if (supervisorMapped != null && roleIds.contains(supervisorMapped)) {
    return DeskPersona.manager;
  }

  if (codes.contains('center_admin') ||
      codes.contains('manager') ||
      codes.contains('org_admin')) {
    return DeskPersona.manager;
  }
  if (codes.contains('reception') || codes.contains('secretary')) {
    return DeskPersona.receptionist;
  }
  if (codes.contains('provider') || codes.contains('counselor')) {
    return DeskPersona.counselor;
  }
  return DeskPersona.manager;
}
