// lib/app/models/matchmaking/workflow_models.dart
// مدل‌های معماری گردش‌کار پیکربندی‌پذیر. ترتیب و قاعده‌ها در این فایل‌ها
// وجود ندارند — همه از `settings_schema` و پرچم‌های خود بک‌اند خوانده می‌شود.

/// یک کلید از Schema تنظیمات یک ویژگی (bool یا choice).
class WorkflowSettingField {
  const WorkflowSettingField({
    required this.key,
    required this.type,
    this.value,
    this.choices = const [],
  });

  final String key;

  /// 'bool' | 'choice' — بک‌اند نوع رندرر تنظیمات را تعیین می‌کند.
  final String type;
  final Object? value;
  final List<String> choices;

  bool get isBool => type == 'bool';

  static List<WorkflowSettingField> parseList(
    dynamic raw, {
    Map<String, dynamic> values = const {},
  }) {
    final rows = raw is List ? raw : const [];
    return [
      for (final j in rows)
        if (j is Map)
          WorkflowSettingField(
            key: '${j['key'] ?? ''}',
            type: '${j['type'] ?? 'bool'}',
            value: values['${j['key'] ?? ''}'],
            choices: [
              for (final c in
                  (j['choices'] is List ? j['choices'] as List : const []))
                '$c',
            ],
          ),
    ];
  }
}

/// ویژگی گردش‌کار (سطح مرجع، در صفحهٔ «مدیریت ویژگی‌ها» نمایش داده می‌شود).
class WorkflowFeatureModel {
  const WorkflowFeatureModel({
    required this.id,
    required this.code,
    required this.title,
    required this.placementType,
    required this.placementLabel,
    required this.canAssignRole,
    required this.defaultPosition,
    required this.isActive,
    required this.isLocked,
    required this.isMovable,
    required this.mandatory,
    required this.settingsSchema,
    this.defaultSettings = const {},
  });

  final int id;
  final String code;
  final String title;
  final String placementType;
  final String placementLabel;
  final bool canAssignRole;
  final int defaultPosition;
  final bool isActive;
  final bool isLocked;
  final bool isMovable;
  final bool mandatory;
  final List<WorkflowSettingField> settingsSchema;
  final Map<String, dynamic> defaultSettings;

  bool get hasSettings => settingsSchema.isNotEmpty;

  factory WorkflowFeatureModel.fromJson(Map<String, dynamic> j) =>
      WorkflowFeatureModel(
        id: _i(j['id']),
        code: _s(j['code']),
        title: _s(j['title']),
        placementType: _s(j['placement_type']),
        placementLabel: _s(j['placement_label']),
        canAssignRole: _b(j['can_assign_role']),
        defaultPosition: _i(j['default_position']),
        isActive: _b(j['is_active']),
        isLocked: _b(j['is_locked']),
        isMovable: _b(j['is_movable']),
        mandatory: _b(j['mandatory']),
        settingsSchema: WorkflowSettingField.parseList(
          j['settings_schema'],
          values: _map(j['default_settings']),
        ),
        defaultSettings: _map(j['default_settings']),
      );
}

/// مرحلهٔ یک گردش‌کار در جای خودش (ترتیب + نقش + تنظیمات).
class WorkflowStepModel {
  const WorkflowStepModel({
    required this.position,
    required this.featureCode,
    required this.featureTitle,
    required this.placementType,
    required this.isLocked,
    required this.isMovable,
    required this.canAssignRole,
    required this.enabled,
    required this.roleId,
    required this.roleName,
    required this.settings,
    required this.settingsSchema,
  });

  final int position;
  final String featureCode;
  final String featureTitle;
  final String placementType;
  final bool isLocked;
  final bool isMovable;
  final bool canAssignRole;
  final bool enabled;
  final int? roleId;
  final String roleName;
  final Map<String, dynamic> settings;
  final List<WorkflowSettingField> settingsSchema;

