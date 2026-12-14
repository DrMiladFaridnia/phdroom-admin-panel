// lib/app/pages/customer/shop_admin/wheel_results_admin_view.dart
//
// «نتایج گردونه» — سوار بر Admin UI Kit. داده صفحه‌بندی‌شده از سرور
// (wheel + status سمت سرور)؛ KPIها شمارندهٔ واقعی از API.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class _Spin {
  const _Spin({
    required this.index,
    required this.spinId,
    required this.customer,
    required this.wheel,
    required this.segment,
    required this.reward,
    required this.rawStatus,
    required this.spunAt,
    required this.spunTime,
    this.grantedAt,
    this.id = 0,
    this.wheelId = 0,
    this.deliveryStatus = 'NOT_REQUIRED',
  });

  final int index;
  final String spinId;
  final String customer;
  final String wheel;
  final String segment;
  final String reward;
  final String rawStatus;
  final String spunAt;
  final String spunTime;
  final String? grantedAt;
  final int id;
  final int wheelId;
  final String deliveryStatus;

  bool get grantFailed => rawStatus == 'FAILED';
  bool get isPhysical => deliveryStatus != 'NOT_REQUIRED';

  String get deliveryLabel => switch (deliveryStatus) {
    'PENDING' => 'در انتظار تحویل',
    'PREPARING' => 'در حال آماده‌سازی',
    'SHIPPED' => 'ارسال‌شده',
    'DELIVERED' => 'تحویل داده شد',
    _ => '—',
  };

  factory _Spin.fromApi(api.SpinModel s, int index, String wheelTitle) => _Spin(
    index: index,
    spinId: 'SPN-${s.id}',
    customer: s.customerName.isEmpty ? 'متقاضی' : s.customerName,
    wheel: wheelTitle,
    segment: s.segmentTitle.isEmpty ? '—' : s.segmentTitle,
    reward: switch (s.rewardType) {
      'WALLET_CREDIT' => 'شارژ کیف پول',
      'DISCOUNT' => 'کد تخفیف',
      'SUBSCRIPTION' => 'اشتراک',
      'ADDON' => 'افزودنی',
      'FREE_SPIN' => 'چرخش رایگان',
      'COURSE' => 'دوره',
      'PHYSICAL' => 'جایزه فیزیکی',
      _ => '—',
    },
    rawStatus: s.status,
    spunAt: CommerceFormat.date(s.spunAt),
    spunTime: CommerceFormat.time(s.spunAt),
    grantedAt: s.grantedAt == null
        ? null
        : CommerceFormat.dateTime(s.grantedAt),
    id: s.id,
    wheelId: s.wheel,
    deliveryStatus: s.deliveryStatus,
  );
}

class WheelResultsAdminView extends StatefulWidget {
  const WheelResultsAdminView({super.key});

  @override
  State<WheelResultsAdminView> createState() => _WheelResultsAdminViewState();
}

class _WheelResultsAdminViewState extends State<WheelResultsAdminView> {
  List<_Spin> _spins = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  Map<String, int> _counts = const {};
  List<api.WheelModel> _wheels = const [];

  int? _fWheelId;
  String _fStatus = 'همه';
  static const _statusCodes = {
    'اهدانشده': 'GRANTED',
    'برنده (در انتظار اهدا)': 'WON',
    'باخت': 'LOST',
    'ناموفق': 'FAILED',
  };

  @override
  void initState() {
    super.initState();
    _loadWheels();
    _load();
  }

  Future<void> _loadWheels() async {
    try {
      final rows = await WheelsAdminService().listWheels();
      if (!mounted) return;
      setState(() => _wheels = rows);
    } catch (_) {
      // فیلتر گردونه در نبود لیست، فقط «همه» می‌ماند.
    }
  }

