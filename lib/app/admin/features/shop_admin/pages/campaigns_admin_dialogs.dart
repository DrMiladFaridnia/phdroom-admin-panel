// lib/app/pages/customer/shop_admin/campaigns_admin_dialogs.dart
// DIALOG: Campaign Create/Edit Wizard (۴ گام) — SHARED SHELL: KitModal.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/campaigns_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_appearance_form.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_budget_card.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart'
    hide CommerceErrorHandler;
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';

Future<bool?> showCampaignFormDialog(
  BuildContext context, {
  CampaignModel? existing,
  bool duplicate = false,
}) {
  final formKey = GlobalKey<_CampaignFormState>();
  final busy = ValueNotifier<bool>(false);
  final lastStep = ValueNotifier<int>(0);

  Future<void> cancel() async {
    final form = formKey.currentState;
    if (form != null && form.hasUnsavedChanges) {
      final r = await showAdminConfirm(
        context,
        title: 'خروج بدون ذخیره؟',
        message: 'تغییرات ذخیره‌نشده از بین می‌رود. ادامه می‌دهید؟',
        confirmLabel: 'خروج',
        danger: true,
        icon: Icons.warning_amber_rounded,
      );
      if (!r.confirmed) return;
    }
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop(false);
    }
  }

  return showAdminDialog<bool>(
    context,
    title: duplicate
        ? 'تکرار کمپین'
        : existing == null
        ? 'ایجاد کمپین'
        : 'ویرایش کمپین',
    icon: Icons.campaign_outlined,
    width: 720,
    height: 760,
    body: _CampaignForm(
      key: formKey,
      busy: busy,
      lastStep: lastStep,
      existing: existing,
      duplicate: duplicate,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: cancel,
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: lastStep,
        builder: (context, step, _) => AdminPrimaryButton(
          busy: busy,
          label: step >= 3
              ? (existing == null || duplicate ? 'ایجاد کمپین' : 'ذخیره')
              : 'گام بعد',
          onPressed: () => formKey.currentState?.advance(),
        ),
      ),
    ],
  );
}