  bool get hasSettings => settingsSchema.isNotEmpty;

  Map<String, dynamic> toPayload() => {
    'feature': featureCode,
    'enabled': enabled,
    'role_id': roleId,
    'settings': settings,
  };

  WorkflowStepModel copyWith({
    int? position,
    bool? enabled,
    int? Function()? roleId,
    Map<String, dynamic>? settings,
  }) => WorkflowStepModel(
    position: position ?? this.position,
    featureCode: featureCode,
    featureTitle: featureTitle,
    placementType: placementType,
    isLocked: isLocked,
    isMovable: isMovable,
    canAssignRole: canAssignRole,
    enabled: enabled ?? this.enabled,
    roleId: roleId == null ? this.roleId : roleId(),
    roleName: roleName,
    settings: settings ?? this.settings,
    settingsSchema: settingsSchema,
  );

  factory WorkflowStepModel.fromJson(Map<String, dynamic> j) {
    final settings = j['settings'] is Map<String, dynamic>
        ? j['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return WorkflowStepModel(
      position: _i(j['position']),
      featureCode: _s(j['feature_code']),
      featureTitle: _s(j['feature_title']),
      placementType: _s(j['placement_type']),
      isLocked: _b(j['is_locked']),
      isMovable: _b(j['is_movable']),
      canAssignRole: _b(j['can_assign_role']),
      enabled: _b(j['enabled'], or: true),
      roleId: j['role_id'] == null ? null : _i(j['role_id']),
      roleName: _s(j['role_name']),
      settings: settings,
      settingsSchema: WorkflowSettingField.parseList(
        j['settings_schema'],
        values: settings,
      ),
    );
  }
}

/// لانهٔ نقشی که مرحلهٔ خطی ندارد (مدیر سامانه / بالینی).
/// برچسب و کلید از بک‌اند می‌آید؛ فرانت هیچ چیزی hard-code نمی‌کند.
class WorkflowRoleSlotModel {
  const WorkflowRoleSlotModel({
    required this.key,
    required this.label,
    this.roleId,
    this.roleName = '',
    this.roleCode = '',
  });

  final String key;
  final String label;
  final int? roleId;
  final String roleName;

  /// کدِ مشتق‌شدهٔ نقش (`manager`/`clinical`) — فقط برای نمایش.
  final String roleCode;

  factory WorkflowRoleSlotModel.fromJson(Map<String, dynamic> j) =>
      WorkflowRoleSlotModel(
        key: _s(j['key']),
        label: _s(j['label']),
        roleId: j['role_id'] == null ? null : _i(j['role_id']),
        roleName: _s(j['role_name']),
        roleCode: _s(j['role_code']),
      );

  static List<WorkflowRoleSlotModel> listFrom(dynamic raw) => [
    for (final j in (raw is List ? raw : const []))
      if (j is Map<String, dynamic>) WorkflowRoleSlotModel.fromJson(j),
  ];
}

