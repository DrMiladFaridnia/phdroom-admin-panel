// lib/app/pages/customer/orders_admin/orders_admin_view.dart
//
// «سفارش‌ها» — هاب مدیریت سفارش‌ها.
// از این صفحه به‌بعد الگوی مرجع است: کل ساختار (هدر، KPI، فیلتر، باکس جدول،
// صفحه‌بندی) از admin_ui_kit ارث برده شده — مطابق مدیریت اخبار + KPI تخفیف‌ها.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/orders_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/orders_admin/pages/order_details_admin_dialog.dart';

// ============================================================
// 📊 دادهٔ سفارش (نگاشت از API — بدون محاسبه در UI)
// ============================================================

class _Order {
  const _Order({
    required this.index,
    required this.code,
    required this.buyer,
    required this.item,
    required this.subtotal,
    required this.paid,
    required this.refunded,
    required this.rawStatus,
    required this.date,
    required this.time,
    this.id = 0,
  });

  final int index;
  final String code;
  final String buyer;
  final String item;
  final String subtotal;
  final String paid;
  final String refunded;
  final String rawStatus;
  final String date;
  final String time;
  final int id;

  factory _Order.fromApi(api.OrderModel o, int index) => _Order(
    index: index,
    code: o.orderNumber,
    buyer: o.buyerName,
    item: o.items.isEmpty ? '—' : '${o.items.first.title} (${o.items.length})',
    subtotal: CommerceFormat.money(o.subtotal, withUnit: false),
    paid: CommerceFormat.money(o.paidAmount, withUnit: false),
    refunded: o.refundedAmount == 0
        ? '—'
        : CommerceFormat.money(o.refundedAmount, withUnit: false),
    rawStatus: o.status,
    date: CommerceFormat.date(o.createdAt),
    time: CommerceFormat.time(o.createdAt),
    id: o.id,
  );

  /// فیلتر وضعیت روی همین صفحه (بک‌اند orders/admin فیلتر status ندارد — Gap)
  String get statusGroup => switch (rawStatus) {
    'PAID' || 'PARTIALLY_REFUNDED' || 'REFUNDED' => 'پرداخت‌شده',
    'CANCELLED' || 'EXPIRED' => 'لغو/منقضی',
    _ => 'در انتظار پرداخت',
  };
}

// ============================================================
// 🖼 صفحه
// ============================================================

class OrdersAdminView extends StatefulWidget {
  const OrdersAdminView({super.key});

  @override
  State<OrdersAdminView> createState() => _OrdersAdminViewState();
}

class _OrdersAdminViewState extends State<OrdersAdminView> {
  List<_Order> _orders = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';

  final TextEditingController _searchCtrl = TextEditingController();
  String _fStatus = 'همه';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await OrdersAdminService().listOrders(page: _page);
      if (!mounted) return;
      setState(() {
        _orders = [
          for (var i = 0; i < res.results.length; i++)
            _Order.fromApi(res.results[i], i + 1),
        ];
        _pages = res.totalPages;
        _total = res.count;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  List<_Order> get _visible {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _orders.where((o) {
      if (_fStatus != 'همه' && o.statusGroup != _fStatus) return false;
      if (q.isNotEmpty &&
          !o.code.toLowerCase().contains(q) &&
          !o.buyer.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  String _rangeLabel() {
    if (_total == 0) return 'بدون مورد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  void _openDetails(_Order o) {
    showOrderDetailsDialog(context, orderId: o.id, orderNumber: o.code);
  }

  int _countPage(String group) =>
      _orders.where((o) => o.statusGroup == group).length;

  @override
  Widget build(BuildContext context) {
    final rows = _visible;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: rows.isEmpty,
      emptyTitle: 'سفارشی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل سفارش‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.shopping_cart_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پرداخت‌شده (همین صفحه)',
          value: CommerceFormat.qty(_countPage('پرداخت‌شده')),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در انتظار پرداخت (همین صفحه)',
          value: CommerceFormat.qty(_countPage('در انتظار پرداخت')),
          icon: Icons.schedule_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'لغو/منقضی (همین صفحه)',
          value: CommerceFormat.qty(_countPage('لغو/منقضی')),
          icon: Icons.close_rounded,
          tone: KpiTone.red,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final statusDropdown = SizedBox(
            width: 200,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('پرداخت‌شده', 'پرداخت‌شده'),
                ('در انتظار پرداخت', 'در انتظار پرداخت'),
                ('لغو/منقضی', 'لغو/منقضی'),
              ],
              onChanged: (v) => setState(() => _fStatus = v ?? 'همه'),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس شماره سفارش، نام خریدار ...',
            width: narrow ? 260 : null,
            onChanged: (_) => setState(() {}),
          );
          final clearButton = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => setState(() {
              _searchCtrl.clear();
              _fStatus = 'همه';
            }),
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [statusDropdown, search, clearButton]
                : [statusDropdown, Expanded(child: search), clearButton],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1180,
        columns: const [
          AdminColumn('#', flex: 1),
          AdminColumn('شماره سفارش', flex: 3),
          AdminColumn('خریدار', flex: 3),
          AdminColumn('آیتم‌ها', flex: 4),
          AdminColumn(
            'جمع جزء',
            flex: 3,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn(
            'پرداخت‌شده',
            flex: 3,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn(
            'بازگشتی',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        rows: [
          for (final o in rows)
            AdminRowData(
              onTap: () => _openDetails(o),
              mobile: [
                AdminMobileField(
                  'سفارش',
                  AdminLtrText(
                    o.code,
                    style: adminCellStyle(bold: true, color: AdminTokens.blue),
                  ),
                ),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(status: o.rawStatus),
                ),
                AdminMobileField('خریدار', o.buyer),
                AdminMobileField('آیتم', o.item),
                AdminMobileField('جمع جزء', o.subtotal),
                AdminMobileField('پرداخت‌شده', o.paid),
                AdminMobileField('بازگشتی', o.refunded),
                AdminMobileField('تاریخ', '${o.date} - ${o.time}'),
              ],
              cells: [
                Text(
                  CommerceFormat.qty(o.index),
                  style: adminCellStyle(color: AdminTokens.muted),
                ),
                AdminLtrText(
                  o.code,
                  style: adminCellStyle(bold: true, color: AdminTokens.blue),
                ),
                Text(
                  o.buyer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  o.item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                Text(o.subtotal, style: adminCellStyle()),
                Text(o.paid, style: adminCellStyle()),
                Text(o.refunded, style: adminCellStyle()),
                CommerceStatusBadge(status: o.rawStatus),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.date, style: adminCellStyle()),
                    Text(
                      o.time,
                      style: adminCellStyle(color: AdminTokens.muted),
                    ),
                  ],
                ),
                AdminRowActionIcon(
                  icon: IconsaxPlusLinear.eye,
                  tooltip: 'مشاهده جزئیات',
                  onTap: () => _openDetails(o),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
