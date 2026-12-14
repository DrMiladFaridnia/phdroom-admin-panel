import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

/// برچسب‌های فارسی حسابداری تابَن. شناسهٔ عددی و تاریخ خام هیچ‌وقت برنمی‌گردد.
String accountingPartyFa(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'provider':
      return 'متخصص';
    case 'organization':
    case 'organisation':
    case 'org':
      return 'سازمان';
    case 'client':
    case 'customer':
      return 'مراجع';
    case 'center':
    case 'centre':
      return 'مرکز';
    default:
      return _keepPersian(raw, 'طرف حساب');
  }
}

String accountingStatusFa(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'draft':
      return 'پیش‌نویس';
    case 'issued':
      return 'صادر شده';
    case 'void':
    case 'voided':
      return 'باطل';
    case 'paid':
      return 'پرداخت‌شده';
    case 'cancelled':
    case 'canceled':
      return 'لغو شده';
    default:
      return _keepPersian(raw, '—');
  }
}

String accountingSourceFa(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'billing_payment':
    case 'payment':
      return 'پرداخت';
    case 'billing_refund':
    case 'refund':
      return 'بازپرداخت';
    case 'provider_share_accrual':
    case 'provider_share':
      return 'سهم متخصص';
    case 'settlement':
      return 'تسویه';
    case 'internal_invoice':
    case 'invoice':
      return 'فاکتور داخلی';
    case 'internal_invoice_void':
    case 'invoice_void':
      return 'ابطال فاکتور';
    case 'manual':
      return 'سند دستی';
    case 'resource_sharing':
      return 'اشتراک منبع';
    case 'wallet':
      return 'کیف پول';
    case 'billing':
      return 'صورتحساب';
    case 'penalty':
      return 'جریمه';
    default:
      return _keepPersian(raw, 'سایر');
  }
}

String accountingAccountCodeFa(String code) {
  switch (code.trim().toUpperCase()) {
    case 'CASH_WALLET':
      return 'نقد / کیف‌پول';
    case 'SERVICE_REVENUE':
      return 'درآمد خدمت';
    case 'PROVIDER_SHARE':
      return 'سهم متخصص';
    case 'PENALTY':
      return 'جریمه';
    case 'CLEARING':
      return 'حساب واسط';
    default:
      final t = code.trim();
      return t.isEmpty ? '—' : t;
  }
}

CommerceStatusBadge accountingStatusBadge(String raw) {
  final key = switch (raw.trim().toLowerCase()) {
    'draft' => 'DRAFT',
    'issued' => 'ISSUED',
    'void' || 'voided' => 'REVOKED',
    'paid' => 'PAID',
    'cancelled' || 'canceled' => 'CANCELLED',
    _ => 'PENDING',
  };
  return CommerceStatusBadge(status: key, label: accountingStatusFa(raw));
}

String accountingMoney(String raw) {
  final n = accountingAmountOrNull(raw);
  if (n == null) return '—';
  return CommerceFormat.money(n);
}

num accountingAmount(String raw) => accountingAmountOrNull(raw) ?? 0;

num? accountingAmountOrNull(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  text = text.replaceAll(',', '').replaceAll('٬', '').replaceAll(' ', '');
  text = _westernDigits(text);
  return num.tryParse(text);
}

String accountingDate(String raw) =>
    CommerceFormat.date(DateHelper.parseApi(raw));

String accountingDateTime(String raw) =>
    CommerceFormat.dateTime(DateHelper.parseApi(raw));

/// متن آزاد، مگر اینکه خودش یک شناسهٔ خام باشد (`12` یا `provider:5`).
String? accountingSafeText(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return null;
  if (RegExp(r'^\d+$').hasMatch(t)) return null;
  if (RegExp(r'^[A-Za-z_]+:\d+$').hasMatch(t)) return null;
  return t;
}

class AccountingDetailRows extends StatelessWidget {
  const AccountingDetailRows({super.key, required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    label,
                    style: adminCellStyle(color: AdminTokens.muted),
                  ),
                ),
                Expanded(
                  child: Text(value, style: adminCellStyle(bold: true)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _keepPersian(String raw, String fallback) {
  final t = raw.trim();
  if (t.isEmpty || RegExp(r'\d').hasMatch(t)) return fallback;
  if (RegExp(r'[\u0600-\u06FF]').hasMatch(t)) return t;
  return fallback;
}

String _westernDigits(String raw) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final buf = StringBuffer();
  for (final rune in raw.runes) {
    final ch = String.fromCharCode(rune);
    final fi = fa.indexOf(ch);
    if (fi >= 0) {
      buf.write(fi);
      continue;
    }
    final ai = ar.indexOf(ch);
    if (ai >= 0) {
      buf.write(ai);
      continue;
    }
    buf.write(ch);
  }
  return buf.toString();
}
