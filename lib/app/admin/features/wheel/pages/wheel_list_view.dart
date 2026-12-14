// lib/app/pages/customer/wheel/wheel_list_view.dart
//
// «گردونه‌های شانس» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// داده از API واقعی؛ لیست بدون paginate سروره → فیلتر/صفحه‌بندی کلاینتی
// روی کل لیست. ایجاد با Dialog متصل؛ مدیریت با push به صفحهٔ manage.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheels_admin_dialogs.dart';

enum _WheelStatus { active, stopped, scheduled }

class _Wheel {
  const _Wheel({
    this.id = 0,
    required this.title,
    required this.campaign,
    required this.start,
    required this.end,
    required this.winnersCount,
    required this.status,
    required this.rawActive,
    this.blocked = '—',
    this.blockedOwner = '',
    this.budgetShort = false,
  });

  final String title;
  final String campaign;
  final String start;
  final String end;
  final int winnersCount;
  final _WheelStatus status;
  final bool rawActive;
  final int id;

  /// مبلغ جوایز ریالی که این گردونه روی کیف‌پول مرکز/منطقه قفل کرده است.
  final String blocked;
  final String blockedOwner;

  /// ریسک جوایز بیشتر از مبلغ بلوک‌شده است.
  final bool budgetShort;

  factory _Wheel.fromApi(api.WheelModel w) {
    final ended =
        w.endsAt != null && w.endsAt!.isBefore(DateTime.now());
    final upcoming =
        w.startsAt != null && w.startsAt!.isAfter(DateTime.now());
    return _Wheel(
      id: w.id,
      title: w.title,
      campaign: w.campaign == null ? 'بدون کمپین' : 'کمپین #${w.campaign}',
      start: CommerceFormat.date(w.startsAt),
      end: CommerceFormat.date(w.endsAt),
      winnersCount:
          w.segments.fold<int>(0, (s, x) => s + x.currentWins),
      status: upcoming && !ended
          ? _WheelStatus.scheduled
          : (w.isActive && !ended ? _WheelStatus.active : _WheelStatus.stopped),
      rawActive: w.isActive,
      blocked: w.budget.held == 0
          ? '—'
          : CommerceFormat.money(w.budget.held, withUnit: false),
      blockedOwner: w.budget.hasOwner
          ? '${w.budget.ownerLabel} ${w.budget.ownerName}'.trim()
          : '',
      budgetShort: w.budget.gap > 0,
    );
  }
}

class WheelListView extends StatefulWidget {
  const WheelListView({super.key});

  @override
  State<WheelListView> createState() => _WheelListViewState();
}

