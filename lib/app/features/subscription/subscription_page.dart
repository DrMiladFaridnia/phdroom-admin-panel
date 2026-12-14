// lib/app/features/subscription/presentation/subscription_page.dart
//
// صفحه «اشتراک من» — چیدمان از Counseling Dashboard، رنگ از تم Acnoo.
// اتصال واقعی (View → Provider → Service → Backend):
//   GET /subscriptions/my/     → لیست اشتراک‌ها (کارت به‌ازای هر اشتراک)
//   GET /subscriptions/plans/  → کارت‌های پلن و جدول مقایسه
// خرید/ارتقا/تمدید از همان دیالوگ‌های مشترک صفحات قبلی — صفحه تازه نداریم.
// ریسپانسیو: زیر ۷۲۰ ستونی، بالاتر سه کارت در هر ردیف و مرکزچین؛
// لبه چپ/راست ۱۶ مثل صفحات ادمین (بدون ستون مرکزچین). جدول مقایسه همیشه باز است.
// باکس «اشتراک‌های من» فقط وقتی هست که حداقل یک اشتراک فعال وجود داشته باشد.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/app/services/services/commerce/commerce_actions.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/plan_details_sheet.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/upgrade_subscription_dialog_view.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_comparison_section.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_plan_section.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_status_card.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await Future.wait([_loadSubscriptions(), _loadPlans()]);
  }

  Future<void> _loadSubscriptions() async {
    if (!mounted) return;
    final sub = context.read<SubscriptionProvider>();
    await sub.load(force: sub.state.loaded);
  }

  Future<void> _loadPlans() async {
    if (!mounted) return;
    final center = context.read<CenterProvider>();
    await context.read<PlansProvider>().load(
          force: true,
          audienceFilter: 'CUSTOMER',
          centerId: center.centerId,
          regionId: center.regionId,
        );
  }

  // ---------------- اکشن‌ها ----------------

  Future<void> _renew(SubscriptionModel s) async {
    final confirmed = await showMobileDialog<bool>(
      context,
      MobileDialogSheet(
        headerIcon: Icons.refresh_rounded,
        title: 'تمدید اشتراک',
        subtitle: 'اشتراک «${s.planTitle}» تمدید شود؟',
        children: [
          const SizedBox(height: 8),
          const MDialogFieldRow(
            icon: Icons.info_outline_rounded,
            label: 'مبلغ تمدید',
            value: 'بر اساس پلن و تخفیف‌ها از سرور محاسبه می‌شود',
            showDivider: false,
            valueMaxLines: 2,
          ),
          const SizedBox(height: 16),
          MDialogPrimaryButton(
            label: 'تأیید و تمدید',
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          ),
          const SizedBox(height: 10),
          MDialogSecondaryButton(
            label: 'انصراف',
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final res = await context.read<SubscriptionProvider>().renew(s.id);
    if (!mounted) return;
    if (res.ok) {
      await showCommerceResultSheet(
        context: context,
        title: 'تمدید شد',
        message: res.message,
      );
    } else {
      ToastService().showErrorGlobal(res.message);
    }
  }

  /// پلن‌های بالاترِ مجاز برای ارتقای این اشتراک (همان فیلتری که دیالوگ می‌خواهد).
  List<PlanModel> _higherPlansFor(PlansProvider plans, SubscriptionModel s) {
    final currentRank = plans.planById(s.plan)?.upgradeRank ?? 0;
    return plans.plans
        .where((p) =>
            !p.isAddon &&
            p.isActive &&
            !p.isSold &&
            p.upgradeRank > currentRank &&
            p.upgradeAllowed)
        .toList();
  }

  Future<void> _openUpgrade(
    PlansProvider plans,
    SubscriptionModel s,
  ) async {
    final higher = _higherPlansFor(plans, s);
    if (higher.isEmpty) {
      ToastService().showInfoGlobal('پلن بالاتری برای ارتقا موجود نیست.');
      return;
    }
    if (!mounted) return;
    await showUpgradeSubscriptionDialog(
      context,
      subscription: s,
      higherPlans: higher,
      currentPlan: plans.planById(s.plan),
    );
  }

  Future<void> _onPlanTap(PlanModel plan, PlanCta cta) async {
    if (cta == PlanCta.locked || cta == PlanCta.current) return;
    if (cta == PlanCta.upgrade) {
      final primary = context.read<SubscriptionProvider>().primary;
      if (primary == null) return;
      await _openUpgrade(context.read<PlansProvider>(), primary);
      return;
    }
    // خود CommerceActions اشتراک‌های من را refresh می‌کند.
    await CommerceActions.purchasePlan(context, plan);
    // refresh مشترکِ Commerce بدون center/region است؛ لیست همین صفحه
    // باید با همان فیلترهای خودش دوباره خوانده شود.
    if (mounted) await _loadPlans();
  }

  // ---------------- ساختار ----------------

  @override
  Widget build(BuildContext context) {
    final sub = context.watch<SubscriptionProvider>();
    final plans = context.watch<PlansProvider>();

    return MobilePageScaffold(
      // در مرورگر هدر را شل می‌دهد؛ هدر داخلی فقط مخصوص اپ است.
      showHeader: appChromeModeOf(context),
      backgroundColor: SubColors.page(context),
      // لبه چپ/راست ۱۶ در هر عرضی — قاعدهٔ صفحات ادمین (role_list):
      // محتوا از لبهٔ ناحیهٔ محتوا شروع می‌شود، نه از یک ستون مرکزچین.
      bodyPadding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
      body: RefreshIndicator(
        onRefresh: _load,
        // عرض ستون محتوا (نه پنجره) تصمیم چیدمان را می‌گیرد؛ داخل شل
        // سایدبار جا می‌گیرد و با MediaQuery طرح دسکتاپ در عرض تنگ می‌ترکد.
        child: LayoutBuilder(
          builder: (context, constraints) => SubLayout(
            width: constraints.maxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_SubscriptionsBlock.hasActive(sub)) ...[
                  _SubscriptionsBlock(
                    sub: sub,
                    canUpgrade: (s) => _higherPlansFor(plans, s).isNotEmpty,
                    onRenew: _renew,
                    onUpgrade: (s) => _openUpgrade(plans, s),
                  ),
                  const SizedBox(height: SubSizes.sectionGap * 1.5),
                ],
                _PlansBlock(
                  sub: sub,
                  plans: plans,
                  onPlanTap: _onPlanTap,
                  onRetry: _loadPlans,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// لیست اشتراک‌های کاربر از /subscriptions/my/.
/// بدون اشتراک فعال، این باکس چیزی برای نشان دادن ندارد (نه خالی، نه خطا)
/// و صفحه از بخش پلن‌ها شروع می‌شود.
class _SubscriptionsBlock extends StatelessWidget {
  const _SubscriptionsBlock({
    required this.sub,
    required this.canUpgrade,
    required this.onRenew,
    required this.onUpgrade,
  });

  final SubscriptionProvider sub;
  final bool Function(SubscriptionModel s) canUpgrade;
  final void Function(SubscriptionModel s) onRenew;
  final void Function(SubscriptionModel s) onUpgrade;

  static bool hasActive(SubscriptionProvider sub) =>
      sub.subscriptions.any(subIsActive);

  @override
  Widget build(BuildContext context) {
    if (!hasActive(sub)) return const SizedBox.shrink();
    final list = sub.subscriptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('اشتراک‌های من', style: SubText.sectionTitle(context)),
        const SizedBox(height: 14),
        for (final (i, s) in list.indexed) ...[
          if (i > 0) const SizedBox(height: SubSizes.sectionGap),
          _Card(
            subscription: s,
            canUpgrade: canUpgrade(s),
            onRenew: () => onRenew(s),
            onUpgrade: () => onUpgrade(s),
          ),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.subscription,
    required this.canUpgrade,
    required this.onRenew,
    required this.onUpgrade,
  });

  final SubscriptionModel subscription;
  final bool canUpgrade;
  final VoidCallback onRenew;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final isActive = subIsActive(subscription);
    return SubscriptionStatusCard(
      subscription: subscription,
      onRenew: isActive ? onRenew : null,
      onUpgrade: isActive && canUpgrade ? onUpgrade : null,
    );
  }
}

/// کارت پلن‌ها + جدول مقایسه از /subscriptions/plans/.
class _PlansBlock extends StatelessWidget {
  const _PlansBlock({
    required this.sub,
    required this.plans,
    required this.onPlanTap,
    required this.onRetry,
  });

  final SubscriptionProvider sub;
  final PlansProvider plans;
  final void Function(PlanModel plan, PlanCta cta) onPlanTap;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final state = plans.state;

    if (state.loading && !state.loaded) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: MobileLoadingState(),
      );
    }
    if (state.error.isNotEmpty && !state.loaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: MobileErrorState(
          message: state.error,
          code: state.errorCode,
          onRetry: () => onRetry(),
        ),
      );
    }
    final list = plans.plans.where((p) => !p.isAddon).toList();
    if (list.isEmpty) {
      return MobileEmptyState(
        icon: Icons.card_membership_rounded,
        kind: HatefEmptyKind.subscription,
        title: 'پلن فعالی موجود نیست',
        subtitle: 'به‌زودی پلن‌های جدید اضافه می‌شود.',
      );
    }

    final primary = sub.primary;
    final currentPlan = primary == null ? null : plans.planById(primary.plan);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubscriptionPlanSection(
          plans: list,
          primary: primary,
          currentPlan: currentPlan,
          onPlanTap: onPlanTap,
        ),
        const SizedBox(height: SubSizes.sectionGap * 1.5),
        SubscriptionComparisonSection(plans: list),
      ],
    );
  }
}
