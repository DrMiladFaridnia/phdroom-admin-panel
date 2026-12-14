// lib/app/pages/customer/shop_admin/discounts_admin_dialogs.dart
// DIALOGS (SHARED SHELL: KitModal): Discount Create/Edit / Details / Deactivate confirm.
// Automatic و Coupon در همین یک فرم (با سوئیچ نوع). صفحهٔ جدا برای کوپن ساخته نشده.
// ایجاد (و تکرار) دو گامی است: گام ۱ فرم تخفیف، گام ۲ رشتهٔ صدور روی همان
// کوپن تازه — تا کاربر برای صادر کردن مجبور به بیرون آمدن از دیالوگ نشود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/discounts_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_issuance.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_targeting.dart';

Future<bool?> showDiscountFormDialog(
  BuildContext context, {
  DiscountModel? existing,
  bool duplicate = false,
}) {
  final creating = existing == null || duplicate;
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_DiscountFormState>();
  final wizardKey = GlobalKey<_DiscountWizardState>();
  // گام‌ها فقط در ایجاد: ۰ = فرم تخفیف، ۱ = رشتهٔ صدور روی کوپن تازه.
  final step = ValueNotifier<int>(0);
  return showAdminDialog<bool>(
    context,
    title: duplicate
        ? 'تکرار تخفیف'
        : existing == null
        ? 'ایجاد تخفیف'
        : 'ویرایش تخفیف',
    subtitle: existing?.code ?? 'کوپن یا تخفیف خودکار',
    icon: Icons.local_offer_outlined,
    width: 660,
    height: 860,
    // بستن با X/هندل در گام صدور یعنی تخفیف ساخته شده — فهرست باید تازه شود.
    onClose: () => Navigator.of(context, rootNavigator: true)
        .pop(creating && step.value > 0),
    body: creating
        ? _DiscountWizard(
            key: wizardKey,
            busy: busy,
            step: step,
            existing: existing,
            duplicate: duplicate,
          )
        : _DiscountForm(key: formKey, busy: busy, existing: existing),
    actions: creating
        ? [
            ValueListenableBuilder<int>(
              valueListenable: step,
              builder: (ctx, s, _) => _wizardActions(
                ctx,
                step: s,
                busy: busy,
                wizardKey: wizardKey,
              ),
            ),
          ]
        : [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const SizedBox(width: 10),
            AdminPrimaryButton(
              busy: busy,
              label: 'ذخیره',
              onPressed: () => formKey.currentState?.submit(),
            ),
          ],
  );
}

/// دکمه‌های فوتر ویزارد ایجاد — به ازای هر گام:
/// گام ۰: انصراف + ایجاد (موفق → گام صدور)؛ گام ۱: بستن (تخفیف ساخته شده).
Widget _wizardActions(
  BuildContext ctx, {
  required int step,
  required ValueNotifier<bool> busy,
  required GlobalKey<_DiscountWizardState> wizardKey,
}) {
  void close(bool created) =>
      Navigator.of(ctx, rootNavigator: true).pop(created);
  final desktop = DialogKit.isDesktopShell(ctx);

  if (step == 0) {
    final cancel = desktop
        ? KitSecondaryButton(
            label: 'انصراف',
            onPressed: () => close(false),
          )
        : SizedBox(
            width: double.infinity,
            child: MDialogSecondaryButton(
              label: 'انصراف',
              onPressed: () => close(false),
            ),
          );
    final next = AdminPrimaryButton(
      busy: busy,
      label: 'ایجاد',
      onPressed: () => wizardKey.currentState?.submit(),
    );
    return desktop
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [cancel, const SizedBox(width: 10), next],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [cancel, const SizedBox(height: 10), next],
          );
  }
  return desktop
      ? KitSecondaryButton(label: 'بستن', onPressed: () => close(true))
      : SizedBox(
          width: double.infinity,
          child: MDialogSecondaryButton(
            label: 'بستن',
            onPressed: () => close(true),
          ),
        );
}

