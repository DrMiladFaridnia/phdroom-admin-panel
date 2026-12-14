import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_providers.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/area_line_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/donut_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/empty_hint.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/error_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/funnel.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/initials_avatar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/progress_row.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/seat_dots.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_header.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/skeleton_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/sparkline.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/stacked_bar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/status_chip.dart';

class SectionClinical extends ConsumerWidget {
  const SectionClinical({super.key, required this.scope});

  final TabanScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tabanClinicalProvider(scope));
    final data = async.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          index: '02',
          title: 'مسیر بالینی',
          subtitle: 'قیف پذیرش تا ترخیص، ارزیابی و برنامه درمان',
          tone: TabanSectionTone.clinical,
        ),
        const SizedBox(height: 12),
        TabanRefreshBar(active: async.isLoading && data != null),
        const SizedBox(height: 16),
        if (data != null)
          _ClinicalBody(data: data)
        else if (async.isLoading)
          const _ClinicalSkeleton()
        else
          ErrorCard(
            message: async.hasError
                ? tabanErrorText(async.error!)
                : 'دریافت اطلاعات ناموفق بود',
            onRetry: () =>
                ref.read(tabanClinicalProvider(scope).notifier).refresh(),
          ),
      ],
    );
  }
}

class _ClinicalBody extends StatelessWidget {
  const _ClinicalBody({required this.data});

  final TabanClinical data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSplit(
          spans: const [7, 5],
          children: [
            _FunnelCard(funnel: data.funnel),
            _NewClientsCard(
              points: data.newClients12m,
              delta: data.newClientsDelta,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [4, 4, 4],
          children: [
            _CasesCard(status: data.caseStatus),
            _AssessCard(assessments: data.assessments),
            _PlansCard(plans: data.carePlans),
          ],
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [4, 4, 4],
          children: [
            _ReferralsCard(referrals: data.referrals),
            _MixCard(data: data),
            _AttentionCard(
              items: data.attentionList,
              total: data.attentionTotal,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _WorkshopsCard(
          items: data.workshopsUpcoming,
          avgFill: data.workshopsAvgFillPct,
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [7, 5],
          children: [
            _WeeklyCard(
              weeks: data.weeklySessions,
              growth: data.weeklyGrowthPct,
            ),
            _WaitCard(rows: data.waitByService),
          ],
        ),
      ],
    );
  }
}

class _FunnelCard extends StatelessWidget {
  const _FunnelCard({required this.funnel});

  final TabanFunnel? funnel;

  @override
  Widget build(BuildContext context) {
    final data = funnel;
    return DashCard(
      title: 'قیف مراجع',
      subtitle: 'از مراجعه تا ترخیص',
      child: data == null || data.stages.isEmpty
          ? const EmptyHint()
          : LayoutBuilder(
              builder: (context, constraints) {
                final chart = FunnelChart(
                  conversions: data.stepConversion,
                  stages: [
                    for (final stage in data.stages)
                      FunnelStageData(label: stage.key, count: stage.count),
                  ],
                );
                final stats = _FunnelStats(funnel: data);
                if (constraints.maxWidth < 460) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [chart, const SizedBox(height: 12), stats],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: chart),
                    const SizedBox(width: 12),
                    SizedBox(width: 150, child: stats),
                  ],
                );
              },
            ),
    );
  }
}

class _FunnelStats extends StatelessWidget {
  const _FunnelStats({required this.funnel});

  final TabanFunnel funnel;

  @override
  Widget build(BuildContext context) {
    final drop = funnel.biggestDrop;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'تبدیل کل',
          style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.muted),
        ),
        Text(
          funnel.totalConversion == null
              ? '—'
              : '${faNum(funnel.totalConversion!)}٪',
          style: TabanTheme.ts(22, FontWeight.w800, TabanTheme.text),
        ),
        if (funnel.avgDaysToDischarge != null) ...[
          const SizedBox(height: 8),
          Text(
            'میانگین تا ترخیص ${faNum(funnel.avgDaysToDischarge!)} روز',
            style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
          ),
        ],
        if (drop != null && (drop.from.isNotEmpty || drop.to.isNotEmpty)) ...[
          const SizedBox(height: 8),
          Text(
            'بیشترین ریزش',
            style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.muted),
          ),
          Text(
            '${drop.from} → ${drop.to} · ${faNum(drop.pct)}٪',
            style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.red),
          ),
        ],
      ],
    );
  }
}

