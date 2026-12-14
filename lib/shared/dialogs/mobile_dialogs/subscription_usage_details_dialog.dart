// lib/app/shared/dialogs/mobile_dialogs/subscription_usage_details_dialog.dart
//
// ورودی مشترک «جزئیات استفادهٔ اشتراک / افزونه» — همان کامپوننت DIALOG 03
// (SubscriptionFeatureUsageDialog) ولی با داده خام بک‌اند و برای هر قابلیت
// یک اشتراک یا افزونهٔ فعال:
//   GET /subscriptions/my/          → چه چیزی فعال است (اصلی + افزونه‌ها)
//   GET /subscriptions/my/usage/    → granted/bonus/carry_over/used/reserved/remaining
//   GET /subscriptions/my/features/ → کاتالوگ (unit / min_interval / cooldown)
// هیچ صفحهٔ جدیدی باز نمی‌شود: انتخاب اشتراک و انتخاب قابلیت هم شیت‌های همین
// کیت‌اند (قانون: باز شدن از همین صفحه، بدون route جدید).
// فرانت چیزی محاسبه نمی‌کند (§55) — فقط مقادیر سرور نمایش داده می‌شود.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/feature_usage_labels.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_add_quota_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_quota_details_dialog_view.dart';

export 'package:smart_admin_app/shared/dialogs/mobile_dialogs/feature_usage_labels.dart';

/// یک‌جا خواندن مصرف: بدون `subscription` = هر چیزی که فعال است
/// (اشتراک اصلی و افزونه‌ها)؛ با `subscription` = فقط همان مورد.
Future<void> showSubscriptionUsageDetailsDialog(
  BuildContext context, {
  SubscriptionModel? subscription,
}) async {
  final sub = context.read<SubscriptionProvider>();
  if (!sub.state.loaded) {
    ToastService().showInfoGlobal('در حال دریافت جزئیات استفاده…');
    await sub.load();
  }
  if (!context.mounted) return;

  final subjects = subscription != null
      ? <SubscriptionModel>[subscription]
      : sub.activeSubjects;
  if (subjects.isEmpty) {
    ToastService().showInfoGlobal(
      sub.state.error.isNotEmpty
          ? sub.state.error
          : 'اشتراک یا افزونه فعالی ندارید که مصرفش نمایش داده شود.',
    );
    return;
  }

  SubscriptionModel? target = subjects.first;
  if (subjects.length > 1) {
    if (!context.mounted) return;
    final picked = await showMobileDialog<SubscriptionModel>(
      context,
      _ActiveSubjectsDialog(sub: sub, subjects: subjects),
    );
    if (picked == null) return;
    target = picked;
  }
  if (!context.mounted) return;
  await _openSubjectUsage(context, sub, target);
}

// ============================================================
// گام ۲ — مصرف یک اشتراک/افزونه: یک قابلیت → مستقیم، چند قابلیت → انتخاب
// ============================================================

Future<void> _openSubjectUsage(
  BuildContext context,
  SubscriptionProvider sub,
  SubscriptionModel s,
) async {
  final usages = sub.usageForSubscription(s.id);
  if (usages.isEmpty) {
    ToastService().showInfoGlobal(
      'برای «${s.planTitle}» رکورد مصرفی ثبت نشده است.',
    );
    return;
  }
  if (usages.length == 1) {
    final entry = usages.entries.first;
    await _openFeatureDialog(context, sub, entry.key, entry.value);
    return;
  }
  final key = await showMobileDialog<String>(
    context,
    _FeatureChoicesDialog(sub: sub, subject: s, usages: usages),
  );
  if (key == null || !context.mounted) return;
  await _openFeatureDialog(context, sub, key, usages[key]);
}

/// گام ۳ — همان دیالوگ جزئیات سهمیه، با snapshot این اشتراک/افزونه.
Future<void> _openFeatureDialog(
  BuildContext context,
  SubscriptionProvider sub,
  String featureKey,
  UsageModel? usage,
) async {
  final catalog = sub.feature(featureKey);
  final icon = kFeatureUsageMeta[featureKey]?.$2 ?? Icons.pie_chart_rounded;
  final title = featureUsageTitle(featureKey, catalog: catalog, usage: usage);
  final rawUnit = (catalog != null && catalog.unit.isNotEmpty)
      ? catalog.unit
      : ((usage?.featureUnit ?? '').isNotEmpty ? usage!.featureUnit : 'مورد');
  final unit = featureUnitFa(rawUnit, featureKey: featureKey);
  final isAccess = featureIsAccessSwitch(unit: rawUnit, catalog: catalog);
  await showMobileDialog(
    context,
    SubscriptionFeatureUsageDialog.forFeature(
      title: title,
      icon: icon,
      unitLabel: unit,
      catalog: catalog,
      usage: usage,
      // سوییچ دسترسی سهمیهٔ قابل‌خرید ندارد.
      onAddQuota: isAccess
          ? null
          : () async {
              Navigator.of(context).maybePop();
              if (!context.mounted) return;
              await showAddFeatureQuotaDialog(
                context,
                featureKey: featureKey,
                featureTitle: title,
                icon: icon,
                unit: unit,
              );
            },
    ),
  );
}

// ============================================================
// شیت «چه چیزی فعال است» — اشتراک اصلی + افزونه‌ها
// ============================================================

class _ActiveSubjectsDialog extends StatelessWidget {
  const _ActiveSubjectsDialog({required this.sub, required this.subjects});