/// گام‌نمای دو تکهٔ بالای بدنهٔ ویزارد ایجاد.
class _DiscountStepStrip extends StatelessWidget {
  const _DiscountStepStrip({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip(0, 'گام ۱ · ساخت تخفیف'),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: step > 0 ? AdminTokens.green : AdminTokens.border,
          ),
        ),
        _chip(1, 'گام ۲ · رشتهٔ صدور'),
      ],
    );
  }

  Widget _chip(int index, String label) {
    final active = step == index;
    final done = step > index;
    final color = active
        ? AdminTokens.blue
        : done
        ? AdminTokens.green
        : AdminTokens.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: active || done ? color : AdminTokens.hoverPale,
            shape: BoxShape.circle,
          ),
          // تیک برای گام انجام‌شده؛ نقطهٔ توپُر برای گام فعلی.
          child: Icon(
            done ? Icons.check_rounded : Icons.circle_rounded,
            size: done ? 14 : 8,
            color: active || done ? Colors.white : AdminTokens.muted,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DiscountWizard extends StatefulWidget {
  const _DiscountWizard({
    super.key,
    required this.busy,
    required this.step,
    required this.duplicate,
    this.existing,
  });

  final ValueNotifier<bool> busy;
  final ValueNotifier<int> step;
  final DiscountModel? existing;
  final bool duplicate;

  @override
  State<_DiscountWizard> createState() => _DiscountWizardState();
}

class _DiscountWizardState extends State<_DiscountWizard> {
  final _formKey = GlobalKey<_DiscountFormState>();
  DiscountModel? _created;

  /// فرم با موفقیت ساخت → کوپن تازه الگوی گام صدور می‌شود.
  void _onCreated(DiscountModel created) {
    setState(() => _created = created);
    widget.step.value = 1;
  }

  Future<void> submit() async => _formKey.currentState?.submit();

  @override
  Widget build(BuildContext context) {
    final step = widget.step.value;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DiscountStepStrip(step: step),
          const SizedBox(height: 14),
          if (step == 0)
            _DiscountForm(
              key: _formKey,
              busy: widget.busy,
              existing: widget.existing,
              duplicate: widget.duplicate,
              onCreated: _onCreated,
            )
          else ...[
            Text(
              'کد «${_created?.code ?? ''}» الگوی کوپن‌های اختصاصی این رشته می‌شود.',
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: AdminTokens.muted,
              ),
            ),
            const SizedBox(height: 10),
            CouponBatchBody(discount: _created),
          ],
        ],
      ),
    );
  }
}