class _NewClientsCard extends StatelessWidget {
  const _NewClientsCard({required this.points, required this.delta});

  final List<TabanMonthClients>? points;
  final num? delta;

  @override
  Widget build(BuildContext context) {
    final rows = points;
    return DashCard(
      title: 'مراجعان جدید',
      subtitle: 'دوازده ماه',
      trailing: delta == null
          ? null
          : StatusChip(
              label: '${faSigned(delta!)} ماه قبل',
              color: delta! >= 0 ? TabanTheme.primary : TabanTheme.red,
            ),
      child: rows == null || rows.isEmpty
          ? const EmptyHint()
          : AreaLineChart(
              height: 180,
              series: [
                AreaLineSeries(
                  name: 'مراجع جدید',
                  color: TabanTheme.primary,
                  spots: [
                    for (var i = 0; i < rows.length; i++)
                      AreaSpot(
                        i.toDouble(),
                        rows[i].newClients.toDouble(),
                        label: _monthTick(rows[i].month),
                      ),
                  ],
                ),
                AreaLineSeries(
                  name: 'پرونده',
                  color: TabanTheme.blue,
                  spots: [
                    for (var i = 0; i < rows.length; i++)
                      AreaSpot(i.toDouble(), rows[i].openedCase.toDouble()),
                  ],
                ),
              ],
              formatX: (value) {
                final i = value.round();
                if (i < 0 || i >= rows.length) return '';
                return _monthTick(rows[i].month);
              },
            ),
    );
  }
}

class _CasesCard extends StatelessWidget {
  const _CasesCard({required this.status});

  final TabanCaseStatus? status;

  @override
  Widget build(BuildContext context) {
    final data = status;
    return DashCard(
      title: 'وضعیت پرونده',
      child: data == null
          ? const EmptyHint()
          : DonutChart(
              centerValue: faNum(data.total),
              centerLabel: 'کل',
              slices: [
                DonutSlice(
                  label: 'باز',
                  value: data.open,
                  color: TabanTheme.primary,
                ),
                DonutSlice(
                  label: 'معلق',
                  value: data.suspended,
                  color: TabanTheme.orange,
                ),
                DonutSlice(
                  label: 'انتقال',
                  value: data.transferred,
                  color: TabanTheme.blue,
                ),
                DonutSlice(
                  label: 'بسته',
                  value: data.closed,
                  color: TabanTheme.muted,
                ),
              ],
            ),
    );
  }
}

class _AssessCard extends StatelessWidget {
  const _AssessCard({required this.assessments});

  final TabanAssessments? assessments;

  @override
  Widget build(BuildContext context) {
    final data = assessments;
    return DashCard(
      title: 'ارزیابی‌ها',
      subtitle: 'میانگین نمره و ابزارها',
      child: data == null
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      data.avgScore == null ? '—' : faNum(data.avgScore!),
                      style: TabanTheme.ts(
                        28,
                        FontWeight.w800,
                        TabanTheme.text,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (data.deltaWeeks != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${faSigned(data.deltaWeeks!)} در هفته‌ها',
                          style: TabanTheme.ts(
                            12,
                            FontWeight.w700,
                            data.deltaWeeks! >= 0
                                ? TabanTheme.primary
                                : TabanTheme.red,
                          ),
                        ),
                      ),
                  ],
                ),
                if (data.trend.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Sparkline(
                    values: data.trend,
                    color: TabanTheme.purple,
                    height: 36,
                  ),
                ],
                if (data.instruments.isEmpty)
                  const EmptyHint()
                else
                  for (final item in data.instruments)
                    ProgressRow(
                      label: item.name,
                      valueLabel:
                          '${faNum(item.completed)}/${faNum(item.assigned)}',
                      progress: item.assigned <= 0
                          ? 0
                          : item.completed / item.assigned,
                      color: TabanTheme.purple,
                    ),
              ],
            ),
    );
  }
}