/// مشاهدهٔ فقط‌خواندنی کمپین (§28).
// DIALOG: Campaign Details Drawer → SHARED SHELL: KitModal (admin_dialog_shell)
// ساختار نمایش اطلاعات بر اساس InfoDetailsDialog: کارت‌های خلاصهٔ رنگی
// بالا + دو KitSectionCard (اطلاعات اصلی / جزئیات تکمیلی) با KitDetailRow.
Future<void> showCampaignDetailsDialog(BuildContext context, CampaignModel m) {
  return showAdminDialog<void>(
    context,
    title: m.title,
    subtitle: m.code,
    icon: Icons.campaign_outlined,
    width: 960,
    height: 780,
    body: ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        _buildCampaignSummaryCards(context, m),
        const SizedBox(height: 16),
        _buildCampaignInfoCards(context, m),
        const SizedBox(height: 16),
        CampaignBudgetCard(budget: m.budget),
        const SizedBox(height: 16),
        _buildCampaignLookCard(context, m),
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

/// ردیف ۴ کارت خلاصهٔ رنگی (وضعیت / نوع / بودجه / مصرف‌شده).
Widget _buildCampaignSummaryCards(BuildContext context, CampaignModel m) {
  final palette = context.palette;
  final isUnlimited = m.budgetLimit == 0;

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'وضعیت',
      value: switch (m.status) {
        'ACTIVE' => 'فعال',
        'PAUSED' => 'متوقف',
        'SCHEDULED' => 'زمان‌بندی',
        'ENDED' => 'پایان‌یافته',
        _ => 'پیش‌نویس',
      },
      icon: m.status == 'ACTIVE'
          ? Icons.check_circle_outline_rounded
          : Icons.pause_circle_outline_rounded,
      tint: m.status == 'ACTIVE'
          ? palette.successContainer
          : palette.surfaceContainerHigh,
      iconBg:
          (m.status == 'ACTIVE' ? palette.success : palette.onSurfaceVariant)
              .withValues(alpha: 0.16),
      iconColor: m.status == 'ACTIVE'
          ? palette.success
          : palette.onSurfaceVariant,
      dot: m.status == 'ACTIVE' ? palette.success : null,
    ),
    KitSummaryItem(
      label: 'نوع',
      value: switch (m.campaignType) {
        'DISCOUNT' => 'تخفیف',
        'CASHBACK' => 'کش‌بک',
        'LUCKY_WHEEL' => 'گردونه',
        'REFERRAL' => 'معرفی',
        _ => 'پاداش',
      },
      icon: Icons.layers_outlined,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
    ),
    KitSummaryItem(
      label: 'بودجه',
      value: isUnlimited
          ? '∞ نامحدود'
          : CommerceFormat.money(m.budgetLimit, withUnit: false),
      icon: Icons.account_balance_wallet_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
    ),
    KitSummaryItem(
      label: 'مصرف‌شده',
      value: CommerceFormat.money(m.spentAmount, withUnit: false),
      icon: Icons.trending_up_rounded,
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
Widget _buildCampaignInfoCards(BuildContext context, CampaignModel m) {
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'نوع',
          value: KitValueText(switch (m.campaignType) {
            'DISCOUNT' => 'تخفیف',
            'CASHBACK' => 'کش‌بک',
            'LUCKY_WHEEL' => 'گردونه',
            'REFERRAL' => 'معرفی',
            _ => 'پاداش',
          }),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: CommerceStatusBadge(status: m.status),
        ),
        KitDetailRow(
          label: 'اولویت',
          value: KitValueText(CommerceFormat.qty(m.priority)),
        ),
        KitDetailRow(
          label: 'شروع',
          value: KitValueText(CommerceFormat.date(m.startsAt)),
        ),
        KitDetailRow(
          label: 'پایان',
          value: KitValueText(CommerceFormat.date(m.endsAt)),
          last: m.description.isNotEmpty,
        ),
        if (m.description.isNotEmpty)
          KitDetailRow(
            label: 'توضیح',
            value: KitValueText(m.description),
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
          label: 'بودجه',
          value: KitValueText(
            m.budgetLimit == 0
                ? '∞ نامحدود'
                : CommerceFormat.money(m.budgetLimit),
          ),
        ),
        KitDetailRow(
          label: 'مصرف‌شده',
          value: KitValueText(CommerceFormat.money(m.spentAmount)),
        ),
        KitDetailRow(
          label: 'سقف استفاده',
          value: KitValueText(
            m.usageLimit == null ? '∞' : CommerceFormat.qty(m.usageLimit),
          ),
        ),
        KitDetailRow(
          label: 'محدودیت هر مشتری',
          value: KitValueText(
            m.perCustomerLimit == null
                ? '—'
                : CommerceFormat.qty(m.perCustomerLimit),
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

/// کارت «ویترین و ظاهر» — آینهٔ گام‌های ۳ و ۴ فرم (§28).
Widget _buildCampaignLookCard(BuildContext context, CampaignModel m) {
  final d = m.display;
  final palette = context.palette;

  Widget val(String text) => KitValueText(text.isEmpty ? '—' : text);

  Widget row(String label, Widget value, {bool last = false}) =>
      KitDetailRow(label: label, value: value, last: last);

  return KitSectionCard(
    icon: Icons.palette_outlined,
    title: 'ویترین و ظاهر',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row('نمایش در لیست', val(m.showInList ? 'بله' : 'خیر')),
        row('ویژهٔ صفحهٔ کمپین‌ها', val(m.isFeatured ? 'بله' : 'خیر')),
        row('ترتیب نمایش', val('${m.showcaseOrder}')),
        row('رنگ اصلی', _colorTile(palette, d.color)),
        row(
          'برچسب',
          val(d.badgeText.isEmpty ? '' : '${d.badgeIcon} · ${d.badgeText}'),
        ),
        row(
          'دکمهٔ اقدام',
          val(
            d.ctaLabel.isEmpty
                ? ''
                : '${d.ctaLabel} ← ${_ctaTargetLabel(d.ctaTarget)}',
          ),
        ),
        row('یادداشت دکمه', val(d.ctaNote)),
        row('تیتر اصلی', val(d.heroHeading)),
        row('زیرتیتر', val(d.heroCaption)),
        row('متن اشتراک', val(d.shareEnabled ? d.shareText : '')),
        row('بنر', _bannerThumb(m.bannerImage), last: true),
        if (m.rules.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final r in m.rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $r',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                  height: 1.7,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ],
    ),
  );
}

String _ctaTargetLabel(String target) => switch (target) {
  CampaignDisplayConfig.ctaTargetWheel => 'گردونه',
  CampaignDisplayConfig.ctaTargetExternal => 'لینک خارجی',
  _ => 'خودِ کمپین',
};

Widget _colorTile(AppColorPalette palette, String hex) {
  if (hex.isEmpty) return const KitValueText('—');
  final color = segmentColorOrNull(hex);
  return Row(
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color ?? palette.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: DialogKit.cardBorder),
        ),
      ),
      const SizedBox(width: 6),
      KitValueText(hex),
    ],
  );
}

Widget _bannerThumb(String? url) {
  final src = MediaUrl.resolve(url);
  if (src == null) return const KitValueText('بدون بنر');
  return ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: CachedNetImage(
      src,
      width: 132,
      height: 56,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const KitValueText('تصویر در دسترس نیست'),
    ),
  );
}

class _CampaignForm extends StatefulWidget {
  const _CampaignForm({
    super.key,
    required this.busy,
    required this.lastStep,
    this.existing,
    this.duplicate = false,
  });

  final ValueNotifier<bool> busy;

  /// گام جاری را به دکمهٔ پاورقی دیالوگ اعلام می‌کند («گام بعد»/«ذخیره»).
  final ValueNotifier<int> lastStep;
  final CampaignModel? existing;
  final bool duplicate;

  @override
  State<_CampaignForm> createState() => _CampaignFormState();
}

class _CampaignFormState extends State<_CampaignForm> {
  static const _stepLabels = [
    'مشخصات',
    'مکانیزم پاداش',
    'ویترین',
    'ظاهر و بنر',
  ];

  final _service = CampaignsAdminService();
  final _appearanceKey = GlobalKey<CampaignAppearanceEditorState>();
  final _showcaseKey = GlobalKey<CampaignShowcaseEditorState>();

