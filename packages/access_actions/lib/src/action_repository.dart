import 'action_models.dart';

class AccessActionsRepository {
  const AccessActionsRepository();

  List<String> userActionCodes(Map<String, dynamic>? data) {
    final raw = data?['actions'];
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  List<RoleActionRow> roleActionRows(Map<String, dynamic>? data) {
    final raw = data?['actions'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => RoleActionRow.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.code.isNotEmpty)
        .toList();
  }
}
