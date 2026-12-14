// lib/app/pages/customer/wheel/wheel_segment_add_view.dart
//
// فرم مشترک «افزودن / ویرایش بخش گردونه» — یک دیالوگ برای هر دو حالت.
// فیلدهای فرم بر اساس نوع جایزه عوض می‌شوند (مبلغ، ارجاع، سقف برد) و
// پیش‌نمایش همان رنگ/آیکن واقعی قطعه را روی همان گردونهٔ مشتری می‌گذارد.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/campaign_budget_card.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/commerce_admin_shared.dart'
    show CommerceFormat;
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';

const String _kFont = 'Vazirmatn';

// ============================================================
// 📐 ثابت‌های طراحی
// ============================================================

const double _kModalW = 971;
const double _kModalH = 895;
const double _kPreviewW = 275;

const Color _kMarker = Color(0xFFF52C67);
const Color _kToggleOn = Color(0xFF09A676);
const Color _kToggleOff = Color(0xFFA8AFBA);
const Color _kWheelRim = Color(0xFFF3E5C8);
const Color _kWheelCream = Color(0xFFFFF9EC);

// ============================================================
// 🧩 «نوع جایزه» — آینهٔ جدول اهدای جایزه در بک‌اند
//    (campaigns/services/lucky_wheel_service.py :: _grant_reward)
// ============================================================

class _PrizeTypeOption {
  const _PrizeTypeOption({
    required this.code,
    required this.label,
    required this.icon,
    this.amountLabel = '',
    this.amountHint = '',
    this.refLabel = '',
    this.needsAmount = false,
    this.needsReference = false,
    this.isMoney = false,
    required this.note,
  });

  final String code;
  final String label;
  final IconData icon;

  /// برچسب فیلد مبلغ؛ خالی یعنی این نوع مبلغ نمی‌خواهد.
  final String amountLabel;
  final String amountHint;

  /// برچسب فیلد ارجاع (پلن/دوره)؛ خالی یعنی ارجاع نمی‌خواهد.
  final String refLabel;
  final bool needsAmount;
  final bool needsReference;

  /// جایزهٔ ریالی: از کیف‌پول مرکز/منطقه بلوک می‌شود.
  final bool isMoney;
  final String note;
}

const List<_PrizeTypeOption> _kPrizeTypes = [
  _PrizeTypeOption(
    code: 'NOTHING',
    label: 'بدون جایزه',
    icon: Icons.sentiment_neutral_rounded,
    note:
        'سرور چیزی اهدا نمی‌کند؛ فقط عنوان این قطعه به کاربر نمایش داده می‌شود.',
  ),
  _PrizeTypeOption(
    code: 'DISCOUNT',
    label: 'کد تخفیف',
    icon: Icons.local_offer_outlined,
    amountLabel: 'مقدار تخفیف',
    amountHint: '۲۰',
    needsAmount: true,
    note:
        'سرور برای برنده یک کوپن یک‌مصرفه می‌سازد: تا ۱۰۰ یعنی درصد، '
        'بالاتر یعنی مبلغ ثابت (تومان).',
  ),
  _PrizeTypeOption(
    code: 'WALLET_CREDIT',
    label: 'اعتبار کیف پول',
    icon: Icons.account_balance_wallet_outlined,
    amountLabel: 'مبلغ جایزه (تومان)',
    amountHint: '۵۰۰۰۰۰',
    needsAmount: true,
    isMoney: true,
    note:
        'مبلغ از کیف‌پول مرکز یا موسسه تأمین می‌شود؛ تا «حداکثر برنده» را '
        'مشخص نکنی سرور این قطعه را رد می‌کند.',
  ),
  _PrizeTypeOption(
    code: 'FREE_SPIN',
    label: 'چرخش رایگان',
    icon: Icons.autorenew_rounded,
    note:
        'سرور «مقدار» را نمی‌خواند؛ با برد همین لحظه یک شانس چرخش دیگر به '
        'کاربر داده می‌شود.',
  ),
  _PrizeTypeOption(
    code: 'SUBSCRIPTION',
    label: 'اشتراک',
    icon: Icons.workspace_premium_outlined,
    refLabel: 'پلن اشتراک',
    needsReference: true,
    note:
        'یک پلن فعال از رجیستری اشتراک انتخاب می‌شود و پس از برد خرید می‌شود.',
  ),
  _PrizeTypeOption(
    code: 'ADDON',
    label: 'افزودنی',
    icon: Icons.add_box_outlined,
    refLabel: 'پلن افزودنی',
    needsReference: true,
    note: 'افزودنیِ فعال روی زنجیرهٔ اشتراکِ کاربر اضافه می‌شود.',
  ),
  _PrizeTypeOption(
    code: 'COURSE',
    label: 'دوره',
    icon: Icons.school_outlined,
    refLabel: 'دوره آموزشی',
    needsReference: true,
    note: 'برنده در همان دوره عضو می‌شود؛ فقط دوره‌های فعال قابل انتخاب‌اند.',
  ),
  _PrizeTypeOption(
    code: 'PHYSICAL',
    label: 'جایزه فیزیکی',
    icon: Icons.kitchen_outlined,
    note:
        'اهدای خودکار ندارد؛ وضعیت تحویل «در انتظار» ثبت می‌شود و از صفحهٔ '
        '«نتایج گردونه» دستی پیگیری می‌گردد.',
  ),
];