  int _step = 0;
  final _code = TextEditingController();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _budget = TextEditingController(text: '0');
  final _perCustomer = TextEditingController();
  final _usageLimit = TextEditingController();
  int _typeIndex = 0;
  DateTime? _start;
  DateTime? _end;
  String _err = '';

  /// دامنهٔ تأمین مالی بودجهٔ ریالی + موجودی قابل استفاده‌اش (پیش از ذخیره).
  FundingOwnerPick? _owner;
  int? _ownerAvailable;

  /// انتخاب بنر — ویزارد با عوض شدن گام ویجت فیلد را دور می‌ریزد، پس اینجا
  /// نگه داشته می‌شود تا آپلود هنگام ذخیره گم نشود.
  BannerPick? _banner;

  static const _types = [
    'REWARD',
    'CASHBACK',
    'DISCOUNT',
    'LUCKY_WHEEL',
    'REFERRAL',
    'GAME',
    'CHALLENGE',
    'COMPOSITE',
  ];
  static const _typeLabels = [
    'پاداش',
    'کش‌بک',
    'تخفیف',
    'گردونه',
    'معرفی',
    'بازی تعاملی',
    'چالش مأموریتی',
    'کمپین ترکیبی',
  ];

  // --- موتور پاداش ---
  static const _engineLabels = [
    'بدون موتور (کلاسیک/دستی)',
    'پله‌ای — مجموع خرید از شروع کمپین',
    'به ازای هر N تومان خرید',
    'چالش مأموریتی — مرحله‌به‌مرحله',
  ];
  static const _grantKinds = [
    'WHEEL_CHANCE',
    'GAME_CHANCE',
    'DISCOUNT_COUPON',
    'WALLET_CREDIT',
  ];
  static const _grantKindLabels = [
    'شانس گردونه',
    'شانس بازی',
    'کد تخفیف',
    'اعتبار کیف پول',
  ];

  /// رجیستری تکلیف — آینهٔ `campaigns/enums.MissionType`.
  static const _missionLabels = {
    'PROFILE_COMPLETE': 'تکمیل اطلاعات پروفایل',
    'FIRST_PURCHASE': 'اولین خرید',
    'ANY_PURCHASE': 'رسیدن به N خرید پرداخت‌شده',
    'INVITE_ACCEPTED': 'دعوت دوست و ثبت‌نام با کد من',
    'WHEEL_SPIN': 'چرخش در گردونه',
    'COUPON_USED': 'استفاده از کد تخفیف',
    'DAILY_LOGIN': 'ورود روزانه',
    'USE_FEATURE': 'استفاده از قابلیت',
    'PLAY_GAME': 'انجام بازی',
    'STREAK_DAYS': 'ورود متوالی',
  };

  bool _dirty = false;
  bool get hasUnsavedChanges => _dirty;

  int _engineIndex = 0;
  final List<_TierDraft> _tiers = [];
  final _unitAmount = TextEditingController();
  final _unitValue = TextEditingController();
  final _unitMax = TextEditingController();
  int _unitKindIndex = 0;

  // --- چالش مأموریتی ---
  final List<_StageDraft> _stages = [];

  // --- ویترین ---
  bool _showInList = true;
  bool _isFeatured = false;
  int _showcaseOrder = 0;

