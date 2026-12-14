// lib/app/models/matchmaking/case_workflow_runtime.dart
// وضعیت گردش‌کارِ **همین پرونده** — همان چیزی که از
// `workflow/case/<id>/current-step/` می‌آید.
//
// هیچ مرحله، ترتیب، عنوان نقش یا مجوزی در این فایل ساخته نمی‌شود؛ همه از
// پاسخ خوانده می‌شود. ویژگی‌ای که در گردش‌کار این پرونده نیست اصلاً در
// `steps` نمی‌آید، پس صفحه‌ای که از این مدل می‌خواند آن را حذف‌شده می‌بیند.

/// کد ویژگی‌های Macro — همان `WorkflowFeatureCode` بک‌اند.
/// فقط شناسهٔ خواندن `steps[]` است؛ هیچ متن و ترتیبی از این‌جا نمی‌آید.
abstract final class CaseFeature {
  static const registration = 'REGISTRATION';
  static const profileForm = 'PROFILE_FORM';
  static const aiChat = 'AI_CHAT';
  static const secretary = 'SECRETARY';
  static const mediator = 'MEDIATOR';
  static const counselor = 'COUNSELOR';
  static const matchmaking = 'MATCHMAKING';
  static const meeting = 'MEETING';
  static const finalResult = 'FINAL_RESULT';
}

/// یک مرحلهٔ Macro (ویژگی) از مسیر همین پرونده.
class CaseMacroStep {
  const CaseMacroStep({
    required this.code,
    required this.title,
    required this.position,
    required this.enabled,
    required this.isMandatory,
    required this.locked,
    required this.canAssignRole,
    required this.roleTitle,
    required this.settings,
    required this.status,
    required this.entryStep,
    required this.internalSteps,
    this.stepId = 0,
    this.roleId,
    this.isActor = false,
    this.isClinicalActor = false,
  });

  final int stepId;
  final String code;

  /// عنوان ویژگی از جدول `workflow_features` — منبع یگانهٔ متنی.
  final String title;
  final int position;
  final bool enabled;

  /// جایگاه غیراختیاری (شروع ثابت / اجباری / پایان ثابت).
  final bool isMandatory;

  /// جایگاه ثابت (شروع/پایان) → در UI جابه‌جا نمی‌شود.
  final bool locked;
  final bool canAssignRole;

  /// عنوان نقش مسئول این مرحله؛ None یعنی پیش‌فرض سامانه.
  final String roleTitle;
  final int? roleId;

  /// سرور گفته کاربر جاری نقشِ همین مرحله است (یا مدیر/سوپریوزر).
  /// فرانت هرگز کد نقش را خودش مقایسه نمی‌کند؛ منبع یگانه همین پرچم است.
  final bool isActor;

  /// نقش «بالینی» جداست، ولی مرحله‌های بالینی زیرمجموعهٔ Macro مشاورند و
  /// `isActor` مشاور هم برای آن‌ها True می‌شود؛ هاب بالینی باید همین پرچم
  /// را ملاک بگیرد تا مشاور عملیات بالینی را نبیند.
  final bool isClinicalActor;

  /// تنظیمات اعلام‌شدهٔ بک‌اند (پیش‌فرض‌ها همین‌جا اعمال شده‌اند).
  final Map<String, dynamic> settings;

  /// COMPLETED | ACTIVE | PENDING | SKIPPED
  final String status;

  /// وضعیت داخلی ورود این ویژگی و کل وضعیت‌های همان ویژگی.
  final String entryStep;
  final List<String> internalSteps;

  bool get isDone => status == 'COMPLETED';
  bool get isActive => status == 'ACTIVE';
  bool get isSkipped => status == 'SKIPPED';

  bool boolSetting(String key, {bool or = false}) =>
      settings[key] is bool ? settings[key] as bool : or;

  String stringSetting(String key, {String or = ''}) =>
      settings[key] == null ? or : '${settings[key]}';

