// lib/app/shared/dialogs/mobile_dialogs/upgrade_subscription_dialog_view.dart
//
// DIALOG 01 — «ارتقای اشتراک» (سه مرحله: بررسی و مقایسه → پرداخت → تأیید نهایی)
// همان دیزاین مرجع؛ با پارامتر واقعی به بک‌اند وصل می‌شود (§10/#11):
//   preview → POST /subscriptions/{id}/upgrade/preview/
//   confirm → POST /subscriptions/{id}/upgrade/ (+ درگاه در صورت نیاز)
// هیچ مبلغی اینجا محاسبه نمی‌شود؛ همه از UpgradePreview سرور.
// بدون پارامتر = همان نسخه demo (route تستی Dashboard نمی‌شکند §72).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

/// بازکردن نسخه واقعی ارتقا از صفحات مشتری.
Future<void> showUpgradeSubscriptionDialog(
  BuildContext context, {
  required SubscriptionModel subscription,
  required List<PlanModel> higherPlans,
  PlanModel? currentPlan,
}) async {
  await showMobileDialog(
    context,
    UpgradeSubscriptionDialogView(
      subscription: subscription,
      higherPlans: higherPlans,
      currentPlan: currentPlan,
    ),
  );
}

class UpgradeSubscriptionDialogView extends StatefulWidget {
  const UpgradeSubscriptionDialogView({super.key, this.subscription, this.higherPlans, this.currentPlan});

  final SubscriptionModel? subscription;
  final List<PlanModel>? higherPlans;
  final PlanModel? currentPlan;

  bool get isDemo => subscription == null;

  @override
  State<UpgradeSubscriptionDialogView> createState() =>
      _UpgradeSubscriptionDialogViewState();
}

