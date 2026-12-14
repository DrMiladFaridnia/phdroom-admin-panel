// «مدیریت درآمدها» — سفارش، پرداخت و تراکنش کیف پول در یک جدول.
// جستجو روی نام، موبایل، کد ملی، شناسه و شماره سفارش سمت سرور انجام می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/revenue_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/orders_admin/pages/order_details_admin_dialog.dart';

class RevenueAdminView extends StatefulWidget {
  const RevenueAdminView({super.key, this.initialKind = 'all'});

  /// `order` / `payment` / `wallet` برای مسیرهای قبلی همان سه منو.
  final String initialKind;

  @override
  State<RevenueAdminView> createState() => _RevenueAdminViewState();
}

class _RevenueAdminViewState extends State<RevenueAdminView> {
  final _service = RevenueAdminService();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<RevenueRow> _rows = const [];
  RevenueSummary _summary = const RevenueSummary();
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';

  late String _kind = widget.initialKind;
  String _status = 'all';
  DateTime? _from;
  DateTime? _to;

  static const _kinds = <(String, String)>[
    ('all', 'همه انواع'),
    ('order', 'سفارش'),
    ('payment', 'پرداخت'),
    ('wallet', 'تراکنش کیف پول'),
    ('course', 'خرید دوره'),
    ('subscription', 'خرید اشتراک'),
    ('test', 'خرید آزمون'),
    ('service', 'خرید خدمت'),
    ('addon', 'افزودنی'),
    ('topup', 'شارژ کیف پول'),
    ('purchase', 'خرید از کیف پول'),
    ('refund', 'بازگشت وجه'),
    ('gateway', 'پرداخت درگاه'),
    ('wallet_pay', 'پرداخت با کیف پول'),
  ];

  static const _statuses = <(String, String)>[
    ('all', 'همه وضعیت‌ها'),
    ('success', 'موفق / پرداخت‌شده'),
    ('pending', 'در انتظار'),
    ('failed', 'ناموفق'),
    ('cancelled', 'لغو / منقضی'),
    ('refunded', 'بازپرداخت'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final page = await _service.list(
        page: _page,
        q: _searchCtrl.text,
        kind: _kind,
        status: _status,
        dateFrom: _iso(_from),
        dateTo: _iso(_to),
      );
      if (!mounted) return;
      setState(() {
        _rows = page.rows.results;
        _summary = page.summary;
        _pages = page.rows.totalPages;
        _total = page.rows.count;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در بارگذاری درآمدها';
      });
    }
  }

