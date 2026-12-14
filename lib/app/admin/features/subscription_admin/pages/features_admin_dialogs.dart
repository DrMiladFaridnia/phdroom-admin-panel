// lib/app/pages/customer/subscription_admin/features_admin_dialogs.dart
// DIALOG: Feature Create/Edit → SHARED SHELL: KitModal (admin_dialog_shell)

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// ساخت/ویرایش قابلیت اشتراک (existing=null یعنی ساخت).
Future<bool?> showFeatureFormDialog(
  BuildContext context, {
  FeatureModel? existing,
}) {
  final formKey = GlobalKey<_FeatureFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: existing == null ? 'تعریف قابلیت جدید' : 'ویرایش قابلیت',
    subtitle: existing?.fullKey,
    icon: Icons.bolt_outlined,
    width: 660,
    height: 640,
    body: _FeatureForm(key: formKey, busy: busy, existing: existing),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: existing == null ? 'ثبت قابلیت' : 'ذخیره تغییرات',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

/// مشاهدهٔ فقط‌خواندنی قابلیت اشتراک.
// DIALOG: Feature Details Drawer → SHARED SHELL: KitModal (admin_dialog_shell)
// ساختار نمایش اطلاعات بر اساس InfoDetailsDialog: کارت‌های خلاصهٔ رنگی
// بالا + کارت‌های بخشی (اطلاعات اصلی / جزئیات تکمیلی / پشتیبانی).
Future<void> showFeatureDetailsDialog(
  BuildContext context,
  FeatureModel f, {
  VoidCallback? onEdit,
}) {
  return showAdminDialog<void>(
    context,
    title: f.title.isEmpty ? 'قابلیت اشتراک' : f.title,
    subtitle: f.fullKey.isEmpty ? f.code : f.fullKey,
    icon: Icons.bolt_outlined,
    width: 820,
    height: 660,
    body: ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        _featureSummaryCards(context, f),
        const SizedBox(height: 16),
        _featureInfoCards(context, f),
        const SizedBox(height: 16),
        _featureSupportCard(context, f),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: 'ویرایش',
        onPressed: () {
          Navigator.of(context, rootNavigator: true).pop();
          onEdit?.call();
        },
      ),
    ],
  );
}

/// ردیف ۴ کارت خلاصهٔ رنگی (وضعیت / نوع / واحد / ماژول).
Widget _featureSummaryCards(BuildContext context, FeatureModel f) {
  final palette = context.palette;
  final active = f.isActive;

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'وضعیت',
      value: active ? 'فعال' : 'غیرفعال',
      icon: active ? Icons.check_circle_outline_rounded : Icons.block_rounded,
      tint: active ? palette.successContainer : palette.surfaceContainerHigh,
      iconBg: (active ? palette.success : palette.onSurfaceVariant).withValues(
        alpha: 0.16,
      ),
      iconColor: active ? palette.success : palette.onSurfaceVariant,
      dot: active ? palette.success : null,
    ),
    KitSummaryItem(
      label: 'نوع',
      value: _featTypeFa(f.featureType),
      icon: Icons.layers_outlined,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
    ),
    KitSummaryItem(
      label: 'واحد',
      value: _unitFa(f.unit),
      icon: Icons.straighten_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
    ),
    KitSummaryItem(
      label: 'ماژول',
      value: f.moduleCode.isEmpty ? '—' : f.moduleCode,
      icon: Icons.extension_outlined,
      tint: palette.warningContainer,
      iconBg: palette.warning.withValues(alpha: 0.16),
      iconColor: palette.warning,
      ltr: true,
    ),
  ];

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 680) {
        return Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              Expanded(child: KitSummaryCard(item: items[i])),
              if (i < items.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      }
      final double half = (constraints.maxWidth - 14) / 2;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final item in items)
            SizedBox(
              width: half,
              child: KitSummaryCard(item: item),
            ),
        ],
      );
    },
  );
}

/// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: جزئیات تکمیلی).
Widget _featureInfoCards(BuildContext context, FeatureModel f) {
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'نوع',
          value: KitValueText(_featTypeFa(f.featureType)),
        ),
        KitDetailRow(label: 'واحد', value: KitValueText(_unitFa(f.unit))),
        KitDetailRow(
          label: 'دامنه',
          value: KitValueText(_featScopeFa(f.scopeType)),
        ),
        KitDetailRow(
          label: 'بازنشانی',
          value: KitValueText(_featResetFa(f.defaultResetType)),
        ),
        KitDetailRow(
          label: 'فاصلهٔ مصرف',
          value: KitValueText(
            f.minIntervalDays > 0
                ? 'هر '
                      '${CommerceErrorHandler.durationText(Duration(days: f.minIntervalDays))} '
                      'یک بار'
                : 'بدون فاصله',
          ),
          last: true,
        ),
      ],
    ),
  );
  final supp = KitSectionCard(
    icon: Icons.settings_outlined,
    title: 'جزئیات تکمیلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(label: 'کد', value: KitValueText(f.code, ltr: true)),
        KitDetailRow(
          label: 'کلید کامل',
          value: KitValueText(f.fullKey.isEmpty ? '—' : f.fullKey, ltr: true),
        ),
        KitDetailRow(
          label: 'ماژول',
          value: KitValueText(
            f.moduleCode.isEmpty ? '—' : f.moduleCode,
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: KitValueText(f.isActive ? 'فعال' : 'غیرفعال'),
          last: true,
        ),
      ],
    ),
  );

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 760) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: main),
            const SizedBox(width: 16),
            Expanded(child: supp),
          ],
        );
      }
      return Column(children: [main, const SizedBox(height: 16), supp]);
    },
  );
}

