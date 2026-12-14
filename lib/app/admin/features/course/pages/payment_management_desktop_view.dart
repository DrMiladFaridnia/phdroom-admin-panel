// lib/app/pages/course/payment_management_desktop_view.dart
//
// «مدیریت پرداخت‌های دوره» — نسخه دسکتاپ (RTL فارسی)
// ساختار و استایل دقیقاً مطابق order_management_desktop_view.dart
//
// ✅ متصل به API بک‌اند (/course/payments/) با:
//    - لیست صفحه‌بندی‌شده (۲۰ آیتم در هر صفحه از سرور)
//    - فیلتر وضعیت (?status=)
//    - نمایش مبلغ/درگاه/کد پیگیری
//    - گیت عملیات با PermissionCacheProvider (مسیر منو: /course/payments)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

const String _font = 'Vazirmatn';

const Color _card = Colors.white;
const Color _ink = Color(0xFF102A56);
const Color _muted = Color(0xFF718096);
const Color _border = Color(0xFFE4EAF2);
const Color _blue = Color(0xFF1769E0);
const Color _bluePale = Color(0xFFE9F1FE);
const Color _green = Color(0xFF18A879);
const Color _greenPale = Color(0xFFE6F7F0);
const Color _red = Color(0xFFF0445E);
const Color _redPale = Color(0xFFFDECEF);
const Color _orange = Color(0xFFF5A623);
const Color _orangePale = Color(0xFFFEF3E2);
const Color _purple = Color(0xFF7B4CE2);
const Color _purplePale = Color(0xFFF2ECFE);
const Color _teal = Color(0xFF0E9F94);
const Color _tealPale = Color(0xFFE4F6F4);

TextStyle _ts(double size, FontWeight weight, Color color, {double? height}) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height ?? 1.4,
    );

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(int number, {bool grouped = true}) {
  final s = number.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    buf.write(_faDigits[int.parse(s[i])]);
    final remaining = s.length - 1 - i;
    if (grouped && remaining > 0 && remaining % 3 == 0) buf.write('٬');
  }
  return buf.toString();
}

String _faPrice(String decimal) {
  final value = num.tryParse(decimal)?.round() ?? 0;
  return _faNum(value);
}

(String, String) _faDateTime(DateTime? dt) {
  if (dt == null) return ('—', '');
  final j = Jalali.fromDateTime(dt.toLocal());
  final date =
      '${_faNum(j.year, grouped: false)}/${_faNum(j.month).padLeft(2, '۰')}/${_faNum(j.day).padLeft(2, '۰')}';
  final time =
      '${_faNum(dt.hour).padLeft(2, '۰')}:${_faNum(dt.minute).padLeft(2, '۰')}';
  return (date, time);
}

// ============================================================
// 💳 ردیف جدول — بر پایه PaymentModel
// ============================================================

class _PaymentRowData {
  const _PaymentRowData({required this.payment});

  final PaymentModel payment;

  int get id => payment.id;
  String get orderNumber => payment.orderNumber ?? '—';
  String get amount => _faPrice(payment.amount);
  String get gateway => payment.gateway;
  String get trackingCode => payment.trackingCode ?? '—';
  (String, String) get dateTime => _faDateTime(payment.paidAt);
  bool get isSuccessful => payment.isSuccessful;

  String get statusLabel {
    switch (payment.status) {
      case 'successful':
        return 'موفق';
      case 'failed':
        return 'ناموفق';
      case 'pending':
        return 'در انتظار';
      case 'processing':
        return 'در حال پردازش';
      case 'refunded':
        return 'بازپرداخت';
      default:
        return payment.status;
    }
  }

  String get status => payment.status;
}

// ============================================================
// 🖥 صفحه اصلی
// ============================================================

class PaymentManagementDesktopView extends StatefulWidget {
  const PaymentManagementDesktopView({super.key});

  @override
  State<PaymentManagementDesktopView> createState() =>
      _PaymentManagementDesktopViewState();
}

