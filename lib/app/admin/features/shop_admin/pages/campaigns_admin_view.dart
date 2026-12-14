// lib/app/pages/customer/shop_admin/campaigns_admin_view.dart
//
// «کمپین‌ها» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// Create/Edit/تکرار/جزئیات همگی Dialog روی شل مشترک؛ فیلتر وضعیت سمت
// سرور؛ صفحه‌بندی کلاینتی (بک‌اند campaigns لیست کامل برمی‌گرداند).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/campaigns_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaign_flow_builder_view.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaigns_admin_dialogs.dart';

enum CampaignStatus { draft, scheduled, active, paused, ended }

class _Campaign {
  const _Campaign({
    required this.title,
    required this.code,
    required this.type,
    required this.start,
    required this.end,
    required this.budget,
    required this.spent,
    required this.ratio,
    required this.usage,
    required this.status,
    required this.rawStatus,
    this.id = 0,
  });

  final String title;
  final String code;
  final String type;
  final String start;
  final String end;
  final String budget;
  final String spent;
  final double ratio;
  final String usage;
  final CampaignStatus status;
  final String rawStatus;
  final int id;

  factory _Campaign.fromApi(api.CampaignModel m, int index) => _Campaign(
        title: m.title,
        code: m.code,
        type: switch (m.campaignType) {
          'DISCOUNT' => 'تخفیف',
          'CASHBACK' => 'کش‌بک',
          'LUCKY_WHEEL' => 'گردونه',
          'REFERRAL' => 'معرفی',
          'GAME' => 'بازی',
          'CHALLENGE' => 'چالش',
          'COMPOSITE' => 'ترکیبی',
          'REWARD' => 'پاداش',
          _ => m.campaignType.isEmpty ? 'پاداش' : m.campaignType,
        },
        start: CommerceFormat.date(m.startsAt),
        end: CommerceFormat.date(m.endsAt),
        budget: m.budgetLimit == 0
            ? '∞'
            : CommerceFormat.money(m.budgetLimit, withUnit: false),
        spent: CommerceFormat.money(m.spentAmount, withUnit: false),
        ratio: m.budgetLimit > 0
            ? (m.spentAmount / m.budgetLimit).clamp(0, 1).toDouble()
            : 0,
        usage: m.usageLimit == null ? '∞' : CommerceFormat.qty(m.usageLimit),
        status: switch (m.status) {
          'ACTIVE' => CampaignStatus.active,
          'PAUSED' => CampaignStatus.paused,
          'ENDED' => CampaignStatus.ended,
          'SCHEDULED' => CampaignStatus.scheduled,
          _ => CampaignStatus.draft,
        },
        rawStatus: m.status,
        id: m.id,
      );
}

class CampaignsAdminView extends StatefulWidget {
  const CampaignsAdminView({super.key});

  @override
  State<CampaignsAdminView> createState() => _CampaignsAdminViewState();
}