  String _wheelTitle(int id) {
    for (final w in _wheels) {
      if (w.id == id) return w.title;
    }
    return 'گردونه #$id';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await WheelsAdminService().listAllSpins(
        page: _page,
        wheelId: _fWheelId,
        status: _statusCodes[_fStatus],
      );
      if (!mounted) return;
      setState(() {
        _spins = [
          for (var i = 0; i < res.results.length; i++)
            _Spin.fromApi(
              res.results[i],
              i + 1,
              _wheelTitle(res.results[i].wheel),
            ),
        ];
        _pages = res.totalPages;
        _total = res.count;
        _loading = false;
      });
      _loadCounts();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _loadCounts() async {
    try {
      final svc = WheelsAdminService();
      final results = await Future.wait(
        _statusCodes.values.map(
          (code) => svc.listAllSpins(page: 1, wheelId: _fWheelId, status: code),
        ),
      );
      if (!mounted) return;
      setState(
        () => _counts = {
          for (var i = 0; i < results.length; i++)
            _statusCodes.keys.elementAt(i): results[i].count,
        },
      );
    } catch (_) {
      // شمارنده‌ها اختیاری‌اند.
    }
  }

  void _onFilterChanged() {
    setState(() => _page = 1);
    _load();
  }

  Future<void> _retryGrant(_Spin s) async {
    final r = await showAdminConfirm(
      context,
      title: 'تلاش مجدد اهدای جایزه',
      message: 'چرخش ${s.spinId} دوباره اهدا شود؟ (Idempotent)',
      confirmLabel: 'تلاش مجدد',
      icon: Icons.refresh_rounded,
    );
    if (!r.confirmed) return;
    try {
      await WheelsAdminService().retryGrant(s.id);
      if (mounted) {
        CommerceErrorHandler.showSuccess(context, 'جایزه اهدا شد');
      }
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  static const _deliveryOptions = {
    'PENDING': 'در انتظار تحویل',
    'PREPARING': 'در حال آماده‌سازی',
    'SHIPPED': 'ارسال‌شده',
    'DELIVERED': 'تحویل داده شد',
  };

  Future<void> _setDelivery(_Spin s) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('وضعیت تحویل جایزه فیزیکی'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in _deliveryOptions.entries)
              ListTile(
                leading: Icon(
                  s.deliveryStatus == e.key
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(e.value),
                onTap: () => Navigator.of(ctx).pop(e.key),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == s.deliveryStatus) return;
    try {
      await WheelsAdminService().setDelivery(s.id, picked);
      if (mounted) {
        CommerceErrorHandler.showSuccess(context, 'وضعیت تحویل ثبت شد');
      }
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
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
      empty: !_loading && _error.isEmpty && _spins.isEmpty,
      emptyTitle: 'چرخشی یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل چرخش‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.rotate_right_rounded,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'جوایز اهدانشده',
          value: _counts['اهدانشده'] == null
              ? '—'
              : CommerceFormat.qty(_counts['اهدانشده']!),
          icon: Icons.card_giftcard_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'در انتظار اهدا',
          value: _counts['برنده (در انتظار اهدا)'] == null
              ? '—'
              : CommerceFormat.qty(_counts['برنده (در انتظار اهدا)']!),
          icon: Icons.schedule_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'خطاها / ناموفق',
          value: _counts['ناموفق'] == null
              ? '—'
              : CommerceFormat.qty(_counts['ناموفق']!),
          icon: Icons.error_outline_rounded,
          tone: KpiTone.red,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final wheel = SizedBox(
            width: 200,
            child: AdminDropdown<String>(
              value: _fWheelId == null ? 'همه' : '${_fWheelId}',
              items: [
                ('همه', 'همه گردونه‌ها'),
                for (final w in _wheels) ('${w.id}', w.title),
              ],
              onChanged: (v) {
                _fWheelId = v == null || v == 'همه' ? null : int.tryParse(v);
                _onFilterChanged();
              },
            ),
          );
          final status = SizedBox(
            width: 190,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: [
                const ('همه', 'همه وضعیت‌ها'),
                ..._statusCodes.keys.map((k) => (k, k)),
              ],
              onChanged: (v) {
                _fStatus = v ?? 'همه';
                _onFilterChanged();
              },
            ),
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _fWheelId = null;
              _fStatus = 'همه';
              _onFilterChanged();
            },
          );
          return AdminFilterBar(
            narrow: narrow,
            children: [wheel, status, clear],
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
          AdminColumn('شناسه چرخش', flex: 2),
          AdminColumn('مشتری', flex: 2),
          AdminColumn('گردونه', flex: 2),
          AdminColumn('بخش', flex: 2),
          AdminColumn('جایزه', flex: 2),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('زمان چرخش', flex: 2),
          AdminColumn('زمان اهدا', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final s in _spins)
            AdminRowData(
              dense: true,
              mobile: [
                AdminMobileField(
                  'چرخش',
                  AdminLtrText(
                    s.spinId,
                    style: adminCellStyle(bold: true, color: AdminTokens.blue),
                  ),
                ),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(status: s.rawStatus),
                ),
                AdminMobileField('مشتری', s.customer),
                AdminMobileField('گردونه', s.wheel),
                AdminMobileField('بخش', s.segment),
                AdminMobileField('جایزه', s.reward),
                AdminMobileField('زمان چرخش', '${s.spunAt} - ${s.spunTime}'),
              ],
              cells: [
                AdminLtrText(
                  s.spinId,
                  style: adminCellStyle(bold: true, color: AdminTokens.blue),
                ),
                Text(
                  s.customer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                Text(
                  s.wheel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                Text(s.segment, style: adminCellStyle()),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.reward,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: adminCellStyle(),
                    ),
                    if (s.isPhysical)
                      Text(s.deliveryLabel, style: adminSoftCellStyle()),
                  ],
                ),
                CommerceStatusBadge(status: s.rawStatus),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.spunAt, style: adminCellStyle()),
                    Text(s.spunTime, style: adminSoftCellStyle()),
                  ],
                ),
                Text(
                  s.grantedAt ?? (s.grantFailed ? 'اهدا ناموفق' : '—'),
                  style: adminCellStyle(
                    color: s.grantFailed ? AdminTokens.red : null,
                  ),
                ),
                // §66: Retry فقط برای چرخش FAILED + رهگیری تحویل جایزه فیزیکی
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.refresh,
                      tooltip: 'تلاش مجدد اهدا',
                      enabled: s.grantFailed,
                      onTap: s.grantFailed ? () => _retryGrant(s) : null,
                    ),
                    if (s.isPhysical) ...[
                      const SizedBox(width: 5),
                      AdminRowActionIcon(
                        icon: Icons.local_shipping_outlined,
                        tooltip: 'وضعیت تحویل',
                        onTap: () => _setDelivery(s),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
