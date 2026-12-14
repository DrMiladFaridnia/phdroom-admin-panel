// lib/app/pages/customer/subscription_admin/subscriptions_admin_view.dart
//
// SCREEN 02 — «اشتراک‌ها»
// بازسازی Main Content دسکتاپ (RTL) — بدون هدر/سایدبار (شل اصلی تأمین می‌کند)
// رزولوشن مرجع: 1536×1024
//
// ساختار: Title Area → شمارنده‌های واقعی وضعیت → فیلتر متصل → جدول اشتراک‌ها
//         با منوی عملیات هر ردیف (Suspend/Resume/Cancel/Adjust/Add-on)
//         → Pagination سروری

// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscriptions_admin_dialogs.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';

// ============================================================
// 📊 مدل داده اشتراک
// ============================================================

enum SubStatus {
  active,
  pending,
  expiring,
  trial,
  expired,
  upgraded,
  suspended,
  canceled,
}

class _PlanTone {
  const _PlanTone(this.label, this.icon, this.tone);
  final String label;
  final IconData icon;
  final String tone;
}

class _Sub {
  const _Sub({
    required this.owner,
    required this.ownerCode,
    required this.ownerType,
    required this.plan,
    required this.start,
    required this.end,
    required this.endNote,
    required this.endNoteColor,
    required this.status,
    required this.addons,
    required this.center,
    required this.region,
    this.id = 0,
  });

  final String owner;
  final String ownerCode;
  final String ownerType;
  final _PlanTone plan;
  final String start;
  final String end;
  final String endNote;
  final Color? endNoteColor;
  final SubStatus status;
  final int addons;
  final String center;
  final String region;
  final int id;

  /// ردیف سازمانی: مالکش خودِ مرکز یا منطقه است، نه متقاضی/کاربر.
  bool get isOrg => ownerType == 'center' || ownerType == 'region';

  String get ownerTypeFa => switch (ownerType) {
    'customer' => 'مشتری',
    'user' => 'کاربر',
    'center' => 'مرکز',
    'region' => 'موسسه',
    _ => '—',
  };

  factory _Sub.fromApi(SubscriptionModel s) => _Sub(
    owner: s.ownerName.isEmpty ? '—' : s.ownerName,
    ownerCode: s.ownerId == null
        ? '—'
        : '${s.ownerType.toUpperCase().substring(0, 1)}-${s.ownerId}',
    ownerType: s.ownerType,
    plan: _PlanTone(s.planTitle, Icons.workspace_premium_rounded, 'orange'),
    start: CommerceFormat.date(s.startsAt),
    end: CommerceFormat.date(s.endsAt),
    endNote: s.remainingDays == null
        ? 'نامحدود'
        : '${DialogKit.fa(s.remainingDays!)} روز باقی مانده',
    endNoteColor: (s.remainingDays ?? 99) <= 7 ? Colors.red : null,
    status: _statusOf(s.status),
    addons: s.addonsCount,
    center: '—',
    region: '—',
    id: s.id,
  );

  static SubStatus _statusOf(String s) => switch (s) {
    'ACTIVE' => SubStatus.active,
    'PENDING' => SubStatus.pending,
    'TRIAL' => SubStatus.trial,
    'GRACE' => SubStatus.expiring,
    'SUSPENDED' => SubStatus.suspended,
    'CANCELLED' => SubStatus.canceled,
    'EXPIRED' => SubStatus.expired,
    'UPGRADED' => SubStatus.upgraded,
    _ => SubStatus.pending,
  };
}

class SubscriptionsAdminView extends StatefulWidget {
  const SubscriptionsAdminView({super.key});

  @override
  State<SubscriptionsAdminView> createState() => _SubscriptionsAdminViewState();
}

class _SubscriptionsAdminViewState extends State<SubscriptionsAdminView> {
  final SubscriptionAdminService _service = SubscriptionAdminService();
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  List<_Sub> _rows = const [];
  List<SubscriptionModel> _raw = const [];

