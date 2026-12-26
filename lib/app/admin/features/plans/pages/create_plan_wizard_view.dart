// lib/app/pages/customer/plans/create_plan_wizard_view.dart
//
// «ایجاد پلن جدید» — Wizard / Modal دسکتاپ فارسی RTL
// ساخته‌شده روی Dialog Kit مشترک (dialog_kit/dialog_kit.dart)؛
// از صفحهٔ «مدیریت پلن‌ها» به‌صورت دیالوگ باز می‌شود.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ============================================================
// 📐 ابعاد اختصاصی همین دیالوگ
// ============================================================

const double _kModalW = 1010;
const double _kModalH = 878;
const double _kStepperH = 87;

const Color _kStepIdleBg = Color(0xFFEEF2FC);
const Color _kStepIdleText = Color(0xFF253C7F);
const Color _kConnector = Color(0xFFD9E1F0);

/// کد مخاطبی که دوره/آزمون می‌گیرد؛ بک‌اند AudienceType.USER را برای پلن رد می‌کند.
const String _kAudienceCustomer = 'CUSTOMER';
const String _kAudienceRegion = 'REGION';

/// یک مرحلهٔ ویزارد. کلید ثابت است تا کد به شمارهٔ ترتیب وابسته نماند،
/// چون تعداد مراحلی که دیده می‌شود با مخاطب عوض می‌شود.
class _WizardStep {
  const _WizardStep(this.key, this.label, this.hint);

  final String key;
  final String label;

  /// راهنمای پنل کناری همین مرحله.
  final String hint;
}

const _kStepBasics = _WizardStep(
  'basics',
  'اطلاعات پایه',
  'کد پلن یکتا و لاتین باشد.\nنوع پلن مشخص می‌کند در مرحلهٔ انتشار\nپلن پایه لازم است یا نه.',
);
const _kStepAudience = _WizardStep(
  'audience',
  'مخاطب و مدت',
  'مخاطب همان‌جا تعیین می‌کند چه مراحلی باز بماند:\nبرای متقاضی «دوره‌ها و آزمون‌ها»,\nبرای مرکز و موسسه «ماژول‌ها».\n«نامحدود» بودن مدت، تمدید خودکار را می‌بندد.',
);
const _kStepPricing = _WizardStep(
  'pricing',
  'قیمت و سقف',
  'قیمت قبل از تخفیف نباید از قیمت فروش کمتر باشد.\nرتبهٔ ارتقاء فقط با «اجازهٔ ارتقاء» لازم است.',
);
const _kStepModules = _WizardStep(
  'modules',
  'ماژول‌ها',
  'ماژول، خودِ آن ماژول را برای مرکز یا موسسه فعال می‌کند؛\nفقط ماژول‌های اختیاری در این فهرست برای فروش می‌آیند.',
);
const _kStepFeatures = _WizardStep(
  'features',
  'ویژگی‌ها',
  'سهمیه فقط برای قابلیت شمارش‌شونده پر می‌شود؛\n«بدون سقف» همان سهمیه را بی‌اثر می‌کند.',
);
const _kStepContent = _WizardStep(
  'content',
  'دوره‌ها و آزمون‌ها',
  'دوره و آزمون مجموعهٔ زنده‌اند، نه تعداد:\nبا انتخاب دسته/نوع/برچسب، آینده هم پوشش داده می‌شود.',
);
const _kStepPublish = _WizardStep(
  'publish',
  'انتشار و سازگاری',
  'افزودنی باید روی اشتراکی با همان مخاطب بنشیند.\nپلن فقط با «عمومی» و «فعال» قابل خرید است.',
);
const _kStepReview = _WizardStep(
  'review',
  'بازبینی و انتشار',
  'پیش از انتشار همهٔ مراحل دوباره بررسی می‌شوند؛\nاگر خطایی باشد همان مرحله باز می‌شود.',
);

/// مراحل دیده‌شده برای یک مخاطب.
///
/// «ماژول» فقط برای مرکز/منطقه معنا دارد (فعال‌سازی ماژول تنها به این دو
/// مالک اعطا می‌شود) و «محتوا» فقط برای متقاضی (دوره به شخص ثبت‌نام‌کننده
/// می‌چسبد). پس هیچ‌کدام با دکمهٔ «رد شدن» نمی‌آیند؛ اصلاً وجود ندارند.
List<_WizardStep> _stepsFor(String audienceCode) => [
  _kStepBasics,
  _kStepAudience,
  _kStepPricing,
  if (audienceCode != _kAudienceCustomer) _kStepModules,
  _kStepFeatures,
  if (audienceCode == _kAudienceCustomer) _kStepContent,
  _kStepPublish,
  _kStepReview,
];

/// الگوی کد پلن (مطابق فیلد CharField لاتین در بک‌اند).
final RegExp _kCodePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{1,99}$');

// ============================================================
// 🪟 DIALOG — «ایجاد پلن جدید» (Wizard مخاطب‌محور روی KitModal)
// ============================================================

class CreatePlanWizardDialog extends StatefulWidget {
  const CreatePlanWizardDialog({super.key});

  @override
  State<CreatePlanWizardDialog> createState() => _CreatePlanWizardDialogState();
}

class _CreatePlanWizardDialogState extends State<CreatePlanWizardDialog> {
  final _titleController = TextEditingController();
  final _codeController = TextEditingController();
  final _shortDescController = TextEditingController();
  final _fullDescController = TextEditingController();

  /// فهرست مراحلِ همین مخاطب و نشانگر مرحلهٔ جاری (صفرمبتنی).
  late List<_WizardStep> _steps = _stepsFor(_audienceCodes[_audienceIndex]);
  int _currentStep = 0;
  int _planTypeIndex = 0;
  bool _busy = false;
  bool _phdRoomPresetLoading = false;
  bool _phdRoomPresetApplied = false;

  _WizardStep get _step => _steps[_currentStep];
  bool get _isLastStep => _currentStep == _steps.length - 1;

  /// مخاطب عوض شده؛ اگر مرحلهٔ جاری از فهرست بیرون برود به مرحلهٔ قبل می‌نشیند.
  void _syncSteps() {
    _steps = _stepsFor(_audienceCodes[_audienceIndex]);
    if (_currentStep >= _steps.length) _currentStep = _steps.length - 1;
  }

  // PlanType در بک‌اند فقط همین دو مقدار است.
  static const _planTypeLabels = ['اشتراک', 'افزوده'];
  static const _planTypeCodes = ['SUBSCRIPTION', 'ADDON'];

  // مرحلهٔ «مخاطب و مدت»
  final _durationController = TextEditingController();
  final _trialController = TextEditingController();
  final _graceController = TextEditingController();
  int _audienceIndex = 0;
  int _durationUnitIndex = 1;
  // AudienceType.USER در بک‌اند برای پلن رد می‌شود، پس گزینه‌اش نیست.
  static const _audienceLabels = ['متقاضی', 'مرکز', 'موسسه'];
  static const _audienceCodes = [_kAudienceCustomer, 'CENTER', 'REGION'];

  /// مدیریت کل: متقاضی / مرکز / موسسه.
  /// موسسه: متقاضی + مرکز.
  /// مرکز: فقط متقاضی.
  static List<int> _visibleAudienceIndices(BuildContext context) {
    final center = Provider.of<CenterProvider?>(context, listen: false);
    if (center == null || center.isGlobalScope) {
      return List.generate(_audienceLabels.length, (i) => i);
    }
    if (center.centerId > 0) return const [0]; // متقاضی
    if (center.centerId == -1 && center.regionId > 0) {
      return const [0, 1]; // متقاضی + مرکز
    }
    return const [0];
  }

  static const _unitLabels = ['روز', 'ماه', 'سال', 'نامحدود'];
  static const _unitCodes = ['DAY', 'MONTH', 'YEAR', 'UNLIMITED'];

  // «قیمت و سقف» — قیمت، سقف خرید و قواعد تمدید/ارتقاء
  final _priceController = TextEditingController();
  final _oldPriceController = TextEditingController();
  final _rankController = TextEditingController();
  final _limitController = TextEditingController();
  bool _renewable = true;
  bool _upgradeAllowed = true;
  bool _autoRenew = false;

  // «ماژول‌ها» و «ویژگی‌ها» — ترکیب پلن
  List<_ModuleOption> _modules = const [];
  List<FeatureModel> _features = const [];
  final Map<String, bool> _modulePicked = {};
  final Map<int, bool> _featurePicked = {};
  final Map<int, TextEditingController> _featureQuota = {};
  final Map<int, int> _featureReset = {};
  final Map<int, bool> _featureUnlimited = {};

  // «دوره‌ها و آزمون‌ها» — دوره و آزمون «تعداد» نیستند، عضویت زنده‌اند.
  final List<_ContentPick> _contentPicks = [];
  List<_CatalogItem> _courses = const [];
  List<_CatalogItem> _categories = const [];
  List<_CatalogItem> _courseTypes = const [];
  List<_CatalogItem> _courseTags = const [];
  List<_CatalogItem> _exams = const [];
  int _contentKindIndex = 0;
  int _courseScopeIndex = 0;
  int _examScopeIndex = 0;
  int? _contentOptionIndex;

  static const _courseScopeLabels = [
    'یک دورهٔ مشخص',
    'همهٔ دوره‌های یک دسته',
    'همهٔ دوره‌های یک نوع',
    'همهٔ دوره‌های یک برچسب',
  ];
  static const _courseScopeCodes = [
    'course',
    'course_category',
    'course_type',
    'course_tag',
  ];
  static const _examScopeLabels = ['یک آزمون مشخص', 'همهٔ آزمون‌های یک نوع'];
  static const _examScopeCodes = ['test', 'exam_type'];
  static const _examTypeCodes = [
    'NEO',
    'CATTELL',
    'MMPI',
    'MBTI',
    'PMC',
    'EPI',
    'OTHER',
  ];

  // «انتشار و سازگاری»
  DateTime? _saleStart;
  DateTime? _saleEnd;
  bool _isPublic = true;
  bool _isFeatured = false;
  bool _isActive = true;
  final _sortOrderController = TextEditingController();
  List<PlanModel> _allPlans = const [];
  final Set<String> _basePlanCodes = {};

  /// پلن‌های فعالِ اشتراک با همان مخاطب، که می‌توانند پایهٔ این افزودنی باشند.
  List<PlanModel> get _basePlans => _allPlans
      .where(
        (p) =>
            p.planType == 'SUBSCRIPTION' &&
            p.isActive &&
            p.audienceType == _audienceCodes[_audienceIndex],
      )
      .toList();

  bool _isAddonPlan() => _planTypeCodes[_planTypeIndex] == 'ADDON';

  /// همان قاعدهٔ _stepsFor: محتوا فقط به اشتراک متقاضی اعطا می‌شود.
  bool get _contentApplies =>
      _audienceCodes[_audienceIndex] == _kAudienceCustomer;

  /// ماژول فقط به مرکز یا منطقه فعال می‌شود؛ برای متقاضی مرحله‌اش وجود ندارد.
  bool get _modulesApply => !_contentApplies;

  /// تمدید خودکار فقط روی اشتراکِ قابل تمدیدِ دارای تاریخ پایان معنا دارد.
  bool get _autoRenewAvailable => _renewable && !_unlimitedDuration;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  /// دامنهٔ نشست — سرور فهرست، کاتالوگ و ساخت پلن را با همین می‌برید.
  (int? centerId, int? regionId) get _scope {
    final c = Provider.of<CenterProvider?>(context, listen: false);
    return (c?.centerId, c?.regionId);
  }

  Future<void> _loadCatalog() async {
    // یک پاسخ، سه مرحله: دامنهٔ محتوا + سقف ماژول/قابلیتِ منطقهٔ بالادست.
    // دامنه از نشست فرستاده می‌شود، پس فرم هم‌چیزی که ادمین حقش نیست را
    // پیشنهاد نمی‌دهد.
    final (centerId, regionId) = _scope;
    final catalog = await _guard(
      () => SubscriptionAdminService().planCatalog(
        audienceType: _audienceCodes[_audienceIndex],
        centerId: centerId,
        regionId: regionId,
      ),
    );
    if (!mounted) return;
    final content = catalog?['content'];
    setState(() {
      _modules = _rows(
        catalog?['modules'],
      ).map(_ModuleOption.fromJson).where((m) => m.isSellable).toList();
      _features = _rows(
        catalog?['features'],
      ).map(FeatureModel.fromJson).toList();
      _courses = _items(content, 'courses', 'title');
      _categories = _items(content, 'categories', 'title');
      _courseTypes = _items(content, 'course_types', 'title');
      _courseTags = _items(content, 'tags', 'name');
      _exams = _items(content, 'exams', 'name', suffixKey: 'exam_type');
    });
    await _loadPlans();
  }

  /// Apply only the explicit server-provided educational preset.
  /// Numeric limits, pricing and duration are left entirely to the owner.
  Future<void> _applyPhdRoomPreset() async {
    if (_busy || _phdRoomPresetLoading ||
        !_visibleAudienceIndices(context).contains(2)) return;
    setState(() {
      _phdRoomPresetLoading = true;
      _inlineError = '';
    });
    try {
      final (centerId, regionId) = _scope;
      final service = SubscriptionAdminService();
      final results = await Future.wait<Map<String, dynamic>>([
        service.phdRoomDefaults(centerId: centerId, regionId: regionId),
        service.planCatalog(
          audienceType: _kAudienceRegion,
          centerId: centerId,
          regionId: regionId,
        ),
      ]);
      if (!mounted) return;
      final preset = results[0];
      final catalog = results[1];
      final rawModules = preset['module_codes'];
      final rawFeatures = preset['feature_keys'];
      if (preset['audience_type'] != _kAudienceRegion ||
          preset['plan_type'] != 'SUBSCRIPTION' ||
          rawModules is! List || rawModules.isEmpty ||
          rawFeatures is! List || rawFeatures.isEmpty) {
        throw const FormatException('Invalid PhdRoom preset');
      }
      final moduleCodes = rawModules.whereType<String>().toSet();
      final featureKeys = rawFeatures.whereType<String>().toSet();
      final modules = _rows(catalog['modules'])
          .map(_ModuleOption.fromJson).where((m) => m.isSellable).toList();
      final features = _rows(catalog['features']).map(FeatureModel.fromJson).toList();
      final availableModules = modules.where((m) => m.isEnabled)
          .map((m) => m.codeName).toSet();
      final availableFeatures = features.where((f) =>
          f.selectable && f.isActive &&
          const {'REGION', 'CENTER', 'CUSTOMER'}.contains(f.scopeType))
          .map((f) => f.fullKey).toSet();
      if (moduleCodes.length != rawModules.length ||
          featureKeys.length != rawFeatures.length ||
          !availableModules.containsAll(moduleCodes) ||
          !availableFeatures.containsAll(featureKeys)) {
        throw const FormatException('Required catalogue choices unavailable');
      }
      setState(() {
        _audienceIndex = _audienceCodes.indexOf(_kAudienceRegion);
        _planTypeIndex = 0;
        _basePlanCodes.clear();
        _modules = modules;
        _features = features;
        _syncSteps();
        _pruneOutOfScopePicks();
        for (final m in modules) {
          if (moduleCodes.contains(m.codeName)) _modulePicked[m.codeName] = true;
        }
        for (final f in features) {
          if (!featureKeys.contains(f.fullKey)) continue;
          if (_featurePicked[f.id] != true) {
            // No guessed unlimited grant or quantity.
            _featureUnlimited[f.id] = false;
          }
          _featurePicked[f.id] = true;
        }
        _phdRoomPresetApplied = true;
      });
    } catch (_) {
      if (mounted) _toastError(
        'پیش‌فرض PhDRoom کامل خوانده نشد؛ دوباره تلاش کنید.',
      );
    } finally {
      if (mounted) setState(() => _phdRoomPresetLoading = false);
    }
  }

  /// فهرست خامِ یک بخش کاتالوگ؛ نبودش خطا نیست (مرحلهٔ دیگر نباید خالی بماند).
  static List<Map<String, dynamic>> _rows(Object? value) => value is List
      ? value.whereType<Map<String, dynamic>>().toList()
      : const [];

  /// ردیف‌های یک مجموعهٔ محتوا: سرور فقط `id` و برچسب فارسی‌اش را می‌فرستد.
  /// با `suffixKey` یک ستون دوم در پرانتز می‌آید (نوع آزمون کنار نامش).
  static List<_CatalogItem> _items(
    Object? section,
    String key,
    String labelKey, {
    String? suffixKey,
  }) {
    if (section is! Map) return const [];
    return [
      for (final row in _rows(section[key]))
        if ((row['id'] as num?) != null)
          _CatalogItem(
            (row['id'] as num).toInt(),
            suffixKey == null
                ? '${row[labelKey] ?? ''}'
                : '${row[labelKey] ?? ''} (${row[suffixKey] ?? ''})',
          ),
    ];
  }

  /// منبع کاتالوگ اختیاری است؛ خطای یکی نباید مرحلهٔ دیگر را خالی کند.
  Future<T?> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (_) {
      return null;
    }
  }

  /// پلن‌های موجود (برای یکتایی کد و قواعد سازگاری افزودنی).
  Future<void> _loadPlans() async {
    final (centerId, regionId) = _scope;
    try {
      final plans = await SubscriptionAdminService().listPlans(
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      setState(() => _allPlans = plans);
    } catch (_) {
      // افزودنی بدون فهرست پایه هم قابل ثبت است
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    _shortDescController.dispose();
    _fullDescController.dispose();
    _durationController.dispose();
    _trialController.dispose();
    _graceController.dispose();
    _priceController.dispose();
    _oldPriceController.dispose();
    _rankController.dispose();
    _limitController.dispose();
    _sortOrderController.dispose();
    _emptyQuota.dispose();
    for (final c in _featureQuota.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _close() => Navigator.of(context, rootNavigator: true).pop(false);

  void _nextStep() {
    if (_phdRoomPresetLoading) return;
    final error = _validate(_step);
    if (error != null) {
      _toastError(error);
      return;
    }
    if (!_isLastStep) {
      setState(() {
        _inlineError = '';
        _currentStep++;
      });
      return;
    }
    _publish();
  }

  /// اعتبارسنجی مرحله‌به‌مرحله؛ همان قواعدی که بک‌اند برمی‌گرداند
  /// (PlanAdminSerializer.validate، SubscriptionPlan.clean،
  /// PlanItemCreateSerializer.validate و CheckConstraintهای آیتم پلن).
  String? _validate(_WizardStep step) => switch (step.key) {
    'basics' => _validateBasics(),
    'audience' => _validateAudienceAndDuration(),
    'pricing' => _validatePricing(),
    'features' => _validateFeatureQuotas(),
    'publish' => _validatePublish(),
    _ => null,
  };

  String? _validateBasics() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return 'عنوان پلن الزامی است';
    if (title.length > 191) return 'عنوان پلن نباید از ۱۹۱ نویسه بلندتر باشد';
    final code = _codeController.text.trim();
    if (code.isEmpty) return 'کد پلن الزامی است';
    if (!_kCodePattern.hasMatch(code)) {
      return 'کد پلن باید لاتین، بدون فاصله و حداقل دو نویسه باشد '
          '(حرف/رقم، _ و - مجاز)';
    }
    if (_allPlans.any((p) => p.code == code)) {
      return 'پلنی با این کد از قبل ثبت شده است؛ کد دیگری بگذارید';
    }
    if (_shortDescController.text.trim().isEmpty) {
      return 'توضیحات کوتاه الزامی است؛ همین متن در فروشگاه نمایش داده می‌شود';
    }
    return null;
  }

  bool get _unlimitedDuration => _unitCodes[_durationUnitIndex] == 'UNLIMITED';

  String? _validateAudienceAndDuration() {
    if (!_unlimitedDuration) {
      final v = _intField(_durationController, 'مدت پلن', min: 1, max: 9999);
      if (v.error != null) return v.error;
    }
    for (final (c, label) in [
      (_trialController, 'روزهای آزمایشی'),
      (_graceController, 'روزهای مهلت'),
    ]) {
      final v = _intField(c, label, min: 0, max: 365, optional: true);
      if (v.error != null) return v.error;
    }
    return null;
  }

  String? _validatePricing() {
    final price = _intField(
      _priceController,
      'قیمت فروش',
      min: 0,
      max: _kMaxMoney,
    );
    if (price.error != null) return price.error;
    final original = _intField(
      _oldPriceController,
      'قیمت قبل از تخفیف',
      min: 0,
      max: _kMaxMoney,
      optional: true,
    );
    if (original.error != null) return original.error;
    if (original.value != null && original.value! < price.value!) {
      return 'قیمت فروش نمی‌تواند از قیمت قبل از تخفیف بیشتر باشد';
    }
    final limit = _intField(
      _limitController,
      'سقف خرید',
      min: 1,
      max: 999999,
      optional: true,
    );
    if (limit.error != null) return limit.error;
    if (_upgradeAllowed) {
      final rank = _intField(
        _rankController,
        'رتبهٔ ارتقاء',
        min: 0,
        max: 9999,
      );
      if (rank.error != null) return rank.error;
    }
    return null;
  }

  /// سهمیه: آیتم شمارش‌شونده باید مقدار مثبت داشته باشد یا «بدون سقف» باشد
  /// (chk_planitem / is_metered_item در بک‌اند).
  String? _validateFeatureQuotas() {
    for (final f in _scopeFeatures) {
      if (_featurePicked[f.id] != true) continue;
      if (!_hasQuotaNumber(f) || _unlimitedOn(f)) continue;
      final label = f.isMetered ? 'سهمیهٔ' : 'سقف';
      final v = _intField(
        _featureQuota[f.id] ?? _emptyQuota,
        '$label «${f.title}»',
        min: 1,
        max: 999999,
      );
      if (v.error != null) return v.error;
    }
    return null;
  }

  String? _validatePublish() {
    if (_saleStart != null &&
        _saleEnd != null &&
        !_saleStart!.isBefore(_saleEnd!)) {
      return 'پایان فروش باید بعد از شروع فروش باشد';
    }
    final sort = _intField(
      _sortOrderController,
      'ترتیب نمایش',
      min: 0,
      max: 9999,
      optional: true,
    );
    if (sort.error != null) return sort.error;
    if (_isAddonPlan() && _basePlanCodes.isEmpty && _basePlans.isNotEmpty) {
      return 'برای پلن افزودنی دست‌کم یک پلن پایهٔ مجاز انتخاب کنید';
    }
    if (!_isAddonPlan() && _buildItems().isEmpty) {
      return 'این پلن هیچ ماژول، قابلیت یا محتوایی نمی‌دهد؛ '
          'در مراحل ترکیب پلن دست‌کم یک آیتم انتخاب کنید.';
    }
    return null;
  }

  // ------------------------------------------------------------
  // 🔢 خواندن عدد از اینپوت (ارقام فارسی و جداکنندهٔ هزارگان مجاز)
  // ------------------------------------------------------------

  /// سقف مبالغ — همان ۱۴ رقمِ ستون price در بک‌اند.
  static const int _kMaxMoney = 99999999999999;

  ({int? value, String? error}) _intField(
    TextEditingController c,
    String label, {
    required int min,
    required int max,
    bool optional = false,
  }) {
    final raw = _latinDigits(c.text).replaceAll(RegExp(r'[,\s]'), '');
    if (raw.isEmpty) {
      return optional
          ? (value: null, error: null)
          : (value: null, error: '$label الزامی است');
    }
    final v = int.tryParse(raw);
    if (v == null) return (value: null, error: '$label باید عدد صحیح باشد');
    if (v < min) {
      return (
        value: null,
        error: '$label نباید از ${DialogKit.fa(min)} کمتر باشد',
      );
    }
    if (v > max) {
      return (
        value: null,
        error: '$label نباید از ${DialogKit.fa(max)} بیشتر باشد',
      );
    }
    return (value: v, error: null);
  }

  String _latinDigits(String s) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    return s.replaceAllMapped(RegExp('[$fa$ar]'), (m) {
      final i = fa.indexOf(m.group(0)!);
      return (i >= 0 ? i : ar.indexOf(m.group(0)!)).toString();
    });
  }

  int? _intValue(TextEditingController c) =>
      _intField(c, '', min: 0, max: _kMaxMoney, optional: true).value;

  List<Map<String, dynamic>> _buildItems() {
    final items = <Map<String, dynamic>>[];
    if (_modulesApply) {
      for (final m in _modules) {
        if (_modulePicked[m.codeName] != true) continue;
        final id = m.moduleId;
        if (id == null || !m.selectable) continue;
        items.add({
          'item_type': 'MODULE',
          'module': id,
          'value_boolean': true,
          'reset_type': 'NONE',
          'is_active': true,
        });
      }
    }
    for (final f in _features) {
      if (_featurePicked[f.id] != true || !f.selectable) continue;
      final unlimited = f.supportsUnlimited && _unlimitedOn(f);
      items.add({
        'item_type': 'FEATURE',
        'feature': f.id,
        if (_hasQuotaNumber(f) && !unlimited)
          'value_number': _intValue(_featureQuota[f.id] ?? _emptyQuota) ?? 0
        else if (!_hasQuotaNumber(f))
          'value_boolean': true,
        'is_unlimited': unlimited,
        'reset_type': switch (f.featureType) {
          'QUOTA' => _unitResetFor(f.id),
          _ => 'NONE',
        },
        if (f.minIntervalDays > 0) 'min_interval_days': f.minIntervalDays,
        'is_active': true,
      });
    }
    if (_contentApplies) {
      for (final p in _contentPicks) {
        items.add({
          'item_type': p.itemType,
          'resource_type': p.resourceType,
          if (p.resourceId != null) 'resource_id': p.resourceId,
          if (p.valueText != null) 'value_text': p.valueText,
          'access_lifetime': 'SUBSCRIPTION',
          'is_active': true,
        });
      }
    }
    return items;
  }

  final TextEditingController _emptyQuota = TextEditingController();

  String _unitResetFor(int featureId) {
    final v = (_featureReset[featureId] ?? 0);
    return const ['MONTHLY', 'DAILY', 'WEEKLY', 'SUBSCRIPTION_PERIOD'][v];
  }

  Map<String, dynamic> _planPayload() {
    final price = _intValue(_priceController) ?? 0;
    final original = _intValue(_oldPriceController) ?? price;
    final compat = <String, dynamic>{};
    if (_isAddonPlan()) {
      if (_basePlanCodes.isNotEmpty) {
        compat['allowed_base_plans'] = _basePlanCodes.toList();
      }
      compat['audience_type'] = _audienceCodes[_audienceIndex];
    }
    final limit = _intValue(_limitController);
    return {
      'code': _codeController.text.trim(),
      'title': _titleController.text.trim(),
      'description': [
        _shortDescController.text.trim(),
        _fullDescController.text.trim(),
      ].where((e) => e.isNotEmpty).join('\n\n'),
      'plan_type': _planTypeCodes[_planTypeIndex],
      'audience_type': _audienceCodes[_audienceIndex],
      'duration_value': _unlimitedDuration
          ? 1
          : (_intValue(_durationController) ?? 0),
      'duration_unit': _unitCodes[_durationUnitIndex],
      'price': price,
      'original_price': original,
      'trial_days': _intValue(_trialController) ?? 0,
      'grace_days': _intValue(_graceController) ?? 0,
      'purchase_limit': limit,
      'upgrade_rank': _upgradeAllowed ? (_intValue(_rankController) ?? 0) : 0,
      'renewable': _renewable,
      'auto_renew_allowed': _autoRenewAvailable && _autoRenew,
      'upgrade_allowed': _upgradeAllowed,
      'starts_at': _saleStart?.toIso8601String(),
      'ends_at': _saleEnd?.toIso8601String(),
      'is_public': _isPublic,
      'is_featured': _isFeatured && _isPublic,
      'is_active': _isActive,
      'sort_order': _intValue(_sortOrderController) ?? 0,
      'compatibility_rules': compat,
      'items': _buildItems(),
    };
  }

  Future<void> _publish() async {
    if (_busy) return;
    for (var i = 0; i < _steps.length; i++) {
      final error = _validate(_steps[i]);
      if (error != null) {
        setState(() => _currentStep = i);
        _toastError(error);
        return;
      }
    }
    setState(() => _busy = true);
    final (centerId, regionId) = _scope;
    try {
      await SubscriptionAdminService().createPlan(
        _planPayload(),
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_UNREACHABLE' ||
          e.statusCode == 409 || (e.statusCode ?? 0) >= 500) {
        _toastError('${e.message} قبل از تلاش دوباره، فهرست پلن‌ها را بررسی کنید.');
      } else {
        _toastError(e.message);
      }
    } catch (_) {
      if (!mounted) return;
      _toastError('نتیجهٔ ثبت پلن مشخص نشد. برای جلوگیری از ثبت تکراری، '
          'ابتدا فهرست پلن‌ها را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// خطای اعتبارسنجیِ فعلیِ همین مرحله. Toast سراسری به Overlay ریشهٔ شل
  /// می‌رود (و بیرون از شل بی‌صدا می‌ماند)؛ فرم باید پیامش را کنار فیلدهای
  /// خودش نشان دهد، پس همان متن اینجا هم می‌ماند و با عوض‌شدن مرحله پاک می‌شود.
  String _inlineError = '';

  void _toastError(String message) {
    if (mounted) setState(() => _inlineError = message);
    ToastService().showErrorGlobal(message);
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _inlineError = '';
        _currentStep--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLastStep = _isLastStep;
    final mobilePlan = !DialogKit.isDesktopShell(context);

    return KitModal(
      width: _kModalW,
      height: _kModalH,
      title: 'ایجاد پلن جدید',
      subtitle:
          'با طی کردن مراحل زیر، یک پلن کامل با امکانات و محدودیت‌های دلخواه ایجاد کنید.',
      headerLeading: const KitLeadingIcon(icon: Icons.auto_awesome_rounded),
      onClose: _close,
      bodyPadding: EdgeInsets.fromLTRB(mobilePlan ? 12 : 20, 12, mobilePlan ? 12 : 20, 12),
      footerPadding: const EdgeInsets.symmetric(horizontal: 12),
      headerHeight: mobilePlan ? 72 : 92,
      titleFontSize: mobilePlan ? 18 : 25,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mobilePlan)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'مرحله ${DialogKit.fa(_currentStep + 1)} از ${DialogKit.fa(_steps.length)} — ${_steps[_currentStep].label}',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.onSurface,
                ),
              ),
            )
          else ...[
            _buildStepper(context),
            const SizedBox(height: DialogKit.gap),
          ],
          if ((_step.key == 'basics' || _step.key == 'audience') &&
              _visibleAudienceIndices(context).contains(2)) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('phdroom-plan-defaults'),
                  onPressed: _busy || _phdRoomPresetLoading
                      ? null : _applyPhdRoomPreset,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(_phdRoomPresetLoading
                      ? 'در حال خواندن پیش‌فرض…'
                      : 'پیش‌فرض PhDRoom'),
                ),
                Text(
                  _phdRoomPresetApplied
                      ? 'پیش‌فرض افزوده شد؛ انتخاب‌ها قابل ویرایش‌اند.'
                      : 'مخاطب مؤسسه و امکانات آموزشی؛ مبلغ، مدت و سقف‌ها با شماست.',
                  style: TextStyle(
                    fontFamily: DialogKit.font, fontSize: 12,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Expanded(child: _buildFormCard(context)),
        ],
      ),
      footer: Row(
        children: [
          KitPrimaryButton(
            label: isLastStep ? 'انتشار پلن' : 'مرحله بعد',
            icon: isLastStep ? Icons.check_rounded : Icons.arrow_forward_rounded,
            trailingIcon: true,
            width: 160,
            height: 48,
            radius: 7,
            fontSize: 14.5,
            loading: _busy,
            onPressed: _busy || _phdRoomPresetLoading ? null : _nextStep,
          ),
          if (_currentStep > 0) ...[
            const SizedBox(width: 10),
            KitSecondaryButton(
              label: 'مرحله قبل',
              icon: Icons.arrow_back_rounded,
              width: 0,
              height: 48,
              radius: 7,
              fontSize: 13.5,
              onPressed: _prevStep,
            ),
          ],
          const Spacer(),
          KitSecondaryButton(
            label: 'انصراف',
            width: 105,
            height: 48,
            radius: 7,
            onPressed: _close,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 🪜 Stepper — فقط مراحلی که برای این مخاطب معنا دارند
  // ------------------------------------------------------------

  Widget _buildStepper(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: _kStepperH,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE3E9F2)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < _steps.length; i++) ...[
            _StepItem(index: i, title: _steps[i].label, current: _currentStep),
            if (i != _steps.length - 1)
              Expanded(
                child: Container(
                  height: 1.4,
                  margin: const EdgeInsets.only(bottom: 18),
                  color: i < _currentStep ? palette.primary500 : _kConnector,
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 📝 کارت فرم اصلی
  // ------------------------------------------------------------

  Widget _buildFormCard(BuildContext context) {
    final palette = context.palette;
    return KitCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: _step.key == 'basics'
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: palette.outlineVariant),
                        ),
                        child: Icon(
                          Icons.description_outlined,
                          color: palette.primary500,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'اطلاعات پایه',
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: DialogKit.title,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'اطلاعات اصلی پلن را وارد کنید.',
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 12.5,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.outlineVariant),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_inlineError.isNotEmpty) ...[
                          KitNotice(
                            title: _inlineError,
                            icon: Icons.error_outline_rounded,
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (!DialogKit.isDesktopShell(context)) ...[
                          _labeledField(
                            label: 'عنوان پلن',
                            required: true,
                            child: SizedBox(
                              height: DialogKit.inputHeightSm,
                              child: TextField(
                                controller: _titleController,
                                style: const TextStyle(
                                  fontFamily: DialogKit.font,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                decoration: kitInputDecoration(
                                  context,
                                  radius: 6,
                                  hintText: 'مثلاً پلن طلایی',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _labeledField(
                            label: 'کد پلن',
                            required: true,
                            child: SizedBox(
                              height: DialogKit.inputHeightSm,
                              child: TextField(
                                controller: _codeController,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontFamily: DialogKit.font,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                                decoration: kitInputDecoration(
                                  context,
                                  radius: 6,
                                ),
                              ),
                            ),
                          ),
                        ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _labeledField(
                                label: 'عنوان پلن',
                                required: true,
                                child: SizedBox(
                                  height: DialogKit.inputHeightSm,
                                  child: TextField(
                                    controller: _titleController,
                                    style: const TextStyle(
                                      fontFamily: DialogKit.font,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: kitInputDecoration(
                                      context,
                                      radius: 6,
                                      hintText: 'مثلاً پلن طلایی',
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _labeledField(
                                label: 'کد پلن',
                                required: true,
                                child: SizedBox(
                                  height: DialogKit.inputHeightSm,
                                  child: TextField(
                                    controller: _codeController,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontFamily: DialogKit.font,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                    ),
                                    decoration: kitInputDecoration(
                                      context,
                                      radius: 6,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _labeledField(
                          label: 'نوع پلن',
                          required: true,
                          child: SizedBox(
                            height: DialogKit.inputHeightSm,
                            child: Row(
                              children: [
                                for (
                                  int i = 0;
                                  i < _planTypeLabels.length;
                                  i++
                                ) ...[
                                  Expanded(
                                    child: _SegmentedTab(
                                      label: _planTypeLabels[i],
                                      selected: _planTypeIndex == i,
                                      onTap: () => setState(() {
                                        _planTypeIndex = i;
                                        if (i == 0) _basePlanCodes.clear();
                                      }),
                                    ),
                                  ),
                                  if (i != _planTypeLabels.length - 1)
                                    const SizedBox(width: 6),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isAddonPlan()
                              ? 'افزودنی روی یک اشتراک پایه می‌نشیند؛ '
                                    'در مرحلهٔ ۷ پلن‌های پایهٔ مجاز را انتخاب کنید.'
                              : 'اشتراک مستقل است و بدون پلن پایه فروخته می‌شود.',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11.5,
                            color: DialogKit.labelMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _labeledField(
                          label: 'توضیحات کوتاه',
                          required: true,
                          child: Container(
                            height: 88,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: DialogKit.inputBorder),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: TextField(
                                      controller: _shortDescController,
                                      maxLines: null,
                                      expands: true,
                                      textAlignVertical: TextAlignVertical.top,
                                      maxLength: 200,
                                      buildCounter:
                                          (
                                            context, {
                                            required currentLength,
                                            required isFocused,
                                            maxLength,
                                          }) => null,
                                      style: const TextStyle(
                                        fontFamily: DialogKit.font,
                                        fontSize: 13,
                                        height: 1.7,
                                      ),
                                      decoration: kitBareInputDecoration(
                                        context,
                                        hintText:
                                            'یک توضیح کوتاه و جذاب درباره این پلن ...',
                                        contentPadding: const EdgeInsets.all(
                                          12,
                                        ),
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                  ),
                                ),
                                PositionedDirectional(
                                  bottom: 8,
                                  start: 12,
                                  child: kitCounter(
                                    '${DialogKit.fa(_shortDescController.text.length)}/۲۰۰',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _labeledField(
                          label: 'توضیحات کامل',
                          child: _buildDescriptionEditor(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : _buildStepBody(context),
    );
  }

  Widget _labeledField({
    required String label,
    required Widget child,
    bool required = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label, required: required),
        child,
      ],
    );
  }

  /// بدنهٔ هر مرحله — با کلید، چون شمارهٔ مراحل با مخاطب عوض می‌شود.
  Widget _buildStepBody(BuildContext context) {
    return switch (_step.key) {
      'audience' => _buildStepAudience(context),
      'pricing' => _buildStepPricing(context),
      'modules' => _buildStepModules(context),
      'features' => _buildStepFeatures(context),
      'content' => _buildStepCourses(context),
      'publish' => _buildStepPublish(context),
      _ => _buildStepReview(context),
    };
  }

  Widget _stepHeader(BuildContext context, String title, String subtitle) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: palette.outlineVariant),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: palette.primary500,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: DialogKit.titleSize,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        letterSpacing: 0,
                        color: DialogKit.title,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: DialogKit.subtitleSize,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        letterSpacing: 0,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: palette.outlineVariant),
      ],
    );
  }

  Widget _stepBody(BuildContext context, List<Widget> children) {
    return Expanded(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_inlineError.isNotEmpty) ...[
              KitNotice(
                title: _inlineError,
                icon: Icons.error_outline_rounded,
              ),
              const SizedBox(height: 10),
            ],
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildStepAudience(BuildContext context) {
    final unlimited = _unlimitedDuration;
    final audienceOptions = _visibleAudienceIndices(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'مخاطب و مدت',
          'مخاطب تعیین می‌کند کدام مراحل و کدام قابلیت‌ها باز بمانند.',
        ),
        _stepBody(context, [
          _labeledField(
            label: 'مخاطب پلن',
            required: true,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in audienceOptions)
                  _SegmentedTab(
                    label: _audienceLabels[i],
                    selected: _audienceIndex == i,
                    onTap: () => setState(() {
                      _audienceIndex = i;
                      _syncSteps();
                      _pruneOutOfScopePicks();
                    }),
                  ),
              ],
            ),
          ),
          if (audienceOptions.length == 1) ...[
            const SizedBox(height: 6),
            _hint(
              'پلنِ مرکز و موسسه فقط از «مدیریت کل» ساخته می‌شود؛ در دامنهٔ '
              'شما پلن متقاضی ثبت می‌شود و خودکار به همین مرکز/موسسهٔ شما '
              'مقیّد می‌گردد.',
            ),
          ],
          const SizedBox(height: 6),
          _hint(
            _contentApplies
                ? 'برای متقاضی مرحلهٔ «ماژول‌ها» وجود ندارد؛ ماژول فقط به مرکز '
                      'یا موسسه فعال می‌شود. در عوض «دوره‌ها و آزمون‌ها» می‌آید.'
                : 'برای مرکز/موسسه مرحلهٔ «دوره‌ها و آزمون‌ها» وجود ندارد؛ '
                      'دوره به شخص ثبت‌نام‌کننده اعطا می‌شود. در عوض ماژولِ '
                      'همان مرکز یا موسسه فروخته می‌شود.',
          ),
          const SizedBox(height: 6),
          _hint(
            'پلن برای کاربر سامانه ساخته نمی‌شود؛ دسترسی کارمند از نقش '
            'و دسترسی‌هایش می‌آید.',
          ),
          const SizedBox(height: 16),
          _labeledField(
            label: 'واحد مدت',
            required: true,
            child: Row(
              children: [
                for (var i = 0; i < _unitLabels.length; i++) ...[
                  Expanded(
                    child: _SegmentedTab(
                      label: _unitLabels[i],
                      selected: _durationUnitIndex == i,
                      onTap: () => setState(() => _durationUnitIndex = i),
                    ),
                  ),
                  if (i != _unitLabels.length - 1) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _labeledField(
                  label: 'مدت',
                  required: !unlimited,
                  child: _numberField(
                    _durationController,
                    enabled: !unlimited,
                    hint: unlimited
                        ? 'در حالت نامحدود بی‌اثر است'
                        : 'تعداد ${_unitLabels[_durationUnitIndex]}',
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'روزهای آزمایشی',
                  child: _numberField(_trialController, hint: 'بدون آزمایشی'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'روزهای مهلت',
                  child: _numberField(_graceController, hint: 'بدون مهلت'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _hint(
            unlimited
                ? 'اشتراک نامحدود تاریخ پایان ندارد؛ تمدید خودکار و محاسبهٔ '
                      'نسبی مبلغ روی آن معنا ندارند.'
                : '«${_unitLabels[_durationUnitIndex]}» در محاسبهٔ تاریخ پایان و '
                      'ماندهٔ روزها استفاده می‌شود.',
          ),
        ]),
      ],
    );
  }

  Widget _hint(String text) => Text(
    text,
    style: const TextStyle(
      fontFamily: DialogKit.font,
      fontSize: 11.5,
      height: 1.7,
      color: DialogKit.labelMuted,
    ),
  );

  /// اینپوت عددی هم‌شکلِ بقیهٔ فیلدهای همین ویزارد.
  Widget _numberField(
    TextEditingController c, {
    String? hint,
    bool enabled = true,
  }) {
    return SizedBox(
      height: DialogKit.inputHeightSm,
      child: TextField(
        controller: c,
        enabled: enabled,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13.5),
        decoration: kitInputDecoration(context, radius: 6, hintText: hint),
      ),
    );
  }

  Widget _buildStepPricing(BuildContext context) {
    final autoAvailable = _autoRenewAvailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'قیمت و سقف',
          'مبالغ به تومان است؛ سقف خرید و رتبهٔ ارتقاء قیدهای فروش را تعیین می‌کنند.',
        ),
        _stepBody(context, [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _labeledField(
                  label: 'قیمت فروش (تومان)',
                  required: true,
                  child: _numberField(_priceController, hint: '۰ = رایگان'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'قیمت قبل از تخفیف',
                  child: _numberField(
                    _oldPriceController,
                    hint: 'خالی = همان قیمت فروش',
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'سقف خرید',
                  child: _numberField(_limitController, hint: 'خالی = نامحدود'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _hint('قیمت قبل از تخفیف اگر وارد شود نباید از قیمت فروش کمتر باشد.'),
          const SizedBox(height: 18),
          Row(
            children: [
              KitToggle(
                value: _renewable,
                onChanged: (v) => setState(() {
                  _renewable = v;
                  if (!v) _autoRenew = false;
                }),
              ),
              const SizedBox(width: 10),
              const Text(
                'قابل تمدید',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
              ),
              const Spacer(),
              KitToggle(
                value: _upgradeAllowed,
                onChanged: (v) => setState(() {
                  _upgradeAllowed = v;
                  if (!v) _rankController.clear();
                }),
              ),
              const SizedBox(width: 10),
              const Text(
                'اجازهٔ ارتقاء',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Opacity(
                  opacity: autoAvailable ? 1 : .45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          KitToggle(
                            value: _autoRenew,
                            onChanged: (v) =>
                                setState(() => _autoRenew = autoAvailable && v),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'تمدید خودکار مجاز',
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _hint(
                        autoAvailable
                            ? 'دارندهٔ اشتراک می‌تواند تمدید خودکار را روشن کند.'
                            : 'فقط روی پلنِ قابل تمدید با تاریخ پایان.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'رتبهٔ ارتقاء',
                  required: _upgradeAllowed,
                  child: _numberField(
                    _rankController,
                    enabled: _upgradeAllowed,
                    hint: 'بزرگ‌تر = سطح بالاتر',
                  ),
                ),
              ),
            ],
          ),
        ]),
      ],
    );
  }

  Widget _buildStepModules(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'ماژول‌ها',
          'ماژول‌هایی که این پلن برای مرکز یا موسسه فعال می‌کند.',
        ),
        _stepBody(context, [
          if (_modules.isEmpty)
            const KitNotice(
              title: 'ماژول قابل‌فروشی نیست',
              message:
                  'هنوز هیچ ماژول اختیاری برای فروش تعریف نشده است؛ '
                  'ماژول‌های زیرساختی و ثابت فروخته نمی‌شوند.',
            )
          else
            _hint(
              'هر ماژول فقط وقتی در این فهرست است که اپ خودش آن را «اختیاری» '
              'اعلام کرده باشد؛ ماژول‌های زیرساختی فروخته نمی‌شوند.',
            ),
          const SizedBox(height: 6),
          for (final m in _modules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  KitToggle(
                    value: m.isEnabled && _modulePicked[m.codeName] == true,
                    onChanged: (v) {
                      // وتوی منطقه: سوییچ بی‌اثر می‌ماند و دلیلش زیر نام است
                      if (!m.isEnabled) return;
                      setState(() => _modulePicked[m.codeName] = v);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${m.name} (${m.codeName})',
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 13,
                            color: m.isEnabled
                                ? palette.onSurface
                                : DialogKit.labelMuted,
                          ),
                        ),
                        if (m.subtitle.isNotEmpty)
                          Text(
                            m.subtitle,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11,
                              color: m.blockedReason.isEmpty
                                  ? DialogKit.labelMuted
                                  : palette.warning,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ]),
      ],
    );
  }

  Widget _buildStepFeatures(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(context, 'ویژگی‌ها', 'قابلیت‌های مصرفی و سهمیهٔ هرکدام.'),
        _stepBody(context, [
          if (_features.isEmpty)
            const KitNotice(
              title: 'قابلیتی ثبت نشده',
              message: 'ابتدا از «قابلیت‌های اشتراک» یک قابلیت بسازید.',
            )
          else if (_scopeFeatures.isEmpty)
            KitNotice(
              title: 'قابلیتی برای این مخاطب نیست',
              message:
                  'همهٔ قابلیت‌های ثبت‌شده دامنه‌ای غیر از «${_audienceLabels[_audienceIndex]}» دارند؛ '
                  'دامنهٔ قابلیت را از بخش «قابلیت‌های اشتراک» اصلاح کنید.',
            ),
          for (final f in _scopeFeatures)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  KitToggle(
                    value: f.selectable && _featurePicked[f.id] == true,
                    onChanged: (v) {
                      // وتوی منطقه: بدون خریدِ منطقه، مرکز نمی‌تواند بفروشد
                      if (!f.selectable) return;
                      setState(() => _featurePicked[f.id] = v);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f.title} (${f.fullKey})',
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 13,
                            color: f.selectable ? null : DialogKit.labelMuted,
                          ),
                        ),
                        Text(
                          '${_featureTypeFa[f.featureType] ?? f.featureType} · '
                          '${_unitFaFor(f)}'
                          '${f.isMetered ? '' : ' · بدون شمارش مصرف'}'
                          '${_isPoolRow(f) ? (f.scopeType == _kAudienceCustomer ? ' · استخر سهمیهٔ متقاضیان' : ' · استخر سهمیهٔ مراکز') : ''}',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11,
                            color: DialogKit.labelMuted,
                          ),
                        ),
                        if (f.blockedReason.isNotEmpty)
                          Text(
                            f.blockedReason,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11,
                              color: context.palette.warning,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!f.selectable) const SizedBox(width: 8),
                  if (f.selectable && f.minIntervalDays > 0) ...[
                    _intervalChip(f),
                    const SizedBox(width: 8),
                  ],
                  if (f.selectable &&
                      _hasQuotaNumber(f) &&
                      f.supportsUnlimited) ...[
                    _unlimitedChip(f),
                    const SizedBox(width: 8),
                  ],
                  if (f.selectable &&
                      _hasQuotaNumber(f) &&
                      !_unlimitedOn(f)) ...[
                    SizedBox(
                      width: 92,
                      height: DialogKit.inputHeightSm,
                      child: TextField(
                        controller: _featureQuota.putIfAbsent(
                          f.id,
                          () => TextEditingController(),
                        ),
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                        ),
                        decoration: kitInputDecoration(
                          context,
                          radius: 6,
                          hintText: _quotaHint(f),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (f.featureType == 'QUOTA') _resetDropdown(f),
                  ],
                ],
              ),
            ),
        ]),
      ],
    );
  }

  /// قابلیت‌هایی که این مخاطب می‌تواند بخرد. منطقه بر زیرمجموعه‌اش وتو دارد:
  /// هر سهمیه‌ای که می‌خرد استخری است که بعد بین مراکز تقسیم می‌شود.
  /// دامنهٔ متقاضی هم برای منطقه باز است (تصویر پروفایل، اطلاعات مهم، پروفایل
  /// کامل، تعداد معرفی و جستجو)؛ تا منطقه این کلیدها را نخرد، وتوی سقف
  /// اجازهٔ فروششان را در پلن‌های مرکز/متقاضی زیرمجموعه نمی‌دهد.
  List<FeatureModel> get _scopeFeatures => _features
      .where((f) => f.scopeType.isEmpty || _allowedScopes.contains(f.scopeType))
      .toList();

  Set<String> get _allowedScopes => _audienceScopeCode == _kAudienceRegion
      ? const {_kAudienceRegion, 'CENTER', _kAudienceCustomer}
      : _audienceScopeCode == _kAudienceCustomer
      ? const {_kAudienceCustomer}
      : const {'CENTER', _kAudienceCustomer};

  /// سهمیهٔ غیرمتعلق به خود منطقه که در پلن منطقه خریده می‌شود → استخر.
  bool _isPoolRow(FeatureModel f) =>
      _audienceScopeCode == _kAudienceRegion && f.scopeType != _kAudienceRegion;

  String get _audienceScopeCode => _audienceCodes[_audienceIndex];

  /// برچسب‌های FeatureType / FeatureUnit در بک‌اند.
  static const _featureTypeFa = {
    'QUOTA': 'سهمیه',
    'ACCESS': 'دسترسی',
    'LIMIT': 'سقف',
    'BENEFIT': 'مزیت',
  };
  static const _featureUnitFa = {
    'count': 'تعداد',
    'boolean': 'بولی',
    'request': 'درخواست',
    'user': 'کاربر',
    'case': 'پرونده',
    'gb': 'گیگابایت',
    'percent': 'درصد',
    'toman': 'تومان',
  };

  bool _unlimitedOn(FeatureModel f) => _featureUnlimited[f.id] == true;

  /// سهمیهٔ شمارشی و سقف ظرفیتی هر دو عدد می‌خواهند؛ فقط دسترسی بولی بی‌عدد است.
  bool _hasQuotaNumber(FeatureModel f) =>
      f.isMetered || f.featureType == 'LIMIT';

  /// واحدِ «سقف حجم هر فایل» در بک‌اند count است چون واحد مگابایت وجود ندارد.
  static const _unitOverrides = {'cloud.file_size_mb': 'مگابایت'};

  String _unitFaFor(FeatureModel f) =>
      _unitOverrides[f.fullKey] ?? _featureUnitFa[f.unit] ?? f.unit;

  String _quotaHint(FeatureModel f) {
    final override = _unitOverrides[f.fullKey];
    if (override != null) return override;
    return f.featureType == 'LIMIT' ? 'سقف' : 'سهمیه';
  }

  /// با تغییر مخاطب، انتخاب‌هایی که از دامنه خارج می‌شوند پاک می‌شوند.
  void _pruneOutOfScopePicks() {
    for (final f in _features) {
      final outOfScope =
          f.scopeType.isNotEmpty && !_allowedScopes.contains(f.scopeType);
      if (!outOfScope) continue;
      _featurePicked[f.id] = false;
      _featureUnlimited.remove(f.id);
      _featureReset.remove(f.id);
      _featureQuota.remove(f.id)?.dispose();
    }
    _basePlanCodes.removeWhere((c) => !_basePlans.any((p) => p.code == c));
    if (!_contentApplies) _contentPicks.clear();
    if (!_modulesApply) _modulePicked.clear();
  }

  /// سوییچ «بدون سقف» — سهمیه بی‌نهایت، بدون شمارش مصرف.
  Widget _unlimitedChip(FeatureModel f) {
    final palette = context.palette;
    final on = _unlimitedOn(f);
    return GestureDetector(
      onTap: () => setState(() => _featureUnlimited[f.id] = !on),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: on ? palette.successContainer : palette.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: on ? palette.success : palette.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 14,
              color: on ? palette.success : palette.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              'بدون سقف',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: on ? palette.success : palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// فاصلهٔ مصرف روی خودِ قابلیت تعریف می‌شود؛ در پلن فقط خواندنی است.
  Widget _intervalChip(FeatureModel f) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: palette.primary50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: palette.primary100),
      ),
      child: Text(
        'هر ${NumberHelper.toPersian(f.minIntervalDays)} روز یک بار',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: palette.primary700,
        ),
      ),
    );
  }

  Widget _resetDropdown(FeatureModel f) {
    final palette = context.palette;
    const labels = ['ماهانه', 'روزانه', 'هفتگی', 'دورهٔ اشتراک'];
    final idx = _featureReset[f.id] ?? 0;
    return Container(
      width: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: idx,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            color: palette.onSurface,
          ),
          items: [
            for (var i = 0; i < labels.length; i++)
              DropdownMenuItem(value: i, child: Text(labels[i])),
          ],
          onChanged: (v) => setState(() => _featureReset[f.id] = v ?? 0),
        ),
      ),
    );
  }

  Widget _buildStepCourses(BuildContext context) {
    final catalogEmpty = _contentOptions.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'دوره‌ها و آزمون‌ها',
          'مجموعهٔ محتوا موردی یا بر اساس دسته/نوع/برچسب انتخاب می‌شود؛ فهرست هر بار زنده خوانده می‌شود، پس محتوای تازهٔ همان مجموعه خودش زیر پوشش می‌گیرد.',
        ),
        _stepBody(context, [
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                _SegmentedTab(
                  label: i == 0 ? 'دوره' : 'آزمون',
                  selected: _contentKindIndex == i,
                  onTap: () => setState(() {
                    _contentKindIndex = i;
                    _contentOptionIndex = null;
                  }),
                ),
                if (i != 1) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _labeledField(
                  label: 'مبنای پوشش',
                  child: _labelDropdown(
                    _contentKindIndex == 0
                        ? _courseScopeLabels
                        : _examScopeLabels,
                    _contentKindIndex == 0
                        ? _courseScopeIndex
                        : _examScopeIndex,
                    (i) => setState(() {
                      if (_contentKindIndex == 0) {
                        _courseScopeIndex = i;
                      } else {
                        _examScopeIndex = i;
                      }
                      _contentOptionIndex = null;
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _labeledField(
                  label: _contentKindIndex == 0 ? 'دوره' : 'آزمون',
                  child: _contentPickerField(catalogEmpty: catalogEmpty),
                ),
              ),
              const SizedBox(width: 10),
              KitPrimaryButton(
                label: 'افزودن',
                width: 100,
                height: DialogKit.inputHeightSm,
                fontSize: 13,
                onPressed: _addContentPick,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_contentPicks.isEmpty)
            const KitNotice(
              title: 'بدون محتوا',
              message:
                  'اگر این پلن دوره یا آزمونی ندارد، این مرحله را رد کنید.',
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _contentPicks.length; i++)
                  Chip(
                    label: Text(
                      _contentPicks[i].label,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                      ),
                    ),
                    onDeleted: () => _dropContentPick(i),
                  ),
              ],
            ),
        ]),
      ],
    );
  }

  /// گزینه‌های منبعِ انتخابگر محتوا؛ برای «نوع آزمون» شناسه‌ای نیست و
  /// مقدار متنی (NEO و…) به بک‌اند می‌رود.
  List<_ContentOption> get _contentOptions {
    if (_contentKindIndex == 1) {
      if (_examScopeIndex == 1) {
        return [
          for (final t in _examTypeCodes) _ContentOption(t, valueText: t),
        ];
      }
      return [
        for (final e in _exams) _ContentOption(e.label, resourceId: e.id),
      ];
    }
    return switch (_courseScopeIndex) {
      1 => [
        for (final c in _categories) _ContentOption(c.label, resourceId: c.id),
      ],
      2 => [
        for (final t in _courseTypes) _ContentOption(t.label, resourceId: t.id),
      ],
      3 => [
        for (final t in _courseTags) _ContentOption(t.label, resourceId: t.id),
      ],
      _ => [
        for (final c in _courses) _ContentOption(c.label, resourceId: c.id),
      ],
    };
  }

  String get _contentScopeLabel => _contentKindIndex == 0
      ? _courseScopeLabels[_courseScopeIndex]
      : _examScopeLabels[_examScopeIndex];

  void _addContentPick() {
    final options = _contentOptions;
    final idx = _contentOptionIndex;
    if (idx == null || idx < 0 || idx >= options.length) {
      _toastError('یک مورد از فهرست انتخاب کنید');
      return;
    }
    final o = options[idx];
    if (o.resourceId == null && o.valueText == null) {
      _toastError('این مورد شناسهٔ معتبر ندارد');
      return;
    }
    final pick = _ContentPick(
      itemType: _contentKindIndex == 0 ? 'COURSE' : 'TEST',
      resourceType: _contentKindIndex == 0
          ? _courseScopeCodes[_courseScopeIndex]
          : _examScopeCodes[_examScopeIndex],
      resourceId: o.resourceId,
      valueText: o.valueText,
      label: '$_contentScopeLabel — ${o.label}',
    );
    if (_contentPicks.any(
      (p) =>
          p.itemType == pick.itemType &&
          p.resourceType == pick.resourceType &&
          p.resourceId == pick.resourceId &&
          p.valueText == pick.valueText,
    )) {
      _toastError('این مورد قبلاً اضافه شده است');
      return;
    }
    setState(() {
      _contentPicks.add(pick);
      _contentOptionIndex = null;
    });
  }

  void _dropContentPick(int index) =>
      setState(() => _contentPicks.removeAt(index));

  /// دراپ‌داون برچسب‌های ثابت (نوع و مبنای پوشش).
  Widget _labelDropdown(List<String> labels, int idx, ValueChanged<int> onSel) {
    return Container(
      height: DialogKit.inputHeightSm,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: idx,
          style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
          items: [
            for (var i = 0; i < labels.length; i++)
              DropdownMenuItem(value: i, child: Text(labels[i])),
          ],
          onChanged: (v) => onSel(v ?? 0),
        ),
      ),
    );
  }

  /// برچسب مورد انتخاب‌شده در اینپوت منبع؛ null یعنی هنوز انتخاب نشده.
  String? get _selectedContentLabel {
    final options = _contentOptions;
    final idx = _contentOptionIndex;
    if (idx == null || idx < 0 || idx >= options.length) return null;
    return options[idx].label;
  }

  /// اینپوت منبع محتوا. دراپ‌داون برای کاتالوگی با صد دوره ساخته نمی‌شود؛
  /// کلیک روی خودِ اینپوت همان «جستجو» است.
  Widget _contentPickerField({required bool catalogEmpty}) {
    final selected = _selectedContentLabel;
    return Container(
      height: DialogKit.inputHeightSm,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const ValueKey('content-picker'),
              onTap: catalogEmpty ? null : _openContentPicker,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  selected ??
                      (catalogEmpty
                          ? 'کاتالوگ این مجموعه خالی است'
                          : 'جستجو و انتخاب…'),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: selected == null
                        ? DialogKit.muted
                        : context.palette.onSurface,
                  ),
                ),
              ),
            ),
          ),
          if (selected != null)
            IconButton(
              key: const ValueKey('content-clear'),
              onPressed: () => setState(() => _contentOptionIndex = null),
              icon: const Icon(Icons.close_rounded, size: 15),
              tooltip: 'پاک کردن انتخاب',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 30, height: 34),
            ),
          IconButton(
            onPressed: catalogEmpty ? null : _openContentPicker,
            icon: const Icon(Icons.search_rounded, size: 18),
            tooltip: 'جستجو در فهرست',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
          ),
        ],
      ),
    );
  }

  Future<void> _openContentPicker() async {
    final picked = await showDialog<int>(
      context: context,
      builder: (_) => _ContentOptionDialog(
        title: _contentKindIndex == 0
            ? 'انتخاب دوره — $_contentScopeLabel'
            : 'انتخاب آزمون — $_contentScopeLabel',
        options: _contentOptions,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _contentOptionIndex = picked);
  }

  Widget _buildStepPublish(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'انتشار و سازگاری',
          'مشخص کنید پلن کِی، برای چه کسانی و روی چه اشتراک پایه‌ای قابل خرید باشد.',
        ),
        _stepBody(context, [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _labeledField(
                  label: 'شروع فروش',
                  child: _dateField(
                    _saleStart,
                    key: const ValueKey('sale-start'),
                    onPick: () => _pickDate(true),
                    onClear: () => setState(() => _saleStart = null),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'پایان فروش',
                  child: _dateField(
                    _saleEnd,
                    key: const ValueKey('sale-end'),
                    onPick: () => _pickDate(false),
                    onClear: () => setState(() => _saleEnd = null),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _labeledField(
                  label: 'ترتیب نمایش',
                  child: _numberField(
                    _sortOrderController,
                    hint: 'خالی = آخر فهرست',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _hint(
            'اگر هر دو تاریخ پر باشند، شروع باید قبل از پایان باشد. '
            'پلن فقط وقتی قابل خرید است که عمومی و فعال باشد.',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              KitToggle(
                value: _isPublic,
                onChanged: (v) => setState(() {
                  _isPublic = v;
                  if (!v) _isFeatured = false;
                }),
              ),
              const SizedBox(width: 10),
              const Text(
                'عمومی (در فروشگاه نمایش داده شود)',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Opacity(
                opacity: _isPublic ? 1 : .45,
                child: Row(
                  children: [
                    KitToggle(
                      value: _isFeatured,
                      onChanged: (v) =>
                          setState(() => _isFeatured = _isPublic && v),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'پلن ویژه',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              KitToggle(
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(width: 10),
              const Text(
                'فعال',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!_isAddonPlan())
            const KitNotice(
              title: 'پلن مستقل',
              message:
                  'این پلن از نوع اشتراک است و برای خودش پلن پایه نمی‌خواهد.',
            )
          else if (_basePlans.isEmpty)
            const KitNotice(
              title: 'پلن پایه‌ای مطابق این مخاطب نیست',
              message:
                  'برای افزودنی دست‌کم یک اشتراکِ فعال با همان مخاطب بسازید، '
                  'یا مخاطب را در مرحلهٔ ۲ تغییر دهید.',
            )
          else ...[
            KitFieldLabel('پلن‌های پایهٔ مجاز', required: true),
            for (final p in _basePlans)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    KitToggle(
                      value: _basePlanCodes.contains(p.code),
                      onChanged: (v) => setState(
                        () => v
                            ? _basePlanCodes.add(p.code)
                            : _basePlanCodes.remove(p.code),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${p.title} (${p.code})',
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      CommerceFormat.money(p.price),
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: DialogKit.labelMuted,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            _hint(
              'افزودنی فقط روی این اشتراک‌ها فروخته می‌شود؛ دامنهٔ هر دو '
              'باید یکی باشد.',
            ),
          ],
        ]),
      ],
    );
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final initial = (isStart ? _saleStart : _saleEnd) ?? now;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: initial,
        includeTime: false,
        // پنجرهٔ فروش ممکن است از گذشته باز شده باشد؛ تقویم بی‌minDate
        // سال‌های پیش را فهرست نمی‌کند و تاریخِ عقب‌تر انتخابی نمی‌شود.
        minDate: DateTime(now.year - 5, 1, 1),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _saleStart = DateTime(picked.year, picked.month, picked.day);
      } else {
        _saleEnd = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      }
    });
  }

  Widget _dateField(
    DateTime? value, {
    Key? key,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return SizedBox(
      height: DialogKit.inputHeightSm,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: key,
              onTap: onPick,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: DialogKit.inputBorder),
                ),
                child: Text(
                  value == null ? 'بدون محدودیت' : CommerceFormat.date(value),
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: value == null
                        ? DialogKit.muted
                        : context.palette.onSurface,
                  ),
                ),
              ),
            ),
          ),
          if (value != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 16),
              tooltip: 'پاک کردن',
            ),
        ],
      ),
    );
  }

  String get _priceReviewText {
    final price = _intValue(_priceController) ?? 0;
    final old = _intValue(_oldPriceController) ?? 0;
    if (old <= price) return CommerceFormat.money(price);
    return '${CommerceFormat.money(price)} '
        '(قبل از تخفیف: ${CommerceFormat.money(old)})';
  }

  Widget _buildStepReview(BuildContext context) {
    final items = _buildItems();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          context,
          'بازبینی و انتشار',
          'آخرین بررسی پیش از ساخت پلن.',
        ),
        _stepBody(context, [
          _row('عنوان', _titleController.text.trim()),
          _row('کد', _codeController.text.trim()),
          _row('نوع', _planTypeLabels[_planTypeIndex]),
          _row('مخاطب', _audienceLabels[_audienceIndex]),
          _row(
            'مدت',
            _unlimitedDuration
                ? 'نامحدود'
                : '${DialogKit.fa(_durationController.text)} '
                      '${_unitLabels[_durationUnitIndex]}',
          ),
          _row('قیمت', _priceReviewText),
          _row(
            'سقف خرید',
            _limitController.text.trim().isEmpty
                ? 'نامحدود'
                : DialogKit.fa(_limitController.text.trim()),
          ),
          _row(
            'آزمایشی / مهلت',
            '${DialogKit.fa((_intValue(_trialController) ?? 0))} / '
                '${DialogKit.fa((_intValue(_graceController) ?? 0))} روز',
          ),
          _row(
            'رتبهٔ ارتقاء',
            _upgradeAllowed
                ? DialogKit.fa(_rankController.text)
                : 'ارتقاء ممنوع',
          ),
          _row(
            'تمدید خودکار',
            _autoRenewAvailable && _autoRenew ? 'مجاز' : 'ممنوع',
          ),
          _row('پنجرهٔ فروش', _saleWindowText),
          _row('انتشار', _publishText),
          _row(
            'پلن‌های پایه',
            _isAddonPlan() ? _basePlanCodes.join('، ') : '—',
          ),
          _row('تعداد آیتم', _itemsSummary(items)),
          if (_busy) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(minHeight: 3),
          ],
        ]),
      ],
    );
  }

  String get _saleWindowText {
    if (_saleStart == null && _saleEnd == null) return 'همیشه در دسترس';
    return '${_saleStart == null ? '—' : CommerceFormat.date(_saleStart)} '
        'تا ${_saleEnd == null ? '—' : CommerceFormat.date(_saleEnd)}';
  }

  String get _publishText => [
    if (_isPublic) 'عمومی',
    if (_isFeatured && _isPublic) 'ویژه',
    if (_isActive) 'فعال',
    if (!_isActive) 'غیرفعال (قابل خرید نیست)',
  ].join(' · ');

  String _itemsSummary(List<Map<String, dynamic>> items) {
    int count(String type) => items.where((i) => i['item_type'] == type).length;
    return '${DialogKit.fa(items.length)} — '
        'قابلیت ${DialogKit.fa(count('FEATURE'))}، '
        'ماژول ${DialogKit.fa(count('MODULE'))}، '
        'محتوا ${DialogKit.fa(count('COURSE') + count('TEST'))}';
  }

  Widget _row(String k, String v) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              k,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v.isEmpty ? '—' : v,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// توضیحات کامل — متن ساده (ستون description در بک‌اند Markdown نمی‌خورد).
  Widget _buildDescriptionEditor(BuildContext context) {
    return Container(
      height: 155,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextField(
                controller: _fullDescController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  height: 1.8,
                ),
                decoration: kitBareInputDecoration(
                  context,
                  hintText:
                      'مزایا، شرایط استفاده و مواردی که خریدار باید بداند ...',
                  contentPadding: const EdgeInsets.all(12),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 8,
            start: 12,
            child: kitCounter(
              '${DialogKit.fa(_fullDescController.text.length)} نویسه',
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧩 آیتم Step
// ============================================================

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.index,
    required this.title,
    required this.current,
  });

  final int index;
  final String title;
  final int current;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final primary = palette.primary500;
    final isCurrent = index == current;
    final isDone = index < current;
    final color = isDone
        ? palette.success
        : isCurrent
        ? primary
        : _kStepIdleText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isDone || isCurrent ? color : _kStepIdleBg,
            shape: BoxShape.circle,
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
              : Text(
                  DialogKit.fa(index + 1),
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isCurrent ? Colors.white : _kStepIdleText,
                  ),
                ),
        ),
        const SizedBox(height: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 88),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              maxLines: 1,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 10.5,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// یک ماژول از رجیستری اشتراک (خروجیِ endpoint «admin/module-registry/»).
///
/// منبعش تنظیمات خودِ اپ (apps.py) است، نه ردیفی که دستی در جدول ماژول‌ها
/// ساخته شده باشد؛ به همین دلیل `module_id` می‌تواند null باشد و در این
/// حالت آن ماژول در پلن قابل ارجاع نیست.
class _ModuleOption {
  const _ModuleOption({
    required this.moduleId,
    required this.codeName,
    required this.name,
    required this.description,
    required this.featureCount,
    required this.isActive,
    this.selectable = true,
    this.blockedReason = '',
  });

  factory _ModuleOption.fromJson(Map<String, dynamic> j) => _ModuleOption(
    moduleId: (j['module_id'] as num?)?.toInt(),
    codeName: j['code_name'] as String? ?? '',
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    featureCount: (j['feature_count'] as num?)?.toInt() ?? 0,
    isActive: j['is_active'] as bool? ?? true,
    selectable: j['selectable'] is bool ? j['selectable'] as bool : true,
    blockedReason: j['blocked_reason'] as String? ?? '',
  );

  /// شناسهٔ ردیف CloudModule؛ همان چیزی که آیتم MODULE می‌فرستد.
  final int? moduleId;
  final String codeName;
  final String name;
  final String description;

  /// تعداد قابلیت‌های فعال این ماژول در کاتالوگ اشتراک.
  final int featureCount;
  final bool isActive;

