// lib/app/pages/finance/wallet_admin_dialogs.dart
// DIALOGS (SHARED SHELL: KitModal): Wallet Details Drawer / Wallet Adjustment /
// Wallet Status / Txn Details + Reversal.
// §16/#20: هیچ مقداری در UI ساخته نمی‌شود؛ تعدیل/وضعیت/بازگشت همه از سرویس
// و پس از تأیید سرور. §17: retry همان گفت‌وگو با idempotency key مبلغ تکراری
// نمی‌سازد. §9/#25: اصلاح تاریخچه فقط با Reversal.

import 'dart:math';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/wallet_labels.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/orders_admin/pages/order_details_admin_dialog.dart';

/// کلید Idempotency برای یک گفت‌وگو — hex تصادفی از Random.secure (بدون پکیج).
/// Random.secure().nextInt سقف ۲^۳۲ دارد، پس هر قطعه ۸ رقم هگز (۳۲ بیت) است.
String _newIdempotencyKey(String prefix) {
  final rnd = Random.secure();
  String hex(int units) => List.generate(
        units,
        (_) => rnd.nextInt(0x100000000).toRadixString(16).padLeft(8, '0'),
      ).join();
  return '$prefix-${DateTime.now().millisecondsSinceEpoch.toRadixString(16)}-${hex(3)}';
}

void _toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
}

int _mapMoney(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is num) return v.round();
  return int.tryParse(v?.toString().replaceAll(RegExp(r'[^0-9-]'), '') ?? '') ??
      0;
}

// ============================================================
// جزئیات کیف پول
// ============================================================

Future<bool?> showWalletDetailsDialog(
  BuildContext context,
  WalletModel wallet, {
  VoidCallback? onChanged,
  // §52: موجودی مرکز/منطقه فقط با «مدیریت کل» تعدیل می‌شود؛ بقیه شارژ می‌کنند.
  bool canAdjust = true,
}) async {
  final service = WalletAdminService();
  var w = wallet;
  Map<String, dynamic>? detail;
  Paged<WalletTxModel> txns = const Paged();
  try {
    final d = await service.walletDetail(wallet.id);
    detail = d;
    final raw = d['wallet'];
    if (raw is Map) {
      w = WalletModel.fromJson(Map<String, dynamic>.from(raw));
    }
  } catch (_) {
    try {
      txns = await service.listTransactions(walletId: wallet.id);
    } catch (_) {}
  }
  final txList = (detail?['recent_transactions'] as List?)
          ?.map((e) => WalletTxModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList() ??
      const <WalletTxModel>[];
  if (!context.mounted) return null;

  final ownerText = w.ownerLabel.isNotEmpty ? w.ownerLabel : w.ownerType;
  return showAdminDialog<bool>(
    context,
    title: 'جزئیات کیف پول',
    subtitle: '#${DialogKit.fa(w.id)} — $ownerText',
    icon: Icons.account_balance_wallet_outlined,
    width: 960,
    height: 780,
    body: ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        _walletSummaryCards(context, w),
        const SizedBox(height: 16),
        _walletTxnsCard(
            context, w, txList.isEmpty ? txns.results : txList),
        if (detail != null) ...[
          const SizedBox(height: 16),
          _walletRelatedCard(context, detail),
        ],
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      if (canAdjust) ...[
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'تعدیل موجودی',
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop(true);
            await showWalletAdjustDialog(context, w, onChanged: onChanged);
          },
        ),
      ],
    ],
  );
}