class _PlansCard extends StatelessWidget {
  const _PlansCard({required this.plans});

  final TabanCarePlans? plans;

  @override
  Widget build(BuildContext context) {
    final data = plans;
    return DashCard(
      title: 'برنامه درمان',
      subtitle: 'هدف‌ها به تفکیک مشاور',
      child: data == null
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  faNum(data.activePlans),
                  style: TabanTheme.ts(
                    28,
                    FontWeight.w800,
                    TabanTheme.text,
                    height: 1,
                  ),
                ),
                Text(
                  'برنامه فعال',
                  style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.muted),
                ),
                const SizedBox(height: 8),
                if (data.goalsAchievedPct != null)
                  ProgressRow(
                    label: 'اهداف محقق',
                    valueLabel: '${faNum(data.goalsAchievedPct!)}٪',
                    progress: data.goalsAchievedPct! / 100,
                  ),
                Text(
                  '${faNum(data.overdueGoals)} هدف عقب‌افتاده از ${faNum(data.totalGoals)}',
                  style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.orange),
                ),
                const SizedBox(height: 8),
                if (data.perCounselor.isEmpty)
                  const EmptyHint(padding: EdgeInsets.symmetric(vertical: 8))
                else
                  for (final row in data.perCounselor.take(5))
                    _CounselorBar(row: row),
              ],
            ),
    );
  }
}

class _CounselorBar extends StatelessWidget {
  const _CounselorBar({required this.row});

  final TabanCounselorGoals row;

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      if (row.achieved > 0)
        Expanded(
          flex: row.achieved,
          child: const ColoredBox(color: TabanTheme.primary),
        ),
      if (row.inProgress > 0)
        Expanded(
          flex: row.inProgress,
          child: const ColoredBox(color: TabanTheme.blue),
        ),
      if (row.stopped > 0)
        Expanded(
          flex: row.stopped,
          child: const ColoredBox(color: TabanTheme.orange),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 8,
              child: parts.isEmpty
                  ? const ColoredBox(color: TabanTheme.border)
                  : Row(children: parts),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferralsCard extends StatelessWidget {
  const _ReferralsCard({required this.referrals});

  final TabanReferrals? referrals;

  @override
  Widget build(BuildContext context) {
    final data = referrals;
    return DashCard(
      title: 'ارجاع‌ها',
      child: data == null
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Count(
                        label: 'ورودی',
                        value: data.incoming,
                        color: TabanTheme.primary,
                      ),
                    ),
                    Expanded(
                      child: _Count(
                        label: 'خروجی',
                        value: data.outgoing,
                        color: TabanTheme.purple,
                      ),
                    ),
                  ],
                ),
                if (data.sources.isEmpty && data.destinations.isEmpty)
                  const EmptyHint()
                else ...[
                  for (final item in data.sources.take(4))
                    ProgressRow(
                      label: item.name,
                      valueLabel: faNum(item.count),
                      progress: _share(item.count, data.sources),
                      color: TabanTheme.primary,
                    ),
                  for (final item in data.destinations.take(4))
                    ProgressRow(
                      label: item.name,
                      valueLabel: faNum(item.count),
                      progress: _share(item.count, data.destinations),
                      color: TabanTheme.purple,
                    ),
                ],
              ],
            ),
    );
  }
}

class _MixCard extends StatelessWidget {
  const _MixCard({required this.data});

  final TabanClinical data;

