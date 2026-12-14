import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_providers.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/area_line_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/empty_hint.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/error_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/progress_row.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/ring_gauge.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_header.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/skeleton_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/sparkline.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/status_chip.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/waterfall.dart';

class SectionFinance extends ConsumerWidget {
  const SectionFinance({
    super.key,
    required this.scope,
    required this.canEditTarget,
  });

  final TabanScope scope;
  final bool canEditTarget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tabanFinanceProvider(scope));
    final data = async.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          index: '03',
          title: 'تصویر مالی',
          subtitle: 'درآمد، طرح‌ها، وصول و پیش‌بینی',
          tone: TabanSectionTone.finance,
        ),
        const SizedBox(height: 12),
        TabanRefreshBar(active: async.isLoading && data != null),
        const SizedBox(height: 16),
        if (data != null)
          _FinanceBody(
            data: data,
            canEditTarget: canEditTarget,
            onEditTarget: () => editRevenueTarget(
              context: context,
              ref: ref,
              scope: scope,
              current: data.revenueVsTarget?.target,
            ),
          )
        else if (async.isLoading)
          const _FinanceSkeleton()
        else
          ErrorCard(
            message: async.hasError
                ? tabanErrorText(async.error!)
                : 'دریافت اطلاعات ناموفق بود',
            onRetry: () =>
                ref.read(tabanFinanceProvider(scope).notifier).refresh(),
          ),
      ],
    );
  }
}

class _FinanceBody extends StatelessWidget {
  const _FinanceBody({
    required this.data,
    required this.canEditTarget,
    required this.onEditTarget,
  });

  final TabanFinance data;
  final bool canEditTarget;
  final VoidCallback onEditTarget;

