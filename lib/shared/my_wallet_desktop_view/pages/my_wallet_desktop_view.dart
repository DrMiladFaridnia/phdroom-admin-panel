// lib/app/pages/customer/my_wallet_desktop_view.dart
//
// «کیف پول من» — دسکتاپ
// همان قانون یکپارچگی صفحهٔ اصلی Hatef (radius / تایپ / mintTile /
// کارت بدون سایه / تب لغزان / بنر پشتیبانی) با چیدمان پهن‌تر.
// داده: WalletProvider / SubscriptionProvider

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
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/active_subscriptions_card/pages/active_subscriptions_card.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/transaction_details_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/wallet_topup_dialog_view.dart';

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

class MyWalletDesktopView extends ConsumerStatefulWidget {
  const MyWalletDesktopView({super.key});

  @override
  ConsumerState<MyWalletDesktopView> createState() =>
      _MyWalletDesktopViewState();
}

class _MyWalletDesktopViewState extends ConsumerState<MyWalletDesktopView> {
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
    } catch (_) {}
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

    Widget body;
    if (loading && !loaded) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 120),
        child: MobileLoadingState(message: 'در حال دریافت کیف‌پول…'),
      );
    } else if (error.isNotEmpty && !loaded) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 90),
        child: MobileErrorState(
          message: error,
          onRetry: () => wallet.load(force: true),
        ),
      );
    } else {
      body = Directionality(
        textDirection: TextDirection.rtl,
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: AppTypeScale.family,
            color: context.onSurface,
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 1100;
              final main = _MainColumn(
                key: ValueKey(
                  Object.hash(
                    loading,
                    loaded,
                    error,
                    page,
                    totalPages,
                    txFilter,
                    identityHashCode(walletModel),
                    identityHashCode(transactions),
                    identityHashCode(_billingOrders),
                  ),
                ),
                wallet: wallet,
                onTopup: _openTopup,
                billingOrders: _billingOrders,
              );
              final side = _SideColumn(
                key: ValueKey(identityHashCode(subscriptions)),
                subscriptions: subscriptions,
                onUsage: () => showActiveSubscriptionsDialog(context),
              );
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [main, const SizedBox(height: 24), side],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 22, child: main),
                  const SizedBox(width: 24),
                  SizedBox(width: 340, child: side),
                ],
              );
            },
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.scaffoldBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: body,
      ),
    );
  }
}

class _MainColumn extends StatelessWidget {
  const _MainColumn({
    super.key,
    required this.wallet,
    required this.onTopup,
    this.billingOrders = const [],
  });