  @override
  Widget build(BuildContext context) {
    final mix = data.serviceMix;
    final ages = data.ageBuckets;
    final hasModality = data.inPersonCount != null || data.onlineCount != null;
    final missing = mix == null && ages == null && !hasModality;
    return DashCard(
      title: 'ترکیب خدمات',
      subtitle: 'نوع خدمت، سن و شیوه',
      child: missing
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mix == null)
                  const EmptyHint(padding: EdgeInsets.symmetric(vertical: 8))
                else if (mix.isEmpty)
                  const EmptyHint(padding: EdgeInsets.symmetric(vertical: 8))
                else
                  for (var i = 0; i < mix.length; i++)
                    ProgressRow(
                      label: mix[i].category,
                      valueLabel: '${faNum(mix[i].pct)}٪',
                      progress: mix[i].pct / 100,
                      color: TabanTheme.series(i),
                    ),
                if (ages != null && ages.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'گروه سنی',
                    style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.text),
                  ),
                  for (final entry in ages.entries)
                    ProgressRow(
                      label: entry.key,
                      valueLabel: '${faNum(entry.value)}٪',
                      progress: entry.value / 100,
                      color: TabanTheme.deep,
                    ),
                ],
                if (hasModality) ...[
                  const SizedBox(height: 6),
                  _ModalityBar(
                    inPerson: data.inPersonCount ?? 0,
                    online: data.onlineCount ?? 0,
                  ),
                ],
              ],
            ),
    );
  }
}

class _ModalityBar extends StatelessWidget {
  const _ModalityBar({required this.inPerson, required this.online});

  final int inPerson;
  final int online;