class _UpgradeSubscriptionDialogViewState extends State<UpgradeSubscriptionDialogView>
    with SingleTickerProviderStateMixin {
  final CustomerSubscriptionService _service = CustomerSubscriptionService();

  late List<PlanModel> _targets;
  int _targetIndex = 0;
  UpgradePreviewModel? _preview;
  bool _loadingPreview = false;
  String _previewError = '';
  int _step = 1;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _targets = widget.higherPlans ?? const [];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!widget.isDemo && _targets.isNotEmpty) _fetchPreview();
    });
  }

  PlanModel? get _target =>
      _targetIndex < _targets.length ? _targets[_targetIndex] : null;

  Future<void> _fetchPreview() async {
    final t = _target;
    if (t == null || widget.subscription == null) return;
    setState(() {
      _loadingPreview = true;
      _previewError = '';
      _preview = null;
    });
    try {
      final p = await _service.upgradePreview(widget.subscription!.id, t.id);
      if (!mounted) return;
      setState(() {
        _preview = p;
        _loadingPreview = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingPreview = false;
        _previewError = CommerceErrorHandler.messageFor(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPreview = false;
        _previewError = 'امکان دریافت پیش‌نمایش ارتقا وجود ندارد.';
      });
    }
  }

  Future<void> _confirm() async {
    if (widget.isDemo) {
      ToastService().showInfoGlobal('نمونه نمایشی — از صفحه اشتراک ارتقا دهید');
      return;
    }
    if (_submitting) return; // §47
    final sub = widget.subscription!;
    final t = _target;
    if (t == null) return;
    setState(() {
      _submitting = true;
      _step = 2;
    });
    try {
      final res = await _service.upgrade(
        sub.id,
        t.id,
        returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
      );
      if (!mounted) return;
      var outcome = PayOutcome.success;
      var tracking = '';
      final gatewayOrder = res.order;
      if (res.needsPayment) {
        final order = gatewayOrder!;
        final pay = await CommercePaymentFlow.pay(
          context: context,
          paymentId: order.paymentId,
          paymentUrl: order.paymentUrl,
          title: 'ارتقای اشتراک',
          amount: order.payableAmount,
        );
        outcome = pay.outcome;
        if (outcome == PayOutcome.failed ||
            outcome == PayOutcome.cancelled) {
          if (!mounted) return;
          setState(() {
            _submitting = false;
            _step = 1;
          });
          await showCommerceResultSheet(
            context: context,
            title: 'پرداخت ناموفق',
            message: outcome == PayOutcome.cancelled
                ? 'پرداخت تکمیل نشد. در صورت ثبت سفارش، می‌توانید از «سفارش‌های من» پرداخت کنید.'
                : 'پرداخت انجام نشد و اشتراک ارتقا پیدا نکرد.',
            failed: outcome == PayOutcome.failed,
          );
          return;
        }
        tracking = pay.status?.trackingCode ?? '';
      }
      if (!mounted) return;
      setState(() {
        _step = 3;
        _submitting = false;
      });
      // refresh محدود پس از موفقیت سرور (§45/#46/#71)
      await context.read<SubscriptionProvider>().refresh();
      if (mounted) {
        await context.read<PlansProvider>().load(force: true);
      }
      if (!mounted) return;
      final router = GoRouter.of(context);
      final navigator = Navigator.of(context);
      final paidByGateway = outcome == PayOutcome.success &&
          gatewayOrder?.orderId != null &&
          gatewayOrder!.paymentId != null;
      navigator.maybePop();
      if (paidByGateway) {
        // §74 — ارتقا هم مثل خرید به صفحهٔ نتیجه/رسید پرداخت می‌رسد.
        router.push(CommercePaymentFlow.receiptRoutePath, extra: {
          'orderId': gatewayOrder.orderId,
          'paymentId': gatewayOrder.paymentId,
          'trackingCode': tracking,
        });
        return;
      }
      final pending = outcome == PayOutcome.pendingReview;
      if (mounted) {
        await showCommerceResultSheet(
          context: context,
          title: pending ? 'در حال بررسی' : 'ارتقا انجام شد',
          message: pending
              ? 'پرداخت شما دریافت شده و پس از تأیید، اشتراک به «${t.title}» ارتقا می‌یابد.'
              : 'اشتراک شما با موفقیت به «${t.title}» ارتقا یافت.',
          pending: pending,
        );
      }
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _step = 1;
      });
      ToastService().showErrorGlobal(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.isDemo;
    final currentTitle = demo
        ? 'Gold'
        : (widget.currentPlan?.title ?? widget.subscription!.planTitle);
    final targetTitle = demo ? 'VIP' : (_target?.title ?? '');

    final Widget summary = () {
      if (demo) {
        // همان فرمول سرور: VIP ۵M − اعتبار ۲M = قابل‌پرداخت ۳M
        // (discount همان remaining_value است؛ ردیف جداگانه نشان داده نمی‌شود)
        return const _FinancialSummary(
          targetLabel: 'قیمت پلن VIP',
          targetAmount: '۵,۰۰۰,۰۰۰',
          creditLabel: 'اعتبار باقی‌مانده پلن Gold',
          creditAmount: '−۲,۰۰۰,۰۰۰',
          payable: '۳,۰۰۰,۰۰۰',
        );
      }
      if (_loadingPreview) return const _PreviewLoading();
      final p = _preview;
      if (p == null) {
        return _FinancialSummary(
          targetLabel: 'قیمت پلن $targetTitle',
          targetAmount: '—',
          creditLabel: 'اعتبار باقی‌مانده',
          creditAmount: '—',
          payable: '—',
          error: _previewError.isEmpty ? null : _previewError,
        );
      }
      // سرور: discount ≡ min(remaining_value, target_price)؛ یک‌بار کسر می‌شود.
      return _FinancialSummary(
        targetLabel: 'قیمت پلن ${p.targetPlanTitle}',
        targetAmount: p.targetPrice.toPersianWithComma,
        creditLabel: 'اعتبار باقی‌مانده پلن ${p.currentPlanTitle}',
        creditAmount: '−${p.remainingValue.toPersianWithComma}',
        payable: p.finalUpgradePrice.toPersianWithComma,
      );
    }();

    return MobileDialogSheet(
      headerIcon: Icons.workspace_premium_rounded,
      title: 'ارتقای اشتراک',
      subtitle: 'به امکانات بیشتر، تجربه بهتر دست پیدا کنید.',
      children: [
        _StepperRow(step: _step),
        const SizedBox(height: MDialogs.sectionGap),
        if (!demo && _targets.length > 1) ...[
          _TargetPicker(
            plans: _targets,
            selected: _targetIndex,
            onSelected: (i) {
              setState(() => _targetIndex = i);
              _fetchPreview();
            },
          ),
          const SizedBox(height: MDialogs.innerGap + 4),
        ],
        _PlanCompareRow(current: currentTitle, target: targetTitle),
        const SizedBox(height: MDialogs.sectionGap - 4),
        _FeatureTable(
          rows: demo
              ? _FeatureTable.demoRows
              : _buildFeatureRows(widget.currentPlan, _target),
          currentHeader: currentTitle,
          targetHeader: targetTitle,
        ),
        const SizedBox(height: MDialogs.blockGap + 4),
        summary,
        const SizedBox(height: MDialogs.blockGap),
        const MDialogAlert(
          text: 'پلن جدید بلافاصله پس از پرداخت فعال خواهد شد.',
        ),
        const SizedBox(height: 12),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: MDialogs.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'جزئیات بیشتر در مرحله پرداخت',
                style: MDialogs.text(12.5, FontWeight.w600, MDialogs.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: MDialogs.blockGap + 4),
        _PayCta(
          busy: _submitting || _loadingPreview || (!demo && _preview == null),
          onPressed: demo ? () {} : (_submitting ? null : _confirm),
        ),
        const SizedBox(height: MDialogs.innerGap + 2),
        const MDialogSecurityNote(
          text: 'پرداخت امن از طریق درگاه‌های معتبر بانکی',
        ),
      ],
    );
  }
}

