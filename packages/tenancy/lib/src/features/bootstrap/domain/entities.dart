class CenterBootstrapData {
  const CenterBootstrapData({
    required this.centerId,
    required this.regionId,
    required this.centerCode,
    required this.name,
    required this.logo,
    required this.primaryColor,
    required this.secondaryColor,
    required this.modules,
  });

  final int centerId;
  final int regionId;
  final String centerCode;
  final String name;
  final String logo;
  final String primaryColor;
  final String secondaryColor;
  final List<BootstrapModuleRow> modules;

  factory CenterBootstrapData.fromJson(Map<String, dynamic> json) {
    return CenterBootstrapData(
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      centerCode: (json['center_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      logo: (json['logo'] as String?) ?? '',
      primaryColor: (json['primary_color'] as String?) ?? '',
      secondaryColor: (json['secondary_color'] as String?) ?? '',
      modules: (json['modules'] as List?)
              ?.whereType<Map>()
              .map(
                (e) => BootstrapModuleRow.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList() ??
          const [],
    );
  }
}

class BootstrapModuleRow {
  const BootstrapModuleRow({
    required this.moduleName,
    required this.isActive,
    required this.isAvailable,
  });

  final String moduleName;
  final bool isActive;
  final bool isAvailable;

  factory BootstrapModuleRow.fromJson(Map<String, dynamic> json) {
    return BootstrapModuleRow(
      moduleName: (json['module_name'] as String?) ?? '',
      isActive: json['is_active'] != false,
      isAvailable: json['is_available'] != false,
    );
  }
}