/// مشاهدهٔ فقط‌خواندنی جزئیات تخفیف (§27).
// DIALOG: Discount Details Drawer → SHARED SHELL: KitModal (admin_dialog_shell)
// ساختار نمایش اطلاعات بر اساس InfoDetailsDialog: کارت‌های خلاصهٔ رنگی
// بالا + دو KitSectionCard (اطلاعات اصلی / جزئیات تکمیلی) با KitDetailRow.
Future<void> showDiscountDetailsDialog(
  BuildContext context,
  DiscountModel d,
) async {
  String percentTxt(String v) => '$v٪';
  var kinds = TargetKindsModel.empty;
  try {
    kinds = await DiscountsAdminService().targetKinds();
  } on CommerceApiException {
    // بی‌واژگی فقط برچسب هدف را خام نشان می‌دهد؛ کشو باز می‌ماند.
  }
  if (!context.mounted) return;
  return showAdminDialog<void>(
    context,
    title: d.title,
    subtitle: d.code.isEmpty ? 'تخفیف خودکار' : 'کد: ${d.code}',
    icon: Icons.local_offer_outlined,
    width: 960,
    height: 780,
    body: ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        _buildSummaryCards(context, d),
        const SizedBox(height: 16),
        _buildInfoCards(context, d, percentTxt, kinds),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

/// ردیف ۴ کارت خلاصهٔ رنگی (وضعیت / نوع / مقدار / سقف استفاده).
Widget _buildSummaryCards(BuildContext context, DiscountModel d) {
  final palette = context.palette;
  final isPercent = d.discountType == 'PERCENT';

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'وضعیت',
      value: d.isActive ? 'فعال' : 'غیرفعال',
      icon: d.isActive
          ? Icons.check_circle_outline_rounded
          : Icons.pause_circle_outline_rounded,
      tint: d.isActive
          ? palette.successContainer
          : palette.surfaceContainerHigh,
      iconBg: (d.isActive ? palette.success : palette.onSurfaceVariant)
          .withValues(alpha: 0.16),
      iconColor: d.isActive ? palette.success : palette.onSurfaceVariant,
      dot: d.isActive ? palette.success : null,
    ),
    KitSummaryItem(
      label: 'نوع',
      value: isPercent ? 'درصدی' : 'مبلغ ثابت',
      icon: isPercent ? Icons.percent_rounded : Icons.payments_outlined,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
    ),
    KitSummaryItem(
      label: 'مقدار',
      value: isPercent
          ? '${CommerceFormat.qty(d.value)}٪'
          : CommerceFormat.money(d.value.toInt(), withUnit: false),
      icon: isPercent ? Icons.savings_outlined : Icons.request_quote_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
    ),
    KitSummaryItem(
      label: 'سقف استفاده',
      value: d.usageLimit == null
          ? '∞ نامحدود'
          : CommerceFormat.qty(d.usageLimit),
      icon: Icons.inventory_2_outlined,
      tint: palette.warningContainer,
      iconBg: palette.warning.withValues(alpha: 0.16),
      iconColor: palette.warning,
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
Widget _buildInfoCards(
  BuildContext context,
  DiscountModel d,
  String Function(String) percentTxt,
  TargetKindsModel kinds,
) {
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'نوع',
          value: KitValueText(
            d.discountType == 'PERCENT'
                ? 'درصدی (${percentTxt(CommerceFormat.qty(d.value))})'
                : 'مبلغ ثابت (${CommerceFormat.money(d.value.toInt())})',
          ),
        ),
        KitDetailRow(
          label: 'هدف',
          value: KitValueText(describeTarget(d, kinds)),
        ),
        KitDetailRow(
          label: 'مخاطب',
          value: KitValueText(d.audienceType.isEmpty ? '—' : d.audienceType),
        ),
        KitDetailRow(
          label: 'حداقل سفارش',
          value: KitValueText(CommerceFormat.money(d.minOrderAmount)),
        ),
        KitDetailRow(
          label: 'سقف تخفیف',
          value: KitValueText(
            d.maxAmount == 0 ? '—' : CommerceFormat.money(d.maxAmount),
          ),
        ),
        KitDetailRow(
          label: 'شروع',
          value: KitValueText(CommerceFormat.date(d.startsAt)),
        ),
        KitDetailRow(
          label: 'پایان',
          value: KitValueText(CommerceFormat.date(d.endsAt)),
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
        KitDetailRow(
          label: 'سقف استفاده',
          value: KitValueText(
            d.usageLimit == null
                ? '∞ نامحدود'
                : CommerceFormat.qty(d.usageLimit),
          ),
        ),
        KitDetailRow(
          label: 'محدودیت هر کاربر',
          value: KitValueText(
            d.perCustomerLimit == null
                ? '—'
                : CommerceFormat.qty(d.perCustomerLimit),
          ),
        ),
        KitDetailRow(
          label: 'فقط اولین خرید',
          value: KitValueText(d.firstPurchaseOnly ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'خودکار',
          value: KitValueText(d.isAutomatic ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'قابل ترکیب',
          value: KitValueText(d.isStackable ? 'بله' : 'خیر'),
        ),
        KitDetailRow(
          label: 'اولویت',
          value: KitValueText(CommerceFormat.qty(d.priority)),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: CommerceStatusBadge(
            status: d.isActive ? 'ACTIVE' : 'INACTIVE',
          ),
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

class _DiscountForm extends StatefulWidget {
  const _DiscountForm({
    super.key,
    required this.busy,
    this.existing,
    this.duplicate = false,
    this.onCreated,
  });

  final ValueNotifier<bool> busy;
  final DiscountModel? existing;
  final bool duplicate;

  /// فقط در ویزارد ایجاد: پس از ساخت کوپنِ کددار به‌جای بستن دیالوگ،
  /// مدل ساخته‌شده به گام صدور می‌رود. (تخفیف خودکار همین‌جا pop(true) می‌کند.)
  final void Function(DiscountModel created)? onCreated;

  @override
  State<_DiscountForm> createState() => _DiscountFormState();
}

class _DiscountFormState extends State<_DiscountForm> {
  final _service = DiscountsAdminService();
  late final TextEditingController _title;
  late final TextEditingController _code;
  late final TextEditingController _value;
  late final TextEditingController _max;
  late final TextEditingController _min;
  late final TextEditingController _usageLimit;
  late final TextEditingController _customerLimit;

  /// نوع تخفیف اول گرفته می‌شود: مقدار و سقف از آن می‌آیند.
  static const _typeCodes = ['PERCENT', 'FIXED'];
  int _typeIndex = 0;
  bool get _isPercent => _typeCodes[_typeIndex] == 'PERCENT';

  static const _typeChoices = [
    AdminChoice(
      label: 'درصدی',
      description: 'مثلاً ۲۰٪ از مبلغ، با سقف اختیاری',
      icon: Icons.percent_rounded,
      tint: AdminTokens.purple,
      tintPale: AdminTokens.purplePale,
    ),
    AdminChoice(
      label: 'مبلغ ثابت',
      description: 'مثلاً ۵۰٬۰۰۰ تومان از مبلغ',
      icon: Icons.payments_outlined,
      tint: AdminTokens.teal,
      tintPale: AdminTokens.tealPale,
    ),
  ];

  /// خودکار کد ندارد؛ پس فیلد کد هم نمایش داده نمی‌شود.
  static const _modeChoices = [
    AdminChoice(
      label: 'کد دار (کوپن)',
      description: 'مشتری با وارد کردن کد استفاده می‌کند',
      icon: Icons.confirmation_number_outlined,
    ),
    AdminChoice(
      label: 'خودکار روی سبد',
      description: 'بی‌کد، هنگام محاسبه اعمال می‌شود',
      icon: Icons.bolt_rounded,
      tint: AdminTokens.orange,
      tintPale: AdminTokens.orangePale,
    ),
  ];
  int get _modeIndex => _automatic ? 1 : 0;

  /// قانون هدف (§10.12) — خالی = همهٔ سبد.
  Map<String, dynamic> _rule = const {};
  TargetKindsModel _kinds = TargetKindsModel.empty;

  bool _automatic = false;
  bool _stackable = false;
  bool _firstPurchase = false;
  bool _active = true;
  DateTime? _start;
  DateTime? _end;
  String _err = '';
  String? _valueErr;
  String? _codeErr;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _code = TextEditingController(text: _seedCode(e));
    _value = TextEditingController(text: e != null ? '${e.value}' : '');
    _max = TextEditingController(text: e != null ? '${e.maxAmount}' : '0');
    _min = TextEditingController(text: e != null ? '${e.minOrderAmount}' : '0');
    _usageLimit = TextEditingController(text: e?.usageLimit?.toString() ?? '');
    _customerLimit = TextEditingController(
      text: e?.perCustomerLimit?.toString() ?? '',
    );
    _typeIndex = e?.discountType == 'FIXED' ? 1 : 0;
    _rule = _seedRule(e);
    _automatic = e?.isAutomatic ?? false;
    _stackable = e?.isStackable ?? false;
    _firstPurchase = e?.firstPurchaseOnly ?? false;
    _active = e?.isActive ?? true;
    _start = e?.startsAt;
    _end = e?.endsAt;
    _loadKinds();
  }

  /// در تکرار، کد با پسوند _COPY پیش‌پر می‌شود تا با کوپن اصلی نبرد.
  String _seedCode(DiscountModel? e) {
    final code = e?.code ?? '';
    if (code.isEmpty || !widget.duplicate) return code;
    final stamp = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    return '${code}_$stamp';
  }

  /// ردیف قدیمی که فقط target_type/target_id داشت به همان شکلِ اعلانی ترجمه
  /// می‌شود تا ویرایش، هدف را بی‌صدا «همه» نکند.
  static Map<String, dynamic> _seedRule(DiscountModel? e) {
    if (e == null) return const {};
    if (e.targetRule.isNotEmpty) return Map<String, dynamic>.of(e.targetRule);
    if (e.targetType == 'ALL' || e.targetType.isEmpty) return const {};
    return {
      'include': [
        {
          'kind': e.targetType,
          'ids': [if (e.targetId != null) e.targetId!],
        },
      ],
    };
  }

  Future<void> _loadKinds() async {
    try {
      final kinds = await _service.targetKinds();
      if (mounted) setState(() => _kinds = kinds);
    } on CommerceApiException {
      // بدون واژگان هم فرم کار می‌کند؛ شرط‌ها شناسهٔ دستی می‌پذیرند.
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _code,
      _value,
      _max,
      _min,
      _usageLimit,
      _customerLimit,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _num(TextEditingController c) =>
      int.tryParse(c.text.trim().replaceAll(',', '')) ?? 0;

  Future<void> submit() async {
    if (widget.busy.value) return;
    final value = _num(_value);
    String? valueErr;
    String? codeErr;
    var banner = '';
    if (_title.text.trim().isEmpty) {
      banner = 'عنوان الزامی است';
    } else if (value <= 0) {
      valueErr = _isPercent
          ? 'درصد باید بزرگ‌تر از صفر باشد'
          : 'مبلغ باید بزرگ‌تر از صفر باشد';
    } else if (_isPercent && value > 100) {
      valueErr = 'درصد نمی‌تواند بیشتر از ۱۰۰ باشد';
    } else if (!_automatic && _code.text.trim().isEmpty) {
      codeErr = 'برای کوپن، کد تخفیف الزامی است';
    } else if (_start == null || _end == null) {
      banner = 'بازهٔ زمانی شروع و پایان را انتخاب کنید';
    }
    if (valueErr != null || codeErr != null || banner.isNotEmpty) {
      setState(() {
        _valueErr = valueErr;
        _codeErr = codeErr;
        _err = banner;
      });
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    final payload = <String, dynamic>{
      'title': _title.text.trim(),
      'code': _automatic ? null : _code.text.trim(),
      'discount_type': _typeCodes[_typeIndex],
      'value': value,
      // سقف مبلغ فقط برای درصدی معنا دارد؛ در مبلغ ثابت صفر ثبت می‌شود.
      'max_amount': _isPercent ? _num(_max) : 0,
      'min_order_amount': _num(_min),
      'starts_at': _start!.toUtc().toIso8601String(),
      'ends_at': _end!.toUtc().toIso8601String(),
      'usage_limit': _usageLimit.text.trim().isEmpty ? null : _num(_usageLimit),
      'per_customer_limit': _customerLimit.text.trim().isEmpty
          ? null
          : _num(_customerLimit),
      'first_purchase_only': _firstPurchase,
      'target_type': 'ALL',
      'target_rule': _rule,
      'is_stackable': _stackable,
      'is_automatic': _automatic,
      'is_active': _active,
    };
    try {
      final e = widget.existing;
      if (e == null || widget.duplicate) {
        final created = await _service.create(payload);
        if (!mounted) return;
        // کوپنِ کددار در ویزارد می‌ماند و به گام صدور می‌رود؛ خودکار تمام می‌شود.
        if (widget.onCreated != null && !created.isAutomatic) {
          widget.busy.value = false;
          widget.onCreated!(created);
          return;
        }
        Navigator.of(context, rootNavigator: true).pop(true);
      } else {
        await _service.update(e.id, payload);
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(true);
      }
    } on CommerceApiException catch (ex) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = ex.message);
      ToastService().showErrorGlobal(ex.message);
    } catch (_) {
      if (!mounted) return;
      widget.busy.value = false;
      const msg = 'ثبت کوپن انجام نشد. اگر کد تکراری است کد دیگری انتخاب کنید.';
      setState(() => _err = msg);
      ToastService().showErrorGlobal(msg);
    }
  }

  /// تغییر نوع: ورودی‌های وابسته (مقدار و سقف) بی‌معنا می‌شوند و پاک می‌شوند.
  void _setType(int i) {
    if (i == _typeIndex) return;
    setState(() {
      _typeIndex = i;
      _value.clear();
      _max.text = '0';
      _valueErr = null;
    });
  }

  void _setMode(int i) {
    final automatic = i == 1;
    if (automatic == _automatic) return;
    setState(() {
      _automatic = automatic;
      _codeErr = null;
      if (automatic) _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _title,
            label: 'عنوان',
            icon: Icons.text_fields_rounded,
            required: true,
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('شیوهٔ اعمال', required: true),
          AdminChoiceGroup(
            options: _modeChoices,
            value: _modeIndex,
            onSelected: _setMode,
          ),
          if (!_automatic) ...[
            const SizedBox(height: 10),
            KitTextField(
              controller: _code,
              label: 'کد تخفیف',
              hint: 'مثلاً NOROUZ1405',
              icon: Icons.tag_rounded,
              required: true,
              ltr: true,
              errorText: _codeErr,
              onChanged: (_) {
                if (_codeErr != null) setState(() => _codeErr = null);
              },
            ),
          ],
          const SizedBox(height: 14),
          const KitFieldLabel('نوع تخفیف', required: true),
          AdminChoiceGroup(
            options: _typeChoices,
            value: _typeIndex,
            onSelected: _setType,
          ),
          const SizedBox(height: 10),
          _row(
            KitTextField(
              controller: _value,
              label: _isPercent ? 'درصد تخفیف' : 'مبلغ تخفیف',
              hint: _isPercent ? 'بین ۱ تا ۱۰۰' : 'مثلاً 500000',
              icon: _isPercent
                  ? Icons.percent_rounded
                  : Icons.payments_outlined,
              required: true,
              keyboardType: TextInputType.number,
              suffixText: _isPercent ? '٪' : 'تومان',
              errorText: _valueErr,
              onChanged: (_) {
                if (_valueErr != null) setState(() => _valueErr = null);
              },
            ),
            KitTextField(
              controller: _min,
              label: 'حداقل سفارش',
              icon: Icons.shopping_cart_outlined,
              keyboardType: TextInputType.number,
              suffixText: 'تومان',
            ),
          ),
          if (_isPercent) ...[
            const SizedBox(height: 10),
            KitTextField(
              controller: _max,
              label: 'سقف مبلغ تخفیف',
              hint: 'اختیاری — بیشترین مبلغی که این درصد می‌گیرد',
              icon: Icons.savings_outlined,
              keyboardType: TextInputType.number,
              suffixText: 'تومان',
            ),
          ],
          const SizedBox(height: 10),
          _row(
            KitTextField(
              controller: _usageLimit,
              label: 'سقف کل استفاده',
              hint: 'خالی = نامحدود',
              icon: Icons.inventory_2_outlined,
              keyboardType: TextInputType.number,
            ),
            KitTextField(
              controller: _customerLimit,
              label: 'سقف هر مشتری',
              hint: 'خالی = نامحدود',
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 14),
          _row(
            _dateTile(context, 'شروع', Icons.calendar_month_outlined, _start, (
              d,
            ) {
              setState(() => _start = d);
            }),
            _dateTile(context, 'پایان', Icons.event_outlined, _end, (d) {
              setState(() => _end = d);
            }),
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('هدف تخفیف'),
          const SizedBox(height: 6),
          TargetRuleEditor(
            kinds: _kinds,
            initial: _rule,
            onChanged: (rule) => _rule = rule,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _sw(
                'قابل ترکیب',
                _stackable,
                (v) => setState(() => _stackable = v),
              ),
              _sw(
                'فقط خرید اول',
                _firstPurchase,
                (v) => setState(() => _firstPurchase = v),
              ),
              _sw('فعال', _active, (v) => setState(() => _active = v)),
            ],
          ),
          if (_err.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _err,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.required,
                ),
              ),
            ),
        ],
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

  Widget _sw(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _dateTile(
    BuildContext context,
    String label,
    IconData icon,
    DateTime? d,
    ValueChanged<DateTime> onPick,
  ) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label),
        InkWell(
          onTap: () async {
            final picked = await showDialog<DateTime>(
              context: context,
              builder: (_) =>
                  JalaliDateTimePickerDialog(initial: d, includeTime: false),
            );
            if (picked != null) onPick(picked);
          },
          child: Container(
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
                  child: Text(
                    d == null ? 'انتخاب تاریخ' : CommerceFormat.date(d),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
