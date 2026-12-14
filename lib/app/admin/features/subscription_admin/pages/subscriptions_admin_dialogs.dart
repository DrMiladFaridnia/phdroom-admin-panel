// lib/app/pages/customer/subscription_admin/subscriptions_admin_dialogs.dart
// DIALOGS (همه روی SHARED SHELL: KitModal): Details, Adjust Usage,
// Add Add-on, Suspend/Resume/Cancel confirm.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// دیالوگ جزئیات اشتراک — روی همان شل مشترک (KitModal دسکتاپ / شیت موبایل).
/// عنوان و زیرعنوان را ردیفِ فهرست می‌دهد؛ بقیهٔ داده را خودِ بدنه می‌خواند
/// تا «تلاش مجدد» و تازه‌سازی بعد از هر اکشن بی‌بستن دیالوگ کار کند.
/// `true` برمی‌گرداند اگر حداقل یک نوشتن روی سرور انجام شده باشد.
Future<bool> showSubscriptionDetailsDialog(
  BuildContext context, {
  required int subscriptionId,
  required String title,
  String subtitle = '',
}) async {
  var changed = false;
  await showAdminDialog<void>(
    context,
    title: title,
    subtitle: subtitle.isEmpty ? null : subtitle,
    icon: Icons.workspace_premium_outlined,
    width: 1180,
    height: 820,
    body: _DetailsBody(
      subscriptionId: subscriptionId,
      onChanged: () => changed = true,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
  return changed;
}

/// نوع مالک → برچسب فارسی.
String _ownerTypeFa(String t) => switch (t) {
  'customer' => 'متقاضی',
  'user' => 'کاربر حقیقی',
  'center' => 'مرکز',
  'region' => 'موسسه',
  _ => '—',
};

IconData _usageIcon(UsageModel u) {
  final k = u.featureKey.toLowerCase();
  if (k.contains('search')) return Icons.search_rounded;
  if (k.contains('intro') || k.contains('match')) return Icons.groups_outlined;
  if (k.contains('transfer') || k.contains('credit')) {
    return Icons.swap_horiz_rounded;
  }
  if (k.contains('message') || k.contains('chat')) {
    return Icons.chat_bubble_outline_rounded;
  }
  if (k.contains('view')) return Icons.remove_red_eye_outlined;
  return Icons.bolt_rounded;
}

class _DetailsBody extends StatefulWidget {
  const _DetailsBody({required this.subscriptionId, this.onChanged});

  final int subscriptionId;
  final VoidCallback? onChanged;

  @override
  State<_DetailsBody> createState() => _DetailsBodyState();
}

class _DetailsBodyState extends State<_DetailsBody> {
  final SubscriptionAdminService service = SubscriptionAdminService();

  SubscriptionDetailModel? _detail;
  bool _loading = true;
  String _error = '';
  bool _busy = false;

  /// بخش‌ها فقط وقتی ساخته می‌شوند که داده آمده باشد.
  SubscriptionDetailModel get data => _detail!;
  VoidCallback? get onChanged => widget.onChanged;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final d = await service.subscriptionDetail(widget.subscriptionId);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _loading = false;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      if (quiet) {
        CommerceErrorHandler.show(context, e);
        return;
      }
      setState(() {
        _loading = false;
        _error = e is CommerceApiException
            ? e.message
            : 'دریافت جزئیات اشتراک ممکن نشد.';
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      onChanged?.call();
      await _load(quiet: true);
    } catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// بعد از دیالوگِ نوشتنِ خودش (تنظیم سهمیه / افزودن Add-on) همین‌جا تازه می‌شویم.
  Future<void> _refresh() => _run(() async {});

  Future<void> _confirmAction({
    required String action,
    required String title,
    required String question,
    required String confirmLabel,
    required IconData icon,
    bool danger = false,
    bool requireReason = false,
  }) async {
    final r = await showAdminConfirm(
      context,
      title: title,
      message: question,
      confirmLabel: confirmLabel,
      danger: danger,
      requireReason: requireReason,
      icon: icon,
    );
    if (!r.confirmed || !mounted) return;
    await _run(
      () => service.subscriptionAction(
        data.subscription.id,
        action,
        reason: r.reason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _detail?.subscription;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      child: s == null
          ? const SizedBox.shrink()
          : IgnorePointer(
              ignoring: _busy,
              child: ListView(
                padding: const EdgeInsets.all(6),
                physics: const ClampingScrollPhysics(),
                children: [
                  _subSummaryCards(context, s),
                  const SizedBox(height: 16),
                  _subInfoCards(context, s),
                  const SizedBox(height: 16),
                  _usageSection(context),
                  const SizedBox(height: 16),
                  _quickActions(context, s),
                  const SizedBox(height: 16),
                  _addonsAndChain(context),
                  const SizedBox(height: 16),
                  _ordersAndPayments(context),
                  const SizedBox(height: 16),
                  _timelineCard(context),
                ],
              ),
            ),
    );
  }

  Widget _heroText(
    BuildContext context,
    String value, {
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) {
    return Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: size,
        fontWeight: weight,
        color: color ?? context.palette.onSurface,
      ),
    );
  }

  // ------------------------------------------------------------
  // عملیات سریع — فقط اندپوینت‌های واقعی؛ دلیل در خودِ دیالوگ تأیید
  // ------------------------------------------------------------

  Widget _quickActions(BuildContext context, SubscriptionModel s) {
    final palette = context.palette;
    final canWrite = const {'ACTIVE', 'TRIAL', 'GRACE'}.contains(s.status);
    final owner = s.ownerName.isEmpty ? '—' : s.ownerName;

    final actions =
        <
          ({
            String label,
            IconData icon,
            Color fg,
            Color bg,
            VoidCallback? onTap,
          })
        >[
          (
            label: 'افزایش سهمیه',
            icon: Icons.add_circle_outline_rounded,
            fg: palette.primary500,
            bg: palette.primaryContainer,
            onTap: () async {
              final ok = await showAdjustUsageDialog(
                context,
                subscriptionId: s.id,
              );
              if (ok == true) await _refresh();
            },
          ),
          (
            label: 'افزودن افزونه',
            icon: Icons.extension_outlined,
            fg: palette.purple,
            bg: palette.purpleContainer,
            onTap: () async {
              final ok = await showAddAddonDialog(
                context,
                subscription: s,
                ownerId: s.ownerId,
                ownerType: s.ownerType,
              );
              if (ok == true) await _refresh();
            },
          ),
          (
            label: 'تعلیق اشتراک',
            icon: Icons.pause_circle_outline_rounded,
            fg: palette.warning,
            bg: palette.warningContainer,
            onTap: canWrite
                ? () => _confirmAction(
                    action: 'suspend',
                    title: 'تعلیق اشتراک',
                    question:
                        'اشتراک «$owner» معلق شود؟ مصرف سهمیه متوقف می‌شود.',
                    confirmLabel: 'تعلیق',
                    danger: true,
                    requireReason: true,
                    icon: Icons.pause_circle_outline_rounded,
                  )
                : null,
          ),
          (
            label: 'فعال‌سازی مجدد',
            icon: Icons.play_circle_outline_rounded,
            fg: palette.success,
            bg: palette.successContainer,
            onTap: s.status == 'SUSPENDED'
                ? () => _confirmAction(
                    action: 'resume',
                    title: 'فعال‌سازی مجدد',
                    question: 'اشتراک «$owner» از حالت تعلیق خارج و فعال شود؟',
                    confirmLabel: 'فعال‌سازی',
                    icon: Icons.play_circle_outline_rounded,
                  )
                : null,
          ),
          (
            label: 'لغو اشتراک',
            icon: Icons.block_rounded,
            fg: palette.error,
            bg: palette.errorContainer,
            onTap: (canWrite || s.status == 'SUSPENDED')
                ? () => _confirmAction(
                    action: 'cancel',
                    title: 'لغو اشتراک',
                    question:
                        'اشتراک «$owner» لغو شود؟ این عملیات بازگشت ندارد.',
                    confirmLabel: 'لغو اشتراک',
                    danger: true,
                    requireReason: true,
                    icon: Icons.block_rounded,
                  )
                : null,
          ),
        ];

    return KitSectionCard(
      icon: Icons.bolt_rounded,
      title: 'عملیات سریع',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _heroText(
                      context,
                      'تمدید خودکار',
                      size: 13,
                      weight: FontWeight.w600,
                    ),
                  ),
                  KitToggle(
                    value: s.autoRenew,
                    onChanged: (v) => _run(() => service.setAutoRenew(s.id, v)),
                  ),
                ],
              ),
            ),
            const KitDivider(),
            for (int i = 0; i < actions.length; i++) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: KitSecondaryButton(
                  label: actions[i].label,
                  icon: actions[i].icon,
                  width: -1,
                  height: 42,
                  fontSize: 13,
                  background: actions[i].bg,
                  foregroundColor: actions[i].fg,
                  onPressed: actions[i].onTap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// کارت زنجیرهٔ زمانی — ردیف آخر ستون.
  Widget _timelineCard(BuildContext context) {
    final palette = context.palette;
    return KitSectionCard(
      icon: Icons.history_rounded,
      title: 'زنجیرهٔ زمانی',
      child: data.timeline.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'رویدادی ثبت نشده است',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: palette.onSurfaceVariant,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final t in data.timeline)
                  KitHistoryRow(
                    icon: Icons.schedule_rounded,
                    text: t.label,
                    time: CommerceFormat.dateTime(t.at),
                  ),
              ],
            ),
    );
  }

  Widget _shirazComparisonCard(BuildContext context) {
    return const _ShirazComparisonCard();
  }

  /// ردیف ۴ کارت خلاصهٔ رنگی (وضعیت / پلن / مانده / قیمت پرداختی).
  Widget _subSummaryCards(BuildContext context, SubscriptionModel s) {
    final palette = context.palette;
    final ok = s.status == 'ACTIVE';
    final bad = s.status == 'SUSPENDED' || s.status == 'CANCELLED';
    final tone = bad
        ? palette.error
        : ok
        ? palette.success
        : palette.warning;
    final remaining = s.remainingDays;
    final urgent = remaining != null && remaining <= 7;

    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: CommerceStatusBadge.faLabel(s.status),
        icon: bad
            ? Icons.error_outline_rounded
            : ok
            ? Icons.check_circle_outline_rounded
            : Icons.hourglass_top_rounded,
        tint: bad
            ? palette.errorContainer
            : ok
            ? palette.successContainer
            : palette.warningContainer,
        iconBg: tone.withValues(alpha: 0.16),
        iconColor: tone,
        dot: tone,
      ),
      KitSummaryItem(
        label: 'پلن',
        value: s.planTitle.isEmpty ? '—' : s.planTitle,
        icon: Icons.workspace_premium_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'مانده',
        value: remaining == null ? 'نامحدود' : '${DialogKit.fa(remaining)} روز',
        icon: Icons.schedule_outlined,
        tint: urgent ? palette.errorContainer : palette.warningContainer,
        iconBg: (urgent ? palette.error : palette.warning).withValues(
          alpha: 0.16,
        ),
        iconColor: urgent ? palette.error : palette.warning,
      ),
      KitSummaryItem(
        label: 'قیمت پرداختی',
        value: CommerceFormat.money(s.pricePaid, withUnit: false),
        icon: Icons.payments_outlined,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
        ltr: true,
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

  /// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: جزئیات تکمیلی).
  Widget _subInfoCards(BuildContext context, SubscriptionModel s) {
    final main = KitSectionCard(
      icon: Icons.description_outlined,
      title: 'اطلاعات اصلی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'مالک',
            value: KitValueText(
              s.ownerName.isEmpty
                  ? '—'
                  : '${s.ownerName} · ${_ownerTypeFa(s.ownerType)}',
            ),
          ),
          KitDetailRow(
            label: 'پلن',
            value: KitValueText(
              s.planTitle.isEmpty ? '—' : '${s.planTitle} — ${s.planCode}',
            ),
          ),
          KitDetailRow(
            label: 'وضعیت',
            value: CommerceStatusBadge(status: s.status),
          ),
          KitDetailRow(
            label: 'قیمت پرداختی',
            value: KitValueText(CommerceFormat.money(s.pricePaid), ltr: true),
            last: true,
          ),
        ],
      ),
    );
    final supp = KitSectionCard(
      icon: Icons.event_outlined,
      title: 'جزئیات تکمیلی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'شروع',
            value: KitValueText(CommerceFormat.date(s.startsAt)),
          ),
          KitDetailRow(
            label: 'پایان',
            value: KitValueText(CommerceFormat.date(s.endsAt)),
          ),
          KitDetailRow(
            label: 'فعال‌سازی',
            value: KitValueText(CommerceFormat.dateTime(s.activatedAt)),
          ),
          KitDetailRow(
            label: 'تمدید خودکار',
            value: KitValueText(s.autoRenew ? 'فعال' : 'غیرفعال'),
          ),
          KitDetailRow(
            label: 'لغو در پایان دوره',
            value: KitValueText(s.cancelAtPeriodEnd ? 'ثبت‌شده' : '—'),
          ),
          KitDetailRow(
            label: 'افزودنی‌های فعال',
            value: KitValueText(DialogKit.fa(s.addonsCount), ltr: true),
            last: true,
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: main),
              const SizedBox(width: 16),
              Expanded(child: supp),
            ],
          );
        }
        return Column(children: [main, const SizedBox(height: 16), supp]);
      },
    );
  }

  /// بخش «مصرف قابلیت‌ها» — کارت بخش با ردیف‌های ستونی (بدون اسکرول داخلی).
  Widget _usageSection(BuildContext context) {
    final rows = data.usages;
    return _groupCard(
      context,
      icon: Icons.donut_large_outlined,
      title: 'مصرف قابلیت‌ها',
      empty: rows.isEmpty,
      emptyText: 'سهمیه‌ای ثبت نشده است',
      children: [
        for (int i = 0; i < rows.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 10),
            child: _usageRow(context, rows[i]),
          ),
      ],
    );
  }

  Widget _usageRow(BuildContext context, UsageModel u) {
    final palette = context.palette;
    // سقفِ نمایش = همان عددی که ادمین تخصیص داده (granted_amount)؛
    // وقتی مصرف از آن بیشتر شود، خط قرمز می‌شود (مازاد در bonus است).
    final limit = u.isUnlimited
        ? null
        : (u.granted > 0 ? u.granted : u.totalGranted);
    final measurable = limit != null && limit > 0;
    final over = !u.isUnlimited && measurable && u.used > limit;
    final usedColor = over ? palette.error : palette.success;
    final usedFlex = measurable
        ? (u.used / limit * 100).round().clamp(0, 100)
        : 0;
    final reservedFlex = measurable
        ? (u.reserved / limit * 100).round().clamp(0, 100 - usedFlex)
        : 0;
    final restFlex = (100 - usedFlex - reservedFlex).clamp(1, 100);
    final remaining = over
        ? null
        : (u.remaining ??
              (u.isUnlimited ? null : limit! - u.used - u.reserved));
    final unitRaw = u.featureUnit.trim().toLowerCase();
    final unit = switch (unitRaw) {
      '' => '',
      'boolean' || 'bool' || 'بولی' => '',
      'count' || 'عدد' => '',
      'day' || 'روز' => ' روز',
      'gb' || 'گیگ' => ' گیگ',
      _ => unitRaw.contains(RegExp(r'[a-z]')) ? '' : ' ${u.featureUnit}',
    };

    return KitCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KitIconBox(
            icon: _usageIcon(u),
            background: palette.infoContainer,
            color: palette.info,
            size: 40,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        u.featureTitle.isEmpty ? u.featureKey : u.featureTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        u.isUnlimited
                            ? '∞ نامحدود — ${CommerceFormat.qty(u.used)}$unit استفاده'
                            : '${CommerceFormat.qty(u.used)} / '
                                  '${CommerceFormat.qty(limit)}$unit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 11.5,
                          fontWeight: over ? FontWeight.w800 : FontWeight.w400,
                          color: over
                              ? palette.error
                              : palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 6,
                    child: u.isUnlimited
                        ? Container(color: palette.success)
                        : Row(
                            children: [
                              if (usedFlex > 0)
                                Expanded(
                                  flex: usedFlex,
                                  child: Container(color: usedColor),
                                ),
                              if (reservedFlex > 0)
                                Expanded(
                                  flex: reservedFlex,
                                  child: Container(color: palette.warning),
                                ),
                              Expanded(
                                flex: restFlex,
                                child: Container(
                                  color: palette.surfaceContainerLow,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  u.isUnlimited
                      ? 'سهمیهٔ نامحدود'
                      : over
                      ? 'تجاوز از سقف تخصیصی — رزروشده ${CommerceFormat.qty(u.reserved)}$unit'
                      : 'باقی‌مانده ${CommerceFormat.qty(remaining)}$unit'
                            ' · رزروشده ${CommerceFormat.qty(u.reserved)}$unit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11,
                    fontWeight: over ? FontWeight.w800 : FontWeight.w400,
                    color: over ? palette.error : palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          KitSecondaryButton(
            label: 'تنظیم',
            height: 36,
            width: 76,
            fontSize: 12,
            onPressed: () async {
              final ok = await showAdjustUsageDialog(
                context,
                subscriptionId: data.subscription.id,
                usage: u,
              );
              if (ok == true) await _refresh();
            },
          ),
        ],
      ),
    );
  }

  /// افزودنی‌های فعال + زنجیرهٔ ارتقاء (دو کارت بخش، بدون اسکرول داخلی).
  Widget _addonsAndChain(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupCard(
          context,
          icon: Icons.extension_outlined,
          title: 'افزودنی‌های فعال',
          empty: data.addons.isEmpty,
          emptyText: 'افزودنی فعالی ندارد',
          children: [
            for (final a in data.addons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: KitCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${a.planTitle} (${a.planCode})',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      CommerceStatusBadge(status: a.status),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'پایان: ${CommerceFormat.date(a.endsAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _groupCard(
          context,
          icon: Icons.account_tree_outlined,
          title: 'زنجیرهٔ ارتقاء',
          empty: false,
          emptyText: '',
          children: _chainRows(context),
        ),
      ],
    );
  }

  List<Widget> _chainRows(BuildContext context) {
    final steps = <Widget>[];
    if (data.upgradeFrom != null) {
      steps.add(_chainRow(context, data.upgradeFrom!, 'از (اشتراک قبلی)'));
    }
    steps.add(_chainRow(context, data.subscription, 'اشتراک فعلی'));
    for (final u in data.upgrades) {
      steps.add(_chainRow(context, u, 'به (ارتقاء‌یافته)'));
    }
    return steps;
  }

  /// کارت بخش گروه‌بندی — هدر رنگی + محتوا یا حالت خالی.
  Widget _groupCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool empty,
    required String emptyText,
    required List<Widget> children,
  }) {
    return KitSectionCard(
      icon: icon,
      title: title,
      child: empty
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                emptyText,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: context.palette.onSurfaceVariant,
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
    );
  }

  Widget _chainRow(BuildContext context, SubscriptionModel s, String role) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: KitCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$role: ${s.planTitle}',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            CommerceStatusBadge(status: s.status),
            const SizedBox(width: 8),
            Text(
              '#${DialogKit.fa(s.id)}',
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  /// سفارش‌ها + پرداخت‌های آن‌ها (دو کارت بخش، بدون اسکرول داخلی).
  Widget _ordersAndPayments(BuildContext context) {
    final orderIds = <int>[
      for (final o in data.orders)
        if ((o['id'] as num?) != null) (o['id'] as num).toInt(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupCard(
          context,
          icon: Icons.shopping_bag_outlined,
          title: 'سفارش‌ها',
          empty: data.orders.isEmpty,
          emptyText: 'سفارشی برای این اشتراک ثبت نشده است',
          children: [
            for (final o in data.orders)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: KitCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            o['order_number']?.toString() ?? '#${o['id']}',
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                      CommerceStatusBadge(
                        status: o['status']?.toString() ?? '',
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'قابل پرداخت: ${CommerceFormat.money(int.tryParse(o['payable_amount']?.toString() ?? '0'))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _PaymentsGroup(orderIds: orderIds),
      ],
    );
  }
}

/// پرداخت‌های سفارش‌های این اشتراک — یک‌بار بارگذاری، src: payments/admin/?order=
/// داخل کارت بخش؛ چون والدش اسکرول می‌شود، خودش ListView نمی‌سازد.
class _PaymentsGroup extends StatefulWidget {
  const _PaymentsGroup({required this.orderIds});

  final List<int> orderIds;

  @override
  State<_PaymentsGroup> createState() => _PaymentsGroupState();
}

class _PaymentsGroupState extends State<_PaymentsGroup> {
  late final Future<List<PaymentModel>> _future = _fetch();
  bool _failed = false;

  Future<List<PaymentModel>> _fetch() async {
    try {
      final pages = await Future.wait(
        widget.orderIds.map(
          (id) => PaymentsAdminService().listPayments(order: id),
        ),
      );
      return pages.expand((p) => p.results).toList();
    } on CommerceApiException {
      _failed = true;
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return KitSectionCard(
      icon: Icons.credit_card_outlined,
      title: 'پرداخت‌ها',
      child: widget.orderIds.isEmpty
          ? _empty(context, 'پرداختی برای این اشتراک ثبت نشده است')
          : FutureBuilder<List<PaymentModel>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final rows = snap.data ?? const <PaymentModel>[];
                if (rows.isEmpty) {
                  return _empty(
                    context,
                    _failed
                        ? 'خطا در دریافت پرداخت‌ها'
                        : 'پرداختی برای این اشتراک ثبت نشده است',
                  );
                }
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final p in rows)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: KitCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    p.gateway.isEmpty
                                        ? 'پرداخت #${p.id}'
                                        : p.gateway,
                                    style: const TextStyle(
                                      fontFamily: DialogKit.font,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                CommerceStatusBadge(status: p.status),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    CommerceFormat.money(p.amount),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: DialogKit.font,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _empty(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 12.5,
          color: context.palette.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// تنظیم سهمیه — amount (+/-) و دلیل الزامی؛ مقدار نهایی با بک‌اند است.
Future<bool?> showAdjustUsageDialog(
  BuildContext context, {
  required int subscriptionId,
  UsageModel? usage,
}) async {
  final features = <FeatureModel>[];
  try {
    features.addAll(await SubscriptionAdminService().listFeatures());
  } catch (_) {
    // اگر کاتالوگ نیامد، از usage فعلی به‌عنوان پیش‌فرض استفاده می‌شود
  }
  final service = SubscriptionAdminService();
  final amountCtrl = TextEditingController(text: '1');
  final reasonCtrl = TextEditingController();
  final featureKey = ValueNotifier<String>(
    usage?.featureKey ?? (features.isNotEmpty ? features.first.fullKey : ''),
  );
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_AdjustUsageFormState>();

  if (!context.mounted) return false;
  return showAdminDialog<bool>(
    context,
    title: 'تنظیم سهمیه',
    subtitle: usage?.featureTitle.isNotEmpty == true
        ? usage!.featureTitle
        : 'افزایش یا کاهش سهمیه',
    icon: Icons.tune_rounded,
    width: 560,
    height: 620,
    expandSheet: true,
    body: _AdjustUsageForm(
      key: formKey,
      busy: busy,
      service: service,
      subscriptionId: subscriptionId,
      usage: usage,
      features: features,
      amountCtrl: amountCtrl,
      reasonCtrl: reasonCtrl,
      featureKey: featureKey,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<String>(
        valueListenable: featureKey,
        builder: (ctx, key, _) => AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          enabled: key.isNotEmpty,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ),
    ],
  );
}

class _AdjustUsageForm extends StatefulWidget {
  const _AdjustUsageForm({
    super.key,
    required this.busy,
    required this.service,
    required this.subscriptionId,
    required this.usage,
    required this.features,
    required this.amountCtrl,
    required this.reasonCtrl,
    required this.featureKey,
  });

  final ValueNotifier<bool> busy;
  final SubscriptionAdminService service;
  final int subscriptionId;
  final UsageModel? usage;
  final List<FeatureModel> features;
  final TextEditingController amountCtrl;
  final TextEditingController reasonCtrl;
  final ValueNotifier<String> featureKey;

  @override
  State<_AdjustUsageForm> createState() => _AdjustUsageFormState();
}

class _AdjustUsageFormState extends State<_AdjustUsageForm> {
  Future<void> submit() async {
    if (widget.busy.value) return;
    if (widget.featureKey.value.isEmpty) return;
    if (widget.reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('دلیل الزامی است'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    widget.busy.value = true;
    try {
      await widget.service.adjustUsage(
        usageSubscriptionId: widget.subscriptionId,
        featureKey: widget.featureKey.value,
        amount: double.parse(widget.amountCtrl.text.trim()),
        reason: widget.reasonCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _featureDrop(),
          const SizedBox(height: 12),
          if (widget.usage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KitNotice(
                title: 'وضعیت فعلی',
                message:
                    'سهمیه: ${DialogKit.fa(widget.usage!.totalGranted)} — '
                    'مصرف: ${DialogKit.fa(widget.usage!.used)} — '
                    'رزرو: ${DialogKit.fa(widget.usage!.reserved)}',
              ),
            ),
          KitTextField(
            controller: widget.amountCtrl,
            label: 'مبلغ تنظیم (+/-)',
            icon: Icons.payments_outlined,
            hint: 'مثبت = افزودن / منفی = کسر',
            required: true,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: widget.reasonCtrl,
            label: 'دلیل',
            icon: Icons.notes_rounded,
            hint: 'دلیل این تغییر',
            required: true,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  /// دراپ‌داون قابلیت — کلید کامل قابلیت‌های کاتالوگ را انتخاب می‌کند.
  Widget _featureDrop() {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('قابلیت', required: true),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            children: [
              _iconBox(context, Icons.bolt_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    value: widget.featureKey.value.isEmpty
                        ? null
                        : widget.featureKey.value,
                    hint: Text(
                      'انتخاب قابلیت',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: ink.withValues(alpha: 0.55),
                      ),
                    ),
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                    iconEnabledColor: ink,
                    items: [
                      for (final f in widget.features)
                        DropdownMenuItem(
                          value: f.fullKey,
                          child: Text(
                            f.title,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 13,
                              color: ink,
                            ),
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => widget.featureKey.value = v ?? ''),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// مربع آیکن رنگ‌خوردهٔ یکسان با KitTextField (پیشوند اینپوت‌ها).
Widget _iconBox(BuildContext context, IconData icon) {
  final palette = context.palette;
  return Container(
    width: 40,
    height: 40,
    margin: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: palette.primary500.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Icon(icon, size: 20, color: palette.primary500),
  );
}

/// افزودن Add-on — لیست افزودنی‌ها از بک‌اند؛ سازگاری سمت سرور.
Future<bool?> showAddAddonDialog(
  BuildContext context, {
  required SubscriptionModel subscription,
  required int? ownerId,
  required String ownerType,
}) async {
  final service = SubscriptionAdminService();
  List<PlanModel> addons = const [];
  try {
    addons = (await service.listPlans())
        .where((p) => p.isAddon && p.isActive && p.isPublic)
        .toList();
  } catch (_) {}

  if (addons.isEmpty && context.mounted) {
    await showAdminConfirm(
      context,
      title: 'افزودنی موجود نیست',
      message: 'هنوز هیچ پلن افزودنی فعال و عمومی ثبت نشده است.',
      confirmLabel: 'باشه',
      icon: Icons.info_outline_rounded,
    );
    return false;
  }
  final pickedNotifier = ValueNotifier<int?>(null);
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_AddAddonFormState>();

  if (!context.mounted) return false;
  return showAdminDialog<bool>(
    context,
    title: 'افزودن Add-on',
    subtitle: subscription.planTitle,
    icon: Icons.add_circle_outline_rounded,
    width: 620,
    height: 580,
    body: _AddAddonForm(
      key: formKey,
      busy: busy,
      service: service,
      subscription: subscription,
      addons: addons,
      picked: pickedNotifier,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int?>(
        valueListenable: pickedNotifier,
        builder: (ctx, value, _) => AdminPrimaryButton(
          busy: busy,
          label: 'ثبت افزودنی',
          enabled: value != null,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ),
    ],
  );
}

class _AddAddonForm extends StatefulWidget {
  const _AddAddonForm({
    super.key,
    required this.busy,
    required this.service,
    required this.subscription,
    required this.addons,
    required this.picked,
  });

  final ValueNotifier<bool> busy;
  final SubscriptionAdminService service;
  final SubscriptionModel subscription;
  final List<PlanModel> addons;
  final ValueNotifier<int?> picked;

  @override
  State<_AddAddonForm> createState() => _AddAddonFormState();
}

class _AddAddonFormState extends State<_AddAddonForm> {
  Future<void> submit() async {
    if (widget.busy.value) return;
    final picked = widget.picked.value;
    if (picked == null) return;
    widget.busy.value = true;
    try {
      // خرید افزودنی از مسیر Order/پرداخت واقعی
      await widget.service.assignAddon(
        subscriptionId: widget.subscription.id,
        planId: picked,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RadioGroup<int>(
      groupValue: widget.picked.value,
      onChanged: (v) => setState(() => widget.picked.value = v),
      child: ListView(
        padding: const EdgeInsets.all(6),
        children: [
          for (final a in widget.addons)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: KitCard(
                child: RadioListTile<int>(
                  value: a.id,
                  activeColor: context.palette.primary500,
                  title: Text(
                    a.title,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${CommerceFormat.money(a.price)} — '
                    '${DialogKit.fa(a.featureCount)} قابلیت',
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShirazComparisonCard extends StatefulWidget {
  const _ShirazComparisonCard();

  @override
  State<_ShirazComparisonCard> createState() => _ShirazComparisonCardState();
}

class _ShirazComparisonCardState extends State<_ShirazComparisonCard> {
  final SubscriptionAdminService _service = SubscriptionAdminService();

  Map<String, dynamic>? _shirazData;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _service.fetchShirazCenterSubscriptions();
      if (!mounted) return;
      setState(() {
        _shirazData = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException
            ? e.message
            : 'دریافت داده‌های مرکز شیراز ممکن نشد.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return KitSectionCard(
      icon: Icons.location_city_outlined,
      title: 'مرجع مقایسه: مرکز شیراز (ID 23)',
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          : _error.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                _error,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: palette.error,
                ),
              ),
            )
          : _buildContent(context, palette),
    );
  }

  Widget _buildContent(BuildContext context, palette) {
    final subscriptions = (_shirazData?['subscriptions'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionModel.fromJson)
        .toList();

    if (subscriptions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          'اشتراک فعالی برای مرکز شیراز یافت نشد',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            color: palette.onSurfaceVariant,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final sub in subscriptions)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: KitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sub.planTitle,
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      CommerceStatusBadge(status: sub.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _row(
                    context,
                    'مالک',
                    sub.ownerName.isEmpty ? '—' : sub.ownerName,
                  ),
                  _row(context, 'شروع', CommerceFormat.dateTime(sub.startsAt)),
                  _row(context, 'پایان', CommerceFormat.dateTime(sub.endsAt)),
                  _row(
                    context,
                    'فعال‌سازی',
                    CommerceFormat.dateTime(sub.activatedAt),
                  ),
                  _row(
                    context,
                    'روز باقی‌مانده',
                    sub.remainingDays != null
                        ? '${DialogKit.fa(sub.remainingDays!)} روز'
                        : '—',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                color: context.palette.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
