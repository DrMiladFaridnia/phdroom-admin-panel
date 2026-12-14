// lib/app/shared/dialogs/mobile_dialogs/plan_details_sheet.dart
//
// «جزئیات پلن» مشتری — Bottom Sheet از کیت مشترک (گیت/صفحه ادمین نیست).
// همه‌چیز از PlanModel واقعی بک‌اند (GET /subscriptions/plans/<id>/):
// قیمت/مبلغ اصلی، مدت، تریال/گریس، سقف هر Feature خام، ماژول‌ها، دوره‌ها،
// قوانین ارتقا — هیچ مقدارایی در UI محاسبه نمی‌شود (§11/#55).
// CTA بر اساس وضعیت اشتراک فعلی کاربر: خرید / ارتقا / فعلی / قفل (§13).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/money_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

/// وضعیت دکمه پلن برای مشتری (§12/#13).
enum PlanCta { current, upgrade, purchase, locked }

PlanCta resolvePlanCta(
  PlanModel plan,
  SubscriptionModel? primary,
  PlanModel? currentPlan,
) {
  final active = primary != null &&
      const ['ACTIVE', 'TRIAL', 'GRACE'].contains(primary.status);
  if (primary != null && plan.id == primary.plan) return PlanCta.current;
  if (!active) return PlanCta.purchase;
  final curRank = currentPlan?.upgradeRank ?? 0;
  if (plan.upgradeRank > curRank && plan.upgradeAllowed) {
    return PlanCta.upgrade;
  }
  return PlanCta.locked;
}

const Map<String, String> _planFeatureTitles = {
  'matchmaking.smart_search': 'جستجوی هوشمند',
  'matchmaking.match_request': 'درخواست معرفی',
  'matchmaking.ai_compare': 'مقایسه AI',
};

const Map<String, String> _audienceLabels = {
  'CUSTOMER': 'مشترکین',
  'CENTER': 'مراکز',
  'USER': 'کاربران',
  'REGION': 'موسسه‌ها',
};

/// وضعیت هر آیتم پلن — همان خام داده‌های بک‌اند (مثل تب «ترکیب پلن» ادمین).
String itemLine(PlanItemModel i) {
  final name = switch (i.itemType) {
    'FEATURE' => _planFeatureTitles[i.featureKey] ??
        i.featureKey.split('.').last.replaceAll('_', ' '),
    'MODULE' => _modules[i.moduleCode] ?? i.moduleCode,
    'COURSE' => 'دوره آموزشی #${i.resourceId}',
    'TEST' => 'آزمون #${i.resourceId}',
    _ => i.itemType,
  };
  return '$name: ${i.isUnlimited ? '∞ نامحدود' : (i.valueNumber ?? 0).toInt().toPersianWithComma}';
}

const Map<String, String> _modules = {
  'matchmaking': 'همسان‌گزینی',
  'learning': 'دوره‌ها',
  'tests': 'آزمون‌ها',
  'consultation': 'مشاوره',
  'profile': 'پروفایل',
};

const Map<String, String> _resetLabels = {
  'NONE': 'بدون بازنشانی',
  'DAILY': 'روزانه',
  'WEEKLY': 'هفتگی',
  'MONTHLY': 'ماهانه',
  'SUBSCRIPTION_PERIOD': 'هر دوره اشتراک',
};

String _durationUnit(String u) => switch (u) {
      'DAY' => 'روز',
      'WEEK' => 'هفته',
      'YEAR' => 'سال',
      _ => 'ماه',
    };

/// بازکردن جزئیات پلن از صفحات مشتری.
/// [onPurchase]/[onUpgrade] اکشن‌های واقعی همان صفحه‌اند (خرید/ارتقا با پرداخت).
Future<void> showPlanDetailsSheet(
  BuildContext context, {
  required PlanModel plan,
  required PlanCta cta,
  Future<void> Function()? onPurchase,
  Future<void> Function()? onUpgrade,
}) async {
  // تازه‌سازی آیتم‌ها از سرور (سرور مرجع است) — خطا silent، دیتای لیست کافیست.
  PlanModel data = plan;
  try {
    data = await context.read<PlansProvider>().planDetail(plan.id);
  } catch (_) {}
  if (!context.mounted) return;

  await showMobileDialog(
    context,
    _PlanDetailsSheet(plan: data, cta: cta, onPurchase: onPurchase, onUpgrade: onUpgrade),
  );
}

class _PlanDetailsSheet extends StatelessWidget {
  const _PlanDetailsSheet({
    required this.plan,
    required this.cta,
    this.onPurchase,
    this.onUpgrade,
  });

  final PlanModel plan;
  final PlanCta cta;
  final Future<void> Function()? onPurchase;
  final Future<void> Function()? onUpgrade;

  List<String> get _itemLines => [
        for (final i in plan.items) itemLine(i),
      ];

  List<String> get featureLines => [
        for (final i in plan.items)
          if (i.itemType == 'FEATURE')
            '${itemLine(i)} • ${_resetLabels[i.resetType] ?? i.resetType}'
                '${i.carryOver ? ' • منتقل‌شونده' : ''}',
      ];

  int get _moduleCount => plan.items.where((i) => i.itemType == 'MODULE').length;
  int get _courseCount => plan.items.where((i) => i.itemType == 'COURSE').length;
  int get _testCount => plan.items.where((i) => i.itemType == 'TEST').length;

  (String, bool, Future<void> Function()?) get _action => switch (cta) {
        PlanCta.current => ('اشتراک فعلی شما', false, null),
        PlanCta.locked => ('غیرقابل انتخاب', false, null),
        PlanCta.upgrade => ('ارتقا اشتراک', true, onUpgrade),
        PlanCta.purchase => ('خرید اشتراک', !plan.isSold, onPurchase),
      };

