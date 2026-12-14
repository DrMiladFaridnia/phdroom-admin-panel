// lib/app/models/course/certificate_models.dart
//
// مدل‌های سیستم گواهینامه (Template/Field/Element/Certificate) — LMS
// هم‌راستا با بک‌اند Django (course/api/serializers/certificate.py)
//
// Contract بک‌اند:
//   CertificateTemplateList: {id, title, description, background, width, height,
//     orientation, status(draft/active/archived), is_default, version,
//     elements_count, fields_count, center_id, region_id}
//   CertificateTemplateDetail: + fields[] + elements[]
//   CertificateTemplateField: {id, field_key, label, source, data_type,
//     is_required, placeholder, default_value}
//   CertificateTemplateElement: {element_type(text/dynamic_text/image/qr_code),
//     name, field_key, text, image(url) / image_data(base64 write-only),
//     x/y/width/height(0..1), rotation, z_index, is_required, visible, locked, style}
//   Layout PUT: {elements[], version?} → {created[], updated[], deleted_count, version}
//   Certificate: {id, certificate_number, enrollment, verification_code, status,
//     issued_at, template, snapshot_data, has_file}

// ============================================================
// 🖼 CertificateTemplate
// ============================================================

class CertificateTemplateModel {
  final int id;
  final String title;
  final String description;
  final String? background;
  final int width;
  final int height;
  final String orientation; // portrait / landscape
  final String status; // draft / active / archived
  final bool isDefault;
  final int version; // Revision چیدمان — برای Conflict Handling
  final int elementsCount;
  final int fieldsCount;
  final int? centerId;
  final int? regionId;
  final DateTime? updatedAt;

  const CertificateTemplateModel({
    required this.id,
    required this.title,
    this.description = '',
    this.background,
    this.width = 595,
    this.height = 842,
    this.orientation = 'portrait',
    this.status = 'draft',
    this.isDefault = false,
    this.version = 1,
    this.elementsCount = 0,
    this.fieldsCount = 0,
    this.centerId,
    this.regionId,
    this.updatedAt,
  });

  factory CertificateTemplateModel.fromJson(Map<String, dynamic> json) {
    return CertificateTemplateModel(
      id: _toInt(json['id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      background: json['background']?.toString(),
      width: _toInt(json['width']) ?? 595,
      height: _toInt(json['height']) ?? 842,
      orientation: (json['orientation'] ?? 'portrait').toString(),
      status: (json['status'] ?? 'draft').toString(),
      isDefault: _toBool(json['is_default']),
      version: _toInt(json['version']) ?? 1,
      elementsCount: _toInt(json['elements_count']) ?? 0,
      fieldsCount: _toInt(json['fields_count']) ?? 0,
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      updatedAt: _toDate(json['updated_at']),
    );
  }

  bool get isActive => status == 'active';
  bool get isLandscape => orientation == 'landscape';

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'فعال';
      case 'archived':
        return 'بایگانی';
      default:
        return 'پیش‌نویس';
    }
  }
}

// ============================================================
// 🏷 CertificateTemplateField
// ============================================================

class CertificateFieldModel {
  final int? id;
  final String fieldKey;
  final String label;
  final String source;
  final String dataType; // text/date/number
  final bool isRequired;
  final String? placeholder;
  final String defaultValue; // فیلدهای custom

  const CertificateFieldModel({
    this.id,
    required this.fieldKey,
    required this.label,
    required this.source,
    this.dataType = 'text',
    this.isRequired = false,
    this.placeholder,
    this.defaultValue = '',
  });