  /// وتوی منطقه: False یعنی منطقه این ماژول را نخریده، پس مرکز هم نمی‌تواند
  /// آن را در پلن بگذارد. ردیف حذف نمی‌شود؛ با دلیلش غیرفعال می‌شود.
  final bool selectable;
  final String blockedReason;

  bool get isSellable => moduleId != null && isActive;
  bool get isEnabled => isSellable && selectable;

  String get subtitle => [
    if (description.isNotEmpty) description,
    if (featureCount > 0) '${DialogKit.fa(featureCount)} قابلیت',
    if (blockedReason.isNotEmpty) blockedReason,
  ].join(' · ');
}

/// یک ردیف از کاتالوگ محتوا — سرور فقط شناسه و برچسب فارسی می‌فرستد.
class _CatalogItem {
  const _CatalogItem(this.id, this.label);

  final int id;
  final String label;
}

/// یک گزینه از کاتالوگ منبع: یا شناسهٔ مورد، یا نوع آزمون (متنی).
class _ContentOption {
  const _ContentOption(this.label, {this.resourceId, this.valueText});

  final String label;
  final int? resourceId;
  final String? valueText;
}

/// یک آیتم محتوای قطعی‌شدهٔ پلن، همراه برچسب نمایشی‌اش.
class _ContentPick {
  const _ContentPick({
    required this.itemType,
    required this.resourceType,
    required this.label,
    this.resourceId,
    this.valueText,
  });

