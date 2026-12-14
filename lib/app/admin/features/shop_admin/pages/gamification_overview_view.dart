// داشبورد مرکزی گیمیفیکیشن — آمار واقعی از overview API.
// منطق کسب‌وکار تغییر نمی‌کند؛ فقط نمای تجمیعی برای مدیر.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/games_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class GamificationOverviewView extends StatefulWidget {
  const GamificationOverviewView({super.key});

  @override
  State<GamificationOverviewView> createState() =>
      _GamificationOverviewViewState();
}

class _GamificationOverviewViewState extends State<GamificationOverviewView> {
  final _api = GamesAdminService();
  GamificationOverviewModel? _data;
  bool _loading = true;
  String _error = '';
  bool _forbidden = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _forbidden = false;
    });
    try {
      final data = await _api.overview();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final forbidden = e is CommerceApiException && e.statusCode == 403;
      setState(() {
        _loading = false;
        _forbidden = forbidden;
        _error = forbidden
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : (e is CommerceApiException
                ? e.message
                : 'خطا در دریافت آمار گیمیفیکیشن');
      });
    }
  }

  String _fa(num? n) => NumberHelper.toPersian(n ?? 0);

  String _rewardLabel(String code) => switch (code) {
        'DISCOUNT' => 'کوپن تخفیف',
        'WALLET_CREDIT' => 'شارژ کیف پول',
        'COURSE' => 'دوره',
        'SUBSCRIPTION' => 'اشتراک',
        'ADDON' => 'افزودنی',
        'POINTS' => 'امتیاز',
        'FREE_SPIN' => 'شانس مجدد',
        'PHYSICAL' => 'فیزیکی',
        'NOTHING' => 'بدون جایزه',
        'COMPOSITE' => 'ترکیبی',
        'CUSTOM_QUOTA' => 'سهمیه',
        'TEST' => 'آزمون',
        _ => code,
      };

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final eng = d?.engagement ?? const {};
    final camp = d?.campaigns ?? const {};
    final budget = d?.budget ?? const {};
    final games = d?.games ?? const {};
    final wheels = d?.wheels ?? const {};
    final rewards = d?.rewards ?? const {};

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && d == null,
      emptyTitle: 'آماری موجود نیست',
      kpis: [
        AdminKpiData(
          label: 'کمپین فعال',
          value: _fa(d?.n(camp, 'active')),
          icon: Icons.campaign_outlined,
          tone: KpiTone.green,
          note: 'از ${_fa(d?.n(camp, 'total'))} کل',
          onTap: () => context.go('/campaigns/admin'),
        ),
        AdminKpiData(
          label: 'بازی فعال',
          value: _fa(d?.n(games, 'active')),
          icon: Icons.sports_esports_outlined,
          tone: KpiTone.blue,
          note: 'گردونه فعال: ${_fa(d?.n(wheels, 'active'))}',
          onTap: () => context.go('/games/admin'),
        ),
        AdminKpiData(
          label: 'شرکت‌کننده (تقریبی)',
          value: _fa(d?.n(eng, 'participants_approx')),
          icon: Icons.groups_outlined,
          tone: KpiTone.purple,
          note: 'بازی + گردونه',
        ),
        AdminKpiData(
          label: 'دفعات بازی/چرخش',
          value: _fa(
            (d?.n(eng, 'plays') ?? 0) + (d?.n(eng, 'spins') ?? 0),
          ),
          icon: Icons.casino_outlined,
          tone: KpiTone.teal,
          note:
              'برد: ${_fa((d?.n(eng, 'play_wins') ?? 0) + (d?.n(eng, 'spin_wins') ?? 0))}',
        ),
        AdminKpiData(
          label: 'جوایز اعطاشده',
          value: _fa(d?.n(eng, 'grants_awarded')),
          icon: Icons.card_giftcard_outlined,
          tone: KpiTone.orange,
          note: 'مصرف‌شده: ${_fa(d?.n(eng, 'grants_used'))}',
        ),
        AdminKpiData(
          label: 'بودجه باقی‌مانده',
          value: CommerceFormat.money(
            d?.n(budget, 'remaining') ?? 0,
            withUnit: false,
          ),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.pink,
          note:
              'مصرف: ${CommerceFormat.money(d?.n(budget, 'spent_total') ?? 0, withUnit: false)}',
        ),
        AdminKpiData(
          label: 'نزدیک به پایان',
          value: _fa(d?.n(camp, 'ending_soon')),
          icon: Icons.schedule_outlined,
          tone: KpiTone.orange,
          note: '۷ روز آینده',
          onTap: () => context.go('/campaigns/admin'),
        ),
        AdminKpiData(
          label: 'تحویل فیزیکی',
          value: _fa(d?.n(eng, 'pending_physical')),
          icon: Icons.local_shipping_outlined,
          tone: KpiTone.red,
          note: 'در انتظار تحویل',
          onTap: () => context.go('/wheels/admin/results'),
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: 'بروزرسانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
          if (!_forbidden) ...[
            AdminButton(
              label: 'کمپین‌ها',
              kind: AdminButtonKind.ghost,
              onPressed: () => context.go('/campaigns/admin'),
            ),
            AdminButton(
              label: 'بازی‌ها',
              kind: AdminButtonKind.ghost,
              onPressed: () => context.go('/games/admin'),
            ),
            AdminButton(
              label: 'گردونه‌ها',
              kind: AdminButtonKind.ghost,
              onPressed: () => context.go('/wheels/admin'),
            ),
            AdminButton(
              label: 'کاتالوگ جوایز',
              onPressed: () => context.go('/rewards/admin'),
            ),
          ],
        ],
      ),
      child: d == null
          ? const SizedBox.shrink()
          : LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 960;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _DailyCard(daily: d.daily)),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: _RewardDistCard(
                              rows: d.rewardDistribution,
                              labelOf: _rewardLabel,
                              rewardsTotal: d.n(rewards, 'active'),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _DailyCard(daily: d.daily),
                      const SizedBox(height: 16),
                      _RewardDistCard(
                        rows: d.rewardDistribution,
                        labelOf: _rewardLabel,
                        rewardsTotal: d.n(rewards, 'active'),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _EndingSoonCard(rows: d.endingSoon),
                    if ((d.notes['conversion_rate'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        d.notes['conversion_rate'].toString(),
                        style: AdminText.ts(
                          AdminText.caption,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.daily});

  final List<Map<String, dynamic>> daily;

  @override
  Widget build(BuildContext context) {
    final maxY = daily.fold<int>(1, (m, r) {
      final v = (r['plays'] as num? ?? 0).toInt() +
          (r['spins'] as num? ?? 0).toInt();
      return v > m ? v : m;
    });
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'روند ۱۴ روز اخیر (بازی + چرخش)',
            style: AdminText.ts(
              AdminText.sectionTitle,
              FontWeight.w800,
              AdminTokens.ink,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final r in daily)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _Bar(
                        value: (r['plays'] as num? ?? 0).toInt() +
                            (r['spins'] as num? ?? 0).toInt(),
                        max: maxY,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _LegendDot(color: AdminTokens.blue, label: 'فعالیت روزانه'),
              const Spacer(),
              Text(
                daily.isEmpty
                    ? '—'
                    : '${daily.first['date']} ← ${daily.last['date']}',
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w500,
                  AdminTokens.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.max});

  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final h = max <= 0 ? 0.0 : (value / max).clamp(0.05, 1.0) * 120;
    return Tooltip(
      message: NumberHelper.toPersian(value),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: value == 0 ? 4 : h,
          decoration: BoxDecoration(
            color: value == 0
                ? AdminTokens.border
                : AdminTokens.blue.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AdminText.ts(
            AdminText.caption,
            FontWeight.w600,
            AdminTokens.muted,
          ),
        ),
      ],
    );
  }
}

class _RewardDistCard extends StatelessWidget {
  const _RewardDistCard({
    required this.rows,
    required this.labelOf,
    required this.rewardsTotal,
  });

  final List<Map<String, dynamic>> rows;
  final String Function(String) labelOf;
  final int rewardsTotal;

  @override
  Widget build(BuildContext context) {
    final total = rows.fold<int>(
      0,
      (s, r) => s + (r['count'] as num? ?? 0).toInt(),
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'توزیع انواع جایزه در کاتالوگ',
            style: AdminText.ts(
              AdminText.sectionTitle,
              FontWeight.w800,
              AdminTokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'جوایز فعال: ${NumberHelper.toPersian(rewardsTotal)}',
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            Text(
              'هنوز جایزه‌ای در کاتالوگ تعریف نشده است.',
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w500,
                AdminTokens.muted,
              ),
            )
          else
            for (final r in rows.take(8)) ...[
              _DistRow(
                label: labelOf((r['reward_type'] ?? '').toString()),
                count: (r['count'] as num? ?? 0).toInt(),
                ratio: total == 0
                    ? 0
                    : (r['count'] as num? ?? 0).toInt() / total,
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _DistRow extends StatelessWidget {
  const _DistRow({
    required this.label,
    required this.count,
    required this.ratio,
  });

  final String label;
  final int count;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w600,
                  AdminTokens.ink,
                ),
              ),
            ),
            Text(
              NumberHelper.toPersian(count),
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w700,
                AdminTokens.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: ratio.clamp(0, 1),
            minHeight: 6,
            color: AdminTokens.blue,
            backgroundColor: AdminTokens.border,
          ),
        ),
      ],
    );
  }
}

class _EndingSoonCard extends StatelessWidget {
  const _EndingSoonCard({required this.rows});

  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'کمپین‌های نزدیک به پایان',
            style: AdminText.ts(
              AdminText.sectionTitle,
              FontWeight.w800,
              AdminTokens.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Text(
              'کمپین فعالی در ۷ روز آینده به پایان نمی‌رسد.',
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w500,
                AdminTokens.muted,
              ),
            )
          else
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => context.go('/campaigns/admin'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTokens.headerBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AdminTokens.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (r['title'] ?? '').toString(),
                                style: AdminText.ts(
                                  AdminText.field,
                                  FontWeight.w700,
                                  AdminTokens.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (r['code'] ?? '').toString(),
                                style: AdminText.ts(
                                  AdminText.caption,
                                  FontWeight.w500,
                                  AdminTokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          CommerceFormat.date(
                            DateTime.tryParse((r['ends_at'] ?? '').toString()),
                          ),
                          style: AdminText.ts(
                            AdminText.field,
                            FontWeight.w600,
                            AdminTokens.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