  @override
  Widget build(BuildContext context) {
    final (label, enabled, action) = _action;
    final p = plan;
    return MobileDialogSheet(
      headerIcon: Icons.workspace_premium_rounded,
      title: p.title,
      subtitle: p.description.trim().isEmpty
          ? 'جزئیات و محدودیت‌های پلن'
          : p.description.trim(),
      children: [
        const SizedBox(height: 4),
        // ── قیمت ──
        Row(
          children: [
            Text(
              MoneyHelper.toman(p.price),
              style: MDialogs.text(26, FontWeight.w900, mAccent(context)),
            ),
            if (p.originalPrice > p.price) ...[
              const SizedBox(width: 10),
              Text(
                MoneyHelper.toman(p.originalPrice),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: MDialogs.inkMuted,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
            const Spacer(),
            if (p.isFeatured)
              const MDialogPill(
                text: 'پیشنهاد ویژه',
                icon: Icons.star_rounded,
                colors: MDialogs.pinkPillGrad,
              ),
            if (p.isSold)
              const MDialogPill(text: 'تکمیل ظرفیت', background: MDialogs.fieldBg, color: MDialogs.red),
          ],
        ),
        const SizedBox(height: 14),
        MDialogFieldRow(
          icon: Icons.category_outlined,
          label: 'نوع پلن',
          value: p.isAddon ? 'افزودنی' : 'اشتراک',
        ),
        MDialogFieldRow(
          icon: Icons.groups_outlined,
          label: 'مخاطب',
          value: _audienceLabels[p.audienceType] ?? p.audienceType,
        ),
        MDialogFieldRow(
          icon: Icons.schedule_rounded,
          label: 'مدت اشتراک',
          value: '${p.durationValue.toPersian} ${_durationUnit(p.durationUnit)}ه',
        ),
        if (p.trialDays > 0)
          MDialogFieldRow(
            icon: Icons.fiber_new_rounded,
            label: 'دوره آزمایشی',
            value: '${p.trialDays.toPersian} روز',
          ),
        if (p.graceDays > 0)
          MDialogFieldRow(
            icon: Icons.history_rounded,
            label: 'مهلت تمدید پس از انقضا',
            value: '${p.graceDays.toPersian} روز',
          ),
        const SizedBox(height: 10),
        // ── محدودیت قابلیت‌ها (خام از سرور) ──
        Text(
          'محدودیت‌های پلن',
          style: MDialogs.text(15, FontWeight.w800, MDialogs.ink),
        ),
        const SizedBox(height: 8),
        if (featureLines.isEmpty)
          const MDialogAlert(text: 'این پلن محدودیت سهمیه‌ای ندارد.')
        else
          MDialogCard(
            borderColor: MDialogs.border,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < featureLines.length; i++)
                  MDialogFieldRow(
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: MDialogs.green,
                    label: featureLines[i],
                    value: '',
                    showDivider: i != featureLines.length - 1,
                  ),
              ],
            ),
          ),
        if (_itemLines.length > featureLines.length) ...[
          const SizedBox(height: 10),
          Text(
            'ترکیب پلن',
            style: MDialogs.text(15, FontWeight.w800, MDialogs.ink),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final line in _itemLines)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: MDialogs.iconGray,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    line,
                    style: MDialogs.text(11.5, FontWeight.w600, MDialogs.inkSoft),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        // ── دسترس‌ها ──
        Row(
          children: [
            _AccessChip(
              icon: Icons.view_in_ar_outlined,
              text: '${_moduleCount.toPersian} ماژول',
            ),
            const SizedBox(width: 8),
            _AccessChip(
              icon: Icons.school_outlined,
              text: '${_courseCount.toPersian} دوره',
            ),
            const SizedBox(width: 8),
            _AccessChip(
              icon: Icons.quiz_outlined,
              text: '${_testCount.toPersian} آزمون',
            ),
          ],
        ),
        const SizedBox(height: 12),
        // ── قوانین ──
        MDialogFieldRow(
          icon: Icons.autorenew_rounded,
          label: 'قابل تمدید',
          value: p.renewable ? 'بله' : 'خیر',
        ),
        MDialogFieldRow(
          icon: Icons.arrow_upward_rounded,
          label: 'قابل ارتقا',
          value: p.upgradeAllowed ? 'بله' : 'خیر',
        ),
        MDialogFieldRow(
          icon: Icons.leaderboard_outlined,
          label: 'رتبهٔ ارتقاء',
          value: p.upgradeRank.toPersian,
        ),
        if (p.purchaseLimit != null)
          MDialogFieldRow(
            icon: Icons.warning_amber_rounded,
            label: 'سقف خرید',
            value: '${p.purchaseLimit!.toPersian} عدد',
          ),
        MDialogFieldRow(
          icon: Icons.qr_code_rounded,
          label: 'کد پلن',
          value: p.code,
          showDivider: false,
        ),
        const SizedBox(height: 16),
        MDialogPrimaryButton(
          label: label,
          icon: enabled ? Icons.credit_card_rounded : null,
          onPressed: enabled && action != null
              ? () {
                  Navigator.of(context).maybePop();
                  action();
                }
              : null,
        ),
        const SizedBox(height: 10),
        const MDialogSecondaryButton(label: 'بستن'),
        const SizedBox(height: 8),
        const MDialogSecurityNote(
          text: 'قیمت و تخفیف نهایی هنگام تسویه توسط سرور محاسبه می‌شود.',
        ),
      ],
    );
  }
}

class _AccessChip extends StatelessWidget {
  const _AccessChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: MDialogs.iconGray,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: MDialogs.inkMuted),
            const SizedBox(width: 5),
            Text(
              text,
              style: MDialogs.text(12, FontWeight.w700, MDialogs.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