/// گردش‌کار با مراحل مرتب‌شده.
class WorkflowModel {
  const WorkflowModel({
    required this.id,
    required this.title,
    required this.centerId,
    required this.regionId,
    required this.scopeLabel,
    required this.isActive,
    required this.isGlobal,
    required this.isRegionScoped,
    required this.isCenterScoped,
    required this.stepCount,
    required this.inUse,
    required this.steps,
    this.roleSlots = const [],
    this.replacesOlder = false,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final int centerId;
  final int regionId;
  final String scopeLabel;
  final bool isActive;
  final bool isGlobal;
  final bool isRegionScoped;
  final bool isCenterScoped;
  final int stepCount;
  final bool inUse;
  final List<WorkflowStepModel> steps;

  /// لانه‌های نقشِ بدون مرحله (مدیر سامانه / بالینی) — از بک‌اند می‌آید.
  final List<WorkflowRoleSlotModel> roleSlots;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// فقط در پاسخ نوشتن برمی‌گردد: جای خود ویرایش نشد، نسخهٔ تازه ساخته شد.
  final bool replacesOlder;

  int get enabledCount => steps.where((s) => s.enabled).length;

  List<WorkflowStepModel> get enabledSteps =>
      steps.where((s) => s.enabled).toList();

  static WorkflowModel fromJson(Map<String, dynamic> j) => WorkflowModel(
    id: _i(j['id']),
    title: _s(j['title']),
    centerId: _i(j['center_id'], or: -1),
    regionId: _i(j['region_id'], or: -1),
    scopeLabel: _s(j['scope_label']),
    isActive: _b(j['is_active']),
    isGlobal: _b(j['is_global']),
    isRegionScoped: _b(j['is_region_scoped']),
    isCenterScoped: _b(j['is_center_scoped']),
    stepCount: _i(j['step_count']),
    inUse: _b(j['in_use']),
    roleSlots: WorkflowRoleSlotModel.listFrom(j['role_slots']),
    steps: [
      for (final s in (j['steps'] is List ? j['steps'] as List : const []))
        if (s is Map<String, dynamic>) WorkflowStepModel.fromJson(s),
    ],
    createdAt: _dt(j['created_at']),
    updatedAt: _dt(j['updated_at']),
    replacesOlder: _b(j['replaced']),
  );

  static List<WorkflowModel> listFrom(dynamic raw) => [
    for (final j in (raw is List ? raw : const []))
      if (j is Map<String, dynamic>) WorkflowModel.fromJson(j),
  ];
}

/// نتیجهٔ «گردش‌کار مؤثر» یک مرکز + پرچم ارث‌بری.
class EffectiveWorkflow {
  const EffectiveWorkflow({
    required this.centerId,
    required this.inherited,
    required this.source,
    this.workflow,
  });

  final int centerId;
  final bool inherited;
  final String source;
  final WorkflowModel? workflow;

  factory EffectiveWorkflow.fromJson(Map<String, dynamic> j) =>
      EffectiveWorkflow(
        centerId: _i(j['center_id'], or: -1),
        inherited: _b(j['inherited']),
        source: _s(j['source']),
        workflow: j['workflow'] is Map<String, dynamic>
            ? WorkflowModel.fromJson(j['workflow'] as Map<String, dynamic>)
            : null,
      );
}

/// نقش مسئول قابل انتخاب در دامنهٔ گردش‌کار.
class WorkflowRoleOption {
  const WorkflowRoleOption({
    required this.id,
    required this.name,
    this.code = '',
  });

  final int id;
  final String name;
  final String code;

  factory WorkflowRoleOption.fromJson(Map<String, dynamic> j) =>
      WorkflowRoleOption(
        id: _i(j['id']),
        name: _s(j['name']),
        code: _s(j['code']),
      );

  static List<WorkflowRoleOption> listFrom(dynamic raw) => [
    for (final j in (raw is List ? raw : const []))
      if (j is Map<String, dynamic>) WorkflowRoleOption.fromJson(j),
  ];
}

/// خروجی `workflow/validate/` — همیشه داخل پاسخ ۲۰۰ می‌آید.
class WorkflowValidationResult {
  const WorkflowValidationResult({required this.valid, this.errors = const []});

  final bool valid;
  final List<String> errors;

  factory WorkflowValidationResult.fromJson(Map<String, dynamic> j) =>
      WorkflowValidationResult(
        valid: _b(j['valid'], or: false),
        errors: [
          for (final e in (j['errors'] is List ? j['errors'] as List : const []))
            '$e',
        ],
      );
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map<String, dynamic> ? v : const {};

int _i(dynamic v, {int or = 0}) => v is int ? v : int.tryParse('$v') ?? or;

bool _b(dynamic v, {bool or = false}) => v is bool ? v : or;

String _s(dynamic v) => v == null ? '' : '$v';

DateTime? _dt(dynamic v) => v is String ? DateTime.tryParse(v) : null;
