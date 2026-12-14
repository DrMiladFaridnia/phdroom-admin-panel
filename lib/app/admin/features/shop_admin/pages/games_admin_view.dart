// فهرست بازی‌ها — ساخت و مدیریت همه‌چیز داخل دیالوگ.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/games_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaign_flow_builder_view.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/games_admin_dialogs.dart';

class GamesAdminView extends StatefulWidget {
  const GamesAdminView({super.key, this.openGameId});

  /// اگر از روت manage?gid= آمده باشد، بعد از لود دیالوگ مدیریت باز می‌شود.
  final int? openGameId;

  @override
  State<GamesAdminView> createState() => _GamesAdminViewState();
}

class _GamesAdminViewState extends State<GamesAdminView> {
  final _api = GamesAdminService();
  List<GameModel> _rows = const [];
  bool _loading = true;
  String _error = '';
  bool _forbidden = false;
  int _page = 1;
  int _pages = 1;
  int _count = 0;
  String _type = '';
  bool _openedDeepLink = false;

  static const _types = <(String, String)>[
    ('', 'همه انواع'),
    (GameTypes.slot, 'ماشین شانس'),
    (GameTypes.mystery, 'صندوق شانسی'),
    (GameTypes.nine, 'نه کارت'),
    (GameTypes.dice, 'مسیر و تاس'),
    (GameTypes.wheel, 'گردونه شانس'),
  ];

  @override
  void initState() {
    super.initState();
    _load().then((_) => _maybeOpenDeepLink());
  }

  Future<void> _maybeOpenDeepLink() async {
    final id = widget.openGameId;
    if (_openedDeepLink || id == null || !mounted) return;
    _openedDeepLink = true;
    await showGameManageDialog(context, gameId: id);
    if (mounted) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _forbidden = false;
    });
    try {
      final page = await _api.listGames(
        page: _page,
        gameType: _type.isEmpty ? null : _type,
      );
      if (!mounted) return;
      setState(() {
        _rows = page.results;
        _pages = page.totalPages;
        _count = page.count;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final forbidden = e is CommerceApiException && e.statusCode == 403;
      setState(() {
        _loading = false;
        _forbidden = forbidden;
        _error = forbidden
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : (e is CommerceApiException ? e.message : 'خطا در دریافت بازی‌ها');
      });
    }
  }

  Future<void> _create() async {
    final id = await showGameCreateDialog(context);
    if (!mounted) return;
    if (id != null) {
      await showGameManageDialog(context, gameId: id);
      if (mounted) _load();
    }
  }

  Future<void> _manage(GameModel game) async {
    await showGameManageDialog(context, gameId: game.id);
    if (mounted) _load();
  }

  Future<void> _off(GameModel game) async {
    try {
      await _api.deactivate(game.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بازی غیرفعال شد')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is CommerceApiException ? e.message : 'خطا',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'بازی‌ای ثبت نشده',
      kpis: [
        AdminKpiData(
          label: 'بازی‌ها',
          value: NumberHelper.toPersian(_count),
          icon: Icons.sports_esports_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال در صفحه',
          value: NumberHelper.toPersian(
            _rows.where((g) => g.isActive).length,
          ),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'کاتالوگ جوایز',
          value: '→',
          icon: Icons.card_giftcard_outlined,
          tone: KpiTone.orange,
          note: 'تعریف جایزه مشترک',
          onTap: () => context.go('/rewards/admin'),
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminDropdown<String>(
            value: _type,
            width: 180,
            items: _types,
            onChanged: (v) {
              setState(() {
                _type = v ?? '';
                _page = 1;
              });
              _load();
            },
          ),
          AdminButton(
            label: 'جوایز',
            kind: AdminButtonKind.ghost,
            onPressed: () => context.go('/rewards/admin'),
          ),
          if (!_forbidden) AdminButton(label: 'بازی جدید', onPressed: _create),
        ],
      ),
      child: AdminTableBox(
        page: _page,
        pages: _pages,
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('نوع', flex: 2),
          AdminColumn('کد', flex: 2),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('وضعیت', flex: 1),
          AdminColumn('عملیات', flex: 3),
        ],
        rows: [
          for (final g in _rows)
            AdminRowData(
              onTap: () => _manage(g),
              mobile: [
                AdminMobileField('عنوان', g.title),
                AdminMobileField(
                  'نوع',
                  g.gameTypeLabel.isEmpty ? g.gameType : g.gameTypeLabel,
                ),
                AdminMobileField('کد', g.code),
              ],
              cells: [
                Text(g.title, style: TextStyle(color: context.onSurface)),
                Text(
                  g.gameTypeLabel.isEmpty ? g.gameType : g.gameTypeLabel,
                ),
                Text(g.code),
                Text(CommerceFormat.date(g.startsAt)),
                Text(CommerceFormat.date(g.endsAt)),
                Text(g.isActive ? 'فعال' : 'خاموش'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.edit_outlined,
                      tooltip: 'مدیریت',
                      onTap: () => _manage(g),
                    ),
                    if (g.campaignId != null)
                      AdminRowActionIcon(
                        icon: Icons.route_rounded,
                        tooltip: 'مسیر مشتری',
                        onTap: () => showCampaignFlowDialog(
                          context,
                          campaignId: g.campaignId!,
                        ),
                      ),
                    AdminRowActionIcon(
                      icon: Icons.visibility_off_outlined,
                      tooltip: 'غیرفعال',
                      isDelete: true,
                      onTap: () => _off(g),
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
