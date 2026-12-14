class RoleActionRow {
  const RoleActionRow({
    required this.code,
    required this.title,
    required this.module,
    required this.dataClass,
    required this.allowed,
  });

  final String code;
  final String title;
  final String module;
  final String dataClass;
  final bool allowed;

  factory RoleActionRow.fromJson(Map<String, dynamic> json) {
    return RoleActionRow(
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? json['title_fa']?.toString() ?? '',
      module: json['module']?.toString() ?? '',
      dataClass: json['data_class']?.toString() ?? 'admin',
      allowed: json['allowed'] == true,
    );
  }
}