  /// آیا این وضعیت داخلی متعلق به همین ویژگی است؟
  bool covers(String internalStep) => internalSteps.contains(internalStep);

  factory CaseMacroStep.fromJson(Map<String, dynamic> j) {
    final settings = j['settings'] is Map<String, dynamic>
        ? j['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return CaseMacroStep(
      stepId: _i(j['id']),
      code: _s(j['code']),
      title: _s(j['title']),
      position: _i(j['position']),
      enabled: _b(j['enabled'], or: true),
      isMandatory: _b(j['required']),
      locked: _b(j['locked']),
      canAssignRole: _b(j['can_assign_role']),
      roleTitle: _s(j['role_title']),
      roleId: j['role_id'] == null ? null : _i(j['role_id']),
      isActor: _b(j['is_actor']),
      isClinicalActor: _b(j['is_clinical_actor']),
      settings: settings,
      status: _s(j['status']) == '' ? 'PENDING' : _s(j['status']),
      entryStep: _s(j['entry_step']),
      internalSteps: [
        for (final s in (j['internal_steps'] is List
              ? j['internal_steps'] as List
              : const []))
          '$s',
      ],
    );
  }
}

/// یک اقدام مجاز کاربر روی پرونده (`actions[]`).
class CaseAction {
  const CaseAction({
    required this.code,
    required this.label,
    this.icon = '',
    this.feature = '',
  });

  final String code;
  final String label;
  final String icon;

  /// کد ویژگی Macro این اقدام (از سرور) — برای گروه‌بندی نقش‌محور.
  final String feature;

  factory CaseAction.fromJson(Map<String, dynamic> j) => CaseAction(
    code: _s(j['code']),
    label: _s(j['label']),
    icon: _s(j['icon']),
    feature: _s(j['feature']),
  );
}

/// پاسخ `current-step/` و (در شکل کوچک‌تر) پاسخ `advance/`.
class CaseWorkflowRuntime {
  const CaseWorkflowRuntime({
    required this.caseId,
    required this.internalStep,
    required this.internalStepLabel,
    required this.steps,
    required this.actions,
    required this.allowedSteps,
    required this.completed,
    required this.total,
    this.code,
    this.title,
    this.position,
    this.roleTitle,
    this.settings = const {},
    this.nextStep,
    this.workflowId,
    this.workflowActive,
    this.inherited = false,
  });

  final int caseId;

  /// وضعیت داخلی خام پرونده (`current_step` قدیمی) — فقط برای مقایسه.
  final String internalStep;

  /// عنوان فارسی همان وضعیت، از `get_current_step_display()`.
  final String internalStepLabel;

  final List<CaseMacroStep> steps;
  final List<CaseAction> actions;
  final List<String> allowedSteps;
  final int completed;
  final int total;

  /// کد/عنوان/جایگاه/نقش مرحلهٔ Macro جاری (None یعنی بیرون مسیر).
  final String? code;
  final String? title;
  final int? position;
  final String? roleTitle;
  final Map<String, dynamic> settings;
  final String? nextStep;
  final int? workflowId;
  final bool? workflowActive;
  final bool inherited;

  /// فقط ویژگی‌هایی که در گردش‌کار این پرونده‌اند (خاموش/SKIPPED حذف می‌شود).
  List<CaseMacroStep> get pathSteps =>
      steps.where((s) => s.enabled && !s.isSkipped).toList();

  /// مراحل فعال این پرونده که کاربر جاری نقشِ همان مرحله است.
  /// (پرچم `is_actor` را سرور با Role ثبت‌شده روی WorkflowStep مقایسه کرده.)
  List<CaseMacroStep> get actorSteps =>
      pathSteps.where((s) => s.isActor).toList();

  bool isActorFor(String featureCode) =>
      stepByCode(featureCode)?.isActor ?? false;

  /// عنوان نقش این ویژگی از گردش‌کار پرونده؛ نبودش = [or].
  String roleTitleFor(String featureCode, {String or = ''}) {
    final title = stepByCode(featureCode)?.roleTitle ?? '';
    return title.isEmpty ? or : title;
  }