class _WheelListViewState extends State<WheelListView> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  String _error = '';
  List<_Wheel> _wheels = const [];
  String _campaignFilter = 'همه';
  String _statusFilter = 'همه';
  int _page = 1;
  static const int _pageSize = 20;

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
      final rows = await WheelsAdminService().listWheels();
      if (!mounted) return;
      setState(() {
        _wheels = rows.map(_Wheel.fromApi).toList();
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

  List<String> get _campaignOptions => [
        'همه',
        ...{for (final w in _wheels) w.campaign},
      ];

  List<_Wheel> get _rows {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _wheels.where((w) {
      if (q.isNotEmpty &&
          !w.title.toLowerCase().contains(q) &&
          !w.campaign.toLowerCase().contains(q)) {
        return false;
      }
      if (_campaignFilter != 'همه' && w.campaign != _campaignFilter) {
        return false;
      }
      final want = switch (_statusFilter) {
        'فعال' => _WheelStatus.active,
        'متوقف' => _WheelStatus.stopped,
        'برنامه‌ریزی شده' => _WheelStatus.scheduled,
        _ => null,
      };
      if (want != null && w.status != want) return false;
      return true;
    }).toList();
  }

  int get _pages => (_rows.length / _pageSize).ceil().clamp(1, 1 << 30);

  List<_Wheel> get _pageRows {
    final all = _rows;
    final start = (_page - 1) * _pageSize;
    if (start >= all.length) return const [];
    return all.sublist(start, (start + _pageSize).clamp(0, all.length));
  }

  Future<void> _togglePause(_Wheel w) async {
    final activate = w.status != _WheelStatus.active;
    final r = await showAdminConfirm(
      context,
      title: activate ? 'فعال‌سازی گردونه' : 'توقف گردونه',
      message: activate
          ? 'گردونه «${w.title}» فعال شود؟'
          : 'گردونه «${w.title}» متوقف شود؟ چرخش جدید مسدود می‌شود.',
      confirmLabel: activate ? 'فعال کن' : 'توقف',
      danger: !activate,
      icon: activate
          ? Icons.play_circle_outline_rounded
          : Icons.pause_circle_outline_rounded,
    );
    if (!r.confirmed) return;
    try {
      await WheelsAdminService().update(w.id, {'is_active': activate});
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  String _rangeLabel() {
    final t = _rows.length;
    if (t == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > t ? t : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(t)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'گردونه‌ای یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید یا گردونه بسازید',
      kpis: [
        AdminKpiData(
          label: 'کل گردونه‌ها',
          value: CommerceFormat.qty(_wheels.length),
          icon: Icons.adjust_rounded,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(
              _wheels.where((w) => w.status == _WheelStatus.active).length),
          icon: Icons.play_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'برنامه‌ریزی شده',
          value: CommerceFormat.qty(_wheels
              .where((w) => w.status == _WheelStatus.scheduled)
              .length),
          icon: Icons.event_available_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'متوقف',
          value: CommerceFormat.qty(
              _wheels.where((w) => w.status == _WheelStatus.stopped).length),
          icon: Icons.pause_circle_outline_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'کل برندگان',
          value: CommerceFormat.qty(
              _wheels.fold<int>(0, (s, w) => s + w.winnersCount)),
          icon: Icons.card_giftcard_rounded,
          tone: KpiTone.pink,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          Widget dd(double w, Widget child) => SizedBox(width: w, child: child);
          final campaignDd = dd(
            170,
            AdminDropdown<String>(
              value: _campaignFilter,
              items: [for (final o in _campaignOptions) (o, o == 'همه' ? 'همه کمپین‌ها' : o)],
              onChanged: (v) => setState(() {
                _campaignFilter = v ?? 'همه';
                _page = 1;
              }),
            ),
          );
          final statusDd = dd(
            160,
            AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('متوقف', 'متوقف'),
                ('برنامه‌ریزی شده', 'برنامه‌ریزی شده'),
              ],
              onChanged: (v) => setState(() {
                _statusFilter = v ?? 'همه';
                _page = 1;
              }),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در عنوان گردونه یا کمپین...',
            onChanged: (_) => setState(() => _page = 1),
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => setState(() {
              _searchCtrl.clear();
              _campaignFilter = 'همه';
              _statusFilter = 'همه';
              _page = 1;
            }),
          );
          final create = AdminButton(
            label: 'ایجاد گردونه',
            onPressed: () async {
              final id = await showWheelCreateDialog(context);
              if (id != null && mounted) {
                context.push('/wheels/admin/manage', extra: id);
              }
            },
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [campaignDd, statusDd, search, clear, create]
                : [campaignDd, statusDd, Expanded(child: search), clear, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1120,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) => setState(() => _page = p),
        columns: const [
          AdminColumn('عنوان گردونه', flex: 3),
          AdminColumn('کمپین', flex: 2),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('کل برندگان', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('قفل بودجه', flex: 2),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final w in _pageRows)
            AdminRowData(
              onTap: () =>
                  context.push('/wheels/admin/manage', extra: w.id),
              mobile: [
                AdminMobileField('گردونه', w.title),
                AdminMobileField('وضعیت', _StatusBadge(status: w.status)),
                AdminMobileField('کمپین', w.campaign),
                AdminMobileField('بازه', '${w.start} تا ${w.end}'),
                AdminMobileField('برندگان', CommerceFormat.qty(w.winnersCount)),
                AdminMobileField(
                  'قفل',
                  w.blockedOwner.isEmpty
                      ? w.blocked
                      : '${w.blocked} · ${w.blockedOwner}',
                ),
              ],
              cells: [
                Text(w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                Text(w.campaign,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle()),
                Text(w.start, style: adminCellStyle()),
                Text(w.end, style: adminCellStyle()),
                Text(CommerceFormat.qty(w.winnersCount),
                    style: adminCellStyle()),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.blocked,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminCellStyle()),
                    if (w.budgetShort)
                      Text('کسری جوایز',
                          maxLines: 1,
                          style: adminCellStyle(color: AdminTokens.red))
                    else if (w.blockedOwner.isNotEmpty)
                      Text(w.blockedOwner,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminSoftCellStyle()),
                  ],
                ),
                _StatusBadge(status: w.status),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: w.status == _WheelStatus.active
                          ? IconsaxPlusLinear.pause
                          : IconsaxPlusLinear.play,
                      tooltip: w.status == _WheelStatus.active
                          ? 'توقف'
                          : 'فعال‌سازی',
                      isDelete: w.status == _WheelStatus.active,
                      onTap: () => _togglePause(w),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.setting_2,
                      tooltip: 'مدیریت گردونه',
                      onTap: () => context
                          .push('/wheels/admin/manage', extra: w.id),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final _WheelStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      _WheelStatus.active => (
          'فعال',
          AdminTokens.green,
          AdminTokens.greenPale
        ),
      _WheelStatus.scheduled => (
          'برنامه‌ریزی شده',
          AdminTokens.purple,
          AdminTokens.purplePale
        ),
      _WheelStatus.stopped => (
          'متوقف',
          AdminTokens.red,
          AdminTokens.redPale
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: AdminText.ts(AdminText.caption, FontWeight.w700, fg)),
    );
  }
}
