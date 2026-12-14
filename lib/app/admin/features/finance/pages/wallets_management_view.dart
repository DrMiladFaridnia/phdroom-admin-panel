// lib/app/pages/finance/wallets_management_view.dart
//
// «کیف‌پول‌ها» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// §16/#20: هیچ تغییری در موجودی از UI انجام نمی‌شود؛ فقط مشاهده و
// باز کردن دیالوگ تعدیل (که مقادیر نهایی را بک‌اند تعیین می‌کند).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_admin_dialogs.dart';

// ============================================================
// 📌 مدل داده کیف پول
// ============================================================

enum _WalletStatus { active, blocked, inactive }

class _WalletRow {
  const _WalletRow({
    this.id = 0,
    required this.owner,
    required this.code,
    required this.ownerType,
    required this.available,
    required this.blocked,
    required this.total,
    required this.status,
    required this.rawStatus,
    required this.avatarInitial,
    this.lastTransactionAt,
  });

  final String owner;
  final String code;
  final String ownerType; // کاربر | مرکز
  final int available;
  final int blocked;
  final int total;
  final _WalletStatus status;
  final String rawStatus;
  final String avatarInitial;
  final int id;
  final DateTime? lastTransactionAt;

  factory _WalletRow.fromApi(WalletModel w) => _WalletRow(
        id: w.id,
        owner: w.ownerLabel.isNotEmpty
            ? w.ownerLabel
            : '${w.ownerType} #${w.ownerId ?? w.id}',
        code: 'WALLET-${w.id}',
        ownerType: switch (w.ownerType) {
          'center' => 'مرکز',
          'customer' => 'متقاضی',
          _ => 'کاربر',
        },
        available: w.availableBalance,
        blocked: w.blockedAmount,
        total: w.balance,
        status: switch (w.status) {
          'ACTIVE' => _WalletStatus.active,
          'BLOCKED' => _WalletStatus.blocked,
          _ => _WalletStatus.inactive,
        },
        rawStatus: w.status,
        avatarInitial: w.ownerLabel.isNotEmpty
            ? w.ownerLabel.characters.first
            : (w.ownerType.isNotEmpty ? w.ownerType.substring(0, 1) : '؟'),
        lastTransactionAt: w.lastTransactionAt,
      );

  bool get isCenter => ownerType == 'مرکز';
}

// ============================================================
// 📌 صفحه
// ============================================================

class WalletsManagementView extends StatefulWidget {
  const WalletsManagementView({super.key});

  @override
  State<WalletsManagementView> createState() => _WalletsManagementViewState();
}

class _WalletsManagementViewState extends State<WalletsManagementView> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _status = 'همه';
  int _page = 1;
  int _totalCount = 0;
  int _pages = 1;
  bool _loading = true;
  String _error = '';
  List<WalletModel> _raw = const [];
  List<_WalletRow> _wallets = const [];
  Map<String, int> _counts = const {};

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

  String? get _statusCode => switch (_status) {
        'فعال' => 'ACTIVE',
        'مسدود' => 'BLOCKED',
        'بسته' => 'CLOSED',
        _ => null,
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await WalletAdminService().listWallets(
        page: _page,
        status: _statusCode,
        q: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _raw = res.results;
        _wallets = res.results.map(_WalletRow.fromApi).toList();
        _totalCount = res.count;
        _pages = res.totalPages;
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
      // فقط count لازم است — یک رکورد از سرور، بدون fetch کل جدول (§139).
      final all = await WalletAdminService().listWallets(page: 1, pageSize: 1);
      if (!mounted) return;
      setState(() => _counts = {'کل': all.count});
    } catch (_) {
      // شمارنده اختیاری است.
    }
  }

  WalletModel? _rawOf(_WalletRow r) {
    for (final w in _raw) {
      if (w.id == r.id) return w;
    }
    return null;
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _applyFilters);
  }

  void _applyFilters() {
    setState(() => _page = 1);
    _load();
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _status = 'همه';
      _page = 1;
    });
    _load();
  }

  String _rangeLabel() {
    if (_totalCount == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _totalCount ? _totalCount : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_totalCount)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _wallets.isEmpty,
      emptyTitle: 'کیف پولی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل کیف‌پول‌ها',
          value: _counts['کل'] == null
              ? '—'
              : CommerceFormat.qty(_counts['کل']!),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'موجودی این صفحه',
          value: CommerceFormat.money(
              _wallets.fold<int>(0, (s, w) => s + w.total)),
          icon: Icons.payments_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بلوکه این صفحه',
          value: CommerceFormat.money(
              _wallets.fold<int>(0, (s, w) => s + w.blocked)),
          icon: Icons.lock_outline_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'مسدود این صفحه',
          value: CommerceFormat.qty(
              _wallets.where((w) => w.status == _WalletStatus.blocked).length),
          icon: Icons.block_rounded,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('مسدود', 'مسدود'),
                ('بسته', 'بسته'),
              ],
              onChanged: (v) {
                _status = v ?? 'همه';
                _applyFilters();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی مالک یا شناسه کیف‌پول...',
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _applyFilters(),
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          return AdminFilterBar(
            narrow: narrow,
            children:
                narrow ? [status, search, clear] : [status, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 980,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('مالک', flex: 3),
          AdminColumn('نوع', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('موجودی (تومان)', flex: 2,
              alignment: AlignmentDirectional.centerEnd),
          AdminColumn('آخرین تراکنش', flex: 3,
              alignment: AlignmentDirectional.center),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final w in _wallets)
            AdminRowData(
              onTap: () async {
                final raw = _rawOf(w);
                if (raw != null) {
                  await showWalletDetailsDialog(context, raw,
                      onChanged: _load);
                }
              },
              mobile: [
                AdminMobileField('مالک', _OwnerLine(row: w)),
                AdminMobileField('وضعیت', CommerceStatusBadge(status: w.rawStatus)),
                AdminMobileField('موجودی', CommerceFormat.money(w.total)),
                AdminMobileField('آخرین تراکنش',
                    CommerceFormat.dateTime(w.lastTransactionAt)),
              ],
              cells: [
                _OwnerLine(row: w),
                Text(w.ownerType, style: adminCellStyle()),
                Text(CommerceFormat.money(w.total),
                    style: adminCellStyle(bold: true)),
                Text(
                    w.lastTransactionAt == null
                        ? '—'
                        : CommerceFormat.dateTime(w.lastTransactionAt),
                    style: adminSoftCellStyle()),
                CommerceStatusBadge(status: w.rawStatus),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.eye,
                      tooltip: 'جزئیات',
                      onTap: () async {
                        final raw = _rawOf(w);
                        if (raw != null) {
                          await showWalletDetailsDialog(context, raw,
                              onChanged: _load);
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    // تعدیل فقط برای کیف‌پول فعال (§67)
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.filter,
                      tooltip: 'تعدیل موجودی',
                      enabled: w.status == _WalletStatus.active,
                      onTap: () async {
                        final raw = _rawOf(w);
                        if (raw != null) {
                          await showWalletAdjustDialog(context, raw,
                              onChanged: _load);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _OwnerLine extends StatelessWidget {
  const _OwnerLine({required this.row});

  final _WalletRow row;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: row.isCenter
                ? AdminTokens.bluePale
                : AdminTokens.purplePale,
          ),
          child: Text(
            row.avatarInitial,
            style: AdminText.ts(12, FontWeight.w800,
                row.isCenter ? AdminTokens.blue : AdminTokens.purple),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row.owner,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true)),
              AdminLtrText(row.code, style: adminSoftCellStyle()),
            ],
          ),
        ),
      ],
    );
  }
}
