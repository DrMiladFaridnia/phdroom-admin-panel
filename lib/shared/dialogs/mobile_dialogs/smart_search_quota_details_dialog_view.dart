// lib/app/shared/dialogs/mobile_dialogs/smart_search_quota_details_dialog_view.dart
//
// DIALOG 03 — «جزئیات سهمیه یک قابلیت» (Generic — SubscriptionFeatureUsageDialog)
// Smart Search فقط یک instance از این کامپوننت است (§8).
// همه مقادیر خام از بک‌اند می‌آیند (granted/bonus/carry_over/used/reserved/
// remaining/period) — فرانت چیزی محاسبه نمی‌کند (§55).
// داده null = حالت demo با مقادیر نمونه (route‌های تستی Dashboard نمی‌شکنند).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/feature_usage_labels.dart';

class _StatCardData {
  const _StatCardData({
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.iconColor,
    this.labelColor,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color iconColor;
  final Color? labelColor;
  final bool highlighted;
}

/// دیالوگ مشترک جزئیات مصرف قابلیت — از داده واقعی Usage/Feature catalog.
class SubscriptionFeatureUsageDialog extends StatelessWidget {
  const SubscriptionFeatureUsageDialog({
    super.key,
    required this.title,
    this.icon = Icons.search_rounded,
    this.subtitle = 'جزئیات سهمیه و میزان استفاده شما',
    this.unitLabel = 'مورد',
    required this.granted,
    required this.bonus,
    required this.carryOver,
    required this.used,
    required this.reserved,
    required this.remaining,
    required this.totalGranted,
    this.isUnlimited = false,
    this.isOverQuota = false,
    this.isAccessSwitch = false,
    this.accessActive = true,
    this.periodText = '',
    this.nextResetText = '',
    this.intervalText = '',
    this.cooldownText = '',
    this.noteText,
    this.onAddQuota,
    this.onHistory,
  });

  /// instance واقعی از داده بک‌اند (هر دو nullable — اگر نبود حالت خالی).
  factory SubscriptionFeatureUsageDialog.forFeature({
    Key? key,
    required String title,
    IconData icon = Icons.search_rounded,
    String unitLabel = 'مورد',
    FeatureCatalogItem? catalog,
    UsageModel? usage,
    VoidCallback? onAddQuota,
    VoidCallback? onHistory,
    String? noteText,
  }) {
    final unlimited = catalog?.unlimited == true || usage?.isUnlimited == true;
    final rawUnit = unitLabel.trim().isNotEmpty
        ? unitLabel
        : (catalog?.unit.isNotEmpty == true
            ? catalog!.unit
            : (usage?.featureUnit ?? 'مورد'));
    final isAccess = featureIsAccessSwitch(unit: rawUnit, catalog: catalog);
    final unitFa = featureUnitFa(
      rawUnit,
      featureKey: catalog?.code.isNotEmpty == true
          ? catalog!.code
          : usage?.featureKey,
    );
    final periodText = usage?.periodStart != null && usage?.periodEnd != null
        ? '${DateHelper.toPersianDateShort(usage!.periodStart!)} '
              'تا ${DateHelper.toPersianDateShort(usage.periodEnd!)}'
        : '';
    final days = catalog?.minIntervalDays ?? 0;
    final unlockAt = catalog?.nextAvailableAt;

    // محاسبه isOverQuota: اگر used >= totalGranted، قرمز میشه
    final overQuota =
        !isAccess &&
        !unlimited &&
        (usage?.used != null && usage?.totalGranted != null) &&
        (usage!.used! >= usage!.totalGranted!);

    return SubscriptionFeatureUsageDialog(
      key: key,
      title: title,
      icon: icon,
      subtitle: isAccess
          ? 'وضعیت دسترسی این قابلیت در اشتراک شما'
          : 'جزئیات سهمیه و میزان استفاده شما',
      unitLabel: unitFa,
      granted: usage?.granted,
      bonus: usage?.bonus,
      carryOver: usage?.carryOver,
      used: usage?.used,
      reserved: usage?.reserved,
      remaining: unlimited ? null : (usage?.remaining ?? catalog?.remaining),
      totalGranted: usage?.totalGranted,
      isUnlimited: unlimited,
      isOverQuota: overQuota,
      isAccessSwitch: isAccess,
      // باز شدن از usage اشتراک فعال یعنی این قابلیت در پلن هست.
      accessActive: true,
      periodText: periodText,
      nextResetText: usage?.periodEnd != null
          ? DateHelper.toPersianDateShort(usage!.periodEnd!)
          : '',
      intervalText: days > 0
          ? 'هر ${CommerceErrorHandler.durationText(Duration(days: days))} یک بار'
          : '',
      cooldownText: catalog?.onCooldown == true && unlockAt != null
          ? CommerceErrorHandler.durationText(
              unlockAt.difference(DateTime.now()),
            )
          : '',
      noteText: noteText ??
          (isAccess
              ? 'این قابلیت از نوع دسترسی است (فعال/غیرفعال) و شمارندهٔ مصرف ندارد.'
              : null),
      onAddQuota: isAccess ? null : onAddQuota,
      onHistory: onHistory,
    );
  }

  final String title;
  final IconData icon;
  final String subtitle;
  final String unitLabel;
  final num? granted;
  final num? bonus;
  final num? carryOver;
  final num? used;
  final num? reserved;
  final num? remaining;
  final num? totalGranted;
  final bool isUnlimited;
  final bool isOverQuota;
  /// سوییچ ACCESS/boolean — نه سهمیهٔ شمارشی.
  final bool isAccessSwitch;
  final bool accessActive;
  final String periodText;
  final String nextResetText;

  /// «هر ۳ روز یک بار» — از min_interval_days خودِ قابلیت.
  final String intervalText;

  /// شمارش معکوس تا آزادسازی بعدی مصرف؛ خالی یعنی در فاصله نیستیم.
  final String cooldownText;
  final String? noteText;
  final VoidCallback? onAddQuota;
  final VoidCallback? onHistory;

  String _v(num? value) =>
      value == null ? '—' : value.toInt().toPersianWithComma;

  List<_StatCardData> get _stats => [
    _StatCardData(
      icon: Icons.dataset_rounded,
      label: 'سهمیه پایه',
      value: _v(granted),
      background: MDialogs.lightBlue,
      iconColor: MDialogs.blue,
    ),
    _StatCardData(
      icon: Icons.card_giftcard_rounded,
      label: 'هدیه',
      value: _v(bonus),
      background: MDialogs.lightGreen,
      iconColor: MDialogs.green,
    ),
    _StatCardData(
      icon: Icons.add_rounded,
      label: 'مانده منتقل‌شده',
      value: _v(carryOver),
      background: MDialogs.lightPurple,
      iconColor: MDialogs.purple,
    ),
    _StatCardData(
      icon: Icons.pie_chart_rounded,
      label: 'مصرف',
      value: _v(used),
      background: MDialogs.lightOrange,
      iconColor: MDialogs.orange,
    ),
    _StatCardData(
      icon: Icons.lock_rounded,
      label: 'رزرو موقت',
      value: _v(reserved),
      background: MDialogs.lightPink,
      iconColor: MDialogs.red,
      labelColor: MDialogs.red,
    ),
    _StatCardData(
      icon: Icons.schedule_rounded,
      label: 'باقی‌مانده',
      value: isUnlimited ? '∞' : _v(remaining),
      background: MDialogs.lightBlue,
      iconColor: MDialogs.blue,
      highlighted: true,
    ),
  ];

  double get _progress {
    if (isUnlimited) return 0;
    final t = totalGranted ?? 0;
    if (t <= 0) return 0;
    return ((used ?? 0) / t).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (isAccessSwitch) {
      return MobileDialogSheet(
        headerIcon: icon,
        title: title,
        subtitle: subtitle,
        children: [
          _AccessStatusCard(active: accessActive),
          if (periodText.isNotEmpty || nextResetText.isNotEmpty) ...[
            SizedBox(height: MDialogs.blockGap),
            _ValidityRow(
              periodText: periodText,
              nextResetText: nextResetText,
              intervalText: intervalText,
            ),
          ],
          SizedBox(height: MDialogs.blockGap),
          MDialogAlert(
            background: MDialogs.blueTintSoft,
            borderColor: MDialogs.blueTintBorder,
            textColor: MDialogs.secondary,
            fontSize: 13,
            text: noteText ??
                'این قابلیت از نوع دسترسی است (فعال/غیرفعال) و شمارندهٔ مصرف ندارد.',
          ),
          if (onHistory != null) ...[
            SizedBox(height: MDialogs.blockGap + 4),
            _HistoryLink(onTap: onHistory),
          ],
        ],
      );
    }

    final pct = isUnlimited
        ? 'نامحدود'
        : '${(_progress * 100).round().toPersian}٪';
    return MobileDialogSheet(
      headerIcon: icon,
      title: title,
      subtitle: subtitle,
      children: [
        _StatsGrid(stats: _stats),
        SizedBox(height: MDialogs.sectionGap - 4),
        _UsageCard(
          unitLabel: unitLabel,
          usedText: _v(used),
          totalText: isUnlimited ? '∞' : _v(totalGranted),
          reservedText: _v(reserved),
          remainingText: isUnlimited ? '∞' : _v(remaining),
          percentText: pct,
          progress: _progress,
          isUnlimited: isUnlimited,
          isOverQuota: isOverQuota,
        ),
        SizedBox(height: MDialogs.blockGap),
        _ValidityRow(
          periodText: periodText,
          nextResetText: nextResetText,
          intervalText: intervalText,
        ),
        if (cooldownText.isNotEmpty) ...[
          SizedBox(height: MDialogs.innerGap),
          MDialogAlert(
            background: MDialogs.purpleTint,
            borderColor: MDialogs.purple,
            textColor: MDialogs.purple,
            fontSize: 13,
            text: 'مصرف بعدی پس از $cooldownText آزاد می‌شود.',
          ),
        ],
        SizedBox(height: MDialogs.blockGap),
        MDialogAlert(
          background: MDialogs.blueTintSoft,
          borderColor: MDialogs.blueTintBorder,
          textColor: MDialogs.secondary,
          fontSize: 13,
          text:
              noteText ??
              'مقادیر سهمیه مستقیماً از سرور اشتراک نمایش داده می‌شود و '
                  'پس از هر مصرف به‌روز می‌شود.',
        ),
        SizedBox(height: MDialogs.blockGap + 4),
        if (onAddQuota != null)
          MDialogPrimaryButton(label: 'افزایش سهمیه', onPressed: onAddQuota)
        else
          const MDialogPrimaryButton(label: 'افزایش سهمیه'),
        SizedBox(height: MDialogs.innerGap),
        _HistoryLink(onTap: onHistory),
      ],
    );
  }
}

/// کارت وضعیت برای قابلیت‌های ACCESS/boolean.
class _AccessStatusCard extends StatelessWidget {
  const _AccessStatusCard({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? MDialogs.green : MDialogs.red;
    final bg = active ? MDialogs.lightGreen : MDialogs.lightPink;
    return MDialogCard(
      borderColor: color.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          MDialogIconSquare(
            icon: active ? Icons.check_circle_rounded : Icons.cancel_rounded,
            background: bg,
            color: color,
            size: 44,
            iconSize: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'وضعیت دسترسی',
                  style: MDialogs.text(
                    MDialogs.labelSize,
                    FontWeight.w500,
                    MDialogs.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  active ? 'فعال' : 'غیرفعال',
                  style: MDialogs.text(18, FontWeight.w800, color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// نسخه نمایشیِ فعلیِ پروژه — فقط برای route تست Dashboard (§72).
/// Smart Search به‌عنوان یک instance از کامپوننت عمومی:
class SmartSearchQuotaDetailsDialogView extends StatelessWidget {
  const SmartSearchQuotaDetailsDialogView({super.key, this.onAddQuota});

  final VoidCallback? onAddQuota;

  @override
  Widget build(BuildContext context) {
    return SubscriptionFeatureUsageDialog(
      title: 'جستجوی هوشمند',
      icon: Icons.search_rounded,
      granted: 20,
      bonus: 5,
      carryOver: 10,
      used: 12,
      reserved: 1,
      remaining: 22,
      totalGranted: 48,
      periodText: '۱ تا ۳۰ شهریور',
      nextResetText: '۱ مهر',
      noteText:
          'سهمیه جستجوی هوشمند برای یافتن گزینه‌های مناسب بر اساس '
          'اولویت‌ها و معیارهای شما استفاده می‌شود.',
      onAddQuota: onAddQuota,
    );
  }
}

// ============================================================
// ۱. گرید شش کارت آماری
// ============================================================

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final List<_StatCardData> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final side = (constraints.maxWidth - spacing * 2) / 3;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final stat in stats)
              SizedBox(
                width: side,
                child: _StatCard(data: stat),
              ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatCardData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 105,
      decoration: BoxDecoration(
        color: data.background,
        borderRadius: BorderRadius.circular(MDialogs.tileRadius - 2),
        border: data.highlighted
            ? Border.all(color: mAccent(context), width: 2)
            : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(data.icon, size: 20, color: data.iconColor),
          const SizedBox(height: 7),
          Text(
            data.label,
            style: MDialogs.text(
              MDialogs.microSize,
              FontWeight.w600,
              data.labelColor ?? MDialogs.inkMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            data.value,
            style: MDialogs.text(
              MDialogs.statSize,
              FontWeight.w800,
              MDialogs.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۲. کارت میزان استفاده + Progress + Legend
// ============================================================

class _UsageCard extends StatelessWidget {
  const _UsageCard({
    required this.unitLabel,
    required this.usedText,
    required this.totalText,
    required this.reservedText,
    required this.remainingText,
    required this.percentText,
    required this.progress,
    required this.isUnlimited,
    this.isOverQuota = false, // اگر true باشه، رنگ قرمز میشه
  });

  final String unitLabel;
  final String usedText;
  final String totalText;
  final String reservedText;
  final String remainingText;
  final String percentText;
  final double progress;
  final bool isUnlimited;
  final bool isOverQuota;

  @override
  Widget build(BuildContext context) {
    return MDialogCard(
      borderColor: MDialogs.borderSoft,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'میزان استفاده',
                      style: MDialogs.text(
                        MDialogs.labelSize,
                        FontWeight.w500,
                        MDialogs.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$usedText از $totalText $unitLabel',
                      style: MDialogs.text(
                        17,
                        FontWeight.w800,
                        isOverQuota ? Colors.red : MDialogs.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                percentText,
                style: MDialogs.text(
                  MDialogs.percentSize,
                  FontWeight.w800,
                  isOverQuota ? Colors.red : mAccent(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ── Progress Bar ──
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 12, color: MDialogs.trackGray),
                FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: isUnlimited ? 0 : progress.clamp(0.0, 1.0),
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isOverQuota
                            ? [Colors.red, Colors.redAccent]
                            : [
                                mAccent(context),
                                mAccent(context).withValues(alpha: 0.85),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // ── Legend ──
          Row(
            children: [
              Expanded(
                child: _LegendDot(
                  color: MDialogs.orange,
                  label: 'مصرف شده',
                  value: usedText,
                ),
              ),
              Expanded(
                child: _LegendDot(
                  color: MDialogs.red,
                  label: 'رزرو موقت',
                  value: reservedText,
                ),
              ),
              Expanded(
                child: _LegendDot(
                  color: mAccent(context),
                  label: 'باقی‌مانده',
                  value: remainingText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$label ',
            style: MDialogs.text(
              MDialogs.microSize,
              FontWeight.w500,
              MDialogs.inkMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: MDialogs.text(
            MDialogs.microSize,
            FontWeight.w800,
            MDialogs.ink,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ۳. دوره اعتبار + بازنشانی
// ============================================================

class _ValidityRow extends StatelessWidget {
  const _ValidityRow({
    required this.periodText,
    required this.nextResetText,
    this.intervalText = '',
  });

  final String periodText;
  final String nextResetText;
  final String intervalText;

  @override
  Widget build(BuildContext context) {
    final cells = [
      _ValidityCell(
        icon: Icons.calendar_month_rounded,
        label: 'دوره اعتبار',
        value: periodText.isEmpty ? '—' : periodText,
      ),
      _ValidityCell(
        icon: Icons.autorenew_rounded,
        label: 'بازنشانی بعدی',
        value: nextResetText.isEmpty ? '—' : nextResetText,
      ),
      if (intervalText.isNotEmpty)
        _ValidityCell(
          icon: Icons.hourglass_bottom_rounded,
          label: 'فاصلهٔ مصرف',
          value: intervalText,
        ),
    ];
    return MDialogCard(
      borderColor: MDialogs.borderSoft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: 42, color: MDialogs.borderSoft),
            Expanded(child: cells[i]),
          ],
        ],
      ),
    );
  }
}

class _ValidityCell extends StatelessWidget {
  const _ValidityCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 22, color: MDialogs.navyIcon),
        const SizedBox(height: 6),
        Text(
          label,
          style: MDialogs.text(
            MDialogs.microSize,
            FontWeight.w500,
            MDialogs.inkMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: MDialogs.text(15, FontWeight.w800, MDialogs.ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

// ============================================================
// ۴. لینک تاریخچه (CTA افزایش سهمیه در SubscriptionFeatureUsageDialog)
// ============================================================

class _HistoryLink extends StatelessWidget {
  const _HistoryLink({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'مشاهده تاریخچه استفاده',
              style: MDialogs.text(16, FontWeight.w600, mAccent(context)),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_left_rounded, size: 20, color: mAccent(context)),
          ],
        ),
      ),
    );
  }
}
