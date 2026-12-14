class CrmTagData {
  const CrmTagData({
    required this.id,
    required this.name,
    required this.color,
    required this.centerId,
    required this.regionId,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String color;
  final int centerId;
  final int regionId;
  final String? createdAt;
  final String? updatedAt;

  factory CrmTagData.fromJson(Map<String, dynamic> json) {
    return CrmTagData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      color: (json['color'] as String?) ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toCreateBody() => {
        'name': name,
        'color': color,
      };
}

class CrmContactListData {
  const CrmContactListData({
    required this.id,
    required this.name,
    required this.description,
    required this.memberRefs,
    required this.tagIds,
    required this.centerId,
    required this.regionId,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String description;
  final List<Map<String, dynamic>> memberRefs;
  final List<int> tagIds;
  final int centerId;
  final int regionId;
  final String? createdAt;
  final String? updatedAt;

  factory CrmContactListData.fromJson(Map<String, dynamic> json) {
    return CrmContactListData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      memberRefs: _memberRefs(json['member_refs']),
      tagIds: _tagIds(json['tag_ids']),
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toCreateBody() => {
        'name': name,
        'description': description,
        'member_refs': memberRefs,
        'tag_ids': tagIds,
      };
}

List<Map<String, dynamic>> _memberRefs(dynamic raw) {
  if (raw is! List) return const [];
  final rows = <Map<String, dynamic>>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final row = <String, dynamic>{};
    final customerId = item['customer_id'];
    final userId = item['user_id'];
    if (customerId is num) row['customer_id'] = customerId.toInt();
    if (userId is num) row['user_id'] = userId.toInt();
    if (row.isNotEmpty) rows.add(row);
  }
  return rows;
}

List<int> _tagIds(dynamic raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is num) item.toInt(),
  ];
}