// ============================================================
// انتخاب پلن مقصد (فقط پلن‌های بالاتر — Downgrade نمایش داده نمی‌شود §10)
// ============================================================

class _TargetPicker extends StatelessWidget {
  const _TargetPicker({
    required this.plans,
    required this.selected,
    required this.onSelected,
  });

  final List<PlanModel> plans;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < plans.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            GestureDetector(
              onTap: () => onSelected(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selected ? MDialogs.lightBlue : Colors.white,
                  borderRadius: BorderRadius.circular(MDialogs.pillRadius),
                  border: Border.all(
                    color: i == selected ? mAccent(context) : MDialogs.border,
                  ),
                ),
                child: Text(
                  plans[i].title,
                  style: MDialogs.text(
                    13,
                    i == selected ? FontWeight.w800 : FontWeight.w500,
                    i == selected ? mAccent(context) : MDialogs.inkMuted,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// ۱. Stepper سه‌مرحله‌ای
// ============================================================

class _StepperRow extends StatelessWidget {
  const _StepperRow({this.step = 1});

  final int step;

  @override
  Widget build(BuildContext context) {
    // RTL: اولین فرزند در سمت راست قرار می‌گیرد ← مرحله ۳ راست، مرحله ۱ چپ
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _Step(index: '۳', label: 'تأیید نهایی', active: step == 3, done: step > 3)),
        const _StepLine(),
        Expanded(child: _Step(index: '۲', label: 'پرداخت', active: step == 2, done: step > 2)),
        const _StepLine(),
        Expanded(child: _Step(index: '۱', label: 'بررسی و مقایسه', active: step == 1, done: step > 1)),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.label,
    required this.active,
    this.done = false,
  });

  final String index;
  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final on = active || done;
    return Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? MDialogs.stepRing : MDialogs.closeBg,
            border: active
                ? Border.all(color: MDialogs.alertBorder, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: on
              ? Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: mAccent(context),
                  ),
                  alignment: Alignment.center,
                  child: done && !active
                      ? Icon(Icons.check_rounded, size: 22, color: Colors.white)
                      : Text(
                          index,
                          style: MDialogs.text(
                            18,
                            FontWeight.w800,
                            Colors.white,
                          ),
                        ),
                )
              : Text(
                  index,
                  style: MDialogs.text(18, FontWeight.w700, MDialogs.stepInactive),
                ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: MDialogs.text(
            MDialogs.microSize,
            active ? FontWeight.w800 : FontWeight.w500,
            active ? mAccent(context) : MDialogs.stepInactive,
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      child: Padding(
        padding: EdgeInsets.only(top: 26),
        child: Divider(
          height: 2,
          thickness: 2,
          color: MDialogs.stepLine,
        ),
      ),
    );
  }
}

// ============================================================
// ۲. کارت مقایسه دو پلن + فلش ارتقا
// ============================================================

class _PlanCompareRow extends StatelessWidget {
  const _PlanCompareRow({required this.current, required this.target});