/// ردیف ۴ کارت خلاصهٔ رنگی (موجودی / مسدود / قابل استفاده / وضعیت).
Widget _walletSummaryCards(BuildContext context, WalletModel w) {
  final palette = context.palette;
  final active = w.status == 'ACTIVE';
  final blocked = w.blockedAmount > 0;

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'موجودی',
      value: CommerceFormat.money(w.balance, withUnit: false),
      icon: Icons.account_balance_wallet_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'مسدود',
      value: CommerceFormat.money(w.blockedAmount, withUnit: false),
      icon: Icons.lock_outline_rounded,
      tint: blocked ? palette.errorContainer : palette.surfaceContainerHigh,
      iconBg: (blocked ? palette.error : palette.onSurfaceVariant).withValues(
        alpha: 0.16,
      ),
      iconColor: blocked ? palette.error : palette.onSurfaceVariant,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'قابل استفاده',
      value: CommerceFormat.money(w.availableBalance, withUnit: false),
      icon: Icons.check_circle_outline_rounded,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'وضعیت',
      value: walletStatusLabel(w.status),
      icon: active
          ? Icons.check_circle_outline_rounded
          : Icons.pause_circle_outline_rounded,
      tint: active ? palette.successContainer : palette.warningContainer,
      iconBg: (active ? palette.success : palette.warning).withValues(
        alpha: 0.16,
      ),
      iconColor: active ? palette.success : palette.warning,
      dot: active ? palette.success : palette.warning,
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

/// کارت آخرین تراکنش‌ها (تمام عرض) — ردیف‌های آیکن + شرح + مبلغ (§21 فقط‌خواندنی).
Widget _walletTxnsCard(
  BuildContext context,
  WalletModel wallet,
  List<WalletTxModel> txns,
) {
  return KitSectionCard(
    icon: Icons.history_rounded,
    title: 'آخرین تراکنش‌ها',
    child: txns.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'تراکنشی ثبت نشده',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: context.palette.onSurfaceVariant,
              ),
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < txns.length; i++)
                _walletTxnRow(
                  context,
                  txns[i],
                  last: i == txns.length - 1,
                  onTap: () => showWalletTxnDetailsDialog(
                    context,
                    txns[i],
                    onChanged: () => showWalletDetailsDialog(context, wallet),
                  ),
                ),
            ],
          ),
  );
}

Widget _walletTxnRow(
  BuildContext context,
  WalletTxModel t, {
  bool last = false,
  VoidCallback? onTap,
}) {
  final palette = context.palette;
  final isCredit = t.transactionType == 'CREDIT';
  final isHold =
      t.transactionType == 'HOLD' || t.transactionType == 'RELEASE';
  final tone = isHold
      ? palette.warning
      : isCredit
      ? palette.success
      : palette.error;

  return InkWell(
    onTap: onTap,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              KitIconBox(
                icon: isHold
                    ? Icons.lock_outline_rounded
                    : isCredit
                ? Icons.south_west_rounded
                : Icons.north_west_rounded,
                background: tone.withValues(alpha: 0.14),
                color: tone,
                size: 34,
                iconSize: 17,
                radius: 9,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      walletCategoryLabel(t.category),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      CommerceFormat.dateTime(t.createdAt),
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 11.5,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${isCredit || t.transactionType == 'RELEASE' ? '+' : '-'}'
                '${CommerceFormat.money(t.amount, withUnit: false)}',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: tone,
                ),
              ),
            ],
          ),
        ),
        if (!last)
          Divider(
            height: 1,
            thickness: 1,
            color: palette.outlineVariant.withValues(alpha: 0.6),
          ),
      ],
    ),
  );
}

// ============================================================
// سفارش‌ها و بازپرداخت‌های مرتبط (پرش از ارجاع تراکنش)
// ============================================================

/// کارت «ارجاع‌های مرتبط» — فقط داده‌ای که سرور فرستاده نمایش داده می‌شود؛
/// کلیک روی سفارش به جزئیات همان سفارش می‌رود (§77/#46).
Widget _walletRelatedCard(BuildContext context, Map<String, dynamic> detail) {
  final orders = (detail['related_orders'] as List? ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
  final refunds = (detail['recent_refunds'] as List? ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  final ordersCard = KitSectionCard(
    icon: Icons.receipt_long_outlined,
    title: 'آخرین سفارش‌ها',
    child: orders.isEmpty
        ? _emptyNote(context, 'سفارشی برای این مالک ثبت نشده')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < orders.length; i++)
                InkWell(
                  onTap: () {
                    final id = orders[i]['id'];
                    final orderId =
                        id is int ? id : int.tryParse('$id') ?? 0;
                    if (orderId <= 0) return;
                    showOrderDetailsDialog(
                      context,
                      orderId: orderId,
                      orderNumber: '${orders[i]['order_number'] ?? ''}',
                    );
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      children: [
                        Expanded(
                          child: AdminLtrText(
                            '${orders[i]['order_number'] ?? ''}',
                            style: adminCellStyle(bold: true),
                          ),
                        ),
                        Text(
                          CommerceFormat.money(_mapMoney(orders[i], 'payable_amount')),
                          style: adminCellStyle(),
                        ),
                        const SizedBox(width: 8),
                        CommerceStatusBadge(
                            status: '${orders[i]['status'] ?? ''}'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );

  final refundsCard = KitSectionCard(
    icon: Icons.undo_rounded,
    title: 'آخرین بازپرداخت‌ها',
    child: refunds.isEmpty
        ? _emptyNote(context, 'بازپرداختی ثبت نشده')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in refunds)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: AdminLtrText('RF-${r['id'] ?? ''}',
                            style: adminCellStyle(bold: true)),
                      ),
                      Text(
                        CommerceFormat.money(_mapMoney(r, 'amount')),
                        style: adminCellStyle(),
                      ),
                      const SizedBox(width: 8),
                      CommerceStatusBadge(status: '${r['status'] ?? ''}'),
                    ],
                  ),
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
            Expanded(child: ordersCard),
            const SizedBox(width: 16),
            Expanded(child: refundsCard),
          ],
        );
      }
      return Column(
          children: [ordersCard, const SizedBox(height: 16), refundsCard]);
    },
  );
}