  @override
  Widget build(BuildContext context) {
    final forecast = data.forecast;
    final showForecast = forecast != null && forecast.target != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSplit(
          spans: const [7, 5],
          children: [
            _RevenueCard(
              revenue: data.revenueVsTarget,
              canEdit: canEditTarget,
              onEdit: onEditTarget,
            ),
            _WaterfallCard(items: data.waterfall),
          ],
        ),
        const SizedBox(height: 16),
        _PlansBlock(data: data),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [7, 5],
          children: [
            _LeadersCard(rows: data.leaderboard),
            _DiscountCard(
              codes: data.discountCodes,
              unused: data.unusedSessionsByPlan,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [7, 5],
          children: [
            _InvoicesCard(rows: data.invoices, total: data.invoicesTotalAmount),
            _PaymentsCard(payments: data.payments),
          ],
        ),
        if (showForecast) ...[
          const SizedBox(height: 16),
          _ForecastBanner(forecast: forecast),
        ],
      ],
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({
    required this.revenue,
    required this.canEdit,
    required this.onEdit,
  });

  final TabanRevenueVsTarget? revenue;
  final bool canEdit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final data = revenue;
    return DashCard(
      title: 'درآمد در برابر هدف',
      subtitle: data?.target == null
          ? 'هدف این ماه ثبت نشده'
          : 'تحقق ${faNum(data?.progressPct ?? 0)}٪ · روز ${faNum(data?.daysPassed ?? 0)} از ${faNum(data?.daysTotal ?? 0)}',
      trailing: canEdit
          ? PopupMenuButton<String>(
              tooltip: 'هدف درآمد',
              icon: const Icon(
                Icons.tune_rounded,
                size: 18,
                color: TabanTheme.muted,
              ),
              onSelected: (value) {
                if (value == 'edit') onEdit();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(
                    'تنظیم هدف ماه',
                    style: TabanTheme.ts(13, FontWeight.w600, TabanTheme.text),
                  ),
                ),
              ],
            )
          : null,
      child: data == null
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data.toDate != null)
                  Text(
                    faMoneyMillions(data.toDate!),
                    style: TabanTheme.ts(22, FontWeight.w800, TabanTheme.text),
                  ),
                const SizedBox(height: 8),
                if (data.daily.isEmpty && data.projection.isEmpty)
                  const EmptyHint()
                else
                  AreaLineChart(
                    height: 200,
                    targetY: data.target == null
                        ? null
                        : data.target! / 1000000,
                    formatY: (value) => faMillionsCore(value * 1000000),
                    series: [
                      if (data.daily.isNotEmpty)
                        AreaLineSeries(
                          name: 'تحقق‌یافته',
                          color: TabanTheme.primary,
                          spots: [
                            for (final point in data.daily)
                              AreaSpot(
                                point.day.toDouble(),
                                point.cumulative / 1000000,
                              ),
                          ],
                        ),
                      if (data.projection.isNotEmpty)
                        AreaLineSeries(
                          name: 'پیش‌بینی',
                          color: TabanTheme.blue,
                          dashed: true,
                          fill: false,
                          spots: [
                            for (final point in data.projection)
                              AreaSpot(
                                point.day.toDouble(),
                                point.cumulative / 1000000,
                              ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _WaterfallCard extends StatelessWidget {
  const _WaterfallCard({required this.items});

  final List<TabanWaterfallItem>? items;

  @override
  Widget build(BuildContext context) {
    final rows = items;
    return DashCard(
      title: 'ترکیب درآمد',
      subtitle: 'میلیون تومان',
      child: rows == null || rows.isEmpty
          ? const EmptyHint()
          : WaterfallChart(
              bars: [
                for (final item in rows)
                  WaterfallBar(
                    label: item.key,
                    value: item.value,
                    kind: item.kind,
                  ),
              ],
            ),
    );
  }
}

class _PlansBlock extends StatelessWidget {
  const _PlansBlock({required this.data});

  final TabanFinance data;

  @override
  Widget build(BuildContext context) {
    final plans = data.plans;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'طرح‌های مراقبت',
              style: TabanTheme.ts(15, FontWeight.w800, TabanTheme.text),
            ),
            const Spacer(),
            if (data.activeSubscriptionsTotal != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: StatusChip(
                  label: '${faNum(data.activeSubscriptionsTotal!)} اشتراک فعال',
                  color: TabanTheme.primary,
                ),
              ),
            if (data.unusedSessionsTotal != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: StatusChip(
                  label: '${faNum(data.unusedSessionsTotal!)} جلسه مانده',
                  color: TabanTheme.orange,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (plans == null || plans.isEmpty)
          const DashCard(child: EmptyHint())
        else
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: plans.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _PlanTile(
                plan: plans[index],
                color: TabanTheme.series(index),
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.plan, required this.color});

  final TabanPlanCard plan;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [color, Color.lerp(color, TabanTheme.deep, 0.45)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(15, FontWeight.w800, Colors.white),
          ),
          if (plan.type.isNotEmpty)
            Text(
              plan.type,
              style: TabanTheme.ts(
                11,
                FontWeight.w600,
                Colors.white.withValues(alpha: 0.85),
              ),
            ),
          const Spacer(),
          Text(
            faMoney(plan.price),
            style: TabanTheme.ts(13, FontWeight.w700, Colors.white),
          ),
          Text(
            '${faNum(plan.soldThisMonth)} فروش · ${faNum(plan.activeSubscribers)} فعال',
            style: TabanTheme.ts(
              11,
              FontWeight.w500,
              Colors.white.withValues(alpha: 0.9),
            ),
          ),
          if (plan.spark.isNotEmpty)
            Sparkline(values: plan.spark, color: Colors.white, height: 28),
        ],
      ),
    );
  }
}

class _LeadersCard extends StatelessWidget {
  const _LeadersCard({required this.rows});

  final List<TabanLeader>? rows;

  @override
  Widget build(BuildContext context) {
    final data = rows;
    return DashCard(
      title: 'رتبه‌بندی مشاوران',
      subtitle: 'جلسه، استفاده از ظرفیت و درآمد',
      child: data == null || data.isEmpty
          ? const EmptyHint()
          : Column(
              children: [for (final row in data.take(8)) _LeaderRow(row: row)],
            ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.row});

  final TabanLeader row;

  @override
  Widget build(BuildContext context) {
    final medal = switch (row.rank) {
      1 => TabanTheme.orange,
      2 => TabanTheme.blue,
      3 => TabanTheme.purple,
      _ => TabanTheme.muted,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Text(
              faNum(row.rank),
              style: TabanTheme.ts(12, FontWeight.w800, medal),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(13, FontWeight.w700, TabanTheme.text),
                ),
                Text(
                  '${row.role} · ${faFixed(row.rating, 1)} ★',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: ProgressRow(
              label: '${faNum(row.sessions)} جلسه',
              valueLabel: '${faNum(row.utilizationPct)}٪',
              progress: row.utilizationPct / 100,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            faMillionsCore(row.revenue),
            style: TabanTheme.ts(12, FontWeight.w800, TabanTheme.deep),
          ),
        ],
      ),
    );
  }
}

class _DiscountCard extends StatelessWidget {
  const _DiscountCard({required this.codes, required this.unused});

  final List<TabanDiscountCode>? codes;
  final List<TabanPlanSessions>? unused;

  @override
  Widget build(BuildContext context) {
    return DashCard(
      title: 'کدهای تخفیف',
      subtitle: 'مصرف در برابر سقف',
      child: codes == null && unused == null
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (codes == null || codes!.isEmpty)
                  const EmptyHint()
                else
                  for (final code in codes!)
                    ProgressRow(
                      label: code.code,
                      caption: code.description,
                      valueLabel: code.limit == null
                          ? faNum(code.used)
                          : '${faNum(code.used)}/${faNum(code.limit!)}',
                      progress: code.limit == null || code.limit == 0
                          ? 0
                          : code.used / code.limit!,
                      color: TabanTheme.orange,
                    ),
                if (unused != null && unused!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'جلسه استفاده‌نشده',
                    style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.text),
                  ),
                  for (final row in unused!)
                    ProgressRow(
                      label: row.plan,
                      valueLabel: faNum(row.sessions),
                      progress: _unusedShare(row.sessions, unused!),
                      color: TabanTheme.deep,
                    ),
                ],
              ],
            ),
    );
  }
}

