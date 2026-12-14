// lib/app/pages/customer/my_wallet_view.dart
//
// «کیف پول من» — اپ موبایل
// قانون یکپارچگی: همان سیستم صفحهٔ اصلی `hatef_home_view.dart`
// (AppTypeScale / فاصله‌ها / radius / mintTile / کارت بدون سایه /
// ردیف ابزار / تب لغزان / بنر پشتیبانی / SectionHeader)
// داده: WalletProvider / SubscriptionProvider — بدون تغییر منطق

import 'package:billing/billing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/money_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/wallet_labels.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/billing_host.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/active_subscriptions_card/pages/active_subscriptions_card.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/transaction_details_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/wallet_topup_dialog_view.dart';

/// ابعاد مرجع — هم‌تراز `_H` در hatef_home_view (طراحی ثابت).
abstract final class _W {
  static const double featureTile = 52;
  static const double featureIconInset = 12;
  static const double featureDivider = 44;
  static const double tabHeight = 32;
  static const double tabGap = 6;
  static const double tabPadding = 18;
  static const double buttonCompactH = 40;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusPill = 999;
  static const double borderThin = 1;
}

/// تایپ‌اسکیل قالب Hatef — عین `_Ty` صفحه اصلی.
abstract final class _Ty {
  static TextStyle titleLarge(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: c.onSurface,
      );
  static TextStyle titleMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: c.onSurface,
      );
  static TextStyle titleSmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: c.onSurface,
      );
  static TextStyle bodyMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.7,
        color: c.onSurfaceVariant,
      );
  static TextStyle bodySmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: c.onSurfaceVariant,
      );
  static TextStyle labelLarge(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: c.onSurface,
      );
  static TextStyle labelMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: c.onSurface,
      );
}

class MyWalletView extends ConsumerStatefulWidget {
  const MyWalletView({super.key});

  @override
  ConsumerState<MyWalletView> createState() => _MyWalletViewState();
}

