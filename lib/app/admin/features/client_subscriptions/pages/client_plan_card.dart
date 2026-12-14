import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_subscriptions_ui.dart';

/// Same height as the plans grid cell so the live preview matches the list.
const double kClientPlanCardExtent = 272;

String clientPlanServicesSummary(
  ClientPlanData plan,
  Map<int, String> serviceNames,
) {
  final parts = <String>[];
  for (final benefit in plan.benefits) {
    final title = benefit.title.trim();
    if (title.isNotEmpty) {
      parts.add(title);
      continue;
    }
    if (benefit.serviceIds.isEmpty) {
      parts.add(ClientSubscriptionsStrings.benefitKindLabel(benefit.kind));
      continue;
    }
    parts.add(
      benefit.serviceIds
          .map((id) => serviceNames[id] ?? 'خدمت $id')
          .join('، '),
    );
  }
  if (parts.isEmpty) return 'بدون خدمت';
  return parts.join(' · ');
}

String clientPlanSessionsLabel(ClientPlanData plan) {
  var total = 0;
  var unlimited = false;
  var any = false;
  for (final benefit in plan.benefits) {
    any = true;
    if (benefit.isUnlimited) {
      unlimited = true;
    } else {
      total += benefit.quantity ?? 0;
    }
  }
  if (!any) return '۰ جلسه';
  if (unlimited && total == 0) return 'نامحدود';
  if (unlimited) return '${CommerceFormat.qty(total)}+';
  return '${CommerceFormat.qty(total)} جلسه';
}

class ClientPlanHoverCard extends StatefulWidget {
  const ClientPlanHoverCard({
    super.key,
    required this.plan,
    this.serviceNames = const {},
    this.subscriberCount,
    this.onToggleActive,
    this.onSubscribers,
    this.onOrganizations,
    this.onEdit,
    this.onCopy,
    this.onArchive,
    this.onDelete,
  });

  final ClientPlanData plan;
  final Map<int, String> serviceNames;
  final int? subscriberCount;
  final ValueChanged<bool>? onToggleActive;
  final VoidCallback? onSubscribers;
  final VoidCallback? onOrganizations;
  final VoidCallback? onEdit;
  final VoidCallback? onCopy;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;

  @override
  State<ClientPlanHoverCard> createState() => _ClientPlanHoverCardState();
}

class _ClientPlanHoverCardState extends State<ClientPlanHoverCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final colors = clientPlanTypeColors(plan.planType);
    final subscribers = widget.subscriberCount ?? plan.subscriberCount;
    final unit = plan.currencyLabel.isEmpty ? 'تومان' : plan.currencyLabel;
    final sale = plan.salePrice;
    final showSale = sale != null && sale != plan.basePrice;
    final actions = <(String, VoidCallback, bool)>[
      if (widget.onSubscribers != null) ('مشترکین', widget.onSubscribers!, false),
      if (widget.onOrganizations != null && plan.isCorporate)
        ('سازمان‌ها', widget.onOrganizations!, false),
      if (widget.onEdit != null) ('ویرایش', widget.onEdit!, false),
      if (widget.onCopy != null) ('کپی', widget.onCopy!, false),
      if (widget.onArchive != null && plan.status != 'archived')
        ('بایگانی', widget.onArchive!, false),
      if (widget.onDelete != null) ('حذف', widget.onDelete!, true),
    ];

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AdminTokens.animMed,
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
          border: Border.all(
            color: _hover
                ? context.primary.withValues(alpha: 0.35)
                : context.outlineVariant.withValues(alpha: 0.75),
          ),
          boxShadow: _hover
              ? AdminTokens.liftShadow(context, context.primary)
              : AdminTokens.softShadow(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    plan.title.isEmpty ? 'پلن بدون عنوان' : plan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(15, FontWeight.w800, context.onSurface),
                  ),
                ),
                const SizedBox(width: 6),
                _TypeBadge(
                  label: ClientSubscriptionsStrings.planTypeLabel(plan.planType),
                  colors: colors,
                ),
                Switch(
                  value: plan.isActive,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: plan.status == 'archived'
                      ? null
                      : widget.onToggleActive,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              clientPlanServicesSummary(plan, widget.serviceNames),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                12.5,
                FontWeight.w600,
                context.onSurface.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _MetaChip(
                  label: clientPlanSessionsLabel(plan),
                  tone: AdminTokens.blue,
                ),
                _MetaChip(
                  label: plan.validityDays == null
                      ? 'بدون اعتبار'
                      : '${CommerceFormat.qty(plan.validityDays)} روز',
                  tone: AdminTokens.muted,
                ),
                _MetaChip(
                  label: showSale
                      ? 'فروش ${CommerceFormat.money(sale, withUnit: false)}'
                      : '${CommerceFormat.money(plan.effectivePrice, withUnit: false)} $unit',
                  tone: AdminTokens.green,
                ),
                if (showSale)
                  _MetaChip(
                    label:
                        'قیمت ${CommerceFormat.money(plan.basePrice, withUnit: false)}',
                    tone: AdminTokens.orange,
                  ),
                _MetaChip(
                  label: '${CommerceFormat.qty(subscribers)} مشترک',
                  tone: AdminTokens.purple,
                ),
              ],
            ),
            const Spacer(),
            if (actions.isNotEmpty)
              Wrap(
                spacing: 2,
                runSpacing: 0,
                children: [
                  for (final action in actions)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor:
                            action.$3 ? context.error : context.primary,
                      ),
                      onPressed: action.$2,
                      child: Text(
                        action.$1,
                        style: AdminText.ts(
                          12,
                          FontWeight.w700,
                          action.$3 ? context.error : context.primary,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.label, required this.colors});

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
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: AdminText.ts(11.5, FontWeight.w700, tone),
      ),
    );
  }
}
