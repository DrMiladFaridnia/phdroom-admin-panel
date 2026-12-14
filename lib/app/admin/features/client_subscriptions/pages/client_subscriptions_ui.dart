import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

(int, int)? readClientSubScope(BuildContext context) {
  final center = p.Provider.of<CenterProvider>(context, listen: false);
  return (center.centerId, center.regionId);
}

String describeClientSubError(Object error) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  if (text.isEmpty) return 'خطا در ارتباط با سرور';
  return text;
}

(Color, Color) clientPlanTypeColors(String type) {
  switch (type) {
    case 'individual':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'family':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'corporate':
      return (AdminTokens.indigoPale, AdminTokens.indigo);
    default:
      return (AdminTokens.border, AdminTokens.muted);
  }
}

(Color, Color) clientPlanStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'archived':
      return (AdminTokens.border, AdminTokens.muted);
    default:
      return (AdminTokens.orangePale, AdminTokens.orange);
  }
}

(Color, Color) clientSubscriptionStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'trial':
      return (AdminTokens.skyPale, AdminTokens.sky);
    case 'frozen':
      return (AdminTokens.indigoPale, AdminTokens.indigo);
    case 'grace':
    case 'pending_payment':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'canceled':
    case 'expired':
    case 'suspended':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.border, AdminTokens.muted);
  }
}

String formatClientSubWhen(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw;
  return CommerceFormat.dateTime(dt.toLocal());
}

String clientSubscriptionRemainingLabel(ClientSubscriptionData sub) {
  if (sub.remainingBalances.isEmpty) return '—';
  var sum = 0;
  var unlimited = false;
  for (final value in sub.remainingBalances.values) {
    if (value == null) {
      unlimited = true;
    } else {
      sum += value;
    }
  }
  if (unlimited && sum == 0) return 'نامحدود';
  if (unlimited) return '${CommerceFormat.qty(sum)} + نامحدود';
  return '${CommerceFormat.qty(sum)} جلسه';
}

String formatClientSubDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final dt = DateTime.tryParse(raw);
  if (dt == null) {
    if (raw.length >= 10) return raw.substring(0, 10);
    return raw;
  }
  return CommerceFormat.date(dt.toLocal());
}

class ClientSubHint extends StatelessWidget {
  const ClientSubHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        text,
        style: AdminText.ts(
          AdminText.caption,
          FontWeight.w500,
          context.onSurfaceVariant,
        ),
      ),
    );
  }
}

class ClientSubPill extends StatelessWidget {
  const ClientSubPill({
    super.key,
    required this.label,
    required this.colors,
  });

  final String label;
  final (Color, Color) colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: AdminText.ts(AdminText.caption, FontWeight.w700, colors.$2),
      ),
    );
  }
}

class SubscriptionBenefitBars extends StatelessWidget {
  const SubscriptionBenefitBars({
    super.key,
    required this.subscription,
    this.maxLines = 3,
    this.compact = true,
  });

  final ClientSubscriptionData subscription;
  final int maxLines;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    if (rows.isEmpty) {
      return Text(
        'مانده‌ای ثبت نشده',
        style: AdminText.ts(
          AdminText.caption,
          FontWeight.w500,
          context.onSurfaceVariant,
        ),
      );
    }
    final shown = rows.take(maxLines).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in shown) ...[
          _Bar(row: row, compact: compact),
          const SizedBox(height: 6),
        ],
        if (rows.length > shown.length)
          Text(
            '${rows.length - shown.length} مورد دیگر',
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              context.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  List<_BenefitBar> _rows() {
    final snap = subscription.planSnapshot['benefits'];
    if (snap is List && snap.isNotEmpty) {
      final out = <_BenefitBar>[];
      for (final item in snap) {
        if (item is! Map) continue;
        final key = item['benefit_key']?.toString() ?? '';
        final kind = item['kind']?.toString() ?? '';
        final title = (item['title']?.toString() ?? '').trim();
        final label = title.isNotEmpty
            ? title
            : ClientSubscriptionsStrings.benefitKindLabel(kind);
        final unlimited = item['is_unlimited'] == true;
        final granted = item['quantity'] is num
            ? (item['quantity'] as num).toInt()
            : int.tryParse('${item['quantity']}');
        final remaining = key.isEmpty
            ? null
            : subscription.remainingBalances[key];
        out.add(
          _BenefitBar(
            label: label,
            unlimited: unlimited,
            granted: granted,
            remaining: remaining,
          ),
        );
      }
      if (out.isNotEmpty) return out;
    }
    return [
      for (final entry in subscription.remainingBalances.entries)
        _BenefitBar(
          label: entry.key,
          unlimited: entry.value == null,
          granted: null,
          remaining: entry.value,
        ),
    ];
  }
}

class _BenefitBar {
  const _BenefitBar({
    required this.label,
    required this.unlimited,
    required this.granted,
    required this.remaining,
  });

  final String label;
  final bool unlimited;
  final int? granted;
  final int? remaining;
}

class _Bar extends StatelessWidget {
  const _Bar({required this.row, required this.compact});

  final _BenefitBar row;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final remaining = row.remaining;
    final granted = row.granted;
    final knownMax =
        !row.unlimited && granted != null && granted > 0 && remaining != null;
    final double? value;
    if (row.unlimited) {
      value = 1;
    } else if (knownMax) {
      value = (remaining / granted).clamp(0.0, 1.0);
    } else if (remaining != null) {
      value = null;
    } else {
      value = 0;
    }
    final caption = row.unlimited
        ? 'نامحدود'
        : remaining == null
            ? 'مانده نامشخص'
            : granted != null && granted > 0
                ? '${CommerceFormat.qty(remaining)} از ${CommerceFormat.qty(granted)}'
                : 'مانده ${CommerceFormat.qty(remaining)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                row.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(
                  compact ? AdminText.caption : AdminText.field,
                  FontWeight.w600,
                  context.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              caption,
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w600,
                context.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: value,
            backgroundColor: context.outlineVariant.withValues(alpha: 0.7),
            color: context.primary,
          ),
        ),
      ],
    );
  }
}
