// lib/app/pages/customer/plans/plans_admin_dialogs.dart
// دیالوگ‌های Plans روی Shell مشترک (KitModal) — بدون صفحهٔ جدید. (§57/#58)
// DIALOG: Plan Details Drawer  → SHARED SHELL: KitModal (admin_dialog_shell)
// DIALOG: Plan Clone (نسخهٔ جدید) → SHARED SHELL: KitModal (admin_dialog_shell)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
// نام این کلاس با نسخهٔ ویجت‌لایر یکی است؛ فقط durationText از اینجا می‌آید.
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart'
    as handler;
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

/// مشاهدهٔ جزئیات پلن — Modal بزرگ روی Shell مشترک (§57/#58).
/// آمار مشترکین فقط در endpoint جزئیات ادمین است، پس بدنه خودش می‌خواند؛
/// هیچ مقداری در UI ساخته نمی‌شود — هر جا سرور چیزی ندارد «—» نمایش داده
/// می‌شود.
Future<void> showPlanDetailsDialog(
  BuildContext context, {
  required int planId,
  required String title,
  String code = '',
}) {
  return showAdminDialog<void>(
    context,
    title: title,
    subtitle: code.isEmpty ? null : 'کد: $code',
    icon: Icons.workspace_premium_outlined,
    width: 1180,
    height: 820,
    body: _PlanDetailsBody(planId: planId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

// ------------------------------------------------------------
// واژگان فارسیِ کدهای سرور
// ------------------------------------------------------------

const Map<String, String> _itemTypeFa = {
  'MODULE': 'ماژول',
  'FEATURE': 'قابلیت',
  'COURSE': 'دوره',
  'TEST': 'آزمون',
};

const Map<String, String> _resetTypeFa = {
  'NONE': 'بدون بازنشانی',
  'DAILY': 'روزانه',
  'WEEKLY': 'هفتگی',
  'MONTHLY': 'ماهانه',
  'SUBSCRIPTION_PERIOD': 'دورهٔ اشتراک',
};

const Map<String, String> _audienceFa = {
  'CUSTOMER': 'متقاضی',
  'USER': 'کاربر',
  'CENTER': 'مرکز',
  'REGION': 'موسسه',
};

const Map<String, String> _durationUnitFa = {
  'DAY': 'روزه',
  'MONTH': 'ماهه',
  'YEAR': 'ساله',
};

const Map<String, String> _compatRuleFa = {
  'allowed_base_plans': 'پلن‌های پایهٔ مجاز',
  'audience_type': 'مخاطب مجاز',
};

/// عرض ستون‌های جدول آیتم‌ها (جمع = ۱۲۰۰)؛ در باکسِ عرض‌ثابت و با
/// اسکرول افقی رندر می‌شود تا هیچ صفحه‌ای overflow نگیرد.
const List<double> _itemColWidth = [50, 260, 130, 130, 140, 150, 110, 130];
const List<String> _itemColTitle = [
  '#',
  'آیتم پلن',
  'نوع',
  'مقدار',
  'بازنشانی سهمیه',
  'فاصلهٔ مصرف',
  'منتقل‌شونده',
  'وضعیت',
];

class _PlanDetailsBody extends StatefulWidget {
  const _PlanDetailsBody({required this.planId});

  final int planId;

  @override
  State<_PlanDetailsBody> createState() => _PlanDetailsBodyState();
}

class _PlanDetailsBodyState extends State<_PlanDetailsBody> {
  final SubscriptionAdminService _service = SubscriptionAdminService();

  PlanModel? _plan;
  bool _loading = true;
  String _error = '';

  /// نام فارسیِ قابلیت/ماژول از کاتالوگ سرور؛ نبودش یعنی کلید خام.
  Map<String, String> _featureLabels = const {};
  Map<String, String> _moduleLabels = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _plan == null;
      _error = '';
    });
    try {
      // دامنهٔ نشست — endpoint ادمین بی‌center_id/region_id پاسخ نمی‌دهد.
      final center = Provider.of<CenterProvider?>(context, listen: false);
      final p = await _service.planDetail(
        widget.planId,
        centerId: center?.centerId,
        regionId: center?.regionId,
      );
      if (!mounted) return;
      setState(() {
        _plan = p;
        _loading = false;
      });
      await _loadLabels(center?.centerId, center?.regionId);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'دریافت پلن ممکن نشد.';
        _loading = false;
      });
    }
  }

  /// کاتالوگ اختیاری است: فقط نام‌های فارسی را اضافه می‌کند و خطاش صفحه را
  /// خالی نمی‌کند.
  Future<void> _loadLabels(int? centerId, int? regionId) async {
    try {
      final catalog = await _service.planCatalog(
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      setState(() {
        _featureLabels = {
          for (final f in _catalogRows(
            catalog['features'],
          ).map(FeatureModel.fromJson))
            if (f.fullKey.isNotEmpty && f.title.isNotEmpty) f.fullKey: f.title,
        };
        _moduleLabels = {
          for (final m in _catalogRows(catalog['modules']))
            if ('${m['code_name'] ?? ''}'.isNotEmpty &&
                '${m['name'] ?? ''}'.isNotEmpty)
              '${m['code_name']}': '${m['name']}',
        };
      });
    } catch (_) {
      // بی‌کاتالوگ هم همهٔ دادهٔ پلن از خودش خوانده شده است.
    }
  }

  static List<Map<String, dynamic>> _catalogRows(Object? value) => value is List
      ? value.whereType<Map<String, dynamic>>().toList()
      : const [];

  String _yesNo(bool v) => v ? 'بله' : 'خیر';

  String _itemName(PlanItemModel i) => switch (i.itemType) {
    'FEATURE' =>
      _featureLabels[i.featureKey] ??
          (i.featureKey.isEmpty ? '—' : i.featureKey),
    'MODULE' =>
      _moduleLabels[i.moduleCode] ??
          (i.moduleCode.isEmpty ? '—' : i.moduleCode),
    'COURSE' => 'دورهٔ آموزشی #${DialogKit.fa(i.resourceId ?? 0)}',
    'TEST' => 'آزمون #${DialogKit.fa(i.resourceId ?? 0)}',
    _ => '—',
  };

  String _itemValue(PlanItemModel i) {
    if (i.itemType != 'FEATURE') return 'دسترسی';
    if (i.isUnlimited) return '∞ نامحدود';
    if (i.valueNumber != null) return CommerceFormat.qty(i.valueNumber);
    if (i.valueBoolean != null) return _yesNo(i.valueBoolean!);
    if (i.valueText != null && i.valueText!.isNotEmpty) return i.valueText!;
    return '—';
  }

  String _interval(PlanItemModel i) =>
      i.itemType == 'FEATURE' && i.minIntervalDays > 0
      ? 'هر ${handler.CommerceErrorHandler.durationText(Duration(days: i.minIntervalDays))} یک بار'
      : '—';

  String _durationFa(PlanModel p) => p.durationUnit == 'UNLIMITED'
      ? 'نامحدود'
      : '${DialogKit.fa(p.durationValue)} ${_durationUnitFa[p.durationUnit] ?? 'ماه'}';

  String _audience(PlanModel p) =>
      _audienceFa[p.audienceType] ?? p.audienceType;

  List<String> get _moduleNames {
    final p = _plan;
    if (p == null) return const [];
    return [
      for (final i in p.items)
        if (i.itemType == 'MODULE') _itemName(i),
    ];
  }

  List<String> get _contentNames {
    final p = _plan;
    if (p == null) return const [];
    return [
      for (final i in p.items)
        if (i.itemType == 'COURSE' || i.itemType == 'TEST') _itemName(i),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = _plan;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      child: p == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(6),
              physics: const ClampingScrollPhysics(),
              children: [
                if (p.isSold) ...[
                  const KitNotice(
                    title: 'پلن فروخته‌شده',
                    message:
                        'ساختار تجاری این پلن قابل ویرایش نیست؛ '
                        'برای تغییر، نسخهٔ جدید بسازید.',
                  ),
                  const SizedBox(height: 14),
                ],
                _summaryCards(p),
                const SizedBox(height: 16),
                _itemTable(p),
                const SizedBox(height: 16),
                _sectionPair(_basicsCard(context, p), _rulesCard(context, p)),
                const SizedBox(height: 16),
                _sectionPair(
                  _modulesCard(context, p),
                  _contentCard(context, p),
                ),
                const SizedBox(height: 16),
                _subscribersCard(context, p),
              ],
            ),
    );
  }

  /// دو کارت کنار هم روی دسکتاپ و زیر هم در عرض کم.
  Widget _sectionPair(Widget a, Widget b) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 16),
              Expanded(child: b),
            ],
          );
        }
        return Column(children: [a, const SizedBox(height: 16), b]);
      },
    );
  }

  Widget _summaryCards(PlanModel p) {
    final palette = context.palette;
    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: p.isActive ? 'فعال' : 'غیرفعال',
        icon: p.isActive
            ? Icons.check_circle_outline_rounded
            : Icons.pause_circle_outline_rounded,
        tint: p.isActive
            ? palette.successContainer
            : palette.surfaceContainerHigh,
        iconBg: (p.isActive ? palette.success : palette.onSurfaceVariant)
            .withValues(alpha: 0.16),
        iconColor: p.isActive ? palette.success : palette.onSurfaceVariant,
        dot: p.isActive ? palette.success : palette.onSurfaceVariant,
      ),
      KitSummaryItem(
        label: 'مشترکین فعال',
        value: CommerceFormat.qty(p.activeSubscribers),
        icon: Icons.groups_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'مخاطب',
        value: _audience(p),
        icon: Icons.track_changes_outlined,
        tint: palette.primaryContainer,
        iconBg: palette.primary500.withValues(alpha: 0.14),
        iconColor: palette.primary500,
      ),
      KitSummaryItem(
        label: 'مدت اعتبار',
        value: _durationFa(p),
        icon: Icons.calendar_today_outlined,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
      ),
      KitSummaryItem(
        label: 'قیمت',
        value: p.price == 0 ? 'رایگان' : CommerceFormat.money(p.price),
        icon: Icons.account_balance_wallet_outlined,
        tint: palette.orangeContainer,
        iconBg: palette.orange.withValues(alpha: 0.16),
        iconColor: palette.orange,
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

  // ------------------------------------------------------------
  // جدول آیتم‌های پلن — عرض ثابت + اسکرول افقی
  // ------------------------------------------------------------

  Widget _itemTable(PlanModel p) {
    final palette = context.palette;
    final double tableWidth = _itemColWidth.fold<double>(0, (a, b) => a + b);

    Widget cell(int i, Widget child, {bool center = false}) {
      return SizedBox(
        width: _itemColWidth[i],
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Align(
            alignment: center
                ? Alignment.center
                : AlignmentDirectional.centerStart,
            child: child,
          ),
        ),
      );
    }

    Widget text(
      String v, {
      Color? color,
      FontWeight weight = FontWeight.w500,
    }) => Text(
      v,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.start,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 12.5,
        fontWeight: weight,
        color: color ?? palette.onSurface,
      ),
    );

    return KitSectionCard(
      icon: Icons.tune_rounded,
      title: 'قابلیت‌ها و دسترسی‌های پلن',
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'سهمیهٔ هر آیتم همان چیزی است که سرور برای این پلن ثبت کرده است.',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (p.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: text(
                'این پلن هنوز آیتمی ندارد',
                color: palette.onSurfaceVariant,
              ),
            )
          else
            KitCard(
              clip: true,
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      Container(
                        height: 44,
                        color: palette.tableHeaderBackground,
                        child: Row(
                          children: [
                            for (int i = 0; i < _itemColTitle.length; i++)
                              cell(
                                i,
                                text(
                                  _itemColTitle[i],
                                  weight: FontWeight.w700,
                                  color: palette.onSurfaceVariant,
                                ),
                                center: i == 0,
                              ),
                          ],
                        ),
                      ),
                      for (int r = 0; r < p.items.length; r++)
                        _itemRow(p.items[r], r, cell, text),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _itemRow(
    PlanItemModel i,
    int index,
    Widget Function(int, Widget, {bool center}) cell,
    Widget Function(String, {Color? color, FontWeight weight}) text,
  ) {
    return Container(
      decoration: BoxDecoration(
        border: index == 0
            ? null
            : Border(
                top: BorderSide(
                  color: context.palette.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
      ),
      child: Row(
        children: [
          cell(0, text(DialogKit.fa(index + 1)), center: true),
          cell(1, text(_itemName(i), weight: FontWeight.w600)),
          cell(
            2,
            text(
              _itemTypeFa[i.itemType] ?? '—',
              color: context.palette.onSurfaceVariant,
            ),
          ),
          cell(3, text(_itemValue(i), weight: FontWeight.w600)),
          cell(
            4,
            text(
              i.itemType == 'FEATURE'
                  ? (_resetTypeFa[i.resetType] ?? '—')
                  : '—',
              color: context.palette.onSurfaceVariant,
            ),
          ),
          cell(5, text(_interval(i), color: context.palette.onSurfaceVariant)),
          cell(6, text(i.itemType == 'FEATURE' ? _yesNo(i.carryOver) : '—')),
          cell(
            7,
            CommerceStatusBadge(status: i.isActive ? 'ACTIVE' : 'INACTIVE'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // کارت‌های اطلاعات
  // ------------------------------------------------------------

  Widget _basicsCard(BuildContext context, PlanModel p) {
    return KitSectionCard(
      icon: Icons.info_outline_rounded,
      title: 'اطلاعات پایه',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'نوع پلن',
            value: KitValueText(p.isAddon ? 'افزودنی' : 'اشتراک'),
          ),
          KitDetailRow(label: 'مخاطب', value: KitValueText(_audience(p))),
          KitDetailRow(label: 'دامنه', value: KitValueText(p.domainLabel)),
          KitDetailRow(
            label: 'قیمت',
            value: KitValueText(
              p.price == 0 ? 'رایگان' : CommerceFormat.money(p.price),
              ltr: false,
            ),
          ),
          KitDetailRow(
            label: 'قیمت اصلی',
            value: KitValueText(
              p.originalPrice == 0 || p.originalPrice == p.price
                  ? '—'
                  : CommerceFormat.money(p.originalPrice),
            ),
          ),
          KitDetailRow(
            label: 'توضیحات',
            value: KitValueText(
              p.description.trim().isEmpty ? '—' : p.description.trim(),
              maxLines: 4,
            ),
          ),
          KitDetailRow(
            label: 'نمایش در فروشگاه',
            value: KitValueText(p.isPublic ? 'عمومی' : 'خصوصی'),
          ),
          KitDetailRow(
            label: 'پیشنهاد ویژه',
            value: KitValueText(_yesNo(p.isFeatured)),
            last: true,
          ),
        ],
      ),
    );
  }

  Widget _rulesCard(BuildContext context, PlanModel p) {
    return KitSectionCard(
      icon: Icons.description_outlined,
      title: 'قوانین پلن',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'قابل تمدید',
            value: KitValueText(_yesNo(p.renewable)),
          ),
          KitDetailRow(
            label: 'تمدید خودکار',
            value: KitValueText(
              p.renewable && p.autoRenewAllowed ? 'مجاز' : 'ممنوع',
            ),
          ),
          KitDetailRow(
            label: 'اجازهٔ ارتقاء',
            value: KitValueText(
              p.upgradeAllowed
                  ? 'رتبهٔ ${DialogKit.fa(p.upgradeRank)}'
                  : 'بدون ارتقاء',
            ),
          ),
          KitDetailRow(
            label: 'سقف خرید',
            value: KitValueText(
              p.purchaseLimit == null
                  ? '∞ نامحدود'
                  : CommerceFormat.qty(p.purchaseLimit),
            ),
          ),
          KitDetailRow(
            label: 'دوره آزمایشی',
            value: KitValueText(
              p.trialDays == 0 ? '—' : '${DialogKit.fa(p.trialDays)} روز',
            ),
          ),
          KitDetailRow(
            label: 'مهلت پس از انقضا',
            value: KitValueText(
              p.graceDays == 0 ? '—' : '${DialogKit.fa(p.graceDays)} روز',
            ),
          ),
          for (final e in p.compatibilityRules.entries)
            KitDetailRow(
              label: _compatRuleFa[e.key] ?? e.key,
              value: KitValueText(_ruleValue(e.key, e.value)),
            ),
          KitDetailRow(
            label: 'وضعیت',
            value: CommerceStatusBadge(
              status: p.isActive ? 'ACTIVE' : 'INACTIVE',
            ),
            last: true,
          ),
        ],
      ),
    );
  }

  /// مقدار یک قاعدهٔ سازگاری؛ فهرست‌ها با «،» و کد مخاطب با نام فارسی‌اش.
  String _ruleValue(String key, Object? value) {
    if (value is List) {
      if (value.isEmpty) return '—';
      return value.map((e) => '$e').join('، ');
    }
    if (value == null) return '—';
    final txt = '$value';
    return key == 'audience_type' ? (_audienceFa[txt] ?? txt) : txt;
  }

  Widget _modulesCard(BuildContext context, PlanModel p) {
    final palette = context.palette;
    final names = _moduleNames;
    return KitSectionCard(
      icon: Icons.view_in_ar_outlined,
      title: 'ماژول‌های فعال',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitDetailRow(
              label: 'تعداد ماژول',
              value: KitValueText(CommerceFormat.qty(p.moduleCount)),
              divider: names.isNotEmpty,
              last: names.isEmpty,
            ),
            for (final n in names)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.dashboard_outlined,
                      size: 17,
                      color: palette.primary500,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contentCard(BuildContext context, PlanModel p) {
    final names = _contentNames;
    return KitSectionCard(
      icon: Icons.folder_outlined,
      title: 'محتوای متصل',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitDetailRow(
              label: 'دوره‌ها',
              value: KitValueText(
                CommerceFormat.qty(p.contentCount - _testItemCount(p)),
              ),
              divider: names.isNotEmpty,
              last: names.isEmpty,
            ),
            if (_testItemCount(p) > 0)
              KitDetailRow(
                label: 'آزمون‌ها',
                value: KitValueText(CommerceFormat.qty(_testItemCount(p))),
                divider: names.isNotEmpty,
                last: names.isEmpty,
              ),
            for (final n in names)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      n.startsWith('آزمون')
                          ? Icons.quiz_outlined
                          : Icons.school_outlined,
                      size: 17,
                      color: context.palette.primary500,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  int _testItemCount(PlanModel p) =>
      p.items.where((i) => i.itemType == 'TEST').length;

  Widget _subscribersCard(BuildContext context, PlanModel p) {
    final palette = context.palette;
    final rows = p.recentSubscribers;
    return KitSectionCard(
      icon: Icons.groups_outlined,
      title: 'مشترکین اخیر',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitDetailRow(
              label: 'کل مشترکین',
              value: KitValueText(CommerceFormat.qty(p.totalSubscribers)),
              divider: rows.isNotEmpty,
              last: rows.isEmpty,
            ),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'هنوز اشتراکی از این پلن ساخته نشده است',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final r in rows) _subscriberRow(r),
          ],
        ),
      ),
    );
  }

  Widget _subscriberRow(Map<String, dynamic> r) {
    final palette = context.palette;
    final name = '${r['owner_name'] ?? ''}'.trim();
    final created = DateTime.tryParse('${r['created_at'] ?? ''}');
    final status = '${r['status'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          KitLeadingIcon(
            icon: Icons.person_outline_rounded,
            size: 34,
            iconSize: 17,
            radius: 999,
            filled: false,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? '—' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  CommerceFormat.dateTime(created),
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (status.isEmpty)
            Text(
              '—',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: palette.onSurfaceVariant,
              ),
            )
          else
            CommerceStatusBadge(status: status),
        ],
      ),
    );
  }
}

/// ساخت نسخهٔ جدید از پلن (Clone). بازگشت true = ساخته شد.
Future<bool?> showPlanCloneDialog(BuildContext context, PlanModel source) {
  final formKey = GlobalKey<_CloneBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ساخت نسخهٔ جدید',
    subtitle: 'از «${source.title}»',
    icon: Icons.copy_all_outlined,
    width: 620,
    height: 640,
    body: _CloneBody(key: formKey, busy: busy, source: source),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ساخت نسخه جدید',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CloneBody extends StatefulWidget {
  const _CloneBody({super.key, required this.busy, required this.source});

  final ValueNotifier<bool> busy;
  final PlanModel source;

  @override
  State<_CloneBody> createState() => _CloneBodyState();
}

class _CloneBodyState extends State<_CloneBody> {
  final _service = SubscriptionAdminService();
  late final TextEditingController _title;
  late final TextEditingController _code;
  final _copy = [true, true, true, true];
  static const _copyLabels = [
    'کپی قابلیت‌ها',
    'کپی ماژول‌ها',
    'کپی محتوا (دوره/آزمون)',
    'کپی قواعد سازگاری',
  ];
  String _err = '';

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: '${widget.source.title} (نسخه جدید)');
    _code = TextEditingController(text: '${widget.source.code}_V2');
  }

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (_title.text.trim().isEmpty || _code.text.trim().isEmpty) {
      setState(() => _err = 'عنوان و کد پلن جدید الزامی است');
      return;
    }
    final center = Provider.of<CenterProvider?>(context, listen: false);
    if (center != null &&
        !center.isGlobalScope &&
        const ['CENTER', 'REGION'].contains(widget.source.audienceType)) {
      setState(
        () => _err =
            'کپی پلنِ مرکز و موسسه فقط از «مدیریت کل» ساخته می‌شود؛ در دامنهٔ شما '
            'پلن متقاضی ثبت می‌شود.',
      );
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    final s = widget.source;
    final items = <Map<String, dynamic>>[
      for (final it in s.items)
        if (_allow(it))
          {
            'item_type': it.itemType,
            if (it.itemType == 'MODULE') 'module': it.moduleId,
            if (it.itemType == 'FEATURE') 'feature': it.featureId,
            if (it.resourceType != null) 'resource_type': it.resourceType,
            if (it.resourceId != null) 'resource_id': it.resourceId,
            if (it.valueText != null) 'value_text': it.valueText,
            'value_number': it.valueNumber,
            'value_boolean': it.valueBoolean,
            'is_unlimited': it.isUnlimited,
            'reset_type': it.resetType,
            'carry_over': it.carryOver,
            'access_lifetime': it.accessLifetime,
            'consumption_priority': it.consumptionPriority,
            'is_active': true,
          },
    ];
    try {
      await _service.createPlan(
        {
          'code': _code.text.trim(),
          'title': _title.text.trim(),
          'description': s.description,
          'plan_type': s.planType,
          'audience_type': s.audienceType,
          'duration_value': s.durationValue,
          'duration_unit': s.durationUnit,
          'price': s.price,
          'original_price': s.originalPrice,
          'trial_days': s.trialDays,
          'grace_days': s.graceDays,
          'renewable': s.renewable,
          'auto_renew_allowed': s.renewable && s.autoRenewAllowed,
          'upgrade_allowed': s.upgradeAllowed,
          'upgrade_rank': s.upgradeRank,
          'purchase_limit': s.purchaseLimit,
          'is_featured': s.isFeatured,
          'is_public': false,
          'is_active': false,
          'compatibility_rules': _copy[3] ? s.compatibilityRules : const {},
          'items': items,
        },
        centerId: center?.centerId,
        regionId: center?.regionId,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = e.message);
    }
  }

  bool _allow(PlanItemModel it) {
    if (it.itemType == 'FEATURE') return _copy[0];
    if (it.itemType == 'MODULE') return _copy[1];
    if (it.itemType == 'COURSE' || it.itemType == 'TEST') return _copy[2];
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _title,
            label: 'عنوان پلن جدید',
            icon: Icons.text_fields_rounded,
            required: true,
          ),
          const SizedBox(height: 10),
          KitTextField(
            controller: _code,
            label: 'کد پلن جدید',
            icon: Icons.tag_rounded,
            required: true,
            ltr: true,
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('گزینه‌های کپی'),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  KitToggle(
                    value: _copy[i],
                    onChanged: (v) => setState(() => _copy[i] = v),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _copyLabels[i],
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          const KitNotice(
            title: 'یادداشت',
            message:
                'پلن جدید به‌صورت پیش‌فرض غیرفعال و خصوصی ساخته می‌شود؛ '
                'پس از بازبینی از همین صفحه فعالش کنید.',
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
}