  final String current;
  final String target;

  @override
  Widget build(BuildContext context) {
    // RTL: اولین فرزند راست ← «پلن مقصد» راست، «پلن فعلی» چپ
    return Row(
      children: [
        Expanded(child: _PlanCard.dest(plan: target)),
        const _UpgradeArrow(),
        Expanded(child: _PlanCard.current(plan: current)),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard.dest({required this.plan})
      : label = 'پلن مقصد',
        pillText = 'ارتقای اشتراک',
        planColor = MDialogs.ink,
        circleBg = MDialogs.lightPurple,
        circleColor = MDialogs.purple,
        pillBg = MDialogs.purpleTintDeep,
        pillColor = MDialogs.purpleDeep,
        border = MDialogs.vipBorder,
        gradient = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [MDialogs.vipBgTop, MDialogs.vipBgBottom],
        );

  const _PlanCard.current({required this.plan})
      : label = 'پلن فعلی',
        pillText = 'اشتراک فعال شما',
        planColor = MDialogs.goldInk,
        circleBg = MDialogs.goldCircle,
        circleColor = MDialogs.goldSoft,
        pillBg = MDialogs.goldPill,
        pillColor = MDialogs.goldInk,
        border = MDialogs.goldBorder,
        gradient = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [MDialogs.goldTintSoft, MDialogs.goldBg],
        );

  final String label;
  final String plan;
  final String pillText;
  final Color planColor;
  final Color circleBg;
  final Color circleColor;
  final Color pillBg;
  final Color pillColor;
  final Color border;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(MDialogs.tileRadius),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: MDialogs.text(
                        MDialogs.microSize,
                        FontWeight.w600,
                        MDialogs.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // نام پلن → LTR-safe با ellipsis
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        plan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MDialogs.text(
                          MDialogs.planNameSize,
                          FontWeight.w800,
                          planColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleBg,
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  size: 20,
                  color: circleColor,
                ),
              ),
            ],
          ),
          const Spacer(),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MDialogPill(
              text: pillText,
              background: pillBg,
              color: pillColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeArrow extends StatelessWidget {
  const _UpgradeArrow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: MDialogs.softShadow,
        ),
        child: const Icon(
          Icons.arrow_forward_rounded,
          size: 22,
          color: MDialogs.navyArrow,
        ),
      ),
    );
  }
}

// ============================================================
// ۳. جدول مقایسه ویژگی‌ها (از items خام دو پلن — بدون محاسبه)
// ============================================================

const Map<String, String> _featureTitles = {
  'matchmaking.smart_search': 'جستجوی هوشمند',
  'matchmaking.match_request': 'درخواست معرفی',
  'matchmaking.ai_compare': 'مقایسه هوشمند',
  'matchmaking.ai_report': 'گزارش هوش مصنوعی',
  'course.premium_access': 'دورهٔ ویژه',
};

const Map<String, IconData> _featureIcons = {
  'matchmaking.smart_search': Icons.search_rounded,
  'matchmaking.match_request': Icons.groups_2_rounded,
  'matchmaking.ai_compare': Icons.balance_rounded,
  'matchmaking.ai_report': Icons.insert_chart_rounded,
  'course.premium_access': Icons.school_rounded,
};