  final WalletProvider wallet;
  final Future<void> Function() onTopup;
  final List<BillingOrder> billingOrders;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BalanceBoard(wallet: wallet.wallet, onTopup: onTopup),
        const SizedBox(height: 20),
        _ToolRow(
          onTopup: onTopup,
          onSubscriptions: () =>
              context.push('/customer-dashboard/subscriptions'),
          onOffers: () => context.push('/customer-dashboard/offers'),
          onOrders: () => context.push('/customer-dashboard/my-orders'),
        ),
        if (billingOrders.isNotEmpty) ...[
          const SizedBox(height: 24),
          const _SectionHeader(title: 'سفارش‌های خدمات'),
          const SizedBox(height: 12),
          _BillingOrdersBoard(orders: billingOrders),
        ],
        const SizedBox(height: 24),
        _SectionHeader(
          title: 'آخرین تراکنش‌ها',
          actionLabel:
              wallet.page < wallet.totalPages ? 'مشاهده همه' : null,
          onViewAll:
              wallet.page < wallet.totalPages ? wallet.loadMore : null,
        ),
        const SizedBox(height: 12),
        _TxFilterTabs(
          filter: wallet.txFilter,
          onFilter: (f) => context.read<WalletProvider>().txFilter = f,
        ),
        const SizedBox(height: 12),
        _TxBoard(
          transactions: wallet.transactions,
          busy: wallet.state.loading,
          onTxTap: (t) => showMobileDialog(
            context,
            TransactionDetailsDialogView(
              tx: t,
              onViewOrder: t.referenceType.toLowerCase() == 'order'
                  ? () => context.push('/customer-dashboard/my-orders')
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _SideColumn extends StatelessWidget {
  const _SideColumn({
    super.key,
    required this.subscriptions,
    required this.onUsage,
  });

  final List<SubscriptionModel> subscriptions;
  final VoidCallback onUsage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          title: 'اشتراک‌های من',
          onViewAll: () =>
              context.push('/customer-dashboard/subscriptions'),
        ),
        const SizedBox(height: 12),
        _SubscriptionsBoard(
          subscriptions: subscriptions,
          onUsage: onUsage,
        ),
        const SizedBox(height: 24),
        const _SupportBanner(),
      ],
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

class _BalanceBoard extends StatelessWidget {
  const _BalanceBoard({this.wallet, required this.onTopup});

  final WalletModel? wallet;
  final Future<void> Function() onTopup;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 720;
        return _WalletBalanceCard(
          wallet: wallet,
          onTopup: onTopup,
          compact: !wide,
        );
      },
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
    final pad = compact ? 20.0 : 32.0;
    final amountSize = compact ? 36.0 : 48.0;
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
              left: -40,
              top: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: onBrand.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: -30,
              bottom: 50,
              child: Container(
                width: 140,
                height: 140,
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
                        width: compact ? 48 : 56,
                        height: compact ? 48 : 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: onBrand.withValues(alpha: 0.18),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: onBrand,
                          size: compact ? 24 : 28,
                        ),
                      ),
                      SizedBox(width: compact ? 12 : 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'موجودی کیف پول',
                              style: _Ty.titleMedium(context).copyWith(
                                color: onBrand,
                                fontWeight: FontWeight.w800,
                                fontSize: compact ? 16 : 18,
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
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 12 : 16,
                                vertical: compact ? 8 : 10,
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
                                    locked ? 'مسدود' : 'افزایش اعتبار',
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
                  SizedBox(height: compact ? 24 : 32),
                  if (wideRow(context, compact))
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: _AmountBlock(
                          amount: amount,
                          amountSize: amountSize,
                          onBrand: onBrand,
                        )),
                        const SizedBox(width: 24),
                        Expanded(
                          child: _MetricsGlass(
                            wallet: wallet,
                            brand: brand,
                            compact: compact,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _AmountBlock(
                      amount: amount,
                      amountSize: amountSize,
                      onBrand: onBrand,
                    ),
                    SizedBox(height: compact ? 20 : 28),
                    _MetricsGlass(
                      wallet: wallet,
                      brand: brand,
                      compact: compact,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool wideRow(BuildContext context, bool compact) => !compact;
}

class _AmountBlock extends StatelessWidget {
  const _AmountBlock({
    required this.amount,
    required this.amountSize,
    required this.onBrand,
  });

  final String amount;
  final double amountSize;
  final Color onBrand;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
      ],
    );
  }
}

class _MetricsGlass extends StatelessWidget {
  const _MetricsGlass({
    required this.wallet,
    required this.brand,
    required this.compact,
  });

  final WalletModel? wallet;
  final Color brand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              value: MoneyHelper.toman(wallet?.blockedAmount ?? 0),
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

class _ToolRow extends StatelessWidget {
  const _ToolRow({
    required this.onTopup,
    required this.onSubscriptions,
    required this.onOffers,
    required this.onOrders,
  });

  final Future<void> Function() onTopup;
  final VoidCallback onSubscriptions;
  final VoidCallback onOffers;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final tools = [
      (
        title: 'افزایش اعتبار',
        sub: 'شارژ حساب',
        icon: Icons.add_rounded,
        onTap: () { onTopup(); },
      ),
      (
        title: 'خرید اشتراک',
        sub: 'ارتقای هوشمند',
        icon: Icons.workspace_premium_outlined,
        onTap: onSubscriptions,
      ),
      (
        title: 'کد تخفیف',
        sub: 'اعمال کوپن',
        icon: Icons.local_offer_outlined,
        onTap: onOffers,
      ),
      (
        title: 'فاکتورها',
        sub: 'تاریخچه خرید',
        icon: Icons.receipt_long_outlined,
        onTap: onOrders,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < tools.length; i++) ...[
          if (i > 0) const _CellDivider(),
          Expanded(
            child: _ToolCell(
              title: tools[i].title,
              sub: tools[i].sub,
              icon: tools[i].icon,
              onTap: tools[i].onTap,
            ),
          ),
        ],
      ],
    );
  }
}

class _CellDivider extends StatelessWidget {
  const _CellDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: _W.featureDivider,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: context.outlineVariant,
    );
  }
}