  final String itemType;
  final String resourceType;
  final String label;
  final int? resourceId;
  final String? valueText;
}

// ============================================================
// 🔎 دیالوگ جستجو در منبع محتوا (دوره / آزمون / دسته / نوع / برچسب)
// ============================================================

/// فهرست‌های چندصدتایی با دراپ‌داون انتخاب نمی‌شوند؛ این دیالوگ با هر نویسه
/// فیلتر می‌کند و نشان اصلیِ گزینه را برمی‌گرداند تا انتخابگر بتواند خودش
/// مبنای پوشش را عوض کند بدون اینکه انتخابِ گم‌شده باقی بماند.
class _ContentOptionDialog extends StatefulWidget {
  const _ContentOptionDialog({required this.title, required this.options});

  final String title;
  final List<_ContentOption> options;

  @override
  State<_ContentOptionDialog> createState() => _ContentOptionDialogState();
}

class _ContentOptionDialogState extends State<_ContentOptionDialog> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// جفت (نشان اصلی، گزینه) — نشان باید همانی باشد که فرم والد می‌شناسد.
  List<(int, _ContentOption)> get _matches {
    final q = _search.text.trim().toLowerCase();
    return [
      for (var i = 0; i < widget.options.length; i++)
        if (q.isEmpty || widget.options[i].label.toLowerCase().contains(q))
          (i, widget.options[i]),
    ];
  }

  void _choose(int index) =>
      Navigator.of(context, rootNavigator: true).pop(index);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final matches = _matches;
    return KitModal(
      width: 560,
      height: 560,
      headerHeight: 80,
      titleFontSize: 17,
      title: widget.title,
      subtitle: matches.length == widget.options.length
          ? '${DialogKit.fa(widget.options.length)} مورد'
          : '${DialogKit.fa(matches.length)} از '
                '${DialogKit.fa(widget.options.length)} مورد',
      headerLeading: const KitLeadingIcon(icon: Icons.search_rounded, size: 40),
      onClose: () => Navigator.of(context, rootNavigator: true).pop(),
      bodyPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: DialogKit.inputHeightSm,
            child: TextField(
              key: const ValueKey('content-search'),
              controller: _search,
              autofocus: true,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13.5,
              ),
              decoration: kitInputDecoration(
                context,
                radius: 6,
                hintText: 'نام را بنویسید…',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: matches.isEmpty
                ? Center(
                    child: Text(
                      _search.text.trim().isEmpty
                          ? 'موردی در این مجموعه نیست'
                          : 'موردی با این نام پیدا نشد',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (context, i) {
                      final (index, option) = matches[i];
                      // Material شفاف: بیرون لیست، رنگ دیالوگ جوهر ListTile را می‌پوشاند.
                      return Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          dense: true,
                          onTap: () => _choose(index),
                          title: Text(
                            option.label,
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      footer: Align(
        alignment: AlignmentDirectional.centerStart,
        child: KitSecondaryButton(
          label: 'بستن',
          width: 105,
          height: 40,
          radius: 7,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 تب Segmented نوع پلن
// ============================================================

class _SegmentedTab extends StatelessWidget {
  const _SegmentedTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.palette.primary500;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: DialogKit.inputHeightSm,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? primary : DialogKit.inputBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? primary : const Color(0xFF44557E),
          ),
        ),
      ),
    );
  }
}