  void _apply() {
    setState(() => _page = 1);
    _load();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _apply);
  }

  void _clear() {
    setState(() {
      _searchCtrl.clear();
      _kind = 'all';
      _status = 'all';
      _from = null;
      _to = null;
      _page = 1;
    });
    _load();
  }

  Future<void> _pickDate({required bool from}) async {
    final now = DateTime.now();
    final initial = (from ? _from : _to) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (from) {
        _from = picked;
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
    });
    _apply();
  }

  Future<void> _open(RevenueRow row) async {
    switch (row.source) {
      case 'order':
        await showOrderDetailsDialog(
          context,
          orderId: row.sourceId,
          orderNumber: row.reference,
        );
      case 'payment':
        await showPaymentDetailsDrawer(context, row.sourceId, onChanged: _load);
      case 'wallet':
        try {
          final tx = await WalletAdminService().transactionDetail(row.sourceId);
          if (!mounted) return;
          await showWalletTxnDetailsDialog(context, tx, onChanged: _load);
        } on CommerceApiException catch (e) {
          if (!mounted) return;
          setState(() => _error = e.message);
        }
    }
  }

  String _rangeLabel() {
    if (_total == 0) return 'موردی یافت نشد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'درآمدی یافت نشد',
      emptySubtitle: 'نام، موبایل، کد ملی یا نوع را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل ردیف‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.receipt_long_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'سفارش‌ها',
          value: CommerceFormat.qty(_summary.orders),
          icon: Icons.shopping_cart_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'پرداخت‌ها',
          value: CommerceFormat.qty(_summary.payments),
          icon: Icons.credit_card_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پرداخت موفق (تومان)',
          value: CommerceFormat.money(
            _summary.successfulPaymentAmount,
            withUnit: false,
          ),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 1280;
          final kind = SizedBox(
            width: 180,
            child: AdminDropdown<String>(
              value: _kind,
              items: _kinds,
              onChanged: (v) {
                _kind = v ?? 'all';
                _apply();
              },
            ),
          );
          final status = SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _status,
              items: _statuses,
              onChanged: (v) {
                _status = v ?? 'all';
                _apply();
              },
            ),
          );
          final from = _DateChip(
            label: _from == null
                ? 'از تاریخ'
                : 'از ${DateHelper.toPersianDateShort(_from!)}',
            active: _from != null,
            onTap: () => _pickDate(from: true),
            onClear: _from == null
                ? null
                : () {
                    setState(() => _from = null);
                    _apply();
                  },
          );
          final to = _DateChip(
            label: _to == null
                ? 'تا تاریخ'
                : 'تا ${DateHelper.toPersianDateShort(_to!)}',
            active: _to != null,
            onTap: () => _pickDate(from: false),
            onClear: _to == null
                ? null
                : () {
                    setState(() => _to = null);
                    _apply();
                  },
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'نام، موبایل، کد ملی یا شماره سفارش',
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _apply(),
            width: narrow ? 320 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clear,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [kind, status, from, to, search, clear]
                : [kind, status, from, to, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1100,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('شخص', flex: 3),
          AdminColumn('منبع', flex: 2),
          AdminColumn('نوع', flex: 2),
          AdminColumn('شرح', flex: 4),
          AdminColumn(
            'مبلغ (تومان)',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in _rows)
            AdminRowData(
              onTap: () => _open(row),
              mobile: [
                AdminMobileField(
                  'شخص',
                  row.personName.isEmpty ? '—' : row.personName,
                ),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: row.status,
                    label: row.statusLabel,
                  ),
                ),
                AdminMobileField('منبع', _RevenueChip.source(row)),
                AdminMobileField('نوع', _RevenueChip.kind(row)),
                AdminMobileField('شرح', _displayTitle(row)),
                AdminMobileField(
                  'مبلغ',
                  CommerceFormat.money(row.signedAmount),
                ),
                AdminMobileField('تاریخ', CommerceFormat.dateTime(row.createdAt)),
              ],
              cells: [
                Text(
                  row.personName.isEmpty ? '—' : row.personName,
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                _RevenueChip.source(row),
                _RevenueChip.kind(row),
                Text(
                  _displayTitle(row),
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  CommerceFormat.money(row.signedAmount, withUnit: false),
                  style: adminCellStyle(
                    bold: true,
                    color: row.direction == 'out'
                        ? AdminTokens.red
                        : row.direction == 'in'
                            ? AdminTokens.teal
                            : null,
                  ),
                ),
                CommerceStatusBadge(status: row.status, label: row.statusLabel),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CommerceFormat.date(row.createdAt),
                      style: adminCellStyle(),
                    ),
                    Text(
                      CommerceFormat.time(row.createdAt),
                      style: adminSoftCellStyle(),
                    ),
                  ],
                ),
                AdminRowActionIcon(
                  icon: IconsaxPlusLinear.eye,
                  tooltip: 'جزئیات',
                  onTap: () => _open(row),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// شرح خوانا — پیشوندهای تکراری مثل «پرداخت درگاه» حذف می‌شوند.
String _displayTitle(RevenueRow row) {
  var title = row.title.trim();
  if (title.isEmpty) return row.kindLabel.isEmpty ? '—' : row.kindLabel;
  const noise = [
    'پرداخت درگاه — ',
    'پرداخت درگاه - ',
    'پرداخت درگاه–',
    'پرداخت درگاه—',
    'پرداخت درگاه',
    'پرداخت با کیف پول — ',
    'پرداخت با کیف پول - ',
    'پرداخت با کیف پول',
  ];
  for (final prefix in noise) {
    if (title.startsWith(prefix)) {
      title = title.substring(prefix.length).trim();
      break;
    }
  }
  if (title.startsWith('—') || title.startsWith('-')) {
    title = title.substring(1).trim();
  }
  return title.isEmpty ? (row.kindLabel.isEmpty ? '—' : row.kindLabel) : title;
}

String _cleanKindLabel(RevenueRow row) {
  var label = row.kindLabel.trim();
  for (final prefix in [
    'پرداخت درگاه — ',
    'پرداخت درگاه - ',
    'پرداخت درگاه—',
    'پرداخت درگاه',
    'پرداخت با کیف پول — ',
    'پرداخت با کیف پول - ',
    'پرداخت با کیف پول',
  ]) {
    if (label.startsWith(prefix)) {
      label = label.substring(prefix.length).trim();
      break;
    }
  }
  if (label.isEmpty) {
    return switch (row.kind) {
      'COURSE' => 'خرید دوره',
      'SUBSCRIPTION' => 'خرید اشتراک',
      'TEST' => 'خرید آزمون',
      'SERVICE' => 'خرید خدمت',
      'ADDON' => 'افزودنی',
      'WALLET_TOPUP' || 'TOPUP' => 'شارژ کیف پول',
      'GATEWAY' => 'درگاه',
      'WALLET' => 'کیف پول',
      'PURCHASE' => 'خرید',
      'REFUND' => 'بازگشت وجه',
      _ => row.sourceLabel,
    };
  }
  return label;
}

String? _iso(DateTime? value) {
  if (value == null) return null;
  final m = value.month.toString().padLeft(2, '0');
  final d = value.day.toString().padLeft(2, '0');
  return '${value.year}-$m-$d';
}

/// لیبل رنگی با قاعده ثابت برای منبع و نوع ردیف درآمد.
class _RevenueChip extends StatelessWidget {
  const _RevenueChip._({required this.label, required this.fg, required this.bg});

  factory _RevenueChip.source(RevenueRow row) {
    final (fg, bg) = switch (row.source) {
      'order' => (AdminTokens.purple, AdminTokens.purplePale),
      'payment' => (AdminTokens.teal, AdminTokens.tealPale),
      'wallet' => (AdminTokens.orange, AdminTokens.orangePale),
      _ => (AdminTokens.blue, AdminTokens.bluePale),
    };
    return _RevenueChip._(label: row.sourceLabel, fg: fg, bg: bg);
  }

  factory _RevenueChip.kind(RevenueRow row) {
    final label = _cleanKindLabel(row);
    final key = row.kind.toUpperCase();
    final (fg, bg) = switch (key) {
      'COURSE' => (AdminTokens.blue, AdminTokens.bluePale),
      'SUBSCRIPTION' => (AdminTokens.purple, AdminTokens.purplePale),
      'TEST' => (AdminTokens.teal, AdminTokens.tealPale),
      'SERVICE' || 'ADDON' => (const Color(0xFF0F766E), const Color(0xFFCCFBF1)),
      'WALLET_TOPUP' || 'TOPUP' => (AdminTokens.orange, AdminTokens.orangePale),
      'PURCHASE' => (AdminTokens.blue, AdminTokens.bluePale),
      'REFUND' || 'REWARD_CLAWBACK' => (AdminTokens.red, AdminTokens.redPale),
      'GATEWAY' => (AdminTokens.teal, AdminTokens.tealPale),
      'WALLET' => (AdminTokens.orange, AdminTokens.orangePale),
      'CASHBACK' || 'BONUS' || 'CAMPAIGN_REWARD' || 'LUCKY_WHEEL_REWARD' =>
        (AdminTokens.pink, AdminTokens.pinkPale),
      _ => switch (row.source) {
          'order' => (AdminTokens.purple, AdminTokens.purplePale),
          'payment' => (AdminTokens.teal, AdminTokens.tealPale),
          'wallet' => (AdminTokens.orange, AdminTokens.orangePale),
          _ => (AdminTokens.blue, AdminTokens.bluePale),
        },
    };
    return _RevenueChip._(label: label, fg: fg, bg: bg);
  }

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
            fontFamily: AdminTokens.font,
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      height: AdminTokens.inputHeight,
      child: Material(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: active ? context.primary : context.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w600,
                      context.onSurface,
                    ),
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: onClear,
                    icon: Icon(Icons.close_rounded, size: 16, color: context.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