Widget _emptyNote(BuildContext context, String text) => Padding(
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

// ============================================================
// تعدیل کیف پول
// ============================================================

/// تعدیل کیف پول — Preview قبل/تغییر/بعد (§20)؛ ارزش نهایی از بک‌اند (§39).
/// تأیید دوم با مبلغ + دلیل (§61)؛ کلید Idempotency یک‌بار در بازشدن دیالوگ (§17).
Future<bool?> showWalletAdjustDialog(
  BuildContext context,
  WalletModel wallet, {
  VoidCallback? onChanged,
}) {
  final formKey = GlobalKey<_WalletAdjustFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تعدیل کیف پول',
    subtitle: '#${DialogKit.fa(wallet.id)}',
    icon: Icons.tune_rounded,
    width: 540,
    height: 560,
    body: _WalletAdjustForm(
      key: formKey,
      busy: busy,
      wallet: wallet,
      onChanged: onChanged,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت تعدیل',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _WalletAdjustForm extends StatefulWidget {
  const _WalletAdjustForm({
    super.key,
    required this.busy,
    required this.wallet,
    this.onChanged,
  });

  final ValueNotifier<bool> busy;
  final WalletModel wallet;
  final VoidCallback? onChanged;

  @override
  State<_WalletAdjustForm> createState() => _WalletAdjustFormState();
}

class _WalletAdjustFormState extends State<_WalletAdjustForm> {
  final _service = WalletAdminService();
  late final TextEditingController _amount;
  late final TextEditingController _reason;
  // یک‌بار در بازشدن دیالوگ ساخته می‌شود — retry همان گفت‌وگو تکراری نمی‌سازد (§17).
  late final String _idempotencyKey;
  bool _credit = true;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController();
    _reason = TextEditingController();
    _idempotencyKey = _newIdempotencyKey('adj');
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  int _previewAmount() =>
      int.tryParse(_amount.text.trim().replaceAll(RegExp(r'[^\d]'), '')) ?? 0;

  Future<void> submit() async {
    if (widget.busy.value) return;
    final amount = _previewAmount();
    if (amount <= 0 || _reason.text.trim().isEmpty) {
      if (mounted) {
        _toast(context, 'مبلغ مثبت و دلیل الزامی است');
      }
      return;
    }
    final before = widget.wallet.availableBalance;
    final after = before + (_credit ? amount : -amount);
    final confirmed = await showAdminConfirm(
      context,
      title: 'تأیید تعدیل',
      message:
          'آیا از ${_credit ? 'افزایش' : 'کاهش'} ${CommerceFormat.money(amount, withUnit: false)} تومان '
          'مطمئن هستید؟\nموجودی قابل استفاده: ${CommerceFormat.money(before, withUnit: false)} '
          'به ${CommerceFormat.money(after, withUnit: false)} تغییر می‌کند.',
      confirmLabel: 'تأیید و ثبت',
      danger: !_credit,
      detail: _reason.text.trim(),
      requireReason: true,
      reasonLabel: 'دلیل (در ممیزی ثبت می‌شود)',
    );
    if (!confirmed.confirmed || !mounted) return;
    widget.busy.value = true;
    try {
      await _service.adjust(
        walletId: widget.wallet.id,
        amount: _credit ? amount : -amount,
        reason: confirmed.reason,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
      widget.onChanged?.call();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      _toast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      widget.busy.value = false;
      _toast(context, 'خطای غیرمنتظره؛ از سرور پیگیری کنید (کلید درخواست ثابت است).');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KitToggle(
                value: _credit,
                onChanged: (v) => setState(() => _credit = v),
              ),
              const SizedBox(width: 10),
              Text(
                _credit ? 'بستانکار (افزایش)' : 'بدهکار (کاهش)',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _amount,
            label: 'مبلغ',
            icon: Icons.attach_money,
            required: true,
            hint: 'مثلاً 250000',
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _reason,
            label: 'دلیل',
            icon: Icons.notes_rounded,
            required: true,
            maxLines: 3,
            hint: 'دلیل تعدیل (در ممیزی ثبت می‌شود)',
          ),
          const SizedBox(height: 12),
          _AdjustPreview(
            before: widget.wallet.availableBalance,
            amount: _previewAmount(),
            credit: _credit,
          ),
        ],
      ),
    );
  }
}

/// پیش‌نمایش لحظه‌ای قبل/تغییر/بعد (§20) — صرفاً نمایشی؛
/// مقدار نهایی موجودی را بک‌اند تعیین می‌کند و بعد از success رفرش می‌شود (§39/#44).
class _AdjustPreview extends StatelessWidget {
  const _AdjustPreview({
    required this.before,
    required this.amount,
    required this.credit,
  });

  final int before;
  final int amount;
  final bool credit;

  @override
  Widget build(BuildContext context) {
    final signed = credit ? amount : -amount;
    final after = before + signed;
    final palette = context.palette;
    return KitCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'پیش‌نمایش (نهایی پس از تأیید سرور)',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            _previewRow('قبل', CommerceFormat.money(before), palette),
            _previewRow(
              'تغییر',
              '${credit ? '+' : '−'}${CommerceFormat.money(amount)}',
              palette,
              valueColor: credit
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFDC2626),
            ),
            _previewRow(
              'بعد',
              CommerceFormat.money(after),
              palette,
              bold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewRow(
    String k,
    String v,
    AppColorPalette palette, {
    Color? valueColor,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              k,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? palette.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// جزئیات تراکنش + بازگشت تراکنش (§9/#25)
// ============================================================

/// جزئیات تراکنش کیف پول — فقط‌خواندنی (§21)؛ اصلاح فقط با بازگشت تراکنش.
// DIALOG: Wallet Txn Details Drawer → SHARED SHELL: KitModal (admin_dialog_shell)
Future<void> showWalletTxnDetailsDialog(
  BuildContext context,
  WalletTxModel t, {
  VoidCallback? onChanged,
}) async {
  final reversible =
      t.status == 'COMPLETED' &&
      (t.transactionType == 'CREDIT' || t.transactionType == 'DEBIT');
  await showAdminDialog<void>(
    context,
    title: 'جزئیات تراکنش',
    subtitle: 'W-TX-${DialogKit.fa(t.id)}',
    icon: Icons.receipt_long_outlined,
    width: 960,
    height: 780,
    body: ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        _txnSummaryCards(context, t),
        const SizedBox(height: 16),
        _txnInfoCards(context, t),
        const SizedBox(height: 16),
        _txnExtraCard(context, t),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      if (reversible) ...[
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'بازگشت تراکنش',
          background: const Color(0xFFDC2626),
          onPressed: () async {
            final reversed = await _runReversal(context, t);
            if (reversed && context.mounted) {
              Navigator.of(context, rootNavigator: true).pop();
              onChanged?.call();
            }
          },
        ),
      ],
    ],
  );
}

Future<bool> _runReversal(BuildContext context, WalletTxModel t) async {
  final res = await showAdminConfirm(
    context,
    title: 'بازگشت تراکنش',
    message:
        'تراکنش W-TX-${DialogKit.fa(t.id)} با یک تراکنش اصلاحی در جهت مخالف '
        'بازگشت می‌خورد؛ تاریخچه حذف یا ویرایش نمی‌شود. '
        'مبلغ ${CommerceFormat.money(t.amount, withUnit: false)} تومان.',
    confirmLabel: 'بازگشت بده',
    danger: true,
    requireReason: true,
    reasonLabel: 'دلیل بازگشت',
  );
  if (!res.confirmed || !context.mounted) return false;
  try {
    await WalletAdminService()
        .reverseTransaction(txId: t.id, reason: res.reason);
    if (context.mounted) _toast(context, 'تراکنش بازگشت خورد');
    return true;
  } on CommerceApiException catch (e) {
    if (context.mounted) _toast(context, e.message);
  } catch (_) {
    if (context.mounted) {
      _toast(context, 'خطای غیرمنتظره؛ وضعیت تراکنش را از سرور بررسی کنید.');
    }
  }
  return false;
}

/// ردیف ۴ کارت خلاصهٔ رنگی (نوع / مبلغ / موجودی بعد / وضعیت).
Widget _txnSummaryCards(BuildContext context, WalletTxModel t) {
  final palette = context.palette;
  final isCredit = t.transactionType == 'CREDIT';
  final isHold =
      t.transactionType == 'HOLD' || t.transactionType == 'RELEASE';
  final ok = t.status == 'COMPLETED';
  final failed = t.status == 'FAILED' || t.status == 'REVERSED';
  final tone = failed
      ? palette.error
      : ok
      ? palette.success
      : palette.warning;
  final sign = isCredit || t.transactionType == 'RELEASE' ? '+' : '-';

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'نوع',
      value: walletTypeLabel(t.transactionType),
      icon: isHold
          ? Icons.lock_outline_rounded
          : isCredit
      ? Icons.south_west_rounded
      : Icons.north_west_rounded,
      tint: isHold
          ? palette.warningContainer
          : isDepositTone(t)
          ? palette.successContainer
          : palette.errorContainer,
      iconBg: (isHold
              ? palette.warning
              : isDepositTone(t)
              ? palette.success
              : palette.error)
          .withValues(alpha: 0.16),
      iconColor: isHold
          ? palette.warning
          : isDepositTone(t)
          ? palette.success
          : palette.error,
      dot: isHold ? palette.warning : isDepositTone(t) ? palette.success : palette.error,
    ),
    KitSummaryItem(
      label: 'مبلغ',
      value: '$sign${CommerceFormat.money(t.amount, withUnit: false)}',
      icon: Icons.payments_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'موجودی بعد',
      value: CommerceFormat.money(t.balanceAfter, withUnit: false),
      icon: Icons.account_balance_wallet_outlined,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'وضعیت',
      value: walletTxStatusLabel(t.status),
      icon: failed
          ? Icons.error_outline_rounded
          : ok
          ? Icons.check_circle_outline_rounded
          : Icons.hourglass_top_rounded,
      tint: failed
          ? palette.errorContainer
          : ok
          ? palette.successContainer
          : palette.warningContainer,
      iconBg: tone.withValues(alpha: 0.16),
      iconColor: tone,
      dot: tone,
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

bool isDepositTone(WalletTxModel t) =>
    t.transactionType == 'CREDIT' || t.transactionType == 'RELEASE';

/// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: موجودی).
Widget _txnInfoCards(BuildContext context, WalletTxModel t) {
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'نوع',
          value: KitValueText(walletTypeLabel(t.transactionType)),
        ),
        KitDetailRow(
          label: 'دسته‌بندی',
          value: KitValueText(
            t.category.isEmpty ? '—' : walletCategoryLabel(t.category),
          ),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: KitValueText(walletTxStatusLabel(t.status)),
        ),
        KitDetailRow(
          label: 'مبلغ',
          value: KitValueText(CommerceFormat.money(t.amount), ltr: true),
          last: true,
        ),
      ],
    ),
  );
  final bal = KitSectionCard(
    icon: Icons.account_balance_wallet_outlined,
    title: 'موجودی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'موجودی قبل',
          value: KitValueText(
            CommerceFormat.money(t.balanceBefore, withUnit: false),
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'موجودی بعد',
          value: KitValueText(
            CommerceFormat.money(t.balanceAfter, withUnit: false),
            ltr: true,
          ),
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
            Expanded(child: bal),
          ],
        );
      }
      return Column(children: [main, const SizedBox(height: 16), bal]);
    },
  );
}

/// کارت جزئیات تکمیلی (تمام عرض): کیف پول / تاریخ.
/// توضیح خام سرور (مثل «خرید دوره …») عمداً نشان داده نمی‌شود.
Widget _txnExtraCard(BuildContext context, WalletTxModel t) {
  return KitSectionCard(
    icon: Icons.more_horiz_rounded,
    title: 'جزئیات تکمیلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'کیف پول',
          value: KitValueText('#${DialogKit.fa(t.wallet)}', ltr: true),
        ),
        KitDetailRow(
          label: 'تاریخ',
          value: KitValueText(CommerceFormat.dateTime(t.createdAt)),
          last: true,
        ),
      ],
    ),
  );
}