  CaseMacroStep? stepByCode(String featureCode) {
    for (final s in steps) {
      if (s.code == featureCode) return s;
    }
    return null;
  }

  /// ویژگی در مسیر این پرونده و روشن است؟
  bool has(String featureCode) => stepByCode(featureCode)?.enabled ?? false;

  /// مرحلهٔ Macroای که وضعیت داخلی [internalStep] به آن تعلق دارد.
  CaseMacroStep? get stepForInternalStep {
    for (final s in pathSteps) {
      if (s.covers(internalStep)) return s;
    }
    return null;
  }

  CaseMacroStep? get currentStep {
    for (final s in pathSteps) {
      if (s.isActive) return s;
    }
    return stepForInternalStep;
  }

  /// عنوان نقش مسئولِ مرحلهٔ جاری — به‌جای هر نام hard-code شدهٔ پرسنلی.
  String get currentRoleTitle {
    final c = code;
    if (c != null) {
      final title = stepByCode(c)?.roleTitle ?? '';
      if (title.isNotEmpty) return title;
    }
    return roleTitle ?? '';
  }

  /// برچسب مرحلهٔ جاری: عنوان ویژگی، و اگر نبود عنوان وضعیت داخلی.
  String get currentTitle {
    final t = title ?? '';
    return t.isEmpty ? internalStepLabel : t;
  }

  String get informationDisplay {
    final m = stepByCode('MATCHMAKING');
    return m?.stringSetting('information_display', or: 'FULL') ?? 'FULL';
  }

  /// نمایش کامل مشخصات طرف مقابل؛ خلاصه یعنی بک‌اند جزئیات را حذف کرده.
  bool get showsFullInformation => informationDisplay == 'FULL';

  /// اقدام موجود و برچسب فارسی‌اش — None یعنی این پرونده این دکمه را ندارد.
  CaseAction? action(String code) {
    for (final a in actions) {
      if (a.code == code) return a;
    }
    return null;
  }

  bool can(String code) => action(code) != null;

  factory CaseWorkflowRuntime.fromJson(Map<String, dynamic> j) {
    final progress = j['progress'] is Map<String, dynamic>
        ? j['progress'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final settings = j['settings'] is Map<String, dynamic>
        ? j['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return CaseWorkflowRuntime(
      caseId: _i(j['case_id']),
      internalStep: _s(j['internal_step']),
      internalStepLabel: _s(j['internal_step_label']),
      code: j['code'] == null ? null : _s(j['code']),
      title: j['title'] == null ? null : _s(j['title']),
      position: j['position'] == null ? null : _i(j['position']),
      roleTitle: j['role_title'] == null ? null : _s(j['role_title']),
      settings: settings,
      steps: [
        for (final s in (j['steps'] is List ? j['steps'] as List : const []))
          if (s is Map<String, dynamic>) CaseMacroStep.fromJson(s),
      ],
      completed: _i(progress['completed']),
      total: _i(progress['total']),
      nextStep: j['next_step'] == null ? null : _s(j['next_step']),
      allowedSteps: [
        for (final s in (j['allowed_steps'] is List
              ? j['allowed_steps'] as List
              : const []))
          '$s',
      ],
      actions: [
        for (final a in (j['actions'] is List ? j['actions'] as List : const []))
          if (a is Map<String, dynamic>) CaseAction.fromJson(a),
      ],
      workflowId: j['workflow_id'] == null ? null : _i(j['workflow_id']),
      workflowActive: j['workflow_active'] == null
          ? null
          : _b(j['workflow_active'], or: true),
      inherited: _b(j['inherited']),
    );
  }
}

int _i(dynamic v, {int or = 0}) => v is int ? v : int.tryParse('$v') ?? or;

bool _b(dynamic v, {bool or = false}) => v is bool ? v : or;

String _s(dynamic v) => v == null ? '' : '$v';