  factory CertificateFieldModel.fromJson(Map<String, dynamic> json) {
    return CertificateFieldModel(
      id: _toInt(json['id']),
      fieldKey: (json['field_key'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      dataType: (json['data_type'] ?? 'text').toString(),
      isRequired: _toBool(json['is_required']),
      placeholder: json['placeholder']?.toString(),
      defaultValue: (json['default_value'] ?? '').toString(),
    );
  }

  bool get isCustom => source == 'custom';

  Map<String, dynamic> toWriteJson() => {
        'field_key': fieldKey,
        'label': label,
        'source': source,
        'data_type': dataType,
        'is_required': isRequired,
        if (placeholder != null) 'placeholder': placeholder,
        if (defaultValue.isNotEmpty) 'default_value': defaultValue,
      };

  /// نام فارسی برای نمایش در Designer به‌صورت {{...}}
  String get placeholderLabel =>
      placeholder != null && placeholder!.isNotEmpty
          ? placeholder!
          : label.isEmpty
              ? fieldKey
              : label;
}

// ============================================================
// 🧩 CertificateTemplateElement
// ============================================================

class CertificateElementModel {
  final int? id;
  final String elementType; // text / dynamic_text / image / qr_code
  final String name;
  final String? fieldKey;
  final String? text;
  final String? image; // URL خواندن از بک‌اند
  final String? imageData; // base64 فقط نوشتن (Write-only در Layout)
  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation;
  final int zIndex;
  final bool isRequired;
  final bool visible;
  final bool locked;
  final Map<String, dynamic> style;

  const CertificateElementModel({
    this.id,
    required this.elementType,
    this.name = '',
    this.fieldKey,
    this.text,
    this.image,
    this.imageData,
    this.x = 0,
    this.y = 0,
    this.width = 0.3,
    this.height = 0.05,
    this.rotation = 0,
    this.zIndex = 0,
    this.isRequired = false,
    this.visible = true,
    this.locked = false,
    this.style = const {},
  });

  factory CertificateElementModel.fromJson(Map<String, dynamic> json) {
    return CertificateElementModel(
      id: _toInt(json['id']),
      elementType: (json['element_type'] ?? 'text').toString(),
      name: (json['name'] ?? '').toString(),
      fieldKey: json['field_key']?.toString(),
      text: json['text']?.toString(),
      image: json['image']?.toString(),
      x: _toDouble(json['x']),
      y: _toDouble(json['y']),
      width: _toDouble(json['width']),
      height: _toDouble(json['height']),
      rotation: _toDouble(json['rotation']),
      zIndex: _toInt(json['z_index']) ?? 0,
      isRequired: _toBool(json['is_required']),
      visible: json['visible'] == null ? true : _toBool(json['visible']),
      locked: _toBool(json['locked']),
      style: json['style'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['style'] as Map)
          : const {},
    );
  }

  bool get isDynamic => elementType == 'dynamic_text';
  bool get isImage => elementType == 'image';
  bool get isQr => elementType == 'qr_code';

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'element_type': elementType,
        'name': name,
        if (fieldKey != null && fieldKey!.isNotEmpty) 'field_key': fieldKey,
        if (text != null) 'text': text,
        if (imageData != null && imageData!.isNotEmpty) 'image_data': imageData,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'rotation': rotation,
        'z_index': zIndex,
        'is_required': isRequired,
        'visible': visible,
        'locked': locked,
        'style': style,
      };

  CertificateElementModel copyWith({
    int? id,
    String? elementType,
    String? name,
    String? fieldKey,
    String? text,
    String? image,
    String? imageData,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    int? zIndex,
    bool? isRequired,
    bool? visible,
    bool? locked,
    Map<String, dynamic>? style,
  }) {
    return CertificateElementModel(
      id: id ?? this.id,
      elementType: elementType ?? this.elementType,
      name: name ?? this.name,
      fieldKey: fieldKey ?? this.fieldKey,
      text: text ?? this.text,
      image: image ?? this.image,
      imageData: imageData ?? this.imageData,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      isRequired: isRequired ?? this.isRequired,
      visible: visible ?? this.visible,
      locked: locked ?? this.locked,
      style: style ?? this.style,
    );
  }

  /// نمایش متن در Designer — برای dynamic_text به‌صورت placeholder
  String get displayText {
    if (isDynamic) return fieldKey ?? '';
    return text ?? '';
  }
}

// ============================================================
// 🧾 Certificate (صادرشده)
// ============================================================

class CertificateModel {
  final int id;
  final String certificateNumber;
  final String verificationCode;
  final String status; // issued / revoked
  final DateTime? issuedAt;
  final int? templateId;
  final int? enrollmentId;
  final int? courseId;
  final String? courseTitle;
  final String? studentName;
  final Map<String, dynamic>? snapshot;
  final bool hasFile;
  final DateTime? revokedAt;
  final String? revocationReason;

  const CertificateModel({
    required this.id,
    required this.certificateNumber,
    required this.verificationCode,
    required this.status,
    this.issuedAt,
    this.templateId,
    this.enrollmentId,
    this.courseId,
    this.courseTitle,
    this.studentName,
    this.snapshot,
    this.hasFile = false,
    this.revokedAt,
    this.revocationReason,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    final snap = json['snapshot_data'];
    final values = snap is Map<String, dynamic> ? snap['values'] : null;
    return CertificateModel(
      id: _toInt(json['id']) ?? 0,
      certificateNumber: (json['certificate_number'] ?? '').toString(),
      verificationCode: (json['verification_code'] ?? '').toString(),
      status: (json['status'] ?? 'issued').toString(),
      issuedAt: _toDate(json['issued_at']),
      templateId: _toInt(json['template']),
      enrollmentId: _toInt(json['enrollment']),
      courseId: _toInt(json['course_id']),
      courseTitle: (json['enrollment_course'] ?? json['course_title'])
          ?.toString(),
      studentName: (json['student_name'] ??
              (values is Map ? values['user_name'] : null))
          ?.toString(),
      snapshot: snap is Map<String, dynamic> ? snap : null,
      hasFile: _toBool(json['has_file']),
      revokedAt: _toDate(json['revoked_at']),
      revocationReason: json['revocation_reason']?.toString(),
    );
  }

  bool get isIssued => status == 'issued';
  bool get isRevoked => status == 'revoked';

  String get statusLabel => isIssued ? 'صادره' : 'باطل‌شده';
}

// ============================================================
// 🔧 Helpers
// ============================================================

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return v?.toString() == 'true' || v?.toString() == 'True';
}