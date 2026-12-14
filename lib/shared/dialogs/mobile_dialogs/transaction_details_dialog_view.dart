// lib/app/shared/dialogs/mobile_dialogs/transaction_details_dialog_view.dart
//
// DIALOG 06 (موبایل) — «جزئیات تراکنش کیف پول» (Read-only)
// Accent: سبز — فقط خود Bottom Sheet.
// داده فقط از WalletTransaction سرور (§16)؛ مقدار ساختگی نمایش داده نمی‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/wallet_labels.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

class TransactionDetailsDialogView extends StatelessWidget {
  const TransactionDetailsDialogView({
    super.key,
    this.tx,
    this.orderNumber,
    this.onViewOrder,
  });

  final WalletTxModel? tx;
  final String? orderNumber;
  final VoidCallback? onViewOrder;

  bool get _demo => tx == null;

  @override
  Widget build(BuildContext context) {
    final t = tx;
    final isCredit = (t?.amount ?? 0) >= 0;
    final failed =
        t != null && (t.status == 'FAILED' || t.status == 'CANCELLED');
    final pending = t != null && t.status == 'PENDING';

    final typeText = t == null
        ? '—'
        : [
            walletCategoryLabel(t.category),
            walletTypeLabel(t.transactionType),
          ].where((e) => e.isNotEmpty).join(' • ');

    final statusText = t == null ? '—' : walletTxStatusLabel(t.status);

    final order =
        orderNumber ??
        (t == null
            ? null
            : (t.referenceType.toUpperCase() == 'ORDER' && t.referenceId != null
                  ? '#${t.referenceId}'
                  : null));

    return MobileDialogSheet(
      headerIcon: Icons.receipt_long_rounded,
      title: 'جزئیات تراکنش',
      subtitle: failed
          ? 'این تراکنش ناموفق بود.'
          : pending
          ? 'تراکنش در حال پردازش است.'
          : 'تراکنش با موفقیت انجام شد.',
      children: [
        Column(
          children: [
            // ── 1. Status + Amount ──
            const SizedBox(height: 6),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: failed
                    ? MDialogs.pinkTint
                    : pending
                    ? MDialogs.orangeTint
                    : MDialogs.greenTint,
              ),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: failed
                      ? MDialogs.red
                      : pending
                      ? MDialogs.orange
                      : MDialogs.greenBtn,
                ),
                child: Icon(
                  failed
                      ? Icons.close_rounded
                      : pending
                      ? Icons.schedule_rounded
                      : Icons.check_rounded,
                  size: 32,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t == null
                  ? '—'
                  : '${isCredit ? '+' : '−'}${t.amount.abs().toPersianWithComma} تومان',
              style: MDialogs.text(
                MDialogs.totalSize,
                FontWeight.w900,
                failed
                    ? MDialogs.red
                    : isCredit
                    ? MDialogs.greenInk
                    : MDialogs.ink,
              ),
            ),
            const SizedBox(height: 18),
            // ── 2. کارت جزئیات ──
            MDialogCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              borderColor: MDialogs.border,
              child: Column(
                children: [
                  MDialogFieldRow(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'نوع',
                    value: typeText,
                  ),
                  MDialogFieldRow(
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: failed
                        ? MDialogs.red
                        : pending
                        ? MDialogs.orange
                        : MDialogs.greenBtn,
                    label: 'وضعیت',
                    value: statusText,
                    valueWidget: _StatusBadge(
                      text: statusText,
                      failed: failed,
                      pending: pending,
                    ),
                  ),
                  MDialogFieldRow(
                    icon: Icons.arrow_downward_rounded,
                    label: 'موجودی قبل',
                    value: t == null
                        ? '—'
                        : '${t.balanceBefore.toPersianWithComma} تومان',
                  ),
                  MDialogFieldRow(
                    icon: Icons.arrow_upward_rounded,
                    label: 'موجودی بعد',
                    value: t == null
                        ? '—'
                        : '${t.balanceAfter.toPersianWithComma} تومان',
                  ),
                  MDialogFieldRow(
                    icon: Icons.calendar_month_rounded,
                    label: 'تاریخ',
                    value: t?.createdAt != null
                        ? DateHelper.toPersianDateShort(t!.createdAt!)
                        : '—',
                  ),
                  MDialogFieldRow(
                    icon: Icons.schedule_rounded,
                    label: 'ساعت',
                    value: t?.createdAt != null
                        ? DateHelper.toPersianTime(t!.createdAt!)
                        : '—',
                  ),
                  MDialogFieldRow(
                    icon: Icons.tag_rounded,
                    label: 'شناسه مرجع',
                    value: (t?.referenceId) != null
                        ? '${t!.referenceType}-${t.referenceId}'
                        : '—',
                  ),
                  if (order != null)
                    MDialogFieldRow(
                      icon: Icons.receipt_long_rounded,
                      label: 'شماره سفارش',
                      value: order,
                    ),
                  MDialogFieldRow(
                    icon: Icons.description_outlined,
                    label: 'توضیحات',
                    value: '',
                    showDivider: false,
                    valueWidget: SizedBox(
                      width: 240,
                      child: Text(
                        (t?.description.isNotEmpty ?? false)
                            ? t!.description
                            : '—',
                        textAlign: TextAlign.start,
                        style: MDialogs.text(
                          12.5,
                          FontWeight.w500,
                          MDialogs.secondary,
                          height: 1.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ── 3. دکمه‌ها ──
            MDialogPrimaryButton(
              label: 'متوجه شدم',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            if (onViewOrder != null || !_demo) ...[
              const SizedBox(height: 10),
              MDialogSecondaryButton(
                label: 'مشاهده سفارش',
                icon: Icons.open_in_new_rounded,
                onPressed: onViewOrder,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.text,
    this.failed = false,
    this.pending = false,
  });

  final String text;
  final bool failed;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: failed
            ? MDialogs.pinkTint
            : pending
            ? MDialogs.orangeTint
            : MDialogs.greenTint,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: MDialogs.text(
          13,
          FontWeight.w800,
          failed
              ? MDialogs.red
              : pending
              ? MDialogs.orange
              : MDialogs.greenBtn,
        ),
      ),
    );
  }
}