/// نوع‌های شناخته‌شدهٔ ذخیره‌شده؛ کدِ ناشناخته به «بدون جایزه» برمی‌گردد.
int _typeIndexOf(String code) {
  final i = _kPrizeTypes.indexWhere((t) => t.code == code);
  return i < 0 ? 0 : i;
}

/// گزینه‌های فیلد «ارجاع» — فقط از رجیستری سرور، هرگز تایپ آزاد.
Future<List<TaxonomyOption>> _referenceOptions(String code) async {
  if (code == 'COURSE') {
    final r = await CourseService().getAllCourses();
    final rows = r['data'];
    if (rows is! List) return const [];
    return [
      for (final c in rows.whereType<Course>())
        if (c.isActive) TaxonomyOption(value: c.id, label: c.title),
    ];
  }
  final addon = code == 'ADDON';
  final plans = await SubscriptionAdminService().listPlans();
  return [
    for (final p in plans)
      if (p.isActive && (p.planType == 'ADDON') == addon)
        TaxonomyOption(value: p.id, label: '${p.title} (${p.code})'),
  ];
}

/// دیالوگ مشترک ایجاد/ویرایش بخش:
///   • `existing == null` → ایجاد (POST)
///   • `existing != null` → ویرایش (PATCH)
///   • دسکتاپ Modal روی dialog_kit، موبایل همان ویجت داخل MobileDialogSheet
Future<bool?> showWheelSegmentDialog(
  BuildContext context, {
  required int wheelId,
  SegmentModel? existing,
  List<SegmentModel> segments = const [],
  BudgetBlockModel budget = BudgetBlockModel.empty,
}) {
  final dialog = WheelSegmentDialog(
    wheelId: wheelId,
    existing: existing,
    segments: segments,
    budget: budget,
  );
  if (DialogKit.isDesktopShell(context)) {
    return DialogKit.show<bool>(context, (_) => dialog);
  }
  return showMobileDialog<bool>(context, dialog);
}

// ============================================================
// 🪟 دیالوگ
// ============================================================

class WheelSegmentDialog extends StatefulWidget {
  const WheelSegmentDialog({
    super.key,
    required this.wheelId,
    this.existing,
    this.segments = const [],
    this.budget = BudgetBlockModel.empty,
  });

  final int wheelId;

  /// null یعنی حالت ایجاد.
  final SegmentModel? existing;

  /// بقیهٔ قطعه‌های گردونه — برای پیش‌نمایش واقعی و احتمال نسبی.
  final List<SegmentModel> segments;

  /// بلوک بودجهٔ فعلیِ گردونه، همان که سرور فرستاده.
  final BudgetBlockModel budget;

  @override
  State<WheelSegmentDialog> createState() => _WheelSegmentDialogState();
}