/// کارت پرچم‌های پشتیبانی (تمام عرض).
Widget _featureSupportCard(BuildContext context, FeatureModel f) {
  return KitSectionCard(
    icon: Icons.tune_rounded,
    title: 'پشتیبانی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'پشتیبانی نامحدود',
          value: KitValueText(f.supportsUnlimited ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'پشتیبانی افزودنی',
          value: KitValueText(f.supportsAddon ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'دست‌کاری دستی سهمیه',
          value: KitValueText(f.supportsOverride ? 'مجاز' : 'ممنوع'),
        ),
        KitDetailRow(
          label: 'شمارش مصرف',
          value: KitValueText(f.isMetered ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'ترتیب نمایش',
          value: KitValueText(DialogKit.fa(f.sortOrder)),
          last: true,
        ),
      ],
    ),
  );
}

String _featTypeFa(String t) => switch (t) {
  'QUOTA' => 'سهمیه',
  'ACCESS' => 'دسترسی',
  'LIMIT' => 'سقف ظرفیت',
  'BENEFIT' => 'مزیت',
  _ => t,
};

String _featScopeFa(String s) => switch (s) {
  'CUSTOMER' => 'متقاضی',
  'USER' => 'کاربر',
  'CENTER' => 'مرکز',
  'REGION' => 'موسسه',
  _ => s,
};

String _featResetFa(String r) => switch (r) {
  'NONE' => 'بدون بازنشانی',
  'DAILY' => 'روزانه',
  'WEEKLY' => 'هفتگی',
  'MONTHLY' => 'ماهانه',
  'SUBSCRIPTION_PERIOD' => 'دورهٔ اشتراک',
  _ => r,
};

class _FeatureForm extends StatefulWidget {
  const _FeatureForm({super.key, required this.busy, this.existing});

  final ValueNotifier<bool> busy;
  final FeatureModel? existing;

  @override
  State<_FeatureForm> createState() => _FeatureFormState();
}

class _FeatureFormState extends State<_FeatureForm> {
  final _service = SubscriptionAdminService();

  late final TextEditingController _code;
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _usageKey;
  late final TextEditingController _interval;
  late final TextEditingController _sortOrder;

  late String _type;
  late String _unit;
  late String _scope;
  late String _reset;
  late bool _unlimited;
  late bool _addon;
  late bool _override;
  late bool _metered;
  late bool _active;

  List<Map<String, dynamic>> _modules = const [];

  /// کاتالوگ قابلیت‌ها (`admin/feature-registry/`) — فقط کلیدهایی که سرور
  /// واقعاً گیت می‌کند، با نام فارسی، نوع و دامنهٔ تعیین‌شده در کد.
  List<Map<String, dynamic>> _catalog = const [];

  /// ردیف انتخاب‌شده از کاتالوگ؛ تا این نباشد فرم ساخت قابل ارسال نیست.
  Map<String, dynamic>? _picked;

  /// قابلیت‌های همان ماژول — تا تکراری بودن کد پیش از ارسال گفته شود.
  List<FeatureModel> _siblings = const [];
  int? _moduleId;

  final Map<String, String> _fieldErr = {};
  String _err = '';

  static const _typeLabels = {
    'QUOTA': 'سهمیه (قابل مصرف)',
    'ACCESS': 'دسترسی (کلید روشن/خاموش)',
    'LIMIT': 'سقف ثابت',
    'BENEFIT': 'مزیت',
  };

  /// «بولی» فقط برای دسترسی معنا دارد؛ بقیهٔ نوع‌ها مقدار عددی می‌خواهند.
  static const _numericUnits = [
    'count',
    'request',
    'user',
    'case',
    'gb',
    'percent',
    'toman',
  ];

  /// دامنه‌هایی که واقعاً قابل فروش‌اند: پلن با مخاطب «کاربر» ساخته نمی‌شود،
  /// پس قابلیت کاربری هرگز در ویزارد پلن دیده نمی‌شود.
  static const _scopeLabels = {
    'CUSTOMER': 'متقاضی',
    'CENTER': 'مرکز',
    'REGION': 'موسسه',
  };

  static const _resetLabels = {
    'NONE': 'بدون بازنشانی',
    'DAILY': 'روزانه',
    'WEEKLY': 'هفتگی',
    'MONTHLY': 'ماهانه',
    'SUBSCRIPTION_PERIOD': 'دورهٔ اشتراک',
  };

  static final _codePattern = RegExp(r'^[A-Za-z][A-Za-z0-9_-]{0,99}$');

  bool get _isAccess => _type == 'ACCESS';

