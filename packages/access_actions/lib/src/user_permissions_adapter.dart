class UserPermissionsActionsAdapter {
  UserPermissionsActionsAdapter._();

  static Set<String> codesFromRaw(Map<String, dynamic>? data) {
    if (data == null) return const {};
    final raw = data['actions'];
    if (raw is! List) return const {};
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet();
  }

  static Set<String> codesFromList(Iterable<String>? codes) {
    if (codes == null) return const {};
    return codes.where((e) => e.isNotEmpty).toSet();
  }
}