  // --- ظاهر ---
  CampaignDisplayConfig _display = const CampaignDisplayConfig();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _code.text = widget.duplicate ? '${e.code}_COPY' : e.code;
      _title.text = e.title;
      _desc.text = e.description;
      _budget.text = '${e.budgetLimit}';
      _perCustomer.text = e.perCustomerLimit?.toString() ?? '';
      _usageLimit.text = e.usageLimit?.toString() ?? '';
      _start = e.startsAt;
      _end = e.endsAt;
      final ti = _types.indexOf(e.campaignType);
      _typeIndex = ti < 0 ? 0 : ti;
      _owner = e.center != null
          ? FundingOwnerPick('center', e.center!, e.budget.ownerName)
          : (e.region != null
                ? FundingOwnerPick('region', e.region!, e.budget.ownerName)
                : null);
      _display = e.display;
      _showInList = e.showInList;
      _isFeatured = e.isFeatured;
      _showcaseOrder = e.showcaseOrder;
      _loadEngine(e);
      if (e.id != 0) _loadStages(e.id);
    }
    widget.lastStep.value = _step;
    for (final c in [
      _code,
      _title,
      _desc,
      _budget,
      _perCustomer,
      _usageLimit,
      _unitAmount,
      _unitValue,
      _unitMax,
    ]) {
      c.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_dirty) _dirty = true;
  }

  void _loadEngine(CampaignModel e) {
    final cfg = e.engineConfig;
    if (cfg.isEmpty) return;
    if (cfg['mode'] == 'LADDER') {
      _engineIndex = 1;
      for (final t in e.engineTiers) {
        if (t is! Map) continue;
        final grants = (t['grants'] as List?) ?? const [];
        final g = grants.isNotEmpty
            ? Map<String, dynamic>.from(grants.first as Map)
            : null;
        _tiers.add(
          _TierDraft(
            threshold: TextEditingController(text: '${t['threshold'] ?? ''}'),
            kindIndex: _grantKinds.indexOf(g?['kind'] ?? 'WHEEL_CHANCE'),
            value: TextEditingController(text: '${g?['value'] ?? ''}'),
          ),
        );
      }
    } else if (cfg['mode'] == 'PER_UNIT') {
      _engineIndex = 2;
      _unitAmount.text = '${cfg['amount'] ?? ''}';
      _unitMax.text = '${cfg['max_grants'] ?? ''}';
      final grants = e.perUnitGrants;
      if (grants.isNotEmpty) {
        final g = Map<String, dynamic>.from(grants.first as Map);
        _unitKindIndex = _grantKinds.indexOf(g['kind'] ?? 'WHEEL_CHANCE');
        _unitValue.text = '${g['value'] ?? ''}';
      }
    }
  }

  /// مرحله‌های یک کمپین چالشی (برای ویرایش و برای «تکرار کمپین»).
  Future<void> _loadStages(int campaignId) async {
    try {
      final rows = await _service.listStages(campaignId);
      if (!mounted) return;
      setState(() {
        if (rows.isNotEmpty) _engineIndex = 3;
        _stages
          ..clear()
          ..addAll(
            rows.map(
              (s) => _StageDraft(
                id: s.id,
                title: TextEditingController(text: s.title),
                description: TextEditingController(text: s.description),
                mission: _missionLabels.containsKey(s.missionType)
                    ? s.missionType
                    : 'ANY_PURCHASE',
                rewardKind: _grantKinds.contains(s.rewardKind)
                    ? s.rewardKind
                    : 'WHEEL_CHANCE',
                target: TextEditingController(text: '${s.targetValue}'),
                value: TextEditingController(
                  text: s.rewardValue == null ? '' : '${s.rewardValue}',
                ),
              ),
            ),
          );
      });
    } on CommerceApiException {
      // مرحله‌ها اختیاری‌اند؛ فقط همان بخش خالی می‌ماند
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _desc.dispose();
    _budget.dispose();
    _perCustomer.dispose();
    _usageLimit.dispose();
    _unitAmount.dispose();
    _unitValue.dispose();
    _unitMax.dispose();
    for (final t in _tiers) {
      t.dispose();
    }
    for (final s in _stages) {
      s.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------
  // گام‌به‌گام
  // ------------------------------------------------------------
  void _goto(int step) {
    setState(() {
      _step = step.clamp(0, _stepLabels.length - 1);
      _err = '';
    });
    widget.lastStep.value = _step;
  }

  /// اعتبارسنجی یک گام؛ پیام خطا یا null وقتی سالم است.
  String? _validateStep(int step) {
    switch (step) {
      case 0:
        if (_code.text.trim().isEmpty || _title.text.trim().isEmpty) {
          return 'کد و عنوان الزامی است';
        }
        if (_start == null || _end == null) {
          return 'بازهٔ زمانی کمپین را مشخص کنید';
        }
        if ((int.tryParse(_budget.text.trim()) ?? 0) > 0 && _owner == null) {
          return 'برای بودجهٔ ریالی، مرکز یا موسسهٔ تأمین مالی را انتخاب کنید';
        }
        return null;
      case 1:
        return _enginePayload() == null
            ? 'پیکربندی موتور یا مرحله‌های چالش کامل نیست'
            : null;
      case 2:
        return _showcaseKey.currentState?.validate();
      default:
        return _appearanceKey.currentState?.validate();
    }
  }

  Future<void> advance() async {
    if (widget.busy.value) return;
    final err = _validateStep(_step);
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    if (_step < _stepLabels.length - 1) {
      _goto(_step + 1);
      return;
    }
    await submit();
  }

  Map<String, dynamic> _payload(Map<String, dynamic> engine) => {
    'code': _code.text.trim(),
    'title': _title.text.trim(),
    'description': _desc.text.trim(),
    'campaign_type': _types[_typeIndex],
    'starts_at': _start!.toUtc().toIso8601String(),
    'ends_at': _end!.toUtc().toIso8601String(),
    'budget_limit': int.tryParse(_budget.text.trim()) ?? 0,
    'center': _owner?.kind == 'center' ? _owner!.id : null,
    'region': _owner?.kind == 'region' ? _owner!.id : null,
    'per_customer_limit': _perCustomer.text.trim().isEmpty
        ? null
        : int.tryParse(_perCustomer.text),
    'usage_limit': _usageLimit.text.trim().isEmpty
        ? null
        : int.tryParse(_usageLimit.text),
    'engine_config': engine,
    'display_config': _display.toConfig(),
    'show_in_list': _showInList,
    'is_featured': _isFeatured,
    'showcase_order': _showcaseOrder,
    'status': 'DRAFT',
    'is_active': true,
  };

  Future<void> submit() async {
    if (widget.busy.value) return;
    final engine = _enginePayload();
    if (engine == null) {
      _goto(1);
      setState(() => _err = 'پیکربندی موتور یا مرحله‌های چالش کامل نیست');
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    try {
      final e = widget.existing;
      final payload = _payload(engine);
      final saved = e == null || widget.duplicate
          ? await _service.create(payload)
          : await _service.update(e.id, payload);
      await _syncStages(saved.id);
      await _uploadBanner(saved.id);
      if (!mounted) return;
      _dirty = false;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (err) {
      if (!mounted) return;
      widget.busy.value = false;
      final kind = CommerceErrorHandler.kindOf(err.code);
      var msg = CommerceErrorHandler.messageFor(err);
      final gap = CommerceErrorHandler.holdGapOf(err);
      if (gap.isNotEmpty) msg = '$msg · $gap';
      if (kind == CommerceErrorKind.budgetBlock ||
          kind == CommerceErrorKind.walletInsufficient) {
        _goto(0);
      }
      setState(() => _err = msg);
    }
  }

  /// همگام‌سازی مرحله‌ها با سرور: حذفِ معکوس، ساختِ ترتیب‌دار، ویرایشِ ساکن.
  ///
  /// جابه‌جایی ترتیب با حذف+ساخت انجام می‌شود، چون بک‌اند روی
  /// (کمپین، ترتیب) یکتا دارد و حذفِ مرحلهٔ دارای پیشرفت را رد می‌کند.
  Future<void> _syncStages(int campaignId) async {
    final existing = _engineIndex == 3
        ? await _service.listStages(campaignId)
        : const <ChallengeStageModel>[];
    final draftIds = {
      for (final d in _stages)
        if (d.id != 0) d.id,
    };
    for (final s in existing) {
      if (!draftIds.contains(s.id)) {
        await _service.deleteStage(campaignId, s.id);
      }
    }
    final keptByOrder = {
      for (final s in existing)
        if (draftIds.contains(s.id)) s.id: s.order,
    };
    for (var i = 0; i < _stages.length; i++) {
      final d = _stages[i];
      final order = i + 1;
      final stable = d.id != 0 && keptByOrder[d.id] == order;
      final body = d.toPayload(order);
      if (stable) {
        await _service.updateStage(campaignId, d.id, body);
      } else if (d.id != 0) {
        await _service.deleteStage(campaignId, d.id);
      }
      if (!stable) {
        await _service.createStage(campaignId, body);
      }
    }
  }

  Future<void> _uploadBanner(int campaignId) async {
    final pick = _banner;
    if (pick == null) return;
    await _service.uploadBanner(
      campaignId,
      bytes: pick.bytes,
      filename: pick.filename,
    );
  }

  String get _stepSummary {
    final type = _typeLabels[_typeIndex.clamp(0, _typeLabels.length - 1)];
    final engine = _engineLabels[_engineIndex.clamp(0, _engineLabels.length - 1)];
    final title = _title.text.trim().isEmpty ? 'بدون عنوان' : _title.text.trim();
    return '$title · $type · $engine';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminWizardSteps(
          labels: _stepLabels,
          current: _step,
          onTap: (i) {
            if (i < _step) _goto(i);
          },
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AdminTokens.headerBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminTokens.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AdminTokens.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _stepSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    AdminText.caption,
                    FontWeight.w600,
                    AdminTokens.muted,
                  ),
                ),
              ),
              Text(
                'گام ${NumberHelper.toPersian(_step + 1)} از ${NumberHelper.toPersian(_stepLabels.length)}',
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w700,
                  AdminTokens.blue,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            child: switch (_step) {
              0 => _stepSpecs(),
              1 => _stepMechanism(),
              2 => _stepShowcase(),
              _ => _stepAppearance(),
            },
          ),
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
    );
  }

  // ------------------------------------------------------------
  // گام ۱ — مشخصات
  // ------------------------------------------------------------
  Widget _stepSpecs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: _code,
          label: 'کد کمپین',
          icon: Icons.vpn_key_outlined,
          required: true,
          ltr: true,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _title,
          label: 'عنوان',
          icon: Icons.text_fields_rounded,
          required: true,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _desc,
          label: 'توضیح (اختیاری)',
          icon: Icons.notes_rounded,
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        _drop(
          'نوع',
          Icons.layers_outlined,
          _typeIndex,
          _typeLabels,
          (i) => setState(() => _typeIndex = i),
        ),
        const SizedBox(height: 10),
        _row(
          _dateTile(
            context,
            'شروع',
            Icons.calendar_month_outlined,
            _start,
            (d) => setState(() => _start = d),
          ),
          _dateTile(
            context,
            'پایان',
            Icons.event_outlined,
            _end,
            (d) => setState(() => _end = d),
          ),
        ),
        const SizedBox(height: 10),
        _row(
          KitTextField(
            controller: _budget,
            label: 'سقف بودجه',
            icon: Icons.account_balance_wallet_outlined,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          KitTextField(
            controller: _perCustomer,
            label: 'سقف هر مشتری',
            icon: Icons.person_outline_rounded,
            keyboardType: TextInputType.number,
          ),
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _usageLimit,
          label: 'سقف استفاده',
          icon: Icons.inventory_2_outlined,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        FundingOwnerField(
          initial: _owner,
          onChanged: (pick, available) => setState(() {
            _owner = pick;
            _ownerAvailable = available;
          }),
        ),
        const SizedBox(height: 10),
        CampaignBudgetCard(
          budget: widget.existing?.budget ?? BudgetBlockModel.empty,
          planned: int.tryParse(_budget.text.trim()) ?? 0,
          ownerLabelOverride: _owner?.label,
          availableOverride: _ownerAvailable,
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // گام ۲ — مکانیزم پاداش
  // ------------------------------------------------------------
  Widget _stepMechanism() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _drop(
          'مکانیزم پاداش',
          Icons.autorenew_rounded,
          _engineIndex,
          _engineLabels,
          (i) => setState(() => _engineIndex = i),
        ),
        if (_engineIndex == 1) _ladderEditor(),
        if (_engineIndex == 2) _perUnitEditor(),
        if (_engineIndex == 3) _challengeEditor(),
      ],
    );
  }

  // ------------------------------------------------------------
  // گام ۳ — ویترین
  // ------------------------------------------------------------
  Widget _stepShowcase() {
    return CampaignShowcaseEditor(
      key: _showcaseKey,
      showInList: _showInList,
      isFeatured: _isFeatured,
      showcaseOrder: _showcaseOrder,
      rules: widget.duplicate ? const [] : (widget.existing?.rules ?? const []),
      onChanged:
          ({
            required bool showInList,
            required bool isFeatured,
            required int showcaseOrder,
          }) {
            _showInList = showInList;
            _isFeatured = isFeatured;
            _showcaseOrder = showcaseOrder;
          },
    );
  }

  // ------------------------------------------------------------
  // گام ۴ — ظاهر و بنر
  // ------------------------------------------------------------
  Widget _stepAppearance() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampaignAppearanceEditor(
          key: _appearanceKey,
          initial: _display,
          onChanged: (v) => _display = v,
        ),
        const SizedBox(height: 16),
        BannerPickerField(
          currentUrl: widget.duplicate ? null : widget.existing?.bannerImage,
          initialPick: _banner,
          onPicked: (p) => _banner = p,
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // چالش مأموریتی
  // ------------------------------------------------------------
  /// پیش‌نویس‌های معتبر با ترتیب بازشمارش‌شده؛ فهرست خالی یعنی نامعتبر.
  List<Map<String, dynamic>> _stagesPayload() {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < _stages.length; i++) {
      if (_stages[i].validate() != null) return const [];
      out.add(_stages[i].toPayload(i + 1));
    }
    return out;
  }

  Widget _challengeEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Text(
          'مرحله‌ها به ترتیب باز می‌شوند و پیشرفتشان از داده‌های واقعی '
          'محاسبه می‌شود؛ با استرداد سفارش، همان مرحله دوباره باز می‌شود.',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            height: 1.7,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < _stages.length; i++) ...[
          _stageCard(i),
          const SizedBox(height: 10),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: KitSecondaryButton(
            label: 'افزودن مرحله',
            icon: Icons.add_rounded,
            onPressed: () => setState(
              () => _stages.add(
                _StageDraft(
                  title: TextEditingController(),
                  description: TextEditingController(),
                  target: TextEditingController(text: '1'),
                  value: TextEditingController(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stageCard(int i) {
    final d = _stages[i];
    final missionKeys = _missionLabels.keys.toList();
    final missionIndex = missionKeys.indexOf(d.mission);
    final rewardIndex = _grantKinds.indexOf(d.rewardKind);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.cardRadius),
        border: Border.all(color: DialogKit.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'مرحله ${faDigits(i + 1)}',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.fieldLabelSize,
                    fontWeight: FontWeight.w800,
                    color: DialogKit.labelDark,
                    height: 1.4,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'حذف مرحله',
                onPressed: () => setState(() {
                  d.dispose();
                  _stages.removeAt(i);
                }),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ],
          ),
          KitTextField(
            controller: d.title,
            label: 'عنوان مرحله',
            icon: Icons.text_fields_rounded,
            required: true,
          ),
          const SizedBox(height: 10),
          KitTextField(
            controller: d.description,
            label: 'توضیح (اختیاری)',
            icon: Icons.notes_rounded,
          ),
          const SizedBox(height: 10),
          _row(
            _drop(
              'تکلیف',
              Icons.checklist_rounded,
              missionIndex < 0 ? 0 : missionIndex,
              _missionLabels.values.toList(),
              (k) {
                d.mission = missionKeys[k];
                setState(() {});
              },
            ),
            _drop(
              'جایزهٔ مرحله',
              Icons.card_giftcard_rounded,
              rewardIndex < 0 ? 0 : rewardIndex,
              _grantKindLabels,
              (k) {
                d.rewardKind = _grantKinds[k];
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 10),
          _row(
            d.singleShot
                ? const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Text(
                      'این تکلیف تک‌بار است؛ هدف همیشه ۱.',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: DialogKit.labelMuted,
                      ),
                    ),
                  )
                : KitTextField(
                    controller: d.target,
                    label: 'هدف',
                    icon: Icons.flag_outlined,
                    keyboardType: TextInputType.number,
                  ),
            d.chanceReward
                ? const SizedBox.shrink()
                : KitTextField(
                    controller: d.value,
                    label: d.rewardKind == 'DISCOUNT_COUPON'
                        ? 'درصد تخفیف'
                        : 'مبلغ (تومان)',
                    icon: Icons.tag_rounded,
                    keyboardType: TextInputType.number,
                  ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // موتور پاداش
  // ------------------------------------------------------------
  Map<String, dynamic>? _enginePayload() {
    if (_engineIndex == 0 || _engineIndex == 3) {
      // چالش مأموریتی موتور خرید را کنار می‌گذارد؛ مرحله‌ها جدا ذخیره می‌شوند
      if (_engineIndex == 3 && _stagesPayload().isEmpty) return null;
      return {};
    }
    if (_engineIndex == 1) {
      if (_tiers.isEmpty) return null;
      final tiers = <Map<String, dynamic>>[];
      for (final t in _tiers) {
        final threshold = int.tryParse(t.threshold.text.trim()) ?? 0;
        if (threshold <= 0) return null;
        final kind = _grantKinds[t.kindIndex];
        final grant = <String, dynamic>{'kind': kind};
        if (kind != 'WHEEL_CHANCE') {
          final value = int.tryParse(t.value.text.trim()) ?? 0;
          if (value <= 0) return null;
          grant['value'] = value;
        }
        tiers.add({
          'threshold': threshold,
          'grants': [grant],
        });
      }
      tiers.sort(
        (a, b) => (a['threshold'] as int).compareTo(b['threshold'] as int),
      );
      return {'mode': 'LADDER', 'tiers': tiers};
    }
    final amount = int.tryParse(_unitAmount.text.trim()) ?? 0;
    if (amount <= 0) return null;
    final kind = _grantKinds[_unitKindIndex];
    final grant = <String, dynamic>{'kind': kind};
    if (kind != 'WHEEL_CHANCE') {
      final value = int.tryParse(_unitValue.text.trim()) ?? 0;
      if (value <= 0) return null;
      grant['value'] = value;
    }
    return {
      'mode': 'PER_UNIT',
      'amount': amount,
      'max_grants': int.tryParse(_unitMax.text.trim()),
      'grants': [grant],
    };
  }

  Widget _ladderEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < _tiers.length; i++) ...[
          const SizedBox(height: 8),
          _tierRow(i),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: KitSecondaryButton(
            label: 'افزودن پله',
            icon: Icons.add_rounded,
            onPressed: () => setState(
              () => _tiers.add(
                _TierDraft(
                  threshold: TextEditingController(),
                  kindIndex: 0,
                  value: TextEditingController(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tierRow(int i) {
    final t = _tiers[i];
    return MFormRow(
      gap: 8,
      crossAxisAlignment: CrossAxisAlignment.end,
      trailing: IconButton(
        tooltip: 'حذف پله',
        onPressed: () => setState(() {
          t.dispose();
          _tiers.removeAt(i);
        }),
        icon: const Icon(Icons.delete_outline_rounded, size: 20),
      ),
      children: [
        KitTextField(
          controller: t.threshold,
          label: 'آستانه خرید (تومان)',
          icon: Icons.stairs_outlined,
          keyboardType: TextInputType.number,
        ),
        _drop(
          'جایزه',
          Icons.card_giftcard_rounded,
          t.kindIndex,
          _grantKindLabels,
          (k) => setState(() => t.kindIndex = k),
        ),
        if (_grantKinds[t.kindIndex] != 'WHEEL_CHANCE')
          KitTextField(
            controller: t.value,
            label: _grantKinds[t.kindIndex] == 'DISCOUNT_COUPON'
                ? 'درصد/مبلغ'
                : 'مبلغ (تومان)',
            icon: Icons.tag_rounded,
            keyboardType: TextInputType.number,
          ),
      ],
    );
  }

  Widget _perUnitEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        MFormRow(
          gap: 8,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            KitTextField(
              controller: _unitAmount,
              label: 'هر N تومان خرید',
              icon: Icons.sell_outlined,
              keyboardType: TextInputType.number,
            ),
            _drop(
              'جایزه هر واحد',
              Icons.card_giftcard_rounded,
              _unitKindIndex,
              _grantKindLabels,
              (k) => setState(() => _unitKindIndex = k),
            ),
            if (_grantKinds[_unitKindIndex] != 'WHEEL_CHANCE')
              KitTextField(
                controller: _unitValue,
                label: _grantKinds[_unitKindIndex] == 'DISCOUNT_COUPON'
                    ? 'درصد/مبلغ'
                    : 'مبلغ (تومان)',
                icon: Icons.tag_rounded,
                keyboardType: TextInputType.number,
              ),
            KitTextField(
              controller: _unitMax,
              label: 'سقف جوایز (اختیاری)',
              icon: Icons.filter_alt_outlined,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ],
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

  Widget _drop(
    String label,
    IconData icon,
    int idx,
    List<String> opts,
    ValueChanged<int> onSel,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label),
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
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: idx,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    items: [
                      for (var i = 0; i < opts.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            opts[i],
                            style: const TextStyle(fontFamily: DialogKit.font),
                          ),
                        ),
                    ],
                    onChanged: (v) => onSel(v ?? 0),
                  ),
                ),
              ),
            ],
          ),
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

/// پیش‌نویس یک پلهٔ موتور پاداش در فرم.
class _TierDraft {
  _TierDraft({
    required this.threshold,
    required this.kindIndex,
    required this.value,
  });

  final TextEditingController threshold;
  int kindIndex;
  final TextEditingController value;

  void dispose() {
    threshold.dispose();
    value.dispose();
  }
}

/// تکلیف‌های تک‌بار — هدفشان همیشه ۱ است (آینهٔ `ChallengeStage.SINGLE_SHOT_MISSIONS`).
const Set<String> kSingleShotMissions = {'PROFILE_COMPLETE', 'FIRST_PURCHASE'};

/// پیش‌نویس یک مرحلهٔ چالش در فرم.
class _StageDraft {
  _StageDraft({
    this.id = 0,
    required this.title,
    required this.description,
    required this.target,
    required this.value,
    this.mission = 'ANY_PURCHASE',
    this.rewardKind = 'WHEEL_CHANCE',
  });

  /// شناسهٔ سرور؛ ۰ یعنی مرحلهٔ تازه و هنوز ثبت‌نشده.
  final int id;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController target;
  final TextEditingController value;
  String mission;
  String rewardKind;

  bool get singleShot => kSingleShotMissions.contains(mission);

  bool get chanceReward => rewardKind == 'WHEEL_CHANCE';

  /// پیام خطا یا null وقتی پیش‌نویس قابل ثبت است.
  String? validate() {
    if (title.text.trim().isEmpty) return 'عنوان مرحله را بنویسید.';
    if (!singleShot && (int.tryParse(target.text.trim()) ?? 0) <= 0) {
      return 'هدف مرحله باید بزرگ‌تر از صفر باشد.';
    }
    if (!chanceReward && (int.tryParse(value.text.trim()) ?? 0) <= 0) {
      return 'ارزش جایزه باید بزرگ‌تر از صفر باشد.';
    }
    return null;
  }

  Map<String, dynamic> toPayload(int order) => ChallengeStageModel(
    id: id,
    order: order,
    title: title.text.trim(),
    description: description.text.trim(),
    missionType: mission,
    targetValue: singleShot ? 1 : int.parse(target.text.trim()),
    rewardKind: rewardKind,
    rewardValue: chanceReward ? null : int.parse(value.text.trim()),
  ).toPayload();

  void dispose() {
    title.dispose();
    description.dispose();
    target.dispose();
    value.dispose();
  }
}

/// لیست جوایز اهداشده موتور کمپین + پس‌گرفتن دستی.
Future<void> showCampaignGrantsDialog(
  BuildContext context, {
  required int campaignId,
  required String title,
}) {
  return showAdminDialog<void>(
    context,
    title: 'جوایز کمپین',
    subtitle: title,
    icon: Icons.card_giftcard_rounded,
    width: 760,
    height: 620,
    body: _CampaignGrantsList(campaignId: campaignId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _CampaignGrantsList extends StatefulWidget {
  const _CampaignGrantsList({required this.campaignId});

  final int campaignId;

  @override
  State<_CampaignGrantsList> createState() => _CampaignGrantsListState();
}

class _CampaignGrantsListState extends State<_CampaignGrantsList> {
  final _service = CampaignsAdminService();
  List<CampaignGrantModel> _grants = const [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final page = await _service.listGrants(widget.campaignId);
      if (!mounted) return;
      setState(() {
        _grants = page.results;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _clawback(CampaignGrantModel g) async {
    try {
      await _service.clawbackGrant(g.id);
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  static String _kindLabel(String kind) => switch (kind) {
    'WHEEL_CHANCE' => 'شانس گردونه',
    'DISCOUNT_COUPON' => 'کد تخفیف',
    'WALLET_CREDIT' => 'اعتبار کیف پول',
    _ => kind,
  };

  static String _statusLabel(String s) => switch (s) {
    'GRANTED' => 'اعطاشده',
    'USED' => 'مصرف‌شده',
    'CLAWED_BACK' => 'پس‌گرفته‌شده',
    'CLAWBACK_FAILED' => 'پس‌گرفتن ناموفق',
    _ => s,
  };

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_grants.isEmpty && _error.isEmpty) {
      return const Center(
        child: Text(
          'هنوز جایزه‌ای توسط موتور کمپین اهدا نشده است.',
          style: TextStyle(fontFamily: DialogKit.font, fontSize: 13.5),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: _grants.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final g = _grants[i];
              final actionable = !g.clawedBack;
              return ListTile(
                dense: true,
                leading: const Icon(Icons.redeem_outlined),
                title: Text(
                  '${_kindLabel(g.kind)} — مرحله ${g.sequence}'
                  '${g.rewardValue != null ? ' (${g.rewardValue})' : ''}',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  '${g.customerName} · ${_statusLabel(g.status)}'
                  '${g.clawbackNote.isNotEmpty ? ' · ${g.clawbackNote}' : ''}',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                  ),
                ),
                trailing: actionable
                    ? KitSecondaryButton(
                        label: g.clawbackFailed ? 'تلاش پس‌گرفتن' : 'پس‌گرفتن',
                        width: 110,
                        height: 40,
                        onPressed: () => _clawback(g),
                      )
                    : const Icon(Icons.block_rounded, size: 18),
              );
            },
          ),
        ),
      ],
    );
  }
}