  /// هویت (ماژول، کد، نام، نوع، دامنه) از کاتالوگ کد می‌آید و قفل است؛ فقط
  /// ردیفی که کاتالوگ نمی‌شناسد دست‌ورز می‌ماند.
  bool get _locked => _picked != null;

  /// ورودی‌های هویت فقط روی ردیفی که کاتالوگِ کد نمی‌شناسد دست‌ورز می‌مانند؛
  /// در حالت ساخت هیچ‌وقت — چون هویت را باید از فهرست کد انتخاب کرد.
  bool get _identityEditable => widget.existing != null && !_locked;

  /// دو بخش آخرِ مسیر پایتونِ گیت — تا ادمین بداند کدِ کدام سرویس است.
  String get _gateLabel {
    final gate = (_picked?['gate'] as String?) ?? '';
    if (gate.isEmpty) return '';
    final parts = gate.split('.');
    return parts.length <= 2 ? gate : parts.sublist(parts.length - 2).join('.');
  }

  /// همهٔ ماشین شمارش (رکور مصرف، دورهٔ بازنشانی، فاصله، نامحدود) فقط روی
  /// قابلیت شمارش‌شونده کار می‌کند.
  bool get _counted => _metered && !_isAccess;

  List<String> get _typeOptions => _typeLabels.keys.toList();

  List<String> get _unitOptions => _isAccess
      ? const ['boolean']
      : (_numericUnits.contains(_unit)
            ? _numericUnits
            : [_unit, ..._numericUnits]);

  List<String> get _scopeOptions => _scopeLabels.containsKey(_scope)
      ? _scopeLabels.keys.toList()
      : [_scope];

  List<String> get _resetOptions =>
      _resetLabels.containsKey(_reset) ? _resetLabels.keys.toList() : [_reset];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _code = TextEditingController(text: e?.code ?? '');
    _title = TextEditingController(text: e?.title ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _usageKey = TextEditingController(text: e?.usageKey ?? '');
    _interval = TextEditingController(
      text: (e?.minIntervalDays ?? 0) > 0 ? '${e!.minIntervalDays}' : '',
    );
    _sortOrder = TextEditingController(
      text: (e?.sortOrder ?? 0) > 0 ? '${e!.sortOrder}' : '',
    );
    _type = _typeLabels.containsKey(e?.featureType) ? e!.featureType : 'QUOTA';
    _unit = _pick(e?.unit, _isAccess ? 'boolean' : 'count');
    _scope = _pick(e?.scopeType, 'CUSTOMER');
    _reset = _pick(e?.defaultResetType, 'NONE');
    _unlimited = e?.supportsUnlimited ?? true;
    _addon = e?.supportsAddon ?? true;
    _override = e?.supportsOverride ?? true;
    _metered = e?.isMetered ?? true;
    _active = e?.isActive ?? true;
    _loadModules();
  }

  /// مقدار سرور را حتی اگر در فهرست گزینه‌ها نبود نگه می‌دارد؛ پاک کردن
  /// بی‌صدای دادهٔ قدیمی از کار این فرم نیست.
  String _pick(String? stored, String fallback) =>
      stored == null || stored.isEmpty ? fallback : stored;

  /// ماژول‌ها و قابلیت‌ها از کاتالوگ کد می‌آیند (`admin/feature-registry/`)،
  /// نه از فهرست دستی: ماژولی در فرم هست که دست‌کم یک گیت در کد داشته باشد
  /// و نام هر قابلیت همان چیزی است که سرویس‌ها می‌خوانند.
  Future<void> _loadModules() async {
    try {
      final rows = await _service.listFeatureRegistry();
      if (!mounted) return;
      final byModule = <int, Map<String, dynamic>>{};
      for (final row in rows) {
        final id = (row['module_id'] as num?)?.toInt();
        if (id == null) continue;
        byModule.putIfAbsent(id, () {
          return {
            'id': id,
            'name': row['module_name'],
            'code_name': row['module_code'],
            'count': 0,
          };
        });
        byModule[id]!['count'] = (byModule[id]!['count'] as int) + 1;
      }
      setState(() {
        _catalog = rows;
        _modules = byModule.values.toList();
      });
      final stored = widget.existing?.fullKey;
      final decl = stored == null ? null : _declaration(stored);
      if (decl != null) {
        // هویت از کد قفل می‌شود؛ فقط خط‌مشی فروش از ردیف سرور می‌ماند.
        _apply(decl, keepAdminPolicy: true);
        await _loadSiblings(_moduleId!);
        return;
      }
      final legacy = widget.existing;
      final legacyId = legacy?.moduleId;
      if (legacyId == null ||
          _modules.any((m) => (m['id'] as num).toInt() == legacyId)) {
        return;
      }
      // ردیفی که کاتالوگِ کد نمی‌شناسد: ماژولش را از خودِ ردیف می‌گیریم تا
      // ویرایشش ماژول را نبازد؛ هویتش هم دست‌ورز می‌ماند.
      setState(() {
        _moduleId = legacyId;
        _modules = [
          ..._modules,
          {
            'id': legacyId,
            'name': legacy!.moduleCode.isEmpty ? legacy.code : legacy.moduleCode,
            'code_name': legacy.moduleCode,
            'count': 0,
          },
        ];
      });
      await _loadSiblings(legacyId);
    } on CommerceApiException catch (ex) {
      if (!mounted) return;
      setState(() => _err = ex.message);
    }
  }