class _InvoicesCard extends StatelessWidget {
  const _InvoicesCard({required this.rows, required this.total});

  final List<TabanInvoice>? rows;
  final num? total;

  @override
  Widget build(BuildContext context) {
    final data = rows;
    final shown = data?.take(6).toList() ?? const <TabanInvoice>[];
    return DashCard(
      title: 'فاکتورها',
      subtitle: total == null ? null : 'جمع ${faMoney(total!)}',
      onTap: () => context.go('/accounting/invoices'),
      child: data == null || data.isEmpty
          ? const EmptyHint()
          : Column(
              children: [
                for (final invoice in shown) _InvoiceRow(invoice: invoice),
                if (data.length > shown.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${faNum(data.length - shown.length)} مورد دیگر',
                      style: TabanTheme.ts(
                        12,
                        FontWeight.w600,
                        TabanTheme.muted,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.invoice});

  final TabanInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final (label, color) = _invoiceStatus(invoice.status);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(13, FontWeight.w800, TabanTheme.text),
                ),
                Text(
                  [
                    invoice.party,
                    invoice.item,
                    faDayLabel(invoice.dueDate),
                  ].where((e) => e.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            faMoney(invoice.amount),
            style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.text),
          ),
          const SizedBox(width: 8),
          StatusChip(label: label, color: color),
        ],
      ),
    );
  }
}

class _PaymentsCard extends StatelessWidget {
  const _PaymentsCard({required this.payments});

  final TabanPayments? payments;

