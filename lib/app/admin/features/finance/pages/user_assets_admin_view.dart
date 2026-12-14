// lib/app/pages/finance/user_assets_admin_view.dart
//
// «مدیریت دارایی کاربران» — ادغام کیف‌پول و اشتراک در یک جدول.
// ستون‌ها: نام | موجودی کیف پول | اشتراک
// اسکوپ نقش روی بک‌اند اعمال می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscriptions_admin_dialogs.dart';

class UserAssetsAdminView extends StatefulWidget {
  const UserAssetsAdminView({super.key});

  @override
  State<UserAssetsAdminView> createState() => _UserAssetsAdminViewState();
}

class _UserAssetsAdminViewState extends State<UserAssetsAdminView> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  int _page = 1;
  int _totalCount = 0;
  int _pages = 1;
  bool _loading = true;
  String _error = '';
  List<UserAssetModel> _rows = const [];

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
      final res = await WalletAdminService().listUserAssets(
        page: _page,
        q: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _rows = res.results;
        _totalCount = res.count;
        _pages = res.totalPages;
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

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() => _page = 1);
      _load();
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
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

  String _ownerTypeFa(String t) => switch (t) {
        'customer' => 'متقاضی',
        'center' => 'مرکز',
        'region' => 'موسسه',
        'user' => 'کاربر',
        _ => '—',
      };

  Future<void> _openWallet(UserAssetModel row) async {
    final w = row.wallet;
    if (w == null) return;
    final model = WalletModel(
      id: w.id,
      ownerType: row.ownerType,
      ownerId: row.ownerId,
      ownerLabel: row.ownerName,
      balance: w.balance,
      blockedAmount: w.blockedAmount,
      availableBalance: w.availableBalance,
      currency: w.currency,
      status: w.status,
    );
    await showWalletDetailsDialog(context, model, onChanged: _load);
  }

  Future<void> _openSubscription(UserAssetModel row) async {
    final s = row.subscription;
    if (s == null) return;
    final title = row.ownerName.isEmpty ? 'اشتراک' : row.ownerName;
    final plan = s.planTitle.isEmpty ? s.planCode : s.planTitle;
    final changed = await showSubscriptionDetailsDialog(
      context,
      subscriptionId: s.id,
      title: title,
      subtitle: plan.isEmpty ? 'SUB-${s.id}' : '$plan — SUB-${s.id}',
    );
    if (changed && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'دارایی‌ای یافت نشد',
      emptySubtitle: 'عبارت جستجو را تغییر دهید یا دامنهٔ مرکز/موسسه را بررسی کنید',
      kpis: [
        AdminKpiData(
          label: 'کل ردیف‌ها',
          value: CommerceFormat.qty(_totalCount),
          icon: Icons.groups_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'با کیف‌پول (این صفحه)',
          value: CommerceFormat.qty(_rows.where((r) => r.wallet != null).length),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'با اشتراک (این صفحه)',
          value: CommerceFormat.qty(
              _rows.where((r) => r.subscription != null).length),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'موجودی این صفحه',
          value: CommerceFormat.money(
            _rows.fold<int>(0, (s, r) => s + (r.wallet?.balance ?? 0)),
          ),
          icon: Icons.payments_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام، تلفن، مرکز یا پلن...',
            onChanged: _onSearchChanged,
            onSubmitted: (_) {
              setState(() => _page = 1);
              _load();
            },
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
            children: narrow
                ? [search, clear]
                : [Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 860,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('نام کاربر', flex: 3),
          AdminColumn('موجودی کیف پول', flex: 2,
              alignment: AlignmentDirectional.centerEnd),
          AdminColumn('اشتراک', flex: 3),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final row in _rows)
            AdminRowData(
              mobile: [
                AdminMobileField('نام', _NameCell(row: row, typeFa: _ownerTypeFa)),
                AdminMobileField(
                  'موجودی',
                  row.wallet == null
                      ? '—'
                      : CommerceFormat.money(row.wallet!.balance),
                ),
                AdminMobileField(
                  'اشتراک',
                  row.subscription?.planTitle.isNotEmpty == true
                      ? row.subscription!.planTitle
                      : '—',
                ),
              ],
              cells: [
                _NameCell(row: row, typeFa: _ownerTypeFa),
                Text(
                  row.wallet == null
                      ? '—'
                      : CommerceFormat.money(row.wallet!.balance),
                  style: adminCellStyle(bold: row.wallet != null),
                ),
                _SubCell(row: row),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.wallet_2,
                      tooltip: 'جزئیات کیف‌پول',
                      enabled: row.wallet != null,
                      onTap: () => _openWallet(row),
                    ),
                    const SizedBox(width: 6),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.crown,
                      tooltip: 'جزئیات اشتراک',
                      enabled: row.subscription != null,
                      onTap: () => _openSubscription(row),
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

class _NameCell extends StatelessWidget {
  const _NameCell({required this.row, required this.typeFa});

  final UserAssetModel row;
  final String Function(String) typeFa;

  @override
  Widget build(BuildContext context) {
    final initial = row.ownerName.isNotEmpty
        ? row.ownerName.characters.first
        : '?';
    final isOrg = row.ownerType == 'center' || row.ownerType == 'region';
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isOrg ? AdminTokens.bluePale : AdminTokens.purplePale,
          ),
          child: Text(
            initial,
            style: AdminText.ts(
              12,
              FontWeight.w800,
              isOrg ? AdminTokens.blue : AdminTokens.purple,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.ownerName.isEmpty ? '—' : row.ownerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
              Text(
                '${typeFa(row.ownerType)} #${row.ownerId}',
                style: adminSoftCellStyle(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubCell extends StatelessWidget {
  const _SubCell({required this.row});

  final UserAssetModel row;

  @override
  Widget build(BuildContext context) {
    final s = row.subscription;
    if (s == null) {
      return Text('—', style: adminSoftCellStyle());
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.planTitle.isEmpty ? s.planCode : s.planTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: adminCellStyle(bold: true),
        ),
        const SizedBox(height: 2),
        CommerceStatusBadge(status: s.status),
      ],
    );
  }
}