class _PaymentManagementDesktopViewState
    extends State<PaymentManagementDesktopView> {
  final CourseService _service = CourseService();

  List<_PaymentRowData> _items = const [];

  String _statusFilter = 'همه';

  int _page = 1;
  int _totalCount = 0;
  int _totalPages = 1;

  // کارت‌های آماری
  int _statTotal = 0;
  int _statSuccessful = 0;
  int _statFailed = 0;
  int _statPending = 0;

  bool _isLoading = true;

  late PermissionCacheProvider _permissionProvider;
  bool _permissionLoadRequested = false;

  // ── پرمیشن‌ها ──
  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/course/payments');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
    if (!_permissionProvider.isLoaded && !_permissionLoadRequested) {
      _permissionLoadRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final centerProvider = Provider.of<CenterProvider>(
          context,
          listen: false,
        );
        _permissionProvider.loadPermissions(
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  // ── بارگذاری داده‌ها ─────────────────────────────────────────

  String? get _statusFilterValue {
    switch (_statusFilter) {
      case 'موفق':
        return 'successful';
      case 'ناموفق':
        return 'failed';
      case 'در انتظار':
        return 'pending';
      case 'در حال پردازش':
        return 'processing';
      default:
        return null;
    }
  }

  Future<void> _bootstrap() async {
    await _loadStats();
    if (mounted) await _loadPayments();
  }

  Future<void> _loadStats() async {
    final results = await Future.wait([
      _service.getPayments(page: 1),
      _service.getPayments(page: 1, status: 'successful'),
      _service.getPayments(page: 1, status: 'failed'),
      _service.getPayments(page: 1, status: 'pending'),
    ]);
    if (!mounted) return;
    int countOf(int i) {
      final r = results[i];
      if (r['success'] == true) {
        return (r['data'] as CoursePaginated<PaymentModel>).count;
      }
      return 0;
    }
    setState(() {
      _statTotal = countOf(0);
      _statSuccessful = countOf(1);
      _statFailed = countOf(2);
      _statPending = countOf(3);
    });
  }

  Future<void> _loadPayments({int? page}) async {
    setState(() => _isLoading = true);
    final result = await _service.getPayments(
      status: _statusFilterValue,
      page: page ?? _page,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final pg = result['data'] as CoursePaginated<PaymentModel>;
      setState(() {
        _items = pg.results.map((p) => _PaymentRowData(payment: p)).toList();
        _totalCount = pg.count;
        _totalPages = pg.totalPages < 1 ? 1 : pg.totalPages;
        _page = pg.currentPage;
        _isLoading = false;
      });
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت لیست پرداخت‌ها',
      );
      setState(() {
        _items = const [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_permissionProvider.isLoaded) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (!_canView) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: 64,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double width = constraints.maxWidth;
              final bool narrow = width < 1020;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildStatCards(width),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ShadowContainer(
                      showHeader: false,
                      contentPadding: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: _buildFilterBar(narrow),
                          ),
                          const SizedBox(height: 16),
                          Expanded(child: _buildTable()),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ── ۱) کارت‌های آماری ────────────────────────────────────────

  List<Widget> _statCards() => [
        _StatCard(
          title: 'در انتظار',
          value: _faNum(_statPending),
          icon: Icons.access_time_rounded,
          color: _orange,
          bg: _orangePale,
        ),
        _StatCard(
          title: 'ناموفق',
          value: _faNum(_statFailed),
          icon: Icons.close_rounded,
          color: _red,
          bg: _redPale,
        ),
        _StatCard(
          title: 'موفق',
          value: _faNum(_statSuccessful),
          icon: Icons.check_circle_outline_rounded,
          color: _green,
          bg: _greenPale,
        ),
        _StatCard(
          title: 'کل پرداخت‌ها',
          value: _faNum(_statTotal),
          icon: Icons.credit_card_rounded,
          color: _blue,
          bg: _bluePale,
        ),
      ];

  Widget _buildStatCards(double width) {
    final cards = _statCards();
    if (width < 860) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 16),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 16),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 16),
        Expanded(child: cards[1]),
        const SizedBox(width: 16),
        Expanded(child: cards[2]),
        const SizedBox(width: 16),
        Expanded(child: cards[3]),
      ],
    );
  }

  // ── ۲) نوار فیلتر ────────────────────────────────────────────

  Widget _buildFilterBar(bool narrow) {
    final statusWidget = _StatusFilterChipRow(
      selected: _statusFilter,
      onChanged: (v) {
        setState(() => _statusFilter = v);
        _loadPayments(page: 1);
      },
    );

    if (narrow) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: _boxDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [statusWidget],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: _boxDecoration(),
      child: Row(
        children: [Expanded(child: statusWidget)],
      ),
    );
  }

  // ── ۳) جدول پرداخت‌ها ─────────────────────────────────────────

  Widget _buildTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeaderRow(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
                  ? _buildEmptyState(
)
                  : ListView.builder(
                      itemExtent: 64,
                      itemCount: _items.length,
                      addAutomaticKeepAlives: false,
                      addRepaintBoundaries: true,
                      itemBuilder: (context, index) =>
                          _buildPaymentRow(_items[index]),
                    ),
        ),
        _buildPagination(),
      ],
    );
  }

  Widget _cell({
    required Widget child,
    int flex = 1,
    required AlignmentGeometry alignment,
  }) {
    return Expanded(
      flex: flex,
      child: Align(alignment: alignment, child: child),
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFFFAFBFD),
      child: Row(
        children: [
          _headerCell('شماره سفارش', flex: 3, alignment: AlignmentDirectional.centerStart),
          _headerCell('مبلغ', flex: 2, alignment: AlignmentDirectional.center),
          _headerCell('درگاه', flex: 2, alignment: AlignmentDirectional.center),
          _headerCell('کد پیگیری', flex: 2, alignment: AlignmentDirectional.center),
          _headerCell('تاریخ پرداخت', flex: 3, alignment: AlignmentDirectional.center),
          _headerCell('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        ],
      ),
    );
  }

  Widget _headerCell(
    String text, {
    required int flex,
    required AlignmentGeometry alignment,
  }) =>
      _cell(
        flex: flex,
        alignment: alignment,
        child: Text(text, style: _ts(13, FontWeight.w600, _ink)),
      );

  Widget _buildPaymentRow(_PaymentRowData item) {
    return _PaymentTableRow(item: item);
  }

  Widget _buildEmptyState(
) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration:
                  const BoxDecoration(color: _bluePale, shape: BoxShape.circle),
              child: Icon(Icons.search_off_rounded, size: 30, color: _muted),
            ),
            const SizedBox(height: 14),
            Text(
              'پرداختی یافت نشد',
              style: _ts(15, FontWeight.w700, _ink),
            ),
            const SizedBox(height: 6),
            Text(
              'فیلتر وضعیت را تغییر دهید',
              style: _ts(12.5, FontWeight.w400, _muted),
            ),
          ],
        ),
      ),
    );
  }

  // ── ۴) صفحه‌بندی ─────────────────────────────────────────────

  List<int> get _visiblePages {
    const windowSize = 5;
    var start = _page - windowSize ~/ 2;
    if (start < 1) start = 1;
    var end = start + windowSize - 1;
    if (end > _totalPages) {
      end = _totalPages;
      start = (end - windowSize + 1) < 1 ? 1 : end - windowSize + 1;
    }
    return [for (var p = start; p <= end; p++) p];
  }

  Widget _buildPagination() {
    final shownCount = _items.length;
    final from = _totalCount == 0 ? 0 : (_page - 1) * 20 + 1;
    final to = (_page - 1) * 20 + shownCount;

    Widget pageArrow({
      required IconData icon,
      required bool enabled,
      required VoidCallback onTap,
    }) {
      return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: enabled ? onTap : null,
          hoverColor: _bluePale,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(
              icon,
              size: 18,
              color: enabled ? _muted : _muted.withValues(alpha: 0.35),
            ),
          ),
        ),
      );
    }

    Widget pageButton(int page) {
      final bool active = _page == page;
      return Material(
        color: active ? _blue : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => _loadPayments(page: page),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            child: Text(
              _faNum(page),
              style: _ts(
                12.5,
                FontWeight.w700,
                active ? Colors.white : _muted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Text(
            'نمایش ${_faNum(from)} تا ${_faNum(to)} از ${_faNum(_totalCount)} پرداخت',
            style: _ts(12.5, FontWeight.w400, _muted),
          ),
          const Spacer(),
          pageArrow(
            icon: Icons.chevron_right_rounded,
            enabled: _page > 1,
            onTap: () => _loadPayments(page: _page - 1),
          ),
          const SizedBox(width: 6),
          for (final p in _visiblePages) ...[
            pageButton(p),
            const SizedBox(width: 6),
          ],
          pageArrow(
            icon: Icons.chevron_left_rounded,
            enabled: _page < _totalPages,
            onTap: () => _loadPayments(page: _page + 1),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _boxDecoration() => BoxDecoration(
      color: _card,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(12),
    );

// ============================================================
// 🧩 اجزای UI
// ============================================================

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _boxDecoration(),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _ts(12.5, FontWeight.w400, _muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: _ts(19, FontWeight.w800, _ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusFilterChipRow extends StatelessWidget {
  const _StatusFilterChipRow({
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  static const _chips = ['همه', 'موفق', 'ناموفق', 'در انتظار', 'در حال پردازش'];

  (Color, Color) _chipColors(String label, bool active) {
    if (!active) return (_muted, Colors.white);
    switch (label) {
      case 'موفق':
        return (_green, _greenPale);
      case 'ناموفق':
        return (_red, _redPale);
      case 'در انتظار':
        return (_orange, _orangePale);
      case 'در حال پردازش':
        return (_purple, _purplePale);
      default:
        return (_blue, _bluePale);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            GestureDetector(
              onTap: () => onChanged(_chips[i]),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _chipColors(_chips[i], selected == _chips[i]).$2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected == _chips[i]
                        ? _chipColors(_chips[i], true).$1
                        : _border,
                  ),
                ),
                child: Text(
                  _chips[i],
                  style: _ts(
                    12.5,
                    FontWeight.w600,
                    _chipColors(_chips[i], selected == _chips[i]).$1,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentTableRow extends StatelessWidget {
  const _PaymentTableRow({required this.item});

  final _PaymentRowData item;

  (Color, Color) get _statusColors {
    switch (item.status) {
      case 'successful':
        return (_green, _greenPale);
      case 'failed':
        return (_red, _redPale);
      case 'pending':
        return (_orange, _orangePale);
      case 'processing':
        return (_purple, _purplePale);
      default:
        return (_blue, _bluePale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusBg) = _statusColors;
    final (date, time) = item.dateTime;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          // شماره سفارش
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                item.orderNumber,
                style: _ts(13, FontWeight.w600, _ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // مبلغ
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.center,
              child: Text(
                '${item.amount} تومان',
                style: _ts(13, FontWeight.w700, _ink),
              ),
            ),
          ),
          // درگاه
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.center,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _tealPale,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.gateway,
                  style: _ts(12, FontWeight.w600, _teal),
                ),
              ),
            ),
          ),
          // کد پیگیری
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.center,
              child: Text(
                item.trackingCode,
                style: _ts(12.5, FontWeight.w500, _muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // تاریخ
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(date, style: _ts(12.5, FontWeight.w500, _ink)),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(time, style: _ts(11, FontWeight.w400, _muted)),
                  ],
                ],
              ),
            ),
          ),
          // وضعیت
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.center,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.statusLabel,
                  style: _ts(12, FontWeight.w700, statusColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