class _MyWalletViewState extends ConsumerState<MyWalletView> {
  List<BillingOrder> _billingOrders = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletProvider>().load(force: true);
      context.read<SubscriptionProvider>().load();
      _loadBillingOrders();
    });
  }

  Future<void> _loadBillingOrders() async {
    try {
      final center = context.read<CenterProvider>();
      syncBillingTenantFromCenter(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final rows = await ref.read(billingRepositoryProvider).listOrders();
      if (!mounted) return;
      setState(() => _billingOrders = rows);
    } catch (_) {
      // کیف پول اصلی را نشکن.
    }
  }

  Future<void> _openTopup() async {
    // باگ ۴۸ — کیف مسدود نباید مسیر شارژ را باز کند
    final status =
        (context.read<WalletProvider>().wallet?.status ?? '').toUpperCase();
    if (status == 'BLOCKED' || status == 'CLOSED' || status == 'INACTIVE') {
      ToastService().showErrorGlobal(
        status == 'BLOCKED'
            ? 'این کیف‌پول مسدود است و امکان افزایش اعتبار ندارد.'
            : 'وضعیت این کیف‌پول اجازه افزایش اعتبار نمی‌دهد.',
      );
      return;
    }
    final ok = await showWalletTopUpDialog(context);
    if (ok == true && mounted) {
      ToastService().showSuccessGlobal('موجودی کیف‌پول به‌روز شد');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.select<WalletProvider, bool>((w) => w.state.loading);
    final loaded = context.select<WalletProvider, bool>((w) => w.state.loaded);
    final error = context.select<WalletProvider, String>((w) => w.state.error);
    final page = context.select<WalletProvider, int>((w) => w.page);
    final totalPages = context.select<WalletProvider, int>((w) => w.totalPages);
    final txFilter = context.select<WalletProvider, String>((w) => w.txFilter);
    final walletModel =
        context.select<WalletProvider, WalletModel?>((w) => w.wallet);
    final transactions = context.select<WalletProvider, List<WalletTxModel>>(
      (w) => w.transactions,
    );
    final subscriptions =
        context.select<SubscriptionProvider, List<SubscriptionModel>>(
      (s) => s.subscriptions,
    );
    final wallet = context.read<WalletProvider>();

    return RefreshIndicator(
      color: context.primary,
      onRefresh: () async {
        await wallet.load(force: true);
        await _loadBillingOrders();
      },
      child: MobilePageScaffold(
        backgroundColor: context.scaffoldBackground,
        maxBodyWidth: 640,
        fullBleedHorizontal: true,
        bodyPadding: const EdgeInsets.only(bottom: 16),
        body: DefaultTextStyle(
          style: TextStyle(
            fontFamily: AppTypeScale.family,
            color: context.onSurface,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loading && !loaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: MobileLoadingState(message: 'در حال دریافت کیف‌پول…'),
                )
              else if (error.isNotEmpty && !loaded)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: _Pad(
                    child: MobileErrorState(
                      message: error,
                      onRetry: () => wallet.load(force: true),
                    ),
                  ),
                )
              else ...[
                const SizedBox(height: 12),
                _Pad(
                  child: _BalanceBoard(
                    wallet: walletModel,
                    onTopup: _openTopup,
                  ),
                ),
                const SizedBox(height: 24),
                _Pad(
                  child: _SectionHeader(
                    title: 'اشتراک‌های من',
                    onViewAll: () =>
                        context.push('/customer-dashboard/subscriptions'),
                  ),
                ),
                const SizedBox(height: 12),
                _SubscriptionRail(
                  subscriptions: subscriptions,
                  onTap: () => showActiveSubscriptionsDialog(context),
                ),
                if (_billingOrders.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const _Pad(
                    child: _SectionHeader(title: 'سفارش‌های خدمات'),
                  ),
                  const SizedBox(height: 12),
                  _Pad(child: _BillingOrdersBoard(orders: _billingOrders)),
                ],
                const SizedBox(height: 24),
                _Pad(
                  child: _SectionHeader(
                    title: 'آخرین تراکنش‌ها',
                    actionLabel: page < totalPages
                        ? 'مشاهده بیشتر'
                        : null,
                    onViewAll: page < totalPages ? wallet.loadMore : null,
                  ),
                ),
                const SizedBox(height: 12),
                _Pad(
                  child: _TxFilterTabs(
                    filter: txFilter,
                    onFilter: (f) =>
                        context.read<WalletProvider>().txFilter = f,
                  ),
                ),
                const SizedBox(height: 12),
                _Pad(
                  child: _TxBoard(
                    transactions: transactions,
                    busy: loading,
                    onTxTap: (t) => showMobileDialog(
                      context,
                      TransactionDetailsDialogView(
                        tx: t,
                        onViewOrder:
                            t.referenceType.toLowerCase() == 'order'
                                ? () => context
                                    .push('/customer-dashboard/my-orders')
                                : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const _Pad(child: _SupportBanner()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// فاصله افقی — عین `_Pad` صفحه اصلی
// ============================================================

class _Pad extends StatelessWidget {
  const _Pad({required this.child, this.flushEnd = false});
  final Widget child;
  final bool flushEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: 16,
        end: flushEnd ? 0 : 16,
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onViewAll,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _Ty.titleLarge(context),
          ),
        ),
        if (onViewAll != null)
          GestureDetector(
            onTap: onViewAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel ?? 'مشاهده همه',
                  style: _Ty.labelLarge(context)
                      .copyWith(color: context.primary),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: context.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// موجودی — کارت گرادیان مرجع (آیکون دایره + مبلغ بزرگ + کارت سفید دو ستونه)
// تم‌محور · فارسی · RTL · بدون Color(0x…)
// ============================================================

class _BalanceBoard extends StatelessWidget {
  const _BalanceBoard({this.wallet, required this.onTopup});

  final WalletModel? wallet;
  final Future<void> Function() onTopup;

  @override
  Widget build(BuildContext context) {
    return _WalletBalanceCard(
      wallet: wallet,
      onTopup: onTopup,
      compact: true,
    );
  }
}

class _WalletBalanceCard extends StatelessWidget {
  const _WalletBalanceCard({
    this.wallet,
    required this.onTopup,
    this.compact = false,
  });

  final WalletModel? wallet;
  final Future<void> Function() onTopup;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final brand = context.primary;
    final warm = context.brandSecondary;
    final onBrand = context.onPrimary;
    final amount = (wallet?.availableBalance ?? 0).toPersianWithComma;
    final status =
        wallet == null ? '—' : walletStatusLabel(wallet!.status);
    final updated = wallet?.lastTransactionAt != null
        ? 'به‌روزرسانی: ${DateHelper.toPersianDateShort(wallet!.lastTransactionAt!)}'
        : 'وضعیت: $status';
    final pad = compact ? 18.0 : 28.0;
    final amountSize = compact ? 34.0 : 44.0;
    final radius = compact ? 24.0 : 28.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: brand.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color.lerp(brand, warm, 0.18)!,
                      brand,
                      Color.lerp(brand, context.onSurface, 0.22)!,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -30,
              top: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: onBrand.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: -20,
              bottom: 40,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: onBrand.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, pad, pad, pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: compact ? 44 : 52,
                        height: compact ? 44 : 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: onBrand.withValues(alpha: 0.18),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: onBrand,
                          size: compact ? 22 : 26,
                        ),
                      ),
                      SizedBox(width: compact ? 12 : 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'موجودی کیف پول',
                              style: _Ty.titleMedium(context).copyWith(
                                color: onBrand,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              updated,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _Ty.bodySmall(context).copyWith(
                                color: onBrand.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Builder(builder: (context) {
                        final st = (wallet?.status ?? '').toUpperCase();
                        final locked = st == 'BLOCKED' ||
                            st == 'CLOSED' ||
                            st == 'INACTIVE';
                        return Material(
                        color: onBrand.withValues(alpha: locked ? 0.08 : 0.16),
                        borderRadius: BorderRadius.circular(_W.radiusPill),
                        child: InkWell(
                          onTap: locked ? null : () => onTopup(),
                          borderRadius: BorderRadius.circular(_W.radiusPill),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  locked
                                      ? Icons.lock_outline_rounded
                                      : Icons.add_rounded,
                                  size: 18,
                                  color: onBrand.withValues(
                                    alpha: locked ? 0.55 : 1,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  locked ? 'مسدود' : 'شارژ',
                                  style: _Ty.labelMedium(context).copyWith(
                                    color: onBrand.withValues(
                                      alpha: locked ? 0.55 : 1,
                                    ),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        );
                      }),
                    ],
                  ),
                  SizedBox(height: compact ? 22 : 28),
                  Text(
                    'اعتبار قابل استفاده',
                    style: _Ty.labelMedium(context).copyWith(
                      color: onBrand.withValues(alpha: 0.80),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: amount,
                            style: _Ty.titleLarge(context).copyWith(
                              fontSize: amountSize,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              color: onBrand,
                              letterSpacing: -0.5,
                            ),
                          ),
                          TextSpan(
                            text: '  تومان',
                            style: _Ty.titleMedium(context).copyWith(
                              color: onBrand.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 20 : 28),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 14 : 20,
                      vertical: compact ? 14 : 18,
                    ),
                    decoration: BoxDecoration(
                      color: context.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _BalanceSplitMetric(
                            icon: Icons.south_west_rounded,
                            label: 'اعتبار در انتظار',
                            value: MoneyHelper.toman(
                              wallet?.blockedAmount ?? 0,
                            ),
                            brand: brand,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 44,
                          color: context.outlineVariant,
                        ),
                        Expanded(
                          child: _BalanceSplitMetric(
                            icon: Icons.north_east_rounded,
                            label: 'جمع کل اعتبار',
                            value: MoneyHelper.toman(wallet?.balance ?? 0),
                            brand: brand,
                          ),
                        ),
                      ],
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
}

class _BalanceSplitMetric extends StatelessWidget {
  const _BalanceSplitMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.brand,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color brand;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: brand.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 16, color: brand),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _Ty.bodySmall(context),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _Ty.titleSmall(context).copyWith(
                    fontWeight: FontWeight.w800,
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

// ============================================================
// اشتراک‌ها — ورق‌های لایه‌ای (sheet stack)، تمام‌عرض
// ============================================================

class _SubscriptionRail extends StatelessWidget {
  const _SubscriptionRail({
    required this.subscriptions,
    required this.onTap,
  });

  final List<SubscriptionModel> subscriptions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (subscriptions.isEmpty) {
      return _Pad(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: context.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(_W.radiusLg),
            border: Border.all(color: context.outlineVariant),
          ),
          child: const MobileEmptyState(
            compact: true,
            icon: Icons.workspace_premium_outlined,
            kind: HatefEmptyKind.subscription,
            title: 'هنوز اشتراکی ندارید',
            subtitle:
                'از بخش اشتراک، پلن مناسب را انتخاب کنید.',
          ),
        ),
      );
    }

    return _Pad(
      child: Column(
        children: [
          for (var i = 0; i < subscriptions.length; i++) ...[
            if (i != 0) const SizedBox(height: 10),
            _SubSheet(
              index: i,
              featured: i == 0,
              subscription: subscriptions[i],
              onTap: onTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _SubSheet extends StatelessWidget {
  const _SubSheet({
    required this.index,
    required this.featured,
    required this.subscription,
    required this.onTap,
  });

  final int index;
  final bool featured;
  final SubscriptionModel subscription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = subscription;
    final endText = s.endsAt != null
        ? 'اعتبار تا '
        : (s.status == 'ACTIVE' ? 'بدون محدودیت زمانی' : '—');
    final brand = context.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(featured ? 18 : 14),
        child: Ink(
          padding: EdgeInsets.all(featured ? 16 : 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(featured ? 18 : 14),
            color: context.surfaceContainerLowest,
            border: Border.all(
              color: featured
                  ? brand.withValues(alpha: 0.28)
                  : context.outlineVariant.withValues(alpha: 0.8),
            ),
            boxShadow: [
              BoxShadow(
                color: brand.withValues(alpha: featured ? 0.12 : 0.06),
                blurRadius: featured ? 18 : 10,
                offset: Offset(0, featured ? 8 : 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: featured ? 52 : 44,
                height: featured ? 52 : 44,
                decoration: BoxDecoration(
                  color: context.mintTile,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: brand,
                  size: featured ? 26 : 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.planTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (featured
                              ? _Ty.titleMedium(context)
                              : _Ty.titleSmall(context))
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(endText, style: _Ty.bodySmall(context)),
                  ],
                ),
              ),
              MobileStatusBadge(status: s.status),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_left_rounded,
                color: context.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// تب فیلتر — عین CategoryTabs صفحه اصلی
// ============================================================

class _TxFilterTabs extends StatelessWidget {
  const _TxFilterTabs({required this.filter, required this.onFilter});

  final String filter;
  final void Function(String) onFilter;

  static const _filters = [
    ('ALL', 'همه'),
    ('CREDIT', 'واریز'),
    ('DEBIT', 'برداشت'),
    ('REWARD', 'جایزه'),
    ('REFUND', 'بازگشت'),
  ];

  @override
  Widget build(BuildContext context) {
    final labels = [for (final f in _filters) f.$2];
    final selected = _filters.indexWhere((f) => f.$1 == filter).clamp(0, 4);
    return _CategoryTabs(
      labels: labels,
      selectedIndex: selected,
      onChanged: (i) => onFilter(_filters[i].$1),
    );
  }
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static double _measure(BuildContext context, String text, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    return tp.width;
  }

  static double _sum(List<double> xs) =>
      xs.fold<double>(0, (a, b) => a + b);

  static double _offset(List<double> widths, double gap, int i) {
    var x = 0.0;
    for (var k = 0; k < i; k++) {
      x += widths[k] + gap;
    }
    return x;
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = _Ty.labelLarge(context);
    return SizedBox(
      height: _W.tabHeight,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = _W.tabGap;
          final natural = [
            for (final label in labels)
              _measure(context, label, labelStyle) + _W.tabPadding * 2,
          ];
          final needed = _sum(natural) + gap * (natural.length - 1);
          final available = constraints.maxWidth;
          final extra =
              needed < available ? (available - needed) / natural.length : 0.0;
          final widths = [for (final w in natural) w + extra];
          final rowWidth = needed > available ? needed : available;
          final safeIndex = selectedIndex.clamp(0, widths.length - 1);
          final inactive = context.surfaceContainer;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: rowWidth,
              height: _W.tabHeight,
              child: Stack(
                children: [
                  for (int i = 0; i < widths.length; i++)
                    PositionedDirectional(
                      top: 0,
                      height: _W.tabHeight,
                      start: _offset(widths, gap, i),
                      width: widths[i],
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: inactive,
                          borderRadius: BorderRadius.circular(_W.radiusSm),
                        ),
                      ),
                    ),
                  AnimatedPositionedDirectional(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutBack,
                    top: 0,
                    height: _W.tabHeight,
                    start: _offset(widths, gap, safeIndex),
                    width: widths[safeIndex],
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.primary,
                        borderRadius: BorderRadius.circular(_W.radiusSm),
                      ),
                    ),
                  ),
                  for (int i = 0; i < widths.length; i++)
                    PositionedDirectional(
                      top: 0,
                      height: _W.tabHeight,
                      start: _offset(widths, gap, i),
                      width: widths[i],
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onChanged(i),
                          borderRadius: BorderRadius.circular(_W.radiusSm),
                          child: Center(
                            child: Text(
                              labels[i],
                              style: labelStyle.copyWith(
                                color: i == safeIndex
                                    ? context.onPrimary
                                    : context.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// سفارش‌های خدمات (billing) — همان تختهٔ تراکنش
// ============================================================

class _BillingOrdersBoard extends StatelessWidget {
  const _BillingOrdersBoard({required this.orders});

  final List<BillingOrder> orders;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(_W.radiusLg),
        border: Border.all(
          color: context.outlineVariant,
          width: _W.borderThin,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < orders.length; i++) ...[
            if (i != 0)
              Divider(
                height: 1,
                thickness: 1,
                color: context.outlineVariant.withValues(alpha: 0.6),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          orders[i].code,
                          style: _Ty.titleSmall(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          orders[i].status,
                          style: _Ty.bodySmall(context),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    MoneyHelper.toman(int.tryParse(orders[i].amount) ?? 0),
                    style: _Ty.titleSmall(context),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// تخته تراکنش‌ها
// ============================================================

class _TxBoard extends StatelessWidget {
  const _TxBoard({
    required this.transactions,
    this.busy = false,
    this.onTxTap,
  });

  final List<WalletTxModel> transactions;
  final bool busy;
  final void Function(WalletTxModel)? onTxTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(_W.radiusLg),
        border: Border.all(
          color: context.outlineVariant,
          width: _W.borderThin,
        ),
      ),
      child: Column(
        children: [
          if (busy && transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            )
          else if (transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: MobileEmptyState(
                compact: true,
                icon: Icons.receipt_long_rounded,
                kind: HatefEmptyKind.wallet,
                title: 'هنوز تراکنشی ندارید.',
              ),
            )
          else
            for (var i = 0; i < transactions.length; i++) ...[
              if (i != 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: context.outlineVariant.withValues(alpha: 0.6),
                ),
              _TxRow(
                tx: transactions[i],
                onTap: () => onTxTap?.call(transactions[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow({required this.tx, this.onTap});

  final WalletTxModel tx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final positive = tx.amount >= 0 && tx.transactionType != 'DEBIT';
    final title = tx.category.isEmpty
        ? 'تراکنش'
        : walletCategoryLabel(tx.category);
    final dateText = tx.createdAt != null
        ? DateHelper.toPersianDateShort(tx.createdAt!)
        : '—';
    final statusColor = switch (tx.status) {
      'COMPLETED' => context.success,
      'PENDING' => context.warning,
      'FAILED' => context.error,
      _ => context.info,
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.mintTile,
                borderRadius: BorderRadius.circular(_W.radiusMd),
              ),
              child: Icon(
                positive
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                size: 20,
                color: context.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _Ty.titleSmall(context).copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateText,
                    style: _Ty.bodySmall(context),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${positive ? '+' : '−'}${tx.amount.abs().toPersianWithComma}',
                  style: _Ty.titleSmall(context).copyWith(
                    fontWeight: FontWeight.w700,
                    color: positive ? context.success : context.error,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  walletTxStatusLabel(tx.status),
                  style: _Ty.bodySmall(context).copyWith(color: statusColor),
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
// بنر پشتیبانی — رنگی + ورود نرم
// ============================================================

class _SupportBanner extends StatefulWidget {
  const _SupportBanner();

  @override
  State<_SupportBanner> createState() => _SupportBannerState();
}

class _SupportBannerState extends State<_SupportBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void openSupport() => context.go('/customer-dashboard/support');
    final info = context.info;
    final brand = context.primary;

    return FadeTransition(
      opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.18),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic)),
        child: GestureDetector(
          onTap: openSupport,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_W.radiusLg),
              gradient: LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: [
                  Color.lerp(info, brand, 0.35)!,
                  info,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: info.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(_W.radiusMd),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    size: 24,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'پشتیبانی',
                        style: _Ty.titleSmall(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'اگر سؤالی داری، کنارت هستیم',
                        style: _Ty.bodySmall(context).copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_W.radiusSm),
                  child: InkWell(
                    onTap: openSupport,
                    borderRadius: BorderRadius.circular(_W.radiusSm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        'تماس',
                        style: _Ty.labelMedium(context).copyWith(
                          color: info,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