  @override
  Widget build(BuildContext context) {
    final total = inPerson + online;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'حضوری ${faNum(inPerson)} · آنلاین ${faNum(online)}',
          style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 8,
            child: total == 0
                ? const ColoredBox(color: TabanTheme.border)
                : Row(
                    children: [
                      if (inPerson > 0)
                        Expanded(
                          flex: inPerson,
                          child: const ColoredBox(color: TabanTheme.primary),
                        ),
                      if (online > 0)
                        Expanded(
                          flex: online,
                          child: const ColoredBox(color: TabanTheme.blue),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.items, required this.total});

  final List<TabanAttention>? items;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final rows = items;
    return DashCard(
      title: 'نیاز به توجه',
      subtitle: total == null ? null : '${faNum(total!)} مراجع',
      child: rows == null || rows.isEmpty
          ? const EmptyHint()
          : Column(
              children: [
                for (final item in rows.take(6))
                  InkWell(
                    onTap: () => context.go('/profiles/clients'),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          InitialsAvatar(
                            initials: item.initials,
                            name: item.name,
                            color: _levelColor(item.level),
                            size: 34,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TabanTheme.ts(
                                    13,
                                    FontWeight.w700,
                                    TabanTheme.text,
                                  ),
                                ),
                                Text(
                                  item.reason,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TabanTheme.ts(
                                    11,
                                    FontWeight.w500,
                                    TabanTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label: item.level,
                            color: _levelColor(item.level),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _WorkshopsCard extends StatelessWidget {
  const _WorkshopsCard({required this.items, required this.avgFill});

  final List<TabanWorkshop>? items;
  final num? avgFill;

  @override
  Widget build(BuildContext context) {
    final rows = items;
    return DashCard(
      title: 'کارگاه‌های پیش‌رو',
      subtitle: avgFill == null ? null : 'میانگین پر شدن ${faNum(avgFill!)}٪',
      child: rows == null || rows.isEmpty
          ? const EmptyHint()
          : SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = rows[index];
                  return SizedBox(
                    width: 250,
                    child: Material(
                      color: const Color(0xFFF7FBFA),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.go('/calendar-scheduling'),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TabanTheme.ts(
                                  14,
                                  FontWeight.w800,
                                  TabanTheme.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.instructor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TabanTheme.ts(
                                  12,
                                  FontWeight.w600,
                                  TabanTheme.muted,
                                ),
                              ),
                              Text(
                                faWhen(item.start),
                                style: TabanTheme.ts(
                                  11,
                                  FontWeight.w500,
                                  TabanTheme.muted,
                                ),
                              ),
                              const Spacer(),
                              SeatDots(
                                filled: item.filled,
                                capacity: item.capacity,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${faNum(item.fillPct)}٪ پر شده',
                                style: TabanTheme.ts(
                                  12,
                                  FontWeight.w700,
                                  TabanTheme.deep,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({required this.weeks, required this.growth});

  final List<TabanWeekSessions>? weeks;
  final num? growth;

  @override
  Widget build(BuildContext context) {
    final rows = weeks;
    final names = <String>[];
    if (rows != null) {
      for (final week in rows) {
        for (final key in week.byCategory.keys) {
          if (!names.contains(key)) names.add(key);
        }
      }
    }
    return DashCard(
      title: 'جلسات هفتگی',
      subtitle: 'به تفکیک نوع خدمت',
      trailing: growth == null
          ? null
          : StatusChip(
              label: '${faSigned(growth!)}٪',
              color: growth! >= 0 ? TabanTheme.primary : TabanTheme.red,
            ),
      child: rows == null || rows.isEmpty
          ? const EmptyHint()
          : StackedBarChart(
              groups: [
                for (final week in rows)
                  StackedBarGroup(
                    label: faNum(week.weekNo),
                    segments: [
                      for (var i = 0; i < names.length; i++)
                        StackSegment(
                          label: names[i],
                          value: week.byCategory[names[i]] ?? 0,
                          color:
                              TabanTheme.category(names[i]) ==
                                  TabanTheme.primary
                              ? TabanTheme.series(i)
                              : TabanTheme.category(names[i]),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _WaitCard extends StatelessWidget {
  const _WaitCard({required this.rows});

  final List<TabanWaitService>? rows;

  @override
  Widget build(BuildContext context) {
    final data = rows;
    return DashCard(
      title: 'انتظار به تفکیک خدمت',
      subtitle: 'میانگین روز در برابر هدف',
      child: data == null || data.isEmpty
          ? const EmptyHint()
          : Column(
              children: [
                for (final row in data)
                  ProgressRow(
                    label: row.category,
                    valueLabel:
                        '${faFixed(row.avgDays, row.avgDays == row.avgDays.roundToDouble() ? 0 : 1)} روز',
                    progress: row.targetDays <= 0
                        ? 0
                        : row.avgDays / row.targetDays,
                    color: row.targetDays > 0 && row.avgDays > row.targetDays
                        ? TabanTheme.red
                        : TabanTheme.primary,
                    caption: 'هدف ${faNum(row.targetDays)} روز',
                  ),
              ],
            ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          faNum(value),
          style: TabanTheme.ts(26, FontWeight.w800, color, height: 1),
        ),
        Text(
          label,
          style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.muted),
        ),
      ],
    );
  }
}

class _ClinicalSkeleton extends StatelessWidget {
  const _ClinicalSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        TabanSplit(
          spans: [7, 5],
          children: [SkeletonCard(height: 260), SkeletonCard(height: 260)],
        ),
        SizedBox(height: 16),
        TabanSplit(
          spans: [4, 4, 4],
          children: [
            SkeletonCard(height: 220),
            SkeletonCard(height: 220),
            SkeletonCard(height: 220),
          ],
        ),
        SizedBox(height: 16),
        SkeletonCard(height: 180),
      ],
    );
  }
}

String _monthTick(String month) {
  final bits = month.split('-');
  if (bits.length >= 2) return faDigits(bits.last);
  return faDigits(month);
}

double _share(int count, List<TabanNamedCount> rows) {
  var maxCount = 1;
  for (final row in rows) {
    if (row.count > maxCount) maxCount = row.count;
  }
  return count / maxCount;
}

Color _levelColor(String level) {
  if (level.contains('بالا')) return TabanTheme.red;
  if (level.contains('متوسط')) return TabanTheme.orange;
  if (level.contains('پایین')) return TabanTheme.primary;
  return TabanTheme.muted;
}