  Map<String, dynamic>? _declaration(String fullKey) {
    for (final row in _catalog) {
      if (row['full_key'] == fullKey) return row;
    }
    return null;
  }

  /// ردیف‌های کاتالوگِ همان ماژول — منبع انتخابگر قابلیت.
  List<Map<String, dynamic>> get _catalogForModule {
    final code = _moduleCode;
    return [
      for (final row in _catalog)
        if (row['module_code'] == code) row,
    ];
  }

  String? get _moduleCode {
    for (final m in _modules) {
      if ((m['id'] as num?)?.toInt() == _moduleId) return m['code_name'] as String;
    }
    return null;
  }

  /// پر کردن فرم از یک ردیف کاتالوگ. روی ویرایش فقط «شکل» قابلیت از کد
  /// می‌آید؛ عنوان، توضیح، کلید مصرف و خط‌مشی فروش همان چیزی می‌ماند که
  /// سرور دارد — چون رکوردهای مصرف با کلید مصرف نوشته شده‌اند.
  void _apply(Map<String, dynamic> row, {bool keepAdminPolicy = false}) {
    setState(() {
      _picked = row;
      _moduleId = (row['module_id'] as num).toInt();
      _code.text = (row['code'] ?? '') as String;
      _type = (row['feature_type'] ?? 'QUOTA') as String;
      _unit = (row['unit'] ?? 'count') as String;
      _scope = (row['scope_type'] ?? 'CUSTOMER') as String;
      _reset = (row['default_reset_type'] ?? 'NONE') as String;
      _metered = row['is_metered'] == true;
      _unlimited = row['supports_unlimited'] == true;
      _fieldErr.remove('code');
      _fieldErr.remove('module');
      if (!keepAdminPolicy) {
        _title.text = (row['title'] ?? '') as String;
        _description.text = (row['description'] ?? '') as String;
        _usageKey.text = (row['usage_key'] ?? '') as String;
        _addon = row['supports_addon'] == true;
        _override = row['supports_override'] == true;
        _sortOrder.text = '${row['sort_order'] ?? 0}';
      }
    });
  }

  Future<void> _selectModule(int id) async {
    if (_moduleId == id) return;
    setState(() {
      final wasFromCode = _picked != null;
      _moduleId = id;
      _picked = null;
      _code.clear();
      _usageKey.clear();
      if (wasFromCode) {
        _title.clear();
        _description.clear();
      }
      _fieldErr.remove('code');
      _fieldErr.remove('module');
    });
    await _loadSiblings(id);
  }

  Future<void> _loadSiblings(int moduleId) async {
    try {
      final rows = await _service.listFeatures(moduleId: moduleId);
      if (mounted && _moduleId == moduleId) setState(() => _siblings = rows);
    } on CommerceApiException {
      // سرور خودش یکتا بودن (ماژول، کد) را می‌گیرد؛ فقط پیش‌گیری محلی کم می‌شود.
    }
  }