  // فیلترها: status سمت سرور؛ مالک/پلن/جستجو کلاینت‌ساید روی همان صفحه
  final TextEditingController _searchCtrl = TextEditingController();
  String _fOwnerType = 'همه';
  String _fPlan = 'همه';
  String _fStatus = 'همه';

  static const _statusCodes = {
    'فعال': 'ACTIVE',
    'معلق': 'SUSPENDED',
    'منقضی': 'EXPIRED',
    'آزمایشی': 'TRIAL',
    'مهلت': 'GRACE',
  };

  // شمارش واقعی هر وضعیت از پاسخ count بک‌اند (§39 — نه محاسبه در UI)
  Map<String, int> _counts = const {};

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

  String get _serverStatus => _statusCodes[_fStatus] ?? '';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final center = context.read<CenterProvider>();
      final res = await _service.listSubscriptions(
        page: _page,
        status: _serverStatus.isEmpty ? null : _serverStatus,
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      setState(() {
        _raw = res.results;
        _rows = res.results.map(_Sub.fromApi).toList();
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
      final center = context.read<CenterProvider>();
      final entries = await Future.wait(
        _statusCodes.entries.map((e) async {
          final r = await _service.listSubscriptions(
            page: 1,
            status: e.value,
            centerId: center.centerId,
            regionId: center.regionId,
          );
          return MapEntry(e.key, r.count);
        }),
      );
      if (!mounted) return;
      setState(() => _counts = {for (final m in entries) m.key: m.value});
    } catch (_) {
      // شمارنده‌ها اختیاری‌اند؛ خطای آن‌ها جدول را نمی‌شکند.
    }
  }

  List<_Sub> get _displayRows {
    final q = _searchCtrl.text.trim().toLowerCase();
    final ownerWant = switch (_fOwnerType) {
      'مشتری' => 'customer',
      'مرکز' => 'center',
      'موسسه' => 'region',
      'کاربر' => 'user',
      _ => null,
    };
    return _rows.where((s) {
      if (ownerWant != null && s.ownerType != ownerWant) return false;
      if (_fPlan != 'همه' && !s.plan.label.contains(_fPlan)) return false;
      if (q.isNotEmpty &&
          !s.owner.toLowerCase().contains(q) &&
          !s.ownerCode.toLowerCase().contains(q) &&
          !s.plan.label.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  List<String> get _planOptions {
    final titles = <String>{
      for (final s in _rows)
        if (s.plan.label.isNotEmpty) s.plan.label,
    };
    return ['همه', ...titles.toList()..sort()];
  }

  SubscriptionModel _rawOf(_Sub s) => _raw.firstWhere((x) => x.id == s.id);

  Future<void> _viewDetail(_Sub s) async {
    final m = _rawOf(s);
    final changed = await showSubscriptionDetailsDialog(
      context,
      subscriptionId: s.id,
      title: s.owner,
      subtitle: '${m.planTitle} — SUB-${s.id}',
    );
    if (changed && mounted) await _load();
  }

  Future<void> _adjust(_Sub s) async {
    final ok = await showAdjustUsageDialog(context, subscriptionId: s.id);
    if (ok == true) await _load();
  }

  Future<void> _addon(_Sub s) async {
    final m = _rawOf(s);
    final ok = await showAddAddonDialog(
      context,
      subscription: m,
      ownerId: m.ownerId,
      ownerType: m.ownerType,
    );
    if (ok == true) await _load();
  }

  Future<void> _suspend(_Sub s) async {
    final r = await showAdminConfirm(
      context,
      title: 'تعلیق اشتراک',
      message: 'اشتراک «${s.owner}» معلق شود؟ مصرف سهمیه متوقف می‌شود.',
      confirmLabel: 'تعلیق',
      danger: true,
      requireReason: true,
      icon: Icons.pause_circle_outline_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _service.subscriptionAction(s.id, 'suspend', reason: r.reason);
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _resume(_Sub s) async {
    final r = await showAdminConfirm(
      context,
      title: 'فعال‌سازی مجدد',
      message: 'اشتراک «${s.owner}» از حالت تعلیق خارج و فعال شود؟',
      confirmLabel: 'فعال‌سازی',
      icon: Icons.play_circle_outline_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _service.subscriptionAction(s.id, 'resume');
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _cancel(_Sub s) async {
    final r = await showAdminConfirm(
      context,
      title: 'لغو اشتراک',
      message: 'اشتراک «${s.owner}» لغو شود؟ این عملیات بازگشت ندارد.',
      confirmLabel: 'لغو اشتراک',
      danger: true,
      requireReason: true,
      icon: Icons.block_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _service.subscriptionAction(s.id, 'cancel', reason: r.reason);
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  // اکشن‌ها از State Machine واقعی هر اشتراک (§67/#68)
  List<AdminRowAction> _actionsFor(_Sub s) {
    final canWrite =
        s.status == SubStatus.active ||
        s.status == SubStatus.trial ||
        s.status == SubStatus.expiring;
    final canSuspend =
        s.status == SubStatus.active || s.status == SubStatus.trial;
    return [
      AdminRowAction(
        label: 'مشاهده جزئیات',
        icon: Icons.visibility_outlined,
        onTap: () => _viewDetail(s),
      ),
      AdminRowAction(
        label: 'افزایش سهمیه',
        icon: Icons.add_circle_outline_rounded,
        enabled: canWrite,
        onTap: () => _adjust(s),
      ),
      AdminRowAction(
        label: 'افزودن Add-on',
        icon: Icons.shopping_cart_outlined,
        enabled: canWrite,
        onTap: () => _addon(s),
      ),
      AdminRowAction(
        label: 'تعلیق',
        icon: Icons.pause_circle_outline_rounded,
        enabled: canSuspend,
        onTap: () => _suspend(s),
      ),
      AdminRowAction(
        label: 'فعال‌سازی مجدد',
        icon: Icons.play_circle_outline_rounded,
        enabled: s.status == SubStatus.suspended,
        onTap: () => _resume(s),
      ),
      AdminRowAction(
        label: 'لغو',
        icon: Icons.block_rounded,
        danger: true,
        enabled:
            s.status != SubStatus.expired &&
            s.status != SubStatus.canceled &&
            s.status != SubStatus.upgraded,
        onTap: () => _cancel(s),
      ),
    ];
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  String _int(int? v) => v == null ? '—' : CommerceFormat.qty(v);

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _displayRows.isEmpty,
      emptyTitle: 'اشتراکی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'فعال',
          value: _int(_counts['فعال']),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'آزمایشی',
          value: _int(_counts['آزمایشی']),
          icon: Icons.science_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در مهلت',
          value: _int(_counts['مهلت']),
          icon: Icons.schedule_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'منقضی',
          value: _int(_counts['منقضی']),
          icon: Icons.block_rounded,
          tone: KpiTone.red,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final owner = SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _fOwnerType,
              items: const [
                ('همه', 'نوع: همه'),
                ('مشتری', 'مشتری'),
                ('مرکز', 'مرکز'),
                ('موسسه', 'موسسه'),
                ('کاربر', 'کاربر'),
              ],
              onChanged: (v) => setState(() => _fOwnerType = v ?? 'همه'),
            ),
          );
          final plan = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _fPlan,
              items: [for (final p in _planOptions) (p, p)],
              onChanged: (v) => setState(() => _fPlan = v ?? 'همه'),
            ),
          );
          final status = SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('معلق', 'معلق'),
                ('منقضی', 'منقضی'),
                ('آزمایشی', 'آزمایشی'),
                ('مهلت', 'در مهلت'),
              ],
              onChanged: (v) {
                setState(() {
                  _fStatus = v ?? 'همه';
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              setState(() {
                _searchCtrl.clear();
                _fOwnerType = 'همه';
                _fPlan = 'همه';
                _fStatus = 'همه';
                _page = 1;
              });
              _load();
            },
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی مالک، کد یا پلن...',
            width: narrow ? 260 : null,
            onChanged: (_) => setState(() {}),
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, owner, plan, status, clear]
                : [owner, plan, status, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1150,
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
          AdminColumn('پلن', flex: 2),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn(
            'افزودنی‌ها',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final s in _displayRows)
            AdminRowData(
              onTap: () => _viewDetail(s),
              mobile: [
                AdminMobileField('مالک', _OwnerCell(sub: s)),
                AdminMobileField('وضعیت', _StatusBadge(status: s.status)),
                AdminMobileField('پلن', s.plan.label),
                AdminMobileField('پایان', '${s.end} ${s.endNote}'),
                AdminMobileField(
                  'افزودنی‌ها',
                  _int(s.addons == 0 ? null : s.addons),
                ),
              ],
              cells: [
                _OwnerCell(sub: s),
                Text(s.ownerTypeFa, style: adminCellStyle()),
                _PlanCell(plan: s.plan),
                Text(s.start, style: adminCellStyle()),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.end, style: adminCellStyle()),
                    if (s.endNote.isNotEmpty)
                      Text(
                        s.endNote,
                        style: AdminText.ts(
                          AdminText.caption,
                          FontWeight.w600,
                          s.endNoteColor ?? AdminTokens.red,
                        ),
                      ),
                  ],
                ),
                _StatusBadge(status: s.status),
                Text(
                  s.addons == 0 ? '—' : CommerceFormat.qty(s.addons),
                  style: adminCellStyle(),
                ),
                AdminRowActions(actions: _actionsFor(s)),
              ],
            ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧑 خانهٔ مالک
// ============================================================

class _OwnerCell extends StatelessWidget {
  const _OwnerCell({required this.sub});

  final _Sub sub;

  @override
  Widget build(BuildContext context) {
    final tint = moduleTint(context, sub.isOrg ? 'blue' : 'purple');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: tint.bg),
          child: sub.isOrg
              ? Icon(Icons.apartment_rounded, size: 18, color: tint.color)
              : Icon(Icons.person_rounded, size: 18, color: tint.color),
        ),
        const SizedBox(width: 9),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sub.owner,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: context.onSurface,
              ),
            ),
            Text(
              'کد: ${sub.ownerCode}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// 👑 خانهٔ پلن
// ============================================================

class _PlanCell extends StatelessWidget {
  const _PlanCell({required this.plan});

  final _PlanTone plan;

  @override
  Widget build(BuildContext context) {
    final tint = moduleTint(context, plan.tone);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(plan.icon, size: 17, color: tint.color),
        const SizedBox(width: 6),
        Text(
          plan.label,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.onSurface,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🏷 بج وضعیت
// ============================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final SubStatus status;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color color;
    late final Color bg;
    switch (status) {
      case SubStatus.pending:
        label = 'در انتظار';
        color = context.info;
        bg = context.infoContainer;
        break;
      case SubStatus.active:
        label = 'فعال';
        color = context.success;
        bg = context.successContainer;
        break;
      case SubStatus.expiring:
        label = 'در آستانه انقضا';
        color = context.orangeColor;
        bg = context.orangeContainer;
        break;
      case SubStatus.trial:
        label = 'آزمایشی';
        color = context.info;
        bg = context.infoContainer;
        break;
      case SubStatus.expired:
        label = 'منقضی شده';
        color = context.onSurfaceVariant;
        bg = context.surfaceContainerHigh;
        break;
      case SubStatus.upgraded:
        label = 'ارتقا یافته';
        color = context.purpleColor;
        bg = context.purpleContainer;
        break;
      case SubStatus.suspended:
        label = 'معلق';
        color = context.error;
        bg = context.errorContainer;
        break;
      case SubStatus.canceled:
        label = 'لغو شده';
        color = context.error;
        bg = context.errorContainer;
        break;
    }
    return SaBadge(label: label, color: color, bg: bg);
  }
}