List<_FeatureRowData> _buildFeatureRows(PlanModel? current, PlanModel? target) {
  if (current == null || target == null) return _FeatureTable.demoRows;
  String valueOf(PlanModel p, String key) {
    for (final i in p.items) {
      if (i.itemType == 'FEATURE' && i.featureKey == key) {
        if (i.isUnlimited) return 'نامحدود';
        final v = i.valueNumber ?? 0;
        if (v <= 0 && i.valueBoolean != true) return 'ندارد';
        return v.toInt().toPersianWithComma;
      }
    }
    return 'ندارد';
  }

  final keys = <String>{
    for (final i in current.items)
      if (i.itemType == 'FEATURE') i.featureKey,
    for (final i in target.items)
      if (i.itemType == 'FEATURE') i.featureKey,
  }..removeWhere((k) => k.isEmpty);

  return [
    for (final k in keys)
      _FeatureRowData(
        icon: _featureIcons[k] ?? Icons.star_rounded,
        title: _featureTitles[k] ?? k.split('.').last.replaceAll('_', ' '),
        gold: valueOf(current, k),
        vip: valueOf(target, k),
        ltrTitle: false,
      ),
  ];
}

class _FeatureTable extends StatelessWidget {
  const _FeatureTable({
    required this.rows,
    this.currentHeader = 'Gold',
    this.targetHeader = 'VIP',
  });

  final List<_FeatureRowData> rows;
  final String currentHeader;
  final String targetHeader;

  static const List<_FeatureRowData> demoRows = [
    _FeatureRowData(
      icon: Icons.search_rounded,
      title: 'جستجوی هوشمند',
      gold: '۲۰',
      vip: '۵۰',
    ),
    _FeatureRowData(
      icon: Icons.groups_2_rounded,
      title: 'درخواست معرفی',
      gold: '۱۰',
      vip: '۳۰',
    ),
    _FeatureRowData(
      icon: Icons.balance_rounded,
      title: 'مقایسه هوشمند',
      gold: '۵',
      vip: 'نامحدود',
    ),
    _FeatureRowData(
      icon: Icons.insert_chart_rounded,
      title: 'گزارش هوش مصنوعی',
      gold: 'ندارد',
      vip: 'دارد',
      hasVipValue: true,
    ),
    _FeatureRowData(
      icon: Icons.school_rounded,
      title: 'دورهٔ ویژه',
      gold: 'ندارد',
      vip: 'دارد',
      hasVipValue: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MDialogs.tileRadius),
        border: Border.all(color: MDialogs.border),
        boxShadow: MDialogs.softShadow,
      ),
      child: Column(
        children: [
          // ── Header Table ──
          Container(
            color: MDialogs.lightBlue,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const Expanded(
                  flex: 5,
                  child: Text(
                    'ویژگی‌ها',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: MDialogs.font,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: MDialogs.ink,
                    ),
                  ),
                ),
                const _VLine(),
                Expanded(
                  flex: 3,
                  child: _TableHeaderCell(top: currentHeader, bottom: '(فعلی)'),
                ),
                const _VLine(),
                Expanded(
                  flex: 3,
                  child: _TableHeaderCell(top: targetHeader, bottom: '(مقصد)'),
                ),
              ],
            ),
          ),
          for (final row in rows)
            Column(
              children: [
                const Divider(height: 1, thickness: 1, color: MDialogs.hairline),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: MDialogs.lightBlue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                row.icon,
                                size: 18,
                                color: MDialogs.blue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: row.ltrTitle
                                  ? Text(
                                      row.title,
                                      style: MDialogs.text(
                                        MDialogs.bodySize,
                                        FontWeight.w700,
                                        MDialogs.ink,
                                      ),
                                      textDirection: TextDirection.ltr,
                                      textAlign: TextAlign.start,
                                    )
                                  : Text(
                                      row.title,
                                      style: MDialogs.text(
                                        MDialogs.bodySize,
                                        FontWeight.w700,
                                        MDialogs.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const _VLine(),
                      Expanded(
                        flex: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                row.gold,
                                style: MDialogs.text(
                                  14,
                                  FontWeight.w600,
                                  row.goldMissing
                                      ? MDialogs.red
                                      : MDialogs.slateInk,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.arrow_left_rounded,
                              size: 16,
                              color: MDialogs.arrowSoft,
                            ),
                          ],
                        ),
                      ),
                      const _VLine(),
                      Expanded(
                        flex: 3,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: MDialogs.lightGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              row.vip,
                              style: MDialogs.text(
                                14,
                                FontWeight.w800,
                                MDialogs.greenDeep,
                              ),
                              textDirection: row.ltrTitle
                                  ? TextDirection.ltr
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FeatureRowData {
  const _FeatureRowData({
    required this.icon,
    required this.title,
    required this.gold,
    required this.vip,
    this.ltrTitle = false,
    this.hasVipValue = false,
  });

  final IconData icon;
  final String title;
  final String gold;
  final String vip;
  final bool ltrTitle;
  final bool hasVipValue;

  bool get goldMissing => gold == 'ندارد';
}

class _TableHeaderCell extends StatelessWidget {
  const _TableHeaderCell({required this.top, required this.bottom});

  final String top;
  final String bottom;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            top,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MDialogs.text(15, FontWeight.w800, MDialogs.ink),
          ),
        ),
        Text(
          bottom,
          style: MDialogs.text(11, FontWeight.w600, MDialogs.inkMuted),
        ),
      ],
    );
  }
}