  Future<void> _pickFromCatalog() async {
    final moduleName = _modules
        .firstWhere((m) => (m['id'] as num?)?.toInt() == _moduleId)['name'];
    final chosen = await showAdminDialog<Map<String, dynamic>>(
      context,
      title: 'قابلیت‌های $moduleName',
      subtitle: 'انتخاب از کاتالوگ کد',
      icon: Icons.bolt_outlined,
      width: 620,
      height: 560,
      body: _CatalogDialog(
        moduleName: '$moduleName',
        options: _catalogForModule,
        editingId: widget.existing?.id,
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    if (chosen == null || !mounted) return;
    _apply(chosen);
    await _loadSiblings(_moduleId!);
  }

  void _onTypeChanged(String value) {
    setState(() {
      _type = value;
      if (_isAccess) {
        _unit = 'boolean';
        _metered = false;
        _reset = 'NONE';
        _unlimited = false;
        _interval.clear();
      } else {
        _metered = true;
        if (_unit == 'boolean') _unit = 'count';
      }
    });
  }

  void _onMeteredChanged(bool value) {
    setState(() {
      _metered = value;
      if (!value) {
        _reset = 'NONE';
        _unlimited = false;
        _interval.clear();
      }
    });
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _description.dispose();
    _usageKey.dispose();
    _interval.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  /// کلید canonical که سرویس‌ها می‌خوانند: نام ماژول + کد قابلیت.
  String? get _fullKeyPreview {
    if (_moduleId == null || _code.text.trim().isEmpty) return null;
    for (final m in _modules) {
      if ((m['id'] as num?)?.toInt() == _moduleId) {
        return '${m['code_name']}.${_code.text.trim()}';
      }
    }
    return null;
  }

  /// اولین خطا؛ null یعنی فرم آمادهٔ ارسال است.
  String? _validate() {
    _fieldErr.clear();
    if (_moduleId == null) {
      _fieldErr['module'] =
          'ماژول را انتخاب کنید؛ فهرست فقط ماژول‌های دارای گیت در کد است';
    }
    final code = _code.text.trim();
    if (_picked == null) {
      // در ساخت، هویت را کاتالوگ کد می‌دهد؛ تایپ آزادِ کد ممکن نیست.
      if (widget.existing == null) {
        _fieldErr['code'] = 'قابلیت را از فهرست کد انتخاب کنید';
      } else if (code.isEmpty) {
        // ردیف قدیمی که در کاتالوگ نیست: همان قواعد پیشینِ متن آزاد.
        _fieldErr['code'] = 'کد لازم است';
      } else if (!_codePattern.hasMatch(code)) {
        _fieldErr['code'] =
            'کد باید با حرف لاتین شروع شود و فقط حرف، رقم، زیرخط یا خط تیره '
            'داشته باشد';
      }
    }
    if (code.isNotEmpty &&
        _siblings.any((f) => f.code == code && f.id != widget.existing?.id)) {
      _fieldErr['code'] = 'در این ماژول قبلاً قابلیتی با همین کد ثبت شده است';
    }
    if (_title.text.trim().isEmpty) {
      _fieldErr['title'] = 'عنوان لازم است؛ همین نام در پلن و فروشگاه نمایش '
          'داده می‌شود';
    }
    final interval = _interval.text.trim();
    if (_counted && interval.isNotEmpty) {
      final days = int.tryParse(interval);
      if (days == null || days < 0 || days > 3650) {
        _fieldErr['interval'] = 'فاصله باید عددی بین ۰ تا ۳۶۵۰ روز باشد';
      }
    }
    final sort = _sortOrder.text.trim();
    if (sort.isNotEmpty) {
      final value = int.tryParse(sort);
      if (value == null || value < 0 || value > 9999) {
        _fieldErr['sort'] = 'ترتیب باید عددی بین ۰ تا ۹۹۹۹ باشد';
      }
    }
    return _fieldErr.values.isEmpty ? null : _fieldErr.values.first;
  }

  Map<String, dynamic> get _payload {
    return <String, dynamic>{
      'module': _moduleId,
      'code': _code.text.trim(),
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'feature_type': _type,
      'unit': _unit,
      'scope_type': _scope,
      'usage_key': _usageKey.text.trim().isEmpty
          ? null
          : _usageKey.text.trim(),
      'default_reset_type': _counted ? _reset : 'NONE',
      'min_interval_days': _counted ? (int.tryParse(_interval.text.trim()) ?? 0) : 0,
      'supports_unlimited': _counted && _unlimited,
      'supports_addon': _addon,
      'supports_override': _override,
      'is_metered': _counted,
      'is_active': _active,
      'sort_order': int.tryParse(_sortOrder.text.trim()) ?? 0,
    };
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final error = _validate();
    setState(() => _err = error ?? '');
    if (error != null) return;
    widget.busy.value = true;
    final payload = _payload;
    try {
      final e = widget.existing;
      if (e == null) {
        await _service.createFeature(payload);
      } else {
        await _service.updateFeature(e.id, payload);
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (ex) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = ex.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _section(
            'کدام قابلیت؟',
            'فهرست از کدی که در سرور گیت می‌کند می‌آید: نام، نوع و دامنهٔ هر '
            'قابلیت همان‌جا تعیین شده، پس چیزی که در کد نیست اینجا ساخته '
            'نمی‌شود — فقط خط‌مشی فروشش دست شماست.',
            [
              _moduleDrop(),
              if (widget.existing == null) ...[
                const SizedBox(height: 10),
                _featurePick(),
                if (_fieldErr.containsKey('code')) ...[
                  const SizedBox(height: 6),
                  _note(_fieldErr['code']!),
                ],
              ],
              const SizedBox(height: 10),
              _row(
                KitTextField(
                  controller: _code,
                  label: 'کد (از کد سامانه)',
                  icon: Icons.vpn_key_outlined,
                  required: true,
                  ltr: true,
                  enabled: _identityEditable,
                ),
                KitTextField(
                  controller: _title,
                  label: 'عنوان',
                  icon: Icons.text_fields_rounded,
                  required: true,
                  enabled: _identityEditable,
                  errorText: _fieldErr['title'],
                  onChanged: (_) {
                    if (_fieldErr.containsKey('title')) setState(() {});
                  },
                ),
              ),
              if (_picked != null) ...[
                const SizedBox(height: 8),
                _note(
                  'کلید کامل: ${_picked!['full_key']}'
                  '${_gateLabel.isEmpty ? '' : ' — گیت: $_gateLabel'}',
                ),
                if (_picked!['enforced'] != true) ...[
                  const SizedBox(height: 8),
                  const KitNotice(
                    title: 'هنوز در کد جلوی کاری را نمی‌گیرد',
                    message:
                        'این کلید در کاتالوگ اعلام شده ولی هیچ سرویسی آن را '
                        'بررسی نمی‌کند؛ فروختنش در پلن اثری ندارد.',
                  ),
                ],
              ] else if (_fullKeyPreview != null) ...[
                const SizedBox(height: 8),
                _note('کلید کامل: ${_fullKeyPreview!}'),
              ],
              const SizedBox(height: 10),
              KitTextField(
                controller: _description,
                label: 'توضیح',
                icon: Icons.notes_rounded,
                enabled: _identityEditable,
                hint: 'این قابلیت دقیقاً چه چیزی را کنترل می‌کند',
              ),
            ],
          ),
          _section(
            'شکل قابلیت',
            _locked
                ? 'این سه را خودِ کد تعیین کرده و در فرم قفل‌اند؛ عوض‌کردنشان '
                      'یعنی سرویسِ گیت را تغییر بدهید، نه اینکه پلن را ویرایش '
                      'کنید.'
                : widget.existing == null
                ? 'با انتخاب قابلیت از فهرست کد پر می‌شوند و قفل می‌مانند؛ تا '
                      'انتخاب نکنید این فرم ارسال نمی‌شود.'
                : 'نوع بقیهٔ فرم را تعیین می‌کند: «دسترسی» یک کلید روشن/خاموش '
                      'است و سهمیه، بازنشانی یا فاصله ندارد.',
            [
              _row(
                _drop(
                  key: const ValueKey('type'),
                  label: 'نوع',
                  icon: Icons.layers_outlined,
                  value: _type,
                  codes: _typeOptions,
                  labels: _typeLabels,
                  required: true,
                  enabled: _identityEditable,
                  onChanged: _onTypeChanged,
                ),
                _drop(
                  key: const ValueKey('unit'),
                  label: 'واحد',
                  icon: Icons.straighten_outlined,
                  value: _unit,
                  codes: _unitOptions,
                  labels: {for (final u in _unitOptions) u: _unitFa(u)},
                  required: true,
                  enabled: _identityEditable,
                  onChanged: (v) => setState(() => _unit = v),
                ),
              ),
              if (_isAccess) ...[
                const SizedBox(height: 10),
                const KitNotice(
                  title: 'فقط روشن یا خاموش',
                  message:
                      'این قابلیت در پلن به‌صورت کلید فعال‌سازی فروخته می‌شود؛ '
                      'مقدار عددی، سهمیهٔ نامحدود و فاصلهٔ مصرف رویش بی‌اثر است.',
                ),
              ],
              const SizedBox(height: 10),
              _row(
                _drop(
                  key: const ValueKey('scope'),
                  label: 'دامنه',
                  icon: Icons.group_outlined,
                  value: _scope,
                  codes: _scopeOptions,
                  labels: {
                    for (final s in _scopeOptions)
                      s: _scopeLabels[s] ?? _featScopeFa(s),
                  },
                  required: true,
                  enabled: _identityEditable,
                  onChanged: (v) => setState(() => _scope = v),
                ),
                KitTextField(
                  controller: _usageKey,
                  label: 'کلید مصرف',
                  icon: Icons.tag_rounded,
                  ltr: true,
                  enabled: _identityEditable,
                  hint: 'اختیاری — همان چیزی که کد سرویس صدا می‌زند',
                ),
              ),
              if (!_scopeLabels.containsKey(_scope)) ...[
                const SizedBox(height: 8),
                _note(
                  'این دامنه در ویزارد پلن انتخاب نمی‌شود، چون پلنی با مخاطب '
                  '«کاربر» فروخته نمی‌شود.',
                ),
              ],
            ],
          ),
          _section(
            'شمارش مصرف',
            _locked
                ? 'خودِ شمارش را کد تعیین کرده است؛ این‌جا فقط پیش‌فرضِ پلن را '
                      'مشخص می‌کنید: دورهٔ بازنشانی، فاصلهٔ مصرف و اینکه سهمیهٔ '
                      'بی‌سقف پیشنهاد شود.'
                : 'تا وقتی قابلیت شمارش‌شونده نباشد، برایش رکورد مصرف ساخته '
                      'نمی‌شود؛ پس دورهٔ بازنشانی، فاصله و سهمیهٔ نامحدود '
                      'بی‌اثرند.',
            [
              if (_locked)
                _note(
                  'شمارش مصرف را کد تعیین کرده است: '
                  '${_metered ? 'هر مصرف ثبت و از سهمیه کم می‌شود' : 'بدون رکورد مصرف'}.',
                )
              else if (!_isAccess)
                _switchLine(
                  'شمارش‌شونده باشد',
                  _metered,
                  _onMeteredChanged,
                  hint: 'روشن: هر مصرف ثبت و از سهمیه کم می‌شود',
                ),
              if (_counted) ...[
                const SizedBox(height: 12),
                _row(
                  _drop(
                    key: const ValueKey('reset'),
                    label: 'بازنشانی پیش‌فرض',
                    icon: Icons.calendar_month_outlined,
                    value: _reset,
                    codes: _resetOptions,
                    labels: _resetLabels,
                    onChanged: (v) => setState(() => _reset = v),
                  ),
                  KitTextField(
                    controller: _interval,
                    label: 'فاصلهٔ بین دو مصرف',
                    icon: Icons.hourglass_bottom_rounded,
                    hint: 'خالی یعنی بدون فاصله',
                    keyboardType: TextInputType.number,
                    suffixText: 'روز',
                    errorText: _fieldErr['interval'],
                  ),
                ),
                const SizedBox(height: 12),
                _switchLine(
                  'سهمیهٔ نامحدود پشتیبانی شود',
                  _unlimited,
                  (v) => setState(() => _unlimited = v),
                  hint: 'در ویزارد پلن گزینهٔ «بدون سقف» را باز می‌کند',
                ),
              ],
            ],
          ),
          _section(
            'فروش و نمایش',
            'ترتیب، جای قابلیت را در فهرست ماژول تعیین می‌کند؛ وضعیت فعال هم '
            'مشخص می‌کند اصلاً به پلن‌های تازه پیشنهاد شود یا نه.',
            [
              _switchLine(
                'قابل فروش به‌صورت افزودنی',
                _addon,
                (v) => setState(() => _addon = v),
              ),
              const SizedBox(height: 12),
              _switchLine(
                'دست‌کاری دستی سهمیه مجاز',
                _override,
                (v) => setState(() => _override = v),
              ),
              const SizedBox(height: 12),
              _row(
                KitTextField(
                  controller: _sortOrder,
                  label: 'ترتیب نمایش',
                  icon: Icons.format_list_numbered_rounded,
                  hint: 'خالی یعنی ۰',
                  keyboardType: TextInputType.number,
                  errorText: _fieldErr['sort'],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 26),
                  child: _switchLine(
                    'فعال',
                    _active,
                    (v) => setState(() => _active = v),
                  ),
                ),
              ),
            ],
          ),
          if (_err.isNotEmpty)
            Text(
              _err,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// یک بخش از فرم: تیتر، سببِ وابستگی، و ورودی‌هایش.
  Widget _section(String title, String hint, List<Widget> children) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 15,
                decoration: BoxDecoration(
                  color: palette.primary500,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: DialogKit.fieldLabelSize,
                  fontWeight: FontWeight.w800,
                  color: DialogKit.labelDark,
                  height: 1.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 11),
            child: Text(
              hint,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: DialogKit.fieldHelpSize,
                fontWeight: FontWeight.w500,
                height: 1.7,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _note(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 11.5,
        height: 1.7,
        color: DialogKit.muted,
      ),
    );
  }

  /// دو فیلد کنار هم روی Modal دسکتاپ؛ روی شیت موبایل تک‌ستون
  /// (MFormRow) — وگرنه هر فیلد به ~۱۵۰px می‌افتد و لیبل/اینپوت له می‌شوند.
  Widget _row(Widget a, Widget b) => MFormRow(children: [a, b]);

  /// مربع آیکن رنگ‌خوردهٔ یکسان با KitTextField (پیشوند اینپوت‌ها).
  Widget _iconBox(BuildContext context, IconData icon) {
    final palette = context.palette;
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.primary500.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon, size: 20, color: palette.primary500),
    );
  }

  /// دراپ‌داون ماژول — آیتم‌ها از کاتالوگ کد می‌آیند، پس فقط ماژول‌هایی که
  /// دست‌کم یک گیت دارند اینجا هستند.
  Widget _moduleDrop() {
    final hasError = _fieldErr.containsKey('module');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('ماژول', required: true),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(
              color: hasError ? DialogKit.required : DialogKit.inputBorder,
            ),
          ),
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            children: [
              _iconBox(context, Icons.extension_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    key: const ValueKey('module'),
                    isExpanded: true,
                    value: _moduleId,
                    hint: Text(
                      _modules.isEmpty ? 'ماژولی ثبت نشده' : 'انتخاب ماژول',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        color: context.palette.onSurfaceVariant,
                      ),
                    ),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    items: _modules
                        .map(
                          (m) => DropdownMenuItem(
                            value: (m['id'] as num).toInt(),
                            child: Text(
                              '${m['name']} (${m['code_name']})',
                              style: const TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _modules.isEmpty
                        ? null
                        : (v) {
                            if (v != null) _selectModule(v);
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[const SizedBox(height: 6), _note(_fieldErr['module']!)],
      ],
    );
  }

  /// انتخاب قابلیت از کاتالوگ کد — تایپ آزادٔ کد ممکن نیست، چون نام و نوع را
  /// همان گیت در سرور تعیین کرده است.
  Widget _featurePick() {
    final hasError = _fieldErr.containsKey('code');
    final ready = _moduleId != null && _catalogForModule.isNotEmpty;
    final picked = _picked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('قابلیت', required: true),
        GestureDetector(
          key: const ValueKey('feature-pick'),
          onTap: ready ? _pickFromCatalog : null,
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(
                color: hasError ? DialogKit.required : DialogKit.inputBorder,
              ),
            ),
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Row(
              children: [
                _iconBox(context, Icons.bolt_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    picked != null
                        ? '${picked['title']} (${picked['code']})'
                        : _moduleId == null
                        ? 'اول ماژول را انتخاب کنید'
                        : 'جستجو در قابلیت‌های این ماژول…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: picked == null ? 12.5 : 14,
                      fontWeight: picked == null
                          ? FontWeight.w500
                          : FontWeight.w600,
                      color: picked == null
                          ? context.palette.onSurfaceVariant
                          : DialogKit.labelDark,
                    ),
                  ),
                ),
                if (picked != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: context.palette.onSurfaceVariant,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[const SizedBox(height: 6), _note(_fieldErr['code']!)],
      ],
    );
  }

  /// دراپ‌داون گزینه‌های بک‌اند (کلید → برچسب فارسی).
  Widget _drop({
    required Key key,
    required String label,
    required IconData icon,
    required String value,
    required List<String> codes,
    required Map<String, String> labels,
    required ValueChanged<String> onChanged,
    bool required = false,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label, required: required),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            children: [
              _iconBox(context, icon),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: key,
                    isExpanded: true,
                    value: value,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    items: [
                      for (final code in codes)
                        DropdownMenuItem(
                          value: code,
                          child: Text(
                            labels[code] ?? code,
                            style: const TextStyle(fontFamily: DialogKit.font),
                          ),
                        ),
                    ],
                    onChanged: !enabled
                        ? null
                        : (v) {
                            if (v != null) onChanged(v);
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _switchLine(
    String label,
    bool value,
    ValueChanged<bool> onChanged, {
    String? hint,
  }) {
    return Row(
      crossAxisAlignment: hint == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                ),
              ),
              if (hint != null) _note(hint),
            ],
          ),
        ),
      ],
    );
  }
}

String _unitFa(String u) => switch (u) {
  'count' => 'تعداد',
  'boolean' => 'بولی',
  'request' => 'درخواست',
  'user' => 'کاربر',
  'case' => 'پرونده',
  'gb' => 'گیگابایت',
  'percent' => 'درصد',
  'toman' => 'تومان',
  _ => u,
};

// ============================================================
// 🔎 انتخابگر قابلیت از کاتالوگ کد (`admin/feature-registry/`)
// ============================================================

/// نام هر قابلیت را فهرست کد می‌داند؛ این دیالوگ همان نام را با جستجو نشان
/// می‌دهد تا ادمین بداند روی کدام گیتِ سرور دارد پلن می‌بندد. ردیفی که رکوردش
/// از قبل هست قابل انتخاب نیست — ویرایشش از فهرست قابلیت‌ها انجام می‌شود.
class _CatalogDialog extends StatefulWidget {
  const _CatalogDialog({
    required this.moduleName,
    required this.options,
    required this.editingId,
  });