  final SubscriptionProvider sub;
  final List<SubscriptionModel> subjects;

  @override
  Widget build(BuildContext context) {
    return MobileDialogSheet(
      headerIcon: Icons.workspace_premium_rounded,
      title: 'مصرف اشتراک و افزونه‌ها',
      subtitle:
          'کدام اشتراک یا افزونه فعال است — برای جزئیات، یکی را انتخاب کنید',
      children: [
        MDialogCard(
          borderColor: MDialogs.borderSoft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < subjects.length; i++) ...[
                if (i > 0) Container(height: 1, color: MDialogs.borderSoft),
                _rowFor(context, subjects[i]),
              ],
            ],
          ),
        ),
        SizedBox(height: MDialogs.blockGap),
        MDialogAlert(
          background: MDialogs.blueTintSoft,
          borderColor: MDialogs.blueTintBorder,
          textColor: MDialogs.secondary,
          fontSize: 13,
          text: 'اعداد مصرف مستقیماً از سرور اشتراک خوانده می‌شود.',
        ),
      ],
    );
  }

  Widget _rowFor(BuildContext context, SubscriptionModel s) => _PickRow(
        icon: s.parentSubscription == null
            ? Icons.workspace_premium_rounded
            : Icons.extension_outlined,
        title: s.planTitle,
        subtitle: _captionOf(s),
        trailing: MobileStatusBadge(status: s.status),
        onTap: () => Navigator.of(context).pop(s),
      );

  String _captionOf(SubscriptionModel s) {
    final kind = s.parentSubscription == null ? 'اشتراک اصلی' : 'افزونه';
    final expiry = s.endsAt != null
        ? 'اعتبار تا ${DateHelper.toPersianDateShort(s.endsAt!)}'
        : 'بدون محدودیت زمانی';
    final features = sub.usageForSubscription(s.id).length;
    final count =
        features > 0 ? ' • ${NumberHelper.toPersian(features)} قابلیت' : '';
    return '$kind • $expiry$count';
  }
}

// ============================================================
// شیت «کدام قابلیت» — رکوردهای usage همان اشتراک/افزونه
// ============================================================

class _FeatureChoicesDialog extends StatelessWidget {
  const _FeatureChoicesDialog({
    required this.sub,
    required this.subject,
    required this.usages,
  });

  final SubscriptionProvider sub;
  final SubscriptionModel subject;
  final Map<String, UsageModel> usages;

  @override
  Widget build(BuildContext context) {
    final isAddon = subject.parentSubscription != null;
    final keys = usages.keys.toList()
      ..sort((a, b) => featureUsageTitle(a).compareTo(featureUsageTitle(b)));
    return MobileDialogSheet(
      headerIcon:
          isAddon ? Icons.extension_outlined : Icons.workspace_premium_rounded,
      title: 'جزئیات استفاده — ${subject.planTitle}',
      subtitle: 'برای دیدن سهمیه و میزان مصرف، یک قابلیت را انتخاب کنید',
      children: [
        MDialogCard(
          borderColor: MDialogs.borderSoft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < keys.length; i++) ...[
                if (i > 0) Container(height: 1, color: MDialogs.borderSoft),
                _rowFor(context, keys[i], usages[keys[i]]!),
              ],
            ],
          ),
        ),
        SizedBox(height: MDialogs.blockGap),
        MDialogAlert(
          background: MDialogs.blueTintSoft,
          borderColor: MDialogs.blueTintBorder,
          textColor: MDialogs.secondary,
          fontSize: 13,
          text: '${isAddon ? 'افزونه' : 'اشتراک'} «${subject.planTitle}» '
              '${usages.length.toPersian} قابلیت قابل‌نمایش دارد.',
        ),
      ],
    );
  }

  Widget _rowFor(BuildContext context, String key, UsageModel u) {
    final catalog = sub.feature(key);
    return _PickRow(
      icon: kFeatureUsageMeta[key]?.$2 ?? Icons.pie_chart_rounded,
      title: featureUsageTitle(key, catalog: catalog, usage: u),
      subtitle: _periodOf(u, catalog: catalog),
      value: featureUsageAmountText(u, catalog: catalog),
      onTap: () => Navigator.of(context).pop(key),
    );
  }

  String _periodOf(UsageModel? u, {FeatureCatalogItem? catalog}) {
    final rawUnit = u == null ? '' : rawFeatureUnit(u, catalog);
    if (featureIsAccessSwitch(unit: rawUnit, catalog: catalog)) {
      return 'دسترسی فعال در این اشتراک';
    }
    return u?.periodEnd != null
        ? 'بازنشانی ${DateHelper.toPersianDateShort(u!.periodEnd!)}'
        : 'سهمیهٔ این دوره از سرور';
  }
}

// ============================================================
// ردیف انتخاب مشترک (عنوان + زیرنویس + مقدار + چپ)
// ============================================================

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MDialogs.tileRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            MDialogIconSquare(
              icon: icon,
              background: MDialogs.lightBlue,
              color: MDialogs.blue,
              size: 38,
              iconSize: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MDialogs.sectionTitle,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MDialogs.text(
                      MDialogs.microSize,
                      FontWeight.w500,
                      MDialogs.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 8),
              Text(
                value!,
                style: MDialogs.text(13, FontWeight.w800, mAccent(context)),
              ),
            ],
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_left_rounded,
              size: 20,
              color: MDialogs.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