class _WheelSegmentDialogState extends State<WheelSegmentDialog> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _weight;
  late final TextEditingController _maxWins;
  late final TextEditingController _dailyMaxWins;
  late final TextEditingController _order;
  late final TextEditingController _hex;
  final _iconSearch = TextEditingController();

  late int _typeIndex;
  late String _icon;
  late bool _guaranteed;
  late bool _active;
  late double _hue;
  late double _saturation;
  late double _lightness;
  bool _showSliders = false;

  List<TaxonomyOption> _reference = const [];
  List<TaxonomyOption> _refOptions = const [];
  final Map<String, List<TaxonomyOption>> _refCache = {};
  bool _refLoading = false;

  String _err = '';
  final _busy = ValueNotifier<bool>(false);

  bool get _isEdit => widget.existing != null;
  _PrizeTypeOption get _type => _kPrizeTypes[_typeIndex];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(text: faNumberText(e?.rewardValue));
    _weight = TextEditingController(text: faNumberText(e?.weight ?? 1));
    _maxWins = TextEditingController(text: faNumberText(e?.maxWins));
    _dailyMaxWins = TextEditingController(text: faNumberText(e?.dailyMaxWins));
    _order = TextEditingController(
      text: faNumberText(e?.sortOrder ?? _nextSortOrder),
    );
    _hex = TextEditingController(text: e?.color ?? '');
    _typeIndex = _typeIndexOf(e?.rewardType ?? 'NOTHING');
    _icon = e?.icon ?? '';
    _guaranteed = e?.isGuaranteed ?? false;
    _active = e?.isActive ?? true;
    final base =
        _colorValue ??
        kSegmentFallbackColors[_draftIndex % kSegmentFallbackColors.length];
    final hsl = HSLColor.fromColor(base);
    _hue = hsl.hue;
    _saturation = hsl.saturation;
    _lightness = hsl.lightness;
    _loadReference();
  }

  @override
  void dispose() {
    _busy.dispose();
    for (final c in [
      _title,
      _amount,
      _weight,
      _maxWins,
      _dailyMaxWins,
      _order,
      _hex,
      _iconSearch,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------
  // 📊 مقدارخوانی از فیلدها
  // ------------------------------------------------------------

  int get _nextSortOrder {
    var max = 0;
    for (final s in widget.segments) {
      if (s.sortOrder > max) max = s.sortOrder;
    }
    return max + 1;
  }

  int? get _amountValue => parseFaNumber(_amount.text);
  int get _weightValue => parseFaNumber(_weight.text) ?? 1;
  int? get _capValue => parseFaNumber(_maxWins.text);
  int? get _dailyValue => parseFaNumber(_dailyMaxWins.text);
  int get _sortValue => parseFaNumber(_order.text) ?? 0;
  Color? get _colorValue => segmentColorOrNull(_hex.text.trim());

  /// بردهای باقی‌ماندهٔ همین قطعه — مبنای بلوک بودجه در بک‌اند.
  int? get _capLeft {
    final cap = _capValue;
    if (cap == null) return null;
    final left = cap - (widget.existing?.currentWins ?? 0);
    return left < 0 ? 0 : left;
  }

  bool get _isMoney => _type.isMoney && (_amountValue ?? 0) > 0;
  int get _exposure => _isMoney ? _amountValue! * (_capLeft ?? 0) : 0;

  /// بلوک لازمِ کل گردونه با همین قطعه — سرور `owed` را با ریسک
  /// قطعه‌های ذخیره‌شده می‌دهد، پس ریسک قدیمیِ همین قطعه کم می‌شود.
  int get _plannedBudget {
    final base = widget.budget.owed - (widget.existing?.exposure ?? 0);
    return (base < 0 ? 0 : base) + _exposure;
  }

  /// قطعه‌های دیگرِ فعال، مرتب همان‌طور که سرور برمی‌گرداند.
  List<SegmentModel> get _others {
    final rest =
        widget.segments.where((s) => s.id != widget.existing?.id).toList()
          ..sort(
            (a, b) => a.sortOrder != b.sortOrder
                ? a.sortOrder.compareTo(b.sortOrder)
                : a.id.compareTo(b.id),
          );
    return rest;
  }

  /// جایگاه قطعهٔ در حال ویرایش روی گردونه (بر اساس «ترتیب»).
  int get _draftIndex {
    final rest = _others;
    for (var i = 0; i < rest.length; i++) {
      if (rest[i].sortOrder > _sortValue) return i;
    }
    return rest.length;
  }

  /// مجموع وزن‌هایی که در قرعه‌کشی سرور شانه می‌زنند.
  int get _totalWeight {
    var sum = _active ? _weightValue : 0;
    for (final s in _others) {
      if (s.isActive) sum += s.weight;
    }
    return sum;
  }

  String get _probabilityText {
    final total = _totalWeight;
    if (!_active || total <= 0) return '۰٪';
    final pct = (_weightValue * 100 / total).round();
    return '${faNumberText(pct)}٪';
  }

  String get _amountText {
    final v = _amountValue;
    if (v == null) return '—';
    if (_type.isMoney) return CommerceFormat.money(v);
    if (_type.code == 'DISCOUNT') {
      return v <= 100 ? '${faNumberText(v)}٪' : CommerceFormat.money(v);
    }
    return faNumberText(v);
  }

  String get _referenceText {
    if (!_type.needsReference) return '—';
    if (_reference.isEmpty) return 'انتخاب نشده';
    return _reference.first.label;
  }

  // ------------------------------------------------------------
  // 🔗 بارگذاری گزینه‌های ارجاع از رجیستری
  // ------------------------------------------------------------

  Future<void> _loadReference() async {
    final code = _type.code;
    if (!_type.needsReference) {
      if (mounted) setState(() => _refOptions = const []);
      return;
    }
    final cached = _refCache[code];
    if (cached != null) {
      setState(() {
        _refOptions = cached;
        _refLoading = false;
        _reference = _resolve(cached);
      });
      return;
    }
    setState(() => _refLoading = true);
    List<TaxonomyOption> options = const [];
    try {
      options = await _referenceOptions(code);
      _refCache[code] = options;
    } on CommerceApiException {
      options = const [];
    }
    if (!mounted) return;
    setState(() {
      _refOptions = options;
      _refLoading = false;
      _reference = _resolve(options);
    });
  }

  /// شناسهٔ ذخیره‌شده را به نام واقعی‌اش تبدیل می‌کند (نمایش، نه تایپ).
  List<TaxonomyOption> _resolve(List<TaxonomyOption> options) {
    final id = widget.existing?.rewardReferenceId;
    if (id == null) return const [];
    for (final o in options) {
      if (o.sameValue(id)) return [o];
    }
    return [TaxonomyOption(value: id, label: 'شناسهٔ ${faNumberText(id)}')];
  }

  void _pickType(int i) {
    if (i == _typeIndex) return;
    setState(() {
      _typeIndex = i;
      _err = '';
      if (!_type.needsReference) _reference = const [];
    });
    _loadReference();
  }

  // ------------------------------------------------------------
  // ✅ اعتبارسنجی + ذخیره
  // ------------------------------------------------------------

  String? _validate() {
    if (_title.text.trim().isEmpty) return 'عنوان بخش الزامی است';
    if (_weightValue < 1) return 'وزن باید دست‌کم ۱ باشد';
    final hex = _hex.text.trim();
    if (hex.isNotEmpty && segmentColorOrNull(hex) == null) {
      return 'رنگ باید ۶ رقم شش‌ضلعی باشد، مثل #FF8800';
    }
    if (_type.needsAmount && _amountValue == null) {
      return '«${_type.amountLabel}» را وارد کنید';
    }
    if (_type.isMoney && (_amountValue ?? 0) <= 0) {
      return 'مبلغ جایزه باید بیشتر از صفر باشد';
    }
    if (_type.isMoney && !_isEdit && _capValue == null) {
      return 'برای جایزهٔ ریالی «حداکثر برنده» الزامی است تا بودجهٔ مرکز قابل بلوک کردن باشد';
    }
    if (_type.needsReference && _reference.isEmpty) {
      return '«${_type.refLabel}» را از فهرست انتخاب کنید';
    }
    return null;
  }

  Map<String, dynamic> buildPayload() {
    int? refId;
    if (_type.needsReference && _reference.isNotEmpty) {
      refId = int.tryParse('${_reference.first.value}');
    }
    return <String, dynamic>{
      'title': _title.text.trim(),
      'color': _hex.text.trim(),
      'icon': _icon,
      'reward_type': _type.code,
      // PATCH با partial=True اجرا می‌شود؛ null دادهٔ نوع قبلی را پاک می‌کند.
      'reward_value': _type.needsAmount ? _amountValue : null,
      'reward_reference_id': refId,
      'weight': _weightValue,
      'max_wins': _capValue,
      'daily_max_wins': _dailyValue,
      'is_guaranteed': _guaranteed,
      'is_active': _active,
      'sort_order': _sortValue,
    };
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final error = _validate();
    if (error != null) {
      setState(() => _err = error);
      return;
    }
    _busy.value = true;
    final title = _title.text.trim();
    try {
      final service = WheelsAdminService();
      final e = widget.existing;
      if (e == null) {
        await service.addSegment(widget.wheelId, buildPayload());
      } else {
        await service.updateSegment(widget.wheelId, e.id, buildPayload());
      }
      if (!mounted) return;
      ToastService().showSuccessGlobal(
        e == null
            ? 'بخش «$title» به گردونه اضافه شد'
            : 'بخش «$title» به‌روز شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (ex) {
      if (!mounted) return;
      _busy.value = false;
      final gap = CommerceErrorHandler.holdGapOf(ex);
      final msg = CommerceErrorHandler.messageFor(ex);
      setState(() => _err = gap.isEmpty ? msg : '$msg · $gap');
    }
  }

  void _close() {
    if (_busy.value) return;
    Navigator.of(context, rootNavigator: true).pop(false);
  }

  // ------------------------------------------------------------
  // 🧱 بدنه
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDesktop = DialogKit.isDesktopShell(context);

    final body = LayoutBuilder(
      builder: (context, inner) {
        final sideBySide = isDesktop && inner.maxWidth >= 820;
        final form = _buildFormColumn(context);
        if (sideBySide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _kPreviewW,
                child: _buildPreviewColumn(context, fill: true),
              ),
              const SizedBox(width: 15),
              Expanded(child: form),
            ],
          );
        }
        return SingleChildScrollView(
          child: Column(
            children: [
              form,
              const SizedBox(height: 15),
              _buildPreviewColumn(context, fill: false),
            ],
          ),
        );
      },
    );

    final submitButton = AdminPrimaryButton(
      busy: _busy,
      label: _isEdit ? 'ذخیره تغییرات' : 'افزودن بخش',
      icon: _isEdit ? Icons.check_rounded : Icons.add_rounded,
      onPressed: _submit,
    );

    final actions = Row(
      children: [
        Expanded(
          child: KitSecondaryButton(label: 'انصراف', onPressed: _close),
        ),
        const SizedBox(width: 10),
        Expanded(child: submitButton),
      ],
    );

    if (!isDesktop) {
      return MobileDialogSheet(
        headerIcon: Icons.pie_chart_outline_rounded,
        title: _isEdit ? 'ویرایش بخش گردونه' : 'افزودن بخش به گردونه',
        subtitle: 'فیلدها بر اساس نوع جایزه تغییر می‌کنند.',
        onClose: _close,
        children: [
          body,
          const SizedBox(height: 16),
          actions,
          // safe-area پایین را خودِ شیت (MDialogs.bottomSafeInset) اضافه
          // می‌کند؛ اینجا فقط فاصلهٔ مردهٔ ثابتِ محتوا.
          const SizedBox(height: 8),
        ],
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: KitModal(
        title: _isEdit ? 'ویرایش بخش گردونه' : 'افزودن بخش به گردونه',
        subtitle: 'فیلدها بر اساس نوع جایزه تغییر می‌کنند.',
        headerLeading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: palette.outlineVariant),
          ),
          child: CustomPaint(
            painter: _WheelGlyphPainter([for (final s in _slices) s.color]),
            size: const Size(52, 52),
          ),
        ),
        width: _kModalW,
        height: _kModalH,
        onClose: _close,
        body: body,
        footer: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [SizedBox(width: 380, child: actions)],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // 📝 ستون فرم
  // ------------------------------------------------------------

  Widget _buildFormColumn(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitTextField(
              controller: _title,
              label: 'عنوان بخش',
              hint: 'مثال: تخفیف ویژه دوره‌ها',
              icon: Icons.card_giftcard,
              required: true,
              suffixText: '${faNumberText(_title.text.length)}/۵۰',
              onChanged: (_) {
                if (_title.text.length > 50) {
                  _title.text = _title.text.substring(0, 50);
                  _title.selection = const TextSelection.collapsed(offset: 50);
                }
                setState(() {});
              },
            ),
            const SizedBox(height: 16),
            KitFieldLabel('نوع جایزه', required: true),
            SizedBox(
              height: 102,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < _kPrizeTypes.length; i++) ...[
                    Expanded(
                      child: _PrizeTypeCard(
                        option: _kPrizeTypes[i],
                        selected: _typeIndex == i,
                        onTap: () => _pickType(i),
                      ),
                    ),
                    if (i != _kPrizeTypes.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._buildTypeFields(context),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FaNumberField(
                    controller: _weight,
                    label: 'وزن',
                    icon: Icons.straighten_outlined,
                    required: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FaNumberField(
                    controller: _maxWins,
                    label: _type.isMoney
                        ? 'حداکثر برنده (الزامی)'
                        : 'حداکثر برنده (خالی=∞)',
                    icon: Icons.emoji_events,
                    required: _type.isMoney,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FaNumberField(
                    controller: _dailyMaxWins,
                    label: 'حداکثر در روز',
                    icon: Icons.calendar_today_outlined,
                    help: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FaNumberField(
                    controller: _order,
                    label: 'ترتیب نمایش',
                    icon: Icons.format_list_numbered_rtl_rounded,
                    help: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _probabilityTile(context)),
              ],
            ),
            const SizedBox(height: 16),
            _buildColorField(context),
            const SizedBox(height: 16),
            _buildIconField(context),
            const SizedBox(height: 14),
            Divider(height: 1, color: palette.outlineVariant),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildToggleBlock(
                    context,
                    label: 'جایزه تضمینی',
                    description: 'کاربر حتماً این جایزه را دریافت می‌کند.',
                    value: _guaranteed,
                    onColor: _kToggleOff,
                    onChanged: (v) => setState(() => _guaranteed = v),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildToggleBlock(
                    context,
                    label: 'بخش فعال باشد',
                    description: 'این بخش در گردونه نمایش داده شود.',
                    value: _active,
                    onColor: _kToggleOn,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            KitNotice(title: 'رفتار سرور', message: _type.note),
            if (_isMoney) ...[
              const SizedBox(height: 10),
              CampaignBudgetCard(
                budget: widget.budget,
                planned: _plannedBudget,
                title: 'بودجهٔ گردونه',
              ),
              const SizedBox(height: 10),
              KitNotice(
                title: 'بلوک بودجهٔ این بخش',
                message: _capLeft == null
                    ? 'تا «حداکثر برنده» مشخص نشود مبلغی بلوک نمی‌شود و سرور '
                          'بخش ریالی را رد می‌کند.'
                    : '${CommerceFormat.money(_exposure)} از کیف‌پول مرکز یا موسسه '
                          'بلوک می‌شود (${CommerceFormat.money(_amountValue)} × '
                          '${CommerceFormat.qty(_capLeft)} بردِ باقی‌مانده) و با هر '
                          'برد واقعی آزاد و مصرف می‌شود.',
              ),
            ],
            if (_err.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _err,
                  style: const TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _kMarker,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// فیلدهایی که فقط بعضی نوع‌های جایزه می‌خواهند.
  List<Widget> _buildTypeFields(BuildContext context) {
    final t = _type;
    return [
      if (t.needsAmount) ...[
        FaNumberField(
          controller: _amount,
          label: t.amountLabel,
          icon: t.isMoney ? Icons.payments_outlined : Icons.percent_rounded,
          required: true,
          maxValue: t.isMoney ? null : 100000000,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
      ],
      if (t.needsReference) ...[
        AdminOptionPicker(
          label: t.refLabel,
          required: true,
          multiple: false,
          icon: switch (t.code) {
            'COURSE' => Icons.school_outlined,
            'ADDON' => Icons.add_box_outlined,
            _ => Icons.workspace_premium_outlined,
          },
          hint: _refLoading ? 'در حال خواندن رجیستری…' : 'انتخاب کنید',
          staticOptions: _refOptions,
          selected: _reference,
          onChanged: (v) => setState(() => _reference = v.take(1).toList()),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _probabilityTile(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KitFieldLabel('احتمال برد (وزن نسبی)'),
        Container(
          height: DialogKit.inputHeight,
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F9FE),
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: const Color(0xFFDCE4F0)),
          ),
          child: Text(
            '$_probabilityText · وزن ${faNumberText(_weightValue)} از ${faNumberText(_totalWeight)}',
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF13245C),
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // 🎨 رنگ آزاد
  // ------------------------------------------------------------

  Widget _buildColorField(BuildContext context) {
    final current =
        _colorValue ??
        kSegmentFallbackColors[_draftIndex % kSegmentFallbackColors.length];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitFieldLabel('رنگ قطعه'),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: current,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFDCE4F0)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KitTextField(
                controller: _hex,
                label: 'کد رنگ',
                hint: '#FF8800',
                icon: Icons.colorize_outlined,
                ltr: true,
                onChanged: (_) => setState(() => _syncHsl()),
                errorText:
                    _hex.text.trim().isNotEmpty &&
                        segmentColorOrNull(_hex.text.trim()) == null
                    ? 'شش رقم شش‌ضلعی لازم است'
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _colorChip(label: 'پیش‌فرض', hex: ''),
            for (final e in kSegmentPalette.entries)
              _colorChip(label: e.key, hex: e.value),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _syncHsl();
              _showSliders = !_showSliders;
            }),
            icon: Icon(
              _showSliders ? Icons.expand_less_rounded : Icons.tune_rounded,
              size: 18,
            ),
            label: Text(
              _showSliders ? 'بستن تنظیم دستی' : 'تنظیم دستی رنگ',
              style: const TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (_showSliders) ...[
          _slider('رنگ‌مایه', _hue, 0, 360, (v) => _setHsl(hue: v)),
          _slider('اشباع', _saturation, 0, 1, (v) => _setHsl(saturation: v)),
          _slider(
            'روشنایی',
            _lightness,
            0.05,
            0.95,
            (v) => _setHsl(lightness: v),
          ),
        ],
      ],
    );
  }

  void _syncHsl() {
    final c = _colorValue;
    if (c == null) return;
    final hsl = HSLColor.fromColor(c);
    _hue = hsl.hue;
    _saturation = hsl.saturation;
    _lightness = hsl.lightness;
  }

  void _setHsl({double? hue, double? saturation, double? lightness}) {
    _hue = hue ?? _hue;
    _saturation = saturation ?? _saturation;
    _lightness = lightness ?? _lightness;
    final color = HSLColor.fromAHSL(1, _hue, _saturation, _lightness).toColor();
    _hex.text = colorHexOf(color);
    setState(() {});
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 74,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF44557E),
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _colorChip({required String label, required String hex}) {
    final selected = _hex.text.trim().toUpperCase() == hex.toUpperCase();
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() {
        _hex.text = hex;
        _syncHsl();
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: hex.isEmpty
              ? const Color(0xFFF3F6FC)
              : (segmentColorOrNull(hex) ?? Colors.grey).withValues(
                  alpha: 0.16,
                ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? _kMarker : const Color(0xFFDCE4F0),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hex.isNotEmpty)
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsetsDirectional.only(end: 6),
                decoration: BoxDecoration(
                  color: segmentColorOrNull(hex),
                  shape: BoxShape.circle,
                ),
              ),
            Text(
              label,
              style: const TextStyle(
                fontFamily: _kFont,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // 🙂 آیکن آزاد با جست‌وجو
  // ------------------------------------------------------------

  Widget _buildIconField(BuildContext context) {
    final q = _iconSearch.text.trim();
    final entries = kSegmentIcons.entries.where((e) {
      if (q.isEmpty) return true;
      return e.key.contains(q) || (kSegmentIconLabels[e.key] ?? '').contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitFieldLabel('آیکن جایزه'),
        const SizedBox(height: 6),
        KitTextField(
          controller: _iconSearch,
          label: 'جست‌وجوی آیکن',
          hint: 'مثال: کیف، کیک، دوره…',
          icon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 132,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE3E9F2)),
            ),
            child: entries.isEmpty && q.isNotEmpty
                ? const Center(
                    child: Text(
                      'آیکنی با این نام نیست.',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12.5,
                        color: Color(0xFF6F7EA4),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _IconTile(
                          icon: Icons.block_rounded,
                          tooltip: 'بی‌آیکن',
                          selected: _icon.isEmpty,
                          onTap: () => setState(() => _icon = ''),
                        ),
                        for (final e in entries)
                          _IconTile(
                            icon: e.value,
                            tooltip:
                                '${kSegmentIconLabels[e.key] ?? e.key} (${e.key})',
                            selected: _icon == e.key,
                            onTap: () => setState(() => _icon = e.key),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _icon.isEmpty
              ? 'بی‌آیکن — پیش‌نمایش از آیکن نوع جایزه استفاده می‌کند.'
              : 'آیکن «$_icon» ذخیره می‌شود؛ اگر روزی حذفش کنی، آیکن نوع جایزه '
                    'جایش می‌آید.',
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 11.5,
            color: Color(0xFF6F7EA4),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleBlock(
    BuildContext context, {
    required String label,
    required String description,
    required bool value,
    required Color onColor,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _PillToggle(
            value: value,
            onColor: onColor,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF13245C),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11.5,
                  color: palette.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // 👁 پیش‌نمایش با رنگ/آیکن واقعی
  // ------------------------------------------------------------

  List<_Slice> get _slices {
    final rest = _others;
    final d = _draftIndex;
    final out = <_Slice>[];
    for (var pos = 0; pos <= rest.length; pos++) {
      if (pos == d) {
        out.add(
          _Slice(
            color:
                _colorValue ??
                kSegmentFallbackColors[pos % kSegmentFallbackColors.length],
            icon: _icon.isEmpty
                ? _type.icon
                : segmentIconFor(_icon, fallback: _type.icon),
            title: _title.text.trim().isEmpty ? 'این بخش' : _title.text.trim(),
            selected: true,
          ),
        );
      } else {
        final s = rest[pos < d ? pos : pos - 1];
        out.add(
          _Slice(
            color: segmentColorAt(s.color, pos),
            icon: segmentIconAt(s.icon, pos),
            title: s.title,
          ),
        );
      }
    }
    return out;
  }

  Widget _buildPreviewColumn(BuildContext context, {required bool fill}) {
    final palette = context.palette;
    final primary = palette.primary500;
    final slices = _slices;
    final draft = slices.firstWhere((s) => s.selected);

    final wheelCard = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'پیش‌نمایش بخش',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF162062),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'همان گردونهٔ مشتری، با رنگ و آیکن واقعی',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              color: Color(0xFF6F7EA4),
            ),
          ),
          const SizedBox(height: 8),
          if (fill)
            Expanded(child: _buildWheelStage(context, draft))
          else
            SizedBox(height: 210, child: _buildWheelStage(context, draft)),
        ],
      ),
    );

    final summaryCard = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            _summaryRow(
              context,
              Icons.card_giftcard_rounded,
              primary,
              'عنوان:',
              draft.title,
            ),
            _summaryRow(
              context,
              _type.icon,
              primary,
              'نوع جایزه:',
              _type.label,
            ),
            _summaryRow(
              context,
              Icons.numbers_rounded,
              primary,
              'مقدار:',
              _amountText,
            ),
            _summaryRow(
              context,
              Icons.link_outlined,
              primary,
              'ارجاع:',
              _referenceText,
            ),
            _summaryRow(
              context,
              Icons.shopping_bag_outlined,
              primary,
              'وزن:',
              faNumberText(_weightValue),
            ),
            _summaryRow(
              context,
              Icons.calculate_outlined,
              primary,
              'احتمال:',
              _probabilityText,
            ),
            _summaryRow(
              context,
              Icons.savings_outlined,
              primary,
              'حداکثر برد:',
              _capValue == null ? '∞' : faNumberText(_capValue),
            ),
            _summaryRow(
              context,
              Icons.calendar_month_outlined,
              primary,
              'حداکثر در روز:',
              _dailyValue == null ? '—' : faNumberText(_dailyValue),
            ),
            _summaryRow(
              context,
              Icons.format_list_numbered_rtl_rounded,
              primary,
              'ترتیب:',
              faNumberText(_sortValue),
            ),
            _summaryRow(
              context,
              Icons.palette_outlined,
              primary,
              'رنگ:',
              _hex.text.trim().isEmpty
                  ? 'پیش‌فرض جایگاه'
                  : _hex.text.trim().toUpperCase(),
              trailing: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: draft.color,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFDCE4F0)),
                ),
              ),
            ),
            _summaryRow(
              context,
              _guaranteed
                  ? Icons.check_circle_outline_rounded
                  : Icons.cancel_outlined,
              _guaranteed ? _kToggleOn : _kMarker,
              'تضمینی:',
              _guaranteed ? 'بله' : 'خیر',
            ),
            _summaryRow(
              context,
              Icons.toggle_on_outlined,
              _active ? _kToggleOn : _kToggleOff,
              'وضعیت:',
              '',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _active ? palette.success : palette.error,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _active ? 'فعال' : 'غیرفعال',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _active ? palette.success : palette.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (fill) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: wheelCard),
          const SizedBox(height: 12),
          Expanded(child: summaryCard),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // صحنهٔ ۲۱۰ پیکسلی داخل کارت؛ ارتفاع کارت خودش تنظیم می‌شود.
        wheelCard,
        const SizedBox(height: 12),
        SizedBox(height: 420, child: summaryCard),
      ],
    );
  }

  Widget _buildWheelStage(BuildContext context, _Slice draft) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _SegmentsWheelPainter(slices: _slices)),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.place_rounded, size: 30, color: _kMarker),
                  Positioned(
                    top: 7,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 44,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Icon(
                  draft.icon,
                  size: 30,
                  color: Colors.white,
                  shadows: const [
                    Shadow(
                      color: Color(0x55000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  draft.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: _kFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _amountValue == null ? '—' : _amountText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: _kFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    IconData icon,
    Color iconColor,
    String label,
    String value, {
    Widget? trailing,
  }) {
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 40,
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.12),
                          borderRadius: const BorderRadiusDirectional.only(
                            topStart: Radius.circular(8),
                            bottomStart: Radius.circular(8),
                          ),
                        ),
                        child: Icon(icon, size: 20, color: iconColor),
                      ),
                      Expanded(
                        child: Container(
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsetsDirectional.only(
                            start: 8,
                            end: 4,
                          ),
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: 0.06),
                            borderRadius: const BorderRadiusDirectional.only(
                              topEnd: Radius.circular(8),
                              bottomEnd: Radius.circular(8),
                            ),
                          ),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                            style: const TextStyle(
                              fontFamily: _kFont,
                              fontSize: 11.5,
                              color: Color(0xFF44557E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child:
                        trailing ??
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.start,
                          style: const TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF13245C),
                          ),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: const Color(0xFFEDF1F9),
        ),
      ],
    );
  }
}

// ============================================================
// 🧩 قطعهٔ پیش‌نمایش
// ============================================================

class _Slice {
  const _Slice({
    required this.color,
    required this.icon,
    required this.title,
    this.selected = false,
  });

  final Color color;
  final IconData icon;
  final String title;
  final bool selected;
}

// ============================================================
// 🧩 کارت گزینه «نوع جایزه»
// ============================================================

class _PrizeTypeCard extends StatelessWidget {
  const _PrizeTypeCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _PrizeTypeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final primary = palette.primary500;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 102,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.07) : Colors.white,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: selected
                ? primary.withValues(alpha: 0.5)
                : const Color(0xFFD8E1EE),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              option.icon,
              size: 24,
              color: selected
                  ? primary
                  : palette.onSurfaceVariant.withValues(alpha: 0.9),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? primary : const Color(0xFFB7C2D9),
                      width: 1.6,
                    ),
                  ),
                  child: selected
                      ? Center(
                          child: Container(
                            width: 7.5,
                            height: 7.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      option.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 11.5,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: selected ? primary : const Color(0xFF2B3B6F),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 کاشی آیکن
// ============================================================

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF3F6FC) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? _kMarker : const Color(0xFFE3E9F2),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 21,
            color: selected ? _kMarker : const Color(0xFF6F7EA4),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 Toggle قرصی
// ============================================================

class _PillToggle extends StatelessWidget {
  const _PillToggle({
    required this.value,
    required this.onChanged,
    required this.onColor,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 42,
        height: 24,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? onColor : _kToggleOff,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🎨 نقاش گلیف گردونه (هدر) — با رنگ‌های واقعی قطعه‌ها
// ============================================================

class _WheelGlyphPainter extends CustomPainter {
  const _WheelGlyphPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 2;
    final palette = colors.isEmpty
        ? const [Color(0xFF3D9BE8), Color(0xFFF59A2B)]
        : colors;
    final sectors = palette.length > 8 ? palette.sublist(0, 8) : palette;
    final sweep = 2 * math.pi / sectors.length;
    for (int i = 0; i < sectors.length; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep - math.pi / 2,
        sweep,
        true,
        Paint()..color = sectors[i],
      );
    }
    canvas.drawCircle(center, radius * 0.34, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius * 0.16, Paint()..color = sectors.first);
    canvas.drawCircle(
      center,
      radius + 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = sectors.first,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelGlyphPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

// ============================================================
// 🎨 گردونهٔ واقعی: برش‌های هم‌اندازه با رنگ هر قطعه —
//    دقیقاً همان چیزی که مشتری می‌بیند (lucky_wheel_today_mobile_view)
// ============================================================

class _SegmentsWheelPainter extends CustomPainter {
  const _SegmentsWheelPainter({required this.slices});

  final List<_Slice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    if (slices.isEmpty) return;
    final center = Offset(size.width / 2, size.height * 0.62);
    final radius = math.min(size.width, size.height * 0.86) / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(center, radius + 5, Paint()..color = _kWheelCream);

    final step = 2 * math.pi / slices.length;
    // قطعهٔ در حال ویرایش زیر نشانگر بالا می‌ماند.
    final selectedIndex = slices.indexWhere((s) => s.selected);
    final rotation = -(selectedIndex + 0.5) * step;

    for (var i = 0; i < slices.length; i++) {
      canvas.drawArc(
        rect,
        rotation + i * step - math.pi / 2,
        step,
        true,
        Paint()..color = slices[i].color,
      );
    }

    final separator = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2;
    for (var i = 0; i < slices.length; i++) {
      final angle = rotation + i * step - math.pi / 2;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * radius,
        separator,
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = _kWheelRim,
    );
    canvas.drawCircle(
      center,
      radius + 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFE8D9BC),
    );
    canvas.drawCircle(center, radius * 0.13, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SegmentsWheelPainter oldDelegate) =>
      oldDelegate.slices != slices;
}