  @override
  Widget build(BuildContext context) {
    final data = payments;
    return DashCard(
      title: 'وصول',
      subtitle: 'روش پرداخت و نرخ برگشت',
      child: data == null
          ? const EmptyHint()
          : Column(
              children: [
                Row(
                  children: [
                    RingGauge(
                      score: (data.collectionRate ?? 0).round().clamp(0, 100),
                      label: 'وصول',
                      size: 92,
                      color: TabanTheme.primary,
                      trackColor: TabanTheme.border,
                      valueColor: TabanTheme.text,
                      labelColor: TabanTheme.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (data.collected != null)
                            Text(
                              'وصول‌شده ${faMoney(data.collected!)}',
                              style: TabanTheme.ts(
                                12,
                                FontWeight.w700,
                                TabanTheme.text,
                              ),
                            ),
                          if (data.pending != null)
                            Text(
                              'مانده ${faMoney(data.pending!)}',
                              style: TabanTheme.ts(
                                12,
                                FontWeight.w600,
                                TabanTheme.muted,
                              ),
                            ),
                          if (data.avgInvoice != null)
                            Text(
                              'میانگین فاکتور ${faMoney(data.avgInvoice!)}',
                              style: TabanTheme.ts(
                                12,
                                FontWeight.w600,
                                TabanTheme.muted,
                              ),
                            ),
                          if (data.refundRate != null)
                            Text(
                              'برگشت ${faFixed(data.refundRate!, 1)}٪',
                              style: TabanTheme.ts(
                                12,
                                FontWeight.w700,
                                TabanTheme.red,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < data.methods.length; i++)
                  ProgressRow(
                    label: data.methods[i].name,
                    valueLabel: '${faNum(data.methods[i].pct)}٪',
                    progress: data.methods[i].pct / 100,
                    color: TabanTheme.series(i),
                  ),
              ],
            ),
    );
  }
}

class _ForecastBanner extends StatelessWidget {
  const _ForecastBanner({required this.forecast});

  final TabanForecast forecast;

  @override
  Widget build(BuildContext context) {
    final bits = <String>[
      if (forecast.projectedEnd != null)
        'پایان ماه حدود ${faMoneyMillions(forecast.projectedEnd!)}',
      if (forecast.pct != null) '${faNum(forecast.pct!)}٪ هدف',
      if (forecast.gap != null) 'فاصله ${faMoney(forecast.gap!)}',
      if (forecast.daysLeft != null) '${faNum(forecast.daysLeft!)} روز مانده',
      if (forecast.neededUnits != null && forecast.bestPlanName != null)
        'حدود ${faNum(forecast.neededUnits!)} واحد از ${forecast.bestPlanName}',
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [TabanTheme.deep, TabanTheme.primary],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'پیش‌بینی پایان ماه',
            style: TabanTheme.ts(16, FontWeight.w800, Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            bits.join(' · '),
            style: TabanTheme.ts(
              13,
              FontWeight.w600,
              Colors.white.withValues(alpha: 0.92),
              height: 1.5,
            ),
          ),
          if (forecast.bestPlanPrice != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'قیمت طرح منتخب ${faMoney(forecast.bestPlanPrice!)}',
                style: TabanTheme.ts(
                  12,
                  FontWeight.w500,
                  Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FinanceSkeleton extends StatelessWidget {
  const _FinanceSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        TabanSplit(
          spans: [7, 5],
          children: [SkeletonCard(height: 280), SkeletonCard(height: 280)],
        ),
        SizedBox(height: 16),
        SkeletonCard(height: 168),
        SizedBox(height: 16),
        TabanSplit(
          spans: [7, 5],
          children: [SkeletonCard(height: 240), SkeletonCard(height: 240)],
        ),
      ],
    );
  }
}

class _TargetForm extends StatefulWidget {
  const _TargetForm({required this.initial, required this.onAmount});

  final int? initial;
  final ValueChanged<int?> onAmount;

  @override
  State<_TargetForm> createState() => _TargetFormState();
}

class _TargetFormState extends State<_TargetForm> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initial?.toString() ?? '',
  );

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(
      () => widget.onAmount(int.tryParse(enDigits(_ctrl.text))),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KitTextField(
      controller: _ctrl,
      label: 'مبلغ هدف (تومان)',
      icon: Icons.flag_outlined,
      keyboardType: TextInputType.number,
      ltr: true,
      hint: 'به تومان',
    );
  }
}

Future<void> editRevenueTarget({
  required BuildContext context,
  required WidgetRef ref,
  required TabanScope scope,
  required num? current,
}) async {
  var amount = current?.round();
  final busy = ValueNotifier(false);
  final page = context;
  var saved = false;
  try {
    saved =
        await showAdminDialog<bool>(
          page,
          title: 'هدف درآمد ماه',
          subtitle: 'مبلغ را به تومان وارد کنید',
          icon: Icons.flag_outlined,
          width: 520,
          height: 340,
          body: _TargetForm(
            initial: amount,
            onAmount: (value) => amount = value,
          ),
          actions: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(page, rootNavigator: true).pop(false),
            ),
            const SizedBox(width: 10),
            ValueListenableBuilder<bool>(
              valueListenable: busy,
              builder: (context, loading, _) {
                return KitPrimaryButton(
                  label: 'ذخیره',
                  width: 132,
                  loading: loading,
                  icon: Icons.check_rounded,
                  onPressed: () async {
                    final value = amount;
                    if (value == null || value < 0) {
                      ToastService().showError(page, 'مبلغ معتبر وارد کنید');
                      return;
                    }
                    busy.value = true;
                    try {
                      final jalali = Jalali.now();
                      await ref
                          .read(tabanDashboardApiProvider)
                          .putRevenueTarget(
                            scope: scope,
                            jalaliYear: jalali.year,
                            jalaliMonth: jalali.month,
                            amountToman: value,
                          );
                      if (page.mounted) {
                        Navigator.of(page, rootNavigator: true).pop(true);
                      }
                    } catch (error) {
                      busy.value = false;
                      if (page.mounted) {
                        ToastService().showError(page, tabanErrorText(error));
                      }
                    }
                  },
                );
              },
            ),
          ],
        ) ??
        false;
  } finally {
    busy.dispose();
  }
  if (saved && page.mounted) {
    await ref.read(tabanFinanceProvider(scope).notifier).refresh();
  }
}

String enDigits(String raw) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final buf = StringBuffer();
  for (final ch in raw.split('')) {
    final faIndex = fa.indexOf(ch);
    if (faIndex >= 0) {
      buf.write(faIndex);
      continue;
    }
    final arIndex = ar.indexOf(ch);
    if (arIndex >= 0) {
      buf.write(arIndex);
      continue;
    }
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) buf.write(ch);
  }
  return buf.toString();
}

double _unusedShare(int sessions, List<TabanPlanSessions> rows) {
  var maxSessions = 1;
  for (final row in rows) {
    if (row.sessions > maxSessions) maxSessions = row.sessions;
  }
  return sessions / maxSessions;
}

(String, Color) _invoiceStatus(String status) => switch (status) {
  'overdue' => ('سررسید گذشته', TabanTheme.red),
  'paid' => ('پرداخت‌شده', TabanTheme.primary),
  'pending' || 'open' => ('در انتظار', TabanTheme.orange),
  'draft' => ('پیش‌نویس', TabanTheme.muted),
  _ => (status.isEmpty ? 'نامشخص' : status, TabanTheme.muted),
};