class _CampaignsAdminViewState extends State<CampaignsAdminView> {
  List<_Campaign> _campaigns = const [];
  List<api.CampaignModel> _raw = const [];
  bool _loading = true;
  String _error = '';
  int _page = 1;
  static const int _pageSize = 20;
  String _statusFilter = 'همه';
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  static const _statusCodes = {
    'پیش‌نویس': 'DRAFT',
    'برنامه‌ریزی شده': 'SCHEDULED',
    'فعال': 'ACTIVE',
    'متوقف': 'PAUSED',
    'پایان‌یافته': 'ENDED',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  String? get _serverStatus =>
      _statusFilter == 'همه' ? null : _statusCodes[_statusFilter];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final rows = await CampaignsAdminService().listCampaigns(
        status: _serverStatus,
      );
      if (!mounted) return;
      setState(() {
        _raw = rows;
        _campaigns = [
          for (var i = 0; i < rows.length; i++)
            _Campaign.fromApi(rows[i], i + 1),
        ];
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

  List<_Campaign> get _visible {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _campaigns;
    return _campaigns
        .where((c) =>
            c.title.toLowerCase().contains(q) ||
            c.code.toLowerCase().contains(q))
        .toList();
  }

  List<_Campaign> get _pageRows {
    final all = _visible;
    final start = (_page - 1) * _pageSize;
    if (start >= all.length) return const [];
    return all.sublist(start, (start + _pageSize).clamp(0, all.length));
  }

  int get _pages => (_visible.length / _pageSize).ceil().clamp(1, 1 << 30);

  api.CampaignModel? _rawOf(_Campaign c) {
    for (final x in _raw) {
      if (x.id == c.id) return x;
    }
    return null;
  }

  Future<void> _create() async {
    final ok = await showCampaignFormDialog(context);
    if (ok == true) await _load();
  }

  Future<void> _edit(_Campaign c) async {
    final raw = _rawOf(c);
    if (raw == null) return;
    final ok = await showCampaignFormDialog(context, existing: raw);
    if (ok == true) await _load();
  }

  Future<void> _duplicate(_Campaign c) async {
    final raw = _rawOf(c);
    if (raw == null) return;
    final ok = await showCampaignFormDialog(context,
        existing: raw, duplicate: true);
    if (ok == true) await _load();
  }

  Future<void> _viewDetails(_Campaign c) async {
    final raw = _rawOf(c);
    if (raw != null) await showCampaignDetailsDialog(context, raw);
  }

  Future<void> _grants(_Campaign c) async {
    await showCampaignGrantsDialog(context, campaignId: c.id, title: c.title);
  }

  Future<void> _toggle(_Campaign c) async {
    final activate =
        c.status != CampaignStatus.active;
    final r = await showAdminConfirm(
      context,
      title: activate ? 'فعال‌سازی کمپین' : 'توقف کمپین',
      message: 'کمپین «${c.title}» ${activate ? 'فعال' : 'متوقف'} شود؟',
      confirmLabel: activate ? 'فعال کن' : 'توقف',
      danger: !activate,
      icon: activate
          ? Icons.play_circle_outline_rounded
          : Icons.pause_circle_outline_rounded,
    );
    if (!r.confirmed) return;
    try {
      await CampaignsAdminService()
          .setStatus(c.id, activate ? 'activate' : 'pause');
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  void _clearFilters() {
    setState(() {
      _search.clear();
      _statusFilter = 'همه';
      _page = 1;
    });
    _load();
  }

  String _rangeLabel() {
    final t = _visible.length;
    if (t == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > t ? t : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(t)} مورد';
  }

  int get _endingSoonCount {
    final now = DateTime.now();
    final soon = now.add(const Duration(days: 7));
    var n = 0;
    for (final m in _raw) {
      if (m.status != 'ACTIVE') continue;
      final end = m.endsAt;
      if (end == null) continue;
      if (!end.isBefore(now) && !end.isAfter(soon)) n++;
    }
    return n;
  }

  int get _spentTotal {
    var s = 0;
    for (final m in _raw) {
      s += m.spentAmount;
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _visible.isEmpty,
      emptyTitle: 'کمپینی یافت نشد',
      emptySubtitle: 'فیلتر وضعیت یا جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل کمپین‌ها',
          value: CommerceFormat.qty(_campaigns.length),
          icon: Icons.campaign_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(
              _campaigns.where((c) => c.status == CampaignStatus.active).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'نزدیک به پایان',
          value: CommerceFormat.qty(_endingSoonCount),
          icon: Icons.schedule_outlined,
          tone: KpiTone.orange,
          note: '۷ روز آینده',
        ),
        AdminKpiData(
          label: 'بودجه مصرف‌شده',
          value: CommerceFormat.money(_spentTotal, withUnit: false),
          icon: Icons.account_balance_wallet_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final chips = AdminFilterBar(
            narrow: true,
            children: [
              for (final f in ['همه', ..._statusCodes.keys])
                _FilterChip(
                  label: f == 'همه' ? 'همه موارد' : f,
                  selected: _statusFilter == f,
                  onTap: () {
                    setState(() {
                      _statusFilter = f;
                      _page = 1;
                    });
                    _load();
                  },
                ),
            ],
          );
          final search = AdminSearchField(
            controller: _search,
            hint: 'جستجو در عنوان یا کد کمپین...',
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(
                  const Duration(milliseconds: 350),
                  () => setState(() => _page = 1));
            },
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final create = AdminButton(
              label: 'ایجاد کمپین', onPressed: _create);
          final row = AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, clear, create]
                : [Expanded(child: search), clear, create],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [chips, const SizedBox(height: 12), row],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1240,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) => setState(() => _page = p),
        columns: const [
          AdminColumn('عنوان کمپین', flex: 3),
          AdminColumn('نوع', flex: 2),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('بودجه (تومان)', flex: 2,
              alignment: AlignmentDirectional.centerEnd),
          AdminColumn('مصرف‌شده', flex: 3),
          AdminColumn('سقف استفاده', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('وضعیت', flex: 2,
              alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 5,
              alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final c in _pageRows)
            AdminRowData(
              onTap: () => _viewDetails(c),
              mobile: [
                AdminMobileField('کمپین', c.title),
                AdminMobileField('وضعیت', CommerceStatusBadge(status: c.rawStatus)),
                AdminMobileField('نوع', c.type),
                AdminMobileField('بودجه', '${c.budget} / مصرف ${c.spent}'),
                AdminMobileField('بازه', '${c.start} تا ${c.end}'),
              ],
              cells: [
                Text(c.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                Text(c.type, style: adminCellStyle()),
                Text(c.start, style: adminCellStyle()),
                Text(c.end, style: adminCellStyle()),
                Text(c.budget, style: adminCellStyle()),
                _BudgetBar(spent: c.spent, ratio: c.ratio),
                Text(c.usage, style: adminCellStyle()),
                CommerceStatusBadge(status: c.rawStatus),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.eye,
                      tooltip: 'مشاهده',
                      onTap: () => _viewDetails(c),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.edit,
                      tooltip: 'ویرایش',
                      onTap: () => _edit(c),
                    ),
                    const SizedBox(width: 5),
                    // §67: توقف/فعال فقط برای کمپین‌های پایان‌نیافته
                    AdminRowActionIcon(
                      icon: c.status == CampaignStatus.active
                          ? IconsaxPlusLinear.pause
                          : IconsaxPlusLinear.play,
                      tooltip: c.status == CampaignStatus.active
                          ? 'توقف'
                          : 'فعال‌سازی',
                      enabled: c.status != CampaignStatus.ended,
                      onTap: c.status == CampaignStatus.ended
                          ? null
                          : () => _toggle(c),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.copy,
                      tooltip: 'تکرار',
                      onTap: () => _duplicate(c),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: Icons.card_giftcard_rounded,
                      tooltip: 'جوایز موتور پاداش',
                      onTap: () => _grants(c),
                    ),
                    if (c.id > 0) ...[
                      const SizedBox(width: 5),
                      AdminRowActionIcon(
                        icon: Icons.route_rounded,
                        tooltip: 'مسیر مشتری',
                        onTap: () => showCampaignFlowDialog(
                          context,
                          campaignId: c.id,
                        ),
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

class _BudgetBar extends StatelessWidget {
  const _BudgetBar({required this.spent, required this.ratio});

  final String spent;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final barColor = ratio >= 0.9
        ? AdminTokens.red
        : ratio >= 0.6
            ? AdminTokens.orange
            : AdminTokens.green;
    return SizedBox(
      width: 110,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(spent, style: adminCellStyle()),
              const SizedBox(width: 5),
              Text('(${CommerceFormat.qty((ratio * 100).round())}٪)',
                  style: adminCellStyle(bold: true, color: barColor)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              color: barColor,
              backgroundColor: AdminTokens.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AdminTokens.bluePale : AdminTokens.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AdminTokens.blue : AdminTokens.border,
          ),
        ),
        child: Text(
          label,
          style: AdminText.ts(
              AdminText.field,
              FontWeight.w700,
              selected ? AdminTokens.blue : AdminTokens.muted),
        ),
      ),
    );
  }
}
