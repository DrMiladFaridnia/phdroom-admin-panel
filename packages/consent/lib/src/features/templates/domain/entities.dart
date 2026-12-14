class ConsentTemplateData {
  const ConsentTemplateData({
    required this.id,
    required this.code,
    required this.titleFa,
    required this.body,
    required this.version,
    required this.isActive,
    required this.centerId,
    required this.regionId,
    this.effectiveFrom,
    this.requiredForServices = const [],
  });

  final int id;
  final String code;
  final String titleFa;
  final String body;
  final int version;
  final bool isActive;
  final int centerId;
  final int regionId;
  final String? effectiveFrom;
  final List<String> requiredForServices;

  factory ConsentTemplateData.fromJson(Map<String, dynamic> json) {
    final services = json['required_for_services'];
    return ConsentTemplateData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] as String?) ?? '',
      titleFa: (json['title_fa'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      version: (json['version'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] != false,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      effectiveFrom: json['effective_from']?.toString(),
      requiredForServices: services is List
          ? services.map((e) => e.toString()).toList()
          : const [],
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'code': code,
        'title_fa': titleFa,
        'body': body,
        if (effectiveFrom != null) 'effective_from': effectiveFrom,
        'required_for_services': requiredForServices,
      };
}