class _VLine extends StatelessWidget {
  const _VLine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 40,
      child: VerticalDivider(
        width: 1,
        thickness: 1,
        color: MDialogs.hairline,
      ),
    );
  }
}

// ============================================================
// ۴. خلاصه مالی — فقط نمایش مقادیر preview سرور (§11)
// ============================================================

class _PreviewLoading extends StatelessWidget {
  const _PreviewLoading();

  @override
  Widget build(BuildContext context) {
    return const MDialogCard(
      padding: EdgeInsets.all(22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 12),
          Text('در حال دریافت پیش‌نمایش ارتقا از سرور…'),
        ],
      ),
    );
  }
}

class _FinancialSummary extends StatelessWidget {
  const _FinancialSummary({
    required this.targetLabel,
    required this.targetAmount,
    required this.creditLabel,
    required this.creditAmount,
    required this.payable,
    this.error,
  });

  final String targetLabel;
  final String targetAmount;
  final String creditLabel;
  final String creditAmount;
  final String payable;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return MDialogAlert(
        text: error!,
        background: MDialogs.pinkTint,
        borderColor: MDialogs.pinkBorder,
        textColor: MDialogs.red,
        icon: Icons.error_outline_rounded,
      );
    }
    return MDialogCard(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
      child: Column(
        children: [
          _FinanceRow(
            icon: Icons.workspace_premium_rounded,
            iconBg: MDialogs.lightPurple,
            iconColor: MDialogs.purple,
            label: targetLabel,
            amount: targetAmount,
          ),
          _FinanceRow(
            icon: Icons.account_balance_wallet_rounded,
            iconBg: MDialogs.lightGreen,
            iconColor: MDialogs.green,
            label: creditLabel,
            amount: creditAmount,
            amountColor: MDialogs.greenDeep,
          ),
          const SizedBox(height: 8),
          // ── ردیف مجموع ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: MDialogs.blueTintSoft,
              borderRadius: BorderRadius.circular(MDialogs.boxRadius),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.credit_card_rounded,
                    size: 19,
                    color: MDialogs.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'مبلغ قابل پرداخت',
                    style: MDialogs.text(
                      MDialogs.bodySize,
                      FontWeight.w800,
                      MDialogs.ink,
                    ),
                  ),
                ),
                Text(
                  faNum(payable),
                  style: MDialogs.text(
                    MDialogs.totalSize,
                    FontWeight.w800,
                    mAccent(context),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'تومان',
                  style: MDialogs.text(
                    MDialogs.microSize,
                    FontWeight.w600,
                    mAccent(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinanceRow extends StatelessWidget {
  const _FinanceRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.amount,
    this.amountColor = MDialogs.ink,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String amount;
  final Color amountColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: MDialogs.text(MDialogs.labelSize, FontWeight.w500, MDialogs.inkMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Flexible(
            child: Text(
              amount,
              style: MDialogs.text(15, FontWeight.w700, amountColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'تومان',
            style: MDialogs.text(MDialogs.microSize, FontWeight.w500, amountColor),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۵. CTA
// ============================================================

class _PayCta extends StatelessWidget {
  const _PayCta({required this.busy, this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return MDialogPrimaryButton(
      label: busy ? 'در حال پردازش…' : 'پرداخت و ارتقا',
      icon: Icons.credit_card_rounded,
      onPressed: busy ? null : onPressed,
    );
  }
}