  final String moduleName;

  /// ردیف‌های کاتالوگِ همان ماژول.
  final List<Map<String, dynamic>> options;

  /// روی ویرایش، کلید خودش آزاد است؛ ردیف‌های دیگر همان ماژول بسته‌اند.
  final int? editingId;

  @override
  State<_CatalogDialog> createState() => _CatalogDialogState();
}

class _CatalogDialogState extends State<_CatalogDialog> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _selectable(Map<String, dynamic> row) {
    final featureId = (row['feature_id'] as num?)?.toInt();
    return featureId == null || featureId == widget.editingId;
  }

  List<(int, Map<String, dynamic>)> get _matches {
    final q = _search.text.trim().toLowerCase();
    return [
      for (var i = 0; i < widget.options.length; i++)
        if (q.isEmpty ||
            '${widget.options[i]['title']}'.toLowerCase().contains(q) ||
            '${widget.options[i]['code']}'.toLowerCase().contains(q) ||
            '${widget.options[i]['description']}'.toLowerCase().contains(q))
          (i, widget.options[i]),
    ];
  }

  String _subtitleOf(Map<String, dynamic> row) {
    final type = switch (row['feature_type']) {
      'ACCESS' => 'دسترسی',
      'LIMIT' => 'سقف',
      'BENEFIT' => 'مزیت',
      _ => 'سهمیه',
    };
    final gate = '${row['gate']}'.split('.').last;
    return '${row['full_key']} · $type/${row['unit']}'
        '${gate.isEmpty ? '' : ' · گیت: $gate'}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final matches = _matches;
    final countLabel = matches.length == widget.options.length
        ? '${DialogKit.fa(widget.options.length)} کلید در کد'
        : '${DialogKit.fa(matches.length)} از '
            '${DialogKit.fa(widget.options.length)} کلید';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.moduleName} · $countLabel',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
            height: DialogKit.inputHeightSm,
            child: TextField(
              key: const ValueKey('catalog-search'),
              controller: _search,
              autofocus: true,
              style: const TextStyle(
                  fontFamily: DialogKit.font, fontSize: 13.5),
              decoration: kitInputDecoration(
                context,
                radius: 6,
                hintText: 'نام یا کد قابلیت…',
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
                          ? 'این ماژول در کد قابلیتی ندارد'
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
                      final (index, row) = matches[i];
                      final open = _selectable(row);
                      // Material شفاف: رنگ دیالوگ جوهر ListTile را می‌پوشاند.
                      return Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          key: ValueKey('catalog-$index'),
                          dense: true,
                          enabled: open,
                          onTap: open
                              ? () => Navigator.of(context, rootNavigator: true)
                                    .pop(row)
                              : null,
                          title: Text(
                            '${row['title']}',
                            style: const TextStyle(
                                fontFamily: DialogKit.font, fontSize: 13.5),
                          ),
                          subtitle: Text(
                            open
                                ? _subtitleOf(row)
                                : '${_subtitleOf(row)} · قبلاً ثبت شده',
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11.5,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                          trailing: row['enforced'] == true
                              ? null
                              : const Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: DialogKit.required,
                                ),
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }
}