class _ToolCell extends StatelessWidget {
  const _ToolCell({
    required this.title,
    required this.sub,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String sub;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_W.radiusMd),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: _W.featureTile,
            height: _W.featureTile,
            padding: const EdgeInsets.all(_W.featureIconInset),
            decoration: BoxDecoration(
              color: context.mintTile,
              borderRadius: BorderRadius.circular(_W.radiusMd),
            ),
            child: Icon(icon, size: 28, color: context.primary),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              title,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: _Ty.titleSmall(context).copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: _Ty.bodySmall(context),
          ),
        ],
      ),
    );
  }
}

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
                        Text(orders[i].code, style: _Ty.titleSmall(context)),
                        const SizedBox(height: 2),
                        Text(orders[i].status, style: _Ty.bodySmall(context)),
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
          // Table-like header — still home tokens, not old wallet chrome
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.surfaceContainer,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(_W.radiusLg - 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text('نوع تراکنش', style: _Ty.bodySmall(context)),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'مبلغ',
                    textAlign: TextAlign.center,
                    style: _Ty.bodySmall(context),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'تاریخ',
                    textAlign: TextAlign.center,
                    style: _Ty.bodySmall(context),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'وضعیت',
                    textAlign: TextAlign.center,
                    style: _Ty.bodySmall(context),
                  ),
                ),
                const SizedBox(width: 36),
              ],
            ),
          ),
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
              padding: EdgeInsets.symmetric(vertical: 22),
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
                  color: context.outlineVariant.withValues(alpha: 0.55),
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
            Expanded(
              flex: 5,
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.mintTile,
                      borderRadius: BorderRadius.circular(_W.radiusMd),
                    ),
                    child: Icon(
                      positive
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      size: 18,
                      color: context.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _Ty.titleSmall(context).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                '${positive ? '+' : '−'}${tx.amount.abs().toPersianWithComma} تومان',
                textAlign: TextAlign.center,
                style: _Ty.titleSmall(context).copyWith(
                  fontWeight: FontWeight.w700,
                  color: positive ? context.success : context.error,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                dateText,
                textAlign: TextAlign.center,
                style: _Ty.bodySmall(context),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                walletTxStatusLabel(tx.status),
                textAlign: TextAlign.center,
                style: _Ty.bodySmall(context).copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(
              width: 36,
              child: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionsBoard extends StatelessWidget {
  const _SubscriptionsBoard({
    required this.subscriptions,
    required this.onUsage,
  });

  final List<SubscriptionModel> subscriptions;
  final VoidCallback onUsage;

  @override
  Widget build(BuildContext context) {
    if (subscriptions.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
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
      );
    }
    return Column(
      children: [
        for (var i = 0; i < subscriptions.length; i++) ...[
          if (i != 0) const SizedBox(height: 10),
          _SubSheet(
            index: i,
            featured: i == 0,
            subscription: subscriptions[i],
            onTap: onUsage,
          ),
        ],
      ],
    );
  }
}

class _SubSheet extends StatelessWidget {
  const _SubSheet({
    required this.index,
    required this.featured,
    required this.subscription,
    this.onTap,
  });

  final int index;
  final bool featured;
  final SubscriptionModel subscription;
  final VoidCallback? onTap;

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
        onTap: onTap ??
            () => context.push('/customer-dashboard/subscriptions'),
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
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic)),
        child: GestureDetector(
          onTap: openSupport,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_W.radiusLg),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color.lerp(info, brand, 0.35)!, info],
              ),
              boxShadow: [
                BoxShadow(
                  color: info.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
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
                      child: Text(
                        'پشتیبانی',
                        style: _Ty.titleSmall(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'اگر سؤالی داری، کنارت هستیم',
                  style: _Ty.bodySmall(context).copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
                const SizedBox(height: 12),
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
                      child: Center(
                        child: Text(
                          'تماس با پشتیبانی',
                          style: _Ty.labelMedium(context).copyWith(
                            color: info,
                            fontWeight: FontWeight.w700,
                          ),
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
