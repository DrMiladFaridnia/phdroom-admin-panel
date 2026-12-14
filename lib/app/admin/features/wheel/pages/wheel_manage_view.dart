// lib/app/pages/customer/wheel/wheel_manage_view.dart
//
// 🎯 SCREEN 02 — «مدیریت گردونه» (دسکتاپ RTL — اسپک 1536×1024)
//
// 📌 صفحه داخل ShellRoute ثبت می‌شود (هدر + سایدبار + breadcrumb مثل role_list).
//
// ساختار:
//   ۱) هدر صفحه + دکمه بازگشت به لیست گردونه‌ها
//   ۲) Summary Card چهارقطعه‌ای
//   ۳) چپ ۴۰٪: پیش‌نمایش گردونه (Wheel چرخان واقعی + تست چرخش)
//      راست ۶۰٪: جدول ۸ ردیفه بخش‌های گردونه
//   ۴) پایین: نمودار میله‌ای آمار (چپ) + چهار KPI (راست)

// 🐦 Flutter imports:
import 'dart:math' as math;

import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/campaign_budget_card.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheels_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/wheel/pages/wheel_segment_add_view.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';
import 'package:smart_admin_app/app/widgets/widgets.dart';

// ============================================================
// 📐 پالت اسپک
// ============================================================

abstract class _W {
  static const navy = Color(0xFF10265A);
  static const secondary = Color(0xFF627393);
  static const muted = Color(0xFF8C98AD);
  static const primary = Color(0xFF1167F5);
  static const success = Color(0xFF079B70);
  static const successSoft = Color(0xFFDFF7ED);
  static const danger = Color(0xFFEF3D52);
  static const dangerSoft = Color(0xFFFFE4E8);
  static const orange = Color(0xFFFF8A00);
  static const orangeSoft = Color(0xFFFFF2DD);
  static const purple = Color(0xFF7440E8);
  static const border = Color(0xFFDDE6F1);
  static const tableHeader = Color(0xFFEDF4FD);
  static const rim = Color(0xFFF3E5C8);
  static const cardShadow = BoxShadow(
    color: Color(0x0B192D4B),
    blurRadius: 18,
    offset: Offset(0, 5),
  );
}

String fa(Object v) => v
    .toString()
    .replaceAll('0', '۰')
    .replaceAll('1', '۱')
    .replaceAll('2', '۲')
    .replaceAll('3', '۳')
    .replaceAll('4', '۴')
    .replaceAll('5', '۵')
    .replaceAll('6', '۶')
    .replaceAll('7', '۷')
    .replaceAll('8', '۸')
    .replaceAll('9', '۹');

TextStyle _t(
  double size,
  Color color, {
  FontWeight w = FontWeight.w500,
  double? h,
}) => TextStyle(
  fontFamily: 'Vazirmatn',
  fontSize: size,
  fontWeight: w,
  color: color,
  height: h,
);

// ============================================================
// 🧩 داده بخش‌های گردونه
// ============================================================

class _Seg {
  const _Seg({
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.color,
    required this.typeBadge,
    required this.typeBg,
    required this.typeFg,
    required this.value,
    required this.weight,
    required this.max,
    required this.current,
    required this.daily,
    required this.on,
  });

  final String title;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final String typeBadge;
  final Color typeBg;
  final Color typeFg;
  final String value;
  final int weight;
  final String max;
  final String current;
  final String daily;
  final bool on;
}

// ردیف‌های جدول بخش‌ها — «ترتیب» همان sort_order بک‌اند است، نه شمارهٔ ردیف.
class _PartRow {
  const _PartRow({
    required this.title,
    required this.typeBadge,
    required this.typeBg,
    required this.typeFg,
    required this.value,
    required this.weight,
    required this.max,
    required this.current,
    required this.daily,
    this.blocked = '—',
    this.id = 0,
    this.order = 0,
  });

  final String title;
  final String typeBadge;
  final Color typeBg;
  final Color typeFg;
  final String value;

  /// مبلغی که همین قطعه روی کیف‌پول مرکز/منطقه قفل کرده است.
  final String blocked;
  final int weight;
  final String max;
  final String current;
  final String daily;
  final int id;

  /// `sort_order` — جایگاه قطعه روی گردونه، از فرم بخش قابل ویرایش است.
  final int order;

  factory _PartRow.fromApi(api.SegmentModel s, int i) => _PartRow(
    title: s.title,
    typeBadge: switch (s.rewardType) {
      'WALLET_CREDIT' => 'اعتبار',
      'DISCOUNT' => 'کد تخفیف',
      'SUBSCRIPTION' => 'اشتراک',
      'ADDON' => 'افزودنی',
      'COURSE' => 'دوره',
      'FREE_SPIN' => 'چرخش رایگان',
      'PHYSICAL' => 'جایزه فیزیکی',
      'NOTHING' => 'بدون جایزه',
      _ => '—',
    },
    typeBg: segmentColorAt(s.color, i).withValues(alpha: 0.14),
    typeFg: segmentColorAt(s.color, i),
    value: s.rewardValue == null
        ? '—'
        : (s.rewardType == 'WALLET_CREDIT'
              ? CommerceFormat.money(s.rewardValue)
              : '${s.rewardValue}'),
    blocked: s.exposure == 0 ? '—' : CommerceFormat.money(s.exposure),
    weight: s.weight,
    max: s.maxWins == null ? '∞' : NumberHelper.toPersian(s.maxWins),
    current: NumberHelper.toPersian(s.currentWins),
    daily: s.dailyMaxWins == null
        ? '—'
        : NumberHelper.toPersian(s.dailyMaxWins),
    id: s.id,
    order: s.sortOrder,
  );
}

// ============================================================
// 📄 صفحه
// ============================================================

class WheelManageView extends StatefulWidget {
  const WheelManageView({super.key, this.wheelId});

  final int? wheelId;

  @override
  State<WheelManageView> createState() => _WheelManageViewState();
}

class _WheelManageViewState extends State<WheelManageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  double _angleDeg = 0;
  bool _spinning = false;
  int _viewTab = 0; // 0 = اپلیکیشن | 1 = وب
  List<_PartRow> _partsLocal = const [];
  List<api.SegmentModel> _rawSegs = const [];
  api.WheelModel? _wheel;
  api.WheelStatsModel? _stats;
  bool _loading = true;
  String _error = '';
  List<bool> _partOn = const [];
  final math.Random _rnd = math.Random();

  Future<void> _load() async {
    final id = widget.wheelId;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'گردونه‌ای انتخاب نشده است.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final wheel = await WheelsAdminService().wheelDetail(id);
      if (!mounted) return;
      setState(() {
        _wheel = wheel;
        _rawSegs = wheel.segments;
        _partsLocal = [
          for (var i = 0; i < wheel.segments.length; i++)
            _PartRow.fromApi(wheel.segments[i], i),
        ];
        _partOn = [for (final s in wheel.segments) s.isActive];
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
      return;
    }
    try {
      final stats = await WheelsAdminService().wheelStats(id);
      if (!mounted) return;
      setState(() => _stats = stats);
    } on CommerceApiException {
      // آمار غیربحرانی است؛ KPI/نمودار با «—» می‌مانند
    }
  }

  Future<void> _addSegment() async {
    final id = widget.wheelId;
    if (id == null) return;
    final ok = await showWheelSegmentDialog(
      context,
      wheelId: id,
      segments: _rawSegs,
      budget: _wheel?.budget ?? api.BudgetBlockModel.empty,
    );
    if (ok == true) await _load();
  }

  Future<void> _editSegment(int i) async {
    final id = widget.wheelId;
    if (id == null || i >= _rawSegs.length) return;
    final ok = await showWheelSegmentDialog(
      context,
      wheelId: id,
      existing: _rawSegs[i],
      segments: _rawSegs,
      budget: _wheel?.budget ?? api.BudgetBlockModel.empty,
    );
    if (ok == true) await _load();
  }

  Future<void> _deleteSegment(int i) async {
    final id = widget.wheelId;
    if (id == null || i >= _rawSegs.length) return;
    final seg = _rawSegs[i];
    final r = await showAdminConfirm(
      context,
      title: 'حذف بخش',
      message: 'بخش «${seg.title}» غیرفعال شود؟ (حذف فیزیکی انجام نمی‌شود)',
      confirmLabel: 'غیرفعال کن',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!r.confirmed) return;
    try {
      await WheelsAdminService().deactivateSegment(id, seg.id);
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _toggleSegment(int i, bool v) async {
    final id = widget.wheelId;
    if (id == null || i >= _rawSegs.length) return;
    setState(() {
      _partOn = [
        for (var k = 0; k < _partOn.length; k++) k == i ? v : _partOn[k],
      ];
    });
    try {
      await WheelsAdminService().updateSegment(id, _rawSegs[i].id, {
        'is_active': v,
      });
    } on CommerceApiException catch (e) {
      if (mounted) {
        CommerceErrorHandler.show(context, e);
        await _load();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _spinCtrl =
        AnimationController.unbounded(
            vsync: this,
            duration: const Duration(milliseconds: 4200),
          )
          ..addListener(() {
            setState(() => _angleDeg = _spinCtrl.value);
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              setState(() => _spinning = false);
            }
          });
    _load();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  static String _rewardBadge(String type) => switch (type) {
    'DISCOUNT' => 'کد تخفیف',
    'WALLET_CREDIT' => 'اعتبار کیف پول',
    'SUBSCRIPTION' => 'اشتراک',
    'ADDON' => 'افزودنی',
    'FREE_SPIN' => 'چرخش رایگان',
    'COURSE' => 'دوره',
    'PHYSICAL' => 'جایزه فیزیکی',
    _ => '—',
  };

  /// پیش‌نمایش گردونه — همان رنگ و آیکنی که مشتری می‌بیند
  List<_Seg> get _previewSegs {
    if (_rawSegs.isEmpty) {
      return [
        _Seg(
          title: 'بدون بخش',
          shortLabel: '—',
          icon: Icons.remove_circle_outline_rounded,
          color: segmentColorAt('', 0),
          typeBadge: '—',
          typeBg: const Color(0xFFF1F4F9),
          typeFg: _W.secondary,
          value: '—',
          weight: 100,
          max: '—',
          current: '—',
          daily: '—',
          on: false,
        ),
      ];
    }
    return [
      for (var i = 0; i < _rawSegs.length; i++)
        () {
          final s = _rawSegs[i];
          return _Seg(
            title: s.title,
            shortLabel: s.title.length > 10
                ? '${s.title.substring(0, 10)}…'
                : s.title,
            icon: segmentIconAt(s.icon, i),
            color: segmentColorAt(s.color, i),
            typeBadge: _rewardBadge(s.rewardType),
            typeBg: const Color(0xFFF1F4F9),
            typeFg: _W.secondary,
            value: s.rewardValue == null ? '—' : fa(s.rewardValue!),
            weight: s.weight,
            max: s.maxWins == null ? '∞' : fa(s.maxWins!),
            current: fa(s.currentWins),
            daily: s.dailyMaxWins == null ? '—' : fa(s.dailyMaxWins!),
            on: s.isActive,
          );
        }(),
    ];
  }

  /// 🎡 چرخش محلیِ نمایشی: فقط زاویهٔ انیمیشن با وزن‌ها — جایزه واقعی
  /// اهدا نمی‌شود (چرخش واقعی بک‌اند فقط برای مشتری با سهمیه است).
  void _spin() {
    if (_spinning) return;
    setState(() => _spinning = true);

    final segs = _previewSegs;
    // انتخاب برنده با وزن (احتمال)
    final totalWeight = segs.fold<int>(0, (s, e) => s + e.weight);
    var ticket = _rnd.nextInt(totalWeight);
    var winner = 0;
    for (var i = 0; i < segs.length; i++) {
      ticket -= segs[i].weight;
      if (ticket < 0) {
        winner = i;
        break;
      }
    }

    final step = 360 / segs.length;
    // مرکز سگمنت i روی گردونه (بدون چرخش) در درجه i*step + step/2 است
    // (ساعت‌گرد از بالا). برای اینکه زیر نشانگر بالا قرار بگیرد:
    final target = (360 - (winner * step + step / 2)) % 360;
    final current = _angleDeg % 360;
    double delta = target - current;
    if (delta <= 0) delta += 360;
    final finalAngle = _angleDeg + delta + 360 * 6;

    _spinCtrl.value = _angleDeg;
    _spinCtrl.animateTo(finalAngle, curve: Curves.easeOutCubic);

    ToastService().showInfoGlobal(
      'پیش‌نمایش چرخش — جایزه واقعی اهدا نشد: «${segs[winner].title}»',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ShadowContainer(
            showHeader: false,
            contentPadding: EdgeInsets.zero,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    onBack: () => context.go('/wheels/admin'),
                    title: _wheel?.title ?? '',
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(36),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (_error.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          _error,
                          style: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    _SummaryCard(wheel: _wheel, onRenamed: _load),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, c) {
                        final preview = _PreviewCard(
                          tab: _viewTab,
                          onTabChanged: (i) => setState(() => _viewTab = i),
                          angleDeg: _angleDeg,
                          spinning: _spinning,
                          onSpin: _spin,
                          segments: _previewSegs,
                        );
                        final table = _PartsTableCard(
                          parts: _partsLocal,
                          on: _partOn,
                          budget:
                              _wheel?.budget ?? const api.BudgetBlockModel(),
                          onChanged: (i, v) => _toggleSegment(i, v),
                          onAdd: _addSegment,
                          onEdit: _editSegment,
                          onDelete: _deleteSegment,
                        );
                        if (c.maxWidth < 1120) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              table,
                              const SizedBox(height: 14),
                              preview,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 40, child: preview),
                            const SizedBox(width: 14),
                            Expanded(flex: 60, child: table),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      final chart = _AnalyticsCard(stats: _stats);
                      final kpis = _KpiGrid(stats: _stats);
                      if (c.maxWidth < 1120) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [kpis, const SizedBox(height: 14), chart],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 40, child: kpis),
                          const SizedBox(width: 14),
                          Expanded(flex: 60, child: chart),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۱) هدر
// ============================================================

class _Header extends StatelessWidget {
  const _Header({required this.onBack, this.title = ''});

  final VoidCallback onBack;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.adjust_rounded, size: 32, color: _W.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'گردونه‌های شانس',
                    style: _t(12, const Color(0xFF7180A1)),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.keyboard_arrow_left_rounded,
                    size: 15,
                    color: Color(0xFF7180A1),
                  ),
                  const SizedBox(width: 6),
                  Text('مدیریت گردونه', style: _t(12, _W.secondary)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'مدیریت گردونه',
                style: _t(30, _W.navy, w: FontWeight.w800, h: 1.15),
              ),
              const SizedBox(height: 3),
              Text(
                title.isEmpty ? 'مدیریت گردونه' : title,
                style: _t(13, const Color(0xFF68799A)),
              ),
            ],
          ),
        ),
        _OutlineBtn(
          icon: Icons.arrow_forward_rounded,
          label: 'بازگشت به لیست گردونه‌ها',
          onTap: onBack,
        ),
      ],
    );
  }
}

class _OutlineBtn extends StatefulWidget {
  const _OutlineBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_OutlineBtn> createState() => _OutlineBtnState();
}

class _OutlineBtnState extends State<_OutlineBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? const Color(0xFFECF3FD) : const Color(0xFFF5F8FE),
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFFD5E2F2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 17, color: _W.navy),
                const SizedBox(width: 8),
                Text(widget.label, style: _t(13, _W.navy, w: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryBtn extends StatefulWidget {
  const _PrimaryBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.height = 42,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  State<_PrimaryBtn> createState() => _PrimaryBtnState();
}

class _PrimaryBtnState extends State<_PrimaryBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? const Color(0xFF0F5AD6) : _W.primary,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 17, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: _t(13, Colors.white, w: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۲) Summary Card
// ============================================================

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({this.wheel, this.onRenamed});

  final api.WheelModel? wheel;
  final Future<void> Function()? onRenamed;

  Future<void> _edit(BuildContext context) async {
    final w = wheel;
    if (w == null) return;
    final id = await showWheelEditDialog(context, w);
    if (id != null) await onRenamed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final w = wheel;
    final daysLeft = w?.endsAt == null
        ? null
        : w!.endsAt!.difference(DateTime.now()).inDays;
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _W.border),
        boxShadow: const [_W.cardShadow],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── معرفی گردونه
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [Color(0xFFFF5D8F), Color(0xFF8A5CF6)],
                    ),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              w?.title ?? '—',
                              overflow: TextOverflow.ellipsis,
                              style: _t(15.5, _W.navy, w: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _Pill(
                            label: (w?.isActive ?? false) ? 'فعال' : 'متوقف',
                            bg: (w?.isActive ?? false)
                                ? _W.successSoft
                                : const Color(0xFFF1F4F9),
                            fg: (w?.isActive ?? false)
                                ? _W.success
                                : _W.secondary,
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: w == null ? null : () => _edit(context),
                            borderRadius: BorderRadius.circular(5),
                            child: const Padding(
                              padding: EdgeInsets.all(3),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 15,
                                color: _W.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        (w?.description.isNotEmpty ?? false)
                            ? w!.description
                            : '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(11.5, _W.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _VSep(),
          // ── کمپین مرتبط
          Expanded(
            flex: 2,
            child: _SummarySlot(
              icon: Icons.link_rounded,
              iconColor: _W.purple,
              label: 'کمپین مرتبط',
              value: w?.campaign == null
                  ? 'بدون کمپین'
                  : 'کمپین #${w!.campaign}',
            ),
          ),
          const _VSep(),
          // ── بازه زمانی
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 16,
                      color: _W.primary,
                    ),
                    const SizedBox(width: 6),
                    Text('بازه زمانی', style: _t(11.5, _W.muted)),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${CommerceFormat.date(w?.startsAt)} تا '
                  '${CommerceFormat.date(w?.endsAt)}',
                  style: _t(12.5, _W.navy, w: FontWeight.w600),
                ),
                if (daysLeft != null && daysLeft >= 0) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: _W.success,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${fa(daysLeft)} روز باقی‌مانده',
                        style: _t(11.5, _W.success, w: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const _VSep(),
          // ── محدودیت‌ها
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune_rounded, size: 16, color: _W.success),
                    const SizedBox(width: 6),
                    Text('محدودیت‌ها', style: _t(11.5, _W.muted)),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'هر کاربر: ${w == null ? '—' : fa(w.maxSpinPerCustomer)} بار',
                  style: _t(12, _W.navy, w: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  'روزانه: ${w == null ? '—' : fa(w.maxSpinPerDay)} بار',
                  style: _t(12, _W.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySlot extends StatelessWidget {
  const _SummarySlot({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(label, style: _t(11.5, _W.muted)),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: _t(12.5, _W.navy, w: FontWeight.w600),
        ),
      ],
    );
  }
}

class _VSep extends StatelessWidget {
  const _VSep();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      color: _W.border,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: _t(11, fg, w: FontWeight.w700)),
    );
  }
}

// ============================================================
// ۳) کارت پیش‌نمایش گردونه
// ============================================================

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.tab,
    required this.onTabChanged,
    required this.angleDeg,
    required this.spinning,
    required this.onSpin,
    required this.segments,
  });

  final int tab;
  final ValueChanged<int> onTabChanged;
  final double angleDeg;
  final bool spinning;
  final VoidCallback onSpin;
  final List<_Seg> segments;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _W.border),
        boxShadow: const [_W.cardShadow],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'پیش‌نمایش گردونه',
                style: _t(17, _W.navy, w: FontWeight.w700),
              ),
              const Spacer(),
              _TabPill(
                icon: Icons.phone_iphone_rounded,
                label: 'اپلیکیشن',
                selected: tab == 0,
                onTap: () => onTabChanged(0),
              ),
              const SizedBox(width: 8),
              _TabPill(
                icon: Icons.desktop_windows_outlined,
                label: 'وب',
                selected: tab == 1,
                onTap: () => onTabChanged(1),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final size = math.min(430.0, c.maxWidth - 60);
              return Center(
                child: SizedBox(
                  width: size + 60,
                  height: size + 60,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const PositionedDirectional(
                        top: 6,
                        start: 10,
                        child: _ConfettiPiece(
                          color: Color(0xFFFF5D8F),
                          rotate: .5,
                        ),
                      ),
                      const PositionedDirectional(
                        top: 30,
                        end: 4,
                        child: _ConfettiPiece(
                          color: Color(0xFFF7C948),
                          rotate: -.8,
                        ),
                      ),
                      const PositionedDirectional(
                        bottom: 40,
                        start: 0,
                        child: _ConfettiPiece(
                          color: Color(0xFF2F7DF6),
                          rotate: 1.2,
                        ),
                      ),
                      const PositionedDirectional(
                        bottom: 14,
                        end: 16,
                        child: _ConfettiPiece(
                          color: Color(0xFF12B76A),
                          rotate: -.4,
                        ),
                      ),
                      const PositionedDirectional(
                        top: 70,
                        start: 0,
                        child: _ConfettiDot(color: Color(0xFF8A5CF6)),
                      ),
                      const PositionedDirectional(
                        bottom: 90,
                        end: 0,
                        child: _ConfettiDot(color: Color(0xFFF78F3D)),
                      ),
                      // نشانگر (Pin) بالای گردونه
                      PositionedDirectional(
                        top: 4,
                        child: Column(
                          children: [
                            CustomPaint(
                              size: const Size(26, 34),
                              painter: const _PinPainter(),
                            ),
                          ],
                        ),
                      ),
                      // خود گردونه
                      Transform.rotate(
                        angle: angleDeg * math.pi / 180,
                        child: CustomPaint(
                          size: Size.square(size),
                          painter: _WheelPainter(segments: segments),
                        ),
                      ),
                      // دکمه center چرخش (ثابت، نمی‌چرخد)
                      Center(
                        child: GestureDetector(
                          onTap: spinning ? null : onSpin,
                          child: Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                colors: [Color(0xFFFF6B8A), Color(0xFFEF3D52)],
                              ),
                              border: Border.all(color: Colors.white, width: 5),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x40EF3D52),
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                Text(
                                  'چرخش',
                                  style: _t(
                                    13,
                                    Colors.white,
                                    w: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _PrimaryBtn(
                icon: Icons.play_arrow_rounded,
                label: 'تست چرخش (پیش‌نمایش)',
                height: 40,
                onTap: onSpin,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF2FE) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: selected ? const Color(0xFFBDD6FA) : _W.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: selected ? _W.primary : _W.muted),
            const SizedBox(width: 6),
            Text(
              label,
              style: _t(
                11.5,
                selected ? _W.primary : _W.secondary,
                w: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiPiece extends StatelessWidget {
  const _ConfettiPiece({required this.color, this.rotate = 0});

  final Color color;
  final double rotate;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotate,
      child: Container(
        width: 9,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _ConfettiDot extends StatelessWidget {
  const _ConfettiDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(2, 8)
      ..quadraticBezierTo(2, 0, size.width / 2, 0)
      ..quadraticBezierTo(size.width - 2, 0, size.width - 2, 8)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFF5D8F), Color(0xFFEF3D52)],
        ).createShader(path.getBounds()),
    );
    canvas.drawCircle(
      Offset(size.width / 2, 11),
      4.2,
      Paint()..color = Colors.white.withValues(alpha: .92),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.segments});

  final List<_Seg> segments;

  static const double _kStartOffset = -math.pi / 2 - (2 * math.pi / 16);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final step = 2 * math.pi / segments.length;

    // لبه طلایی/کرم
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFF8EED2), _W.rim],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // نقاط تزئینی روی لبه
    for (var i = 0; i < 24; i++) {
      final a = i * 2 * math.pi / 24;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r - 8),
        2.6,
        Paint()..color = const Color(0xFFE2C889),
      );
    }

    final bodyR = r - 16;
    for (var i = 0; i < segments.length; i++) {
      final start = _kStartOffset + i * step;
      final rect = Rect.fromCircle(center: c, radius: bodyR);
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..arcTo(rect, start, step, false)
        ..close();
      canvas.drawPath(path, Paint()..color = segments[i].color);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // آیکون + برچسب در امتداد شعاع
      final mid = start + step / 2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(mid + math.pi / 2);
      // برچسب (متن فارسی با TextPainter — RTL)
      final label = TextPainter(
        text: TextSpan(
          text: segments[i].shortLabel,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            shadows: const [Shadow(color: Color(0x55000000), blurRadius: 2)],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      label.paint(
        canvas,
        Offset(-label.width / 2, -bodyR * .78 - label.height),
      );
      // آیکون
      final iconTp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(segments[i].icon.codePoint),
          style: TextStyle(
            fontFamily: segments[i].icon.fontFamily,
            package: segments[i].icon.fontPackage,
            fontSize: 21,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      iconTp.paint(
        canvas,
        Offset(-iconTp.width / 2, -bodyR * .58 - iconTp.height / 2),
      );
      canvas.restore();
    }

    // مرکز سفید زیر دکمه
    canvas.drawCircle(c, 46, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => false;
}

// ============================================================
// ۴) جدول بخش‌های گردونه
// ============================================================

class _PartsTableCard extends StatelessWidget {
  const _PartsTableCard({
    required this.parts,
    required this.on,
    required this.onChanged,
    this.budget = const api.BudgetBlockModel(),
    this.onAdd,
    this.onEdit,
    this.onDelete,
  });

  final api.BudgetBlockModel budget;

  final List<_PartRow> parts;
  final VoidCallback? onAdd;
  final void Function(int i)? onEdit;
  final void Function(int i)? onDelete;

  final List<bool> on;
  final void Function(int, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _W.border),
        boxShadow: const [_W.cardShadow],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'لیست بخش‌های گردونه',
                style: _t(17, _W.navy, w: FontWeight.w700),
              ),
              const Spacer(),
              _PrimaryBtn(
                icon: Icons.add_rounded,
                label: 'افزودن بخش',
                height: 38,
                onTap: onAdd ?? () {},
              ),
            ],
          ),
          const SizedBox(height: 14),
          CampaignBudgetCard(budget: budget, title: 'بلوک بودجهٔ جوایز ریالی'),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const minW = 1180.0;
              final width =
                  constraints.maxWidth < minW ? minW : constraints.maxWidth;
              const rowH = 52.0;
              final bodyH = parts.isEmpty
                  ? 0.0
                  : (parts.length * rowH).clamp(rowH, 420.0);
              const headers = <String>[
                '#',
                'عنوان بخش',
                'نوع جایزه',
                'مقدار / توضیحات',
                'مبلغ قفل‌شده',
                'وزن (احتمال)',
                'حداکثر برنده',
                'برندگان فعلی',
                'برنده روزانه',
                'وضعیت',
                'ترتیب',
                'عملیات',
              ];
              Widget cell(Widget child) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: child,
                      ),
                    ),
                  );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Container(
                        height: 42,
                        alignment: Alignment.center,
                        color: _W.tableHeader,
                        child: Row(
                          children: [
                            for (final h in headers)
                              cell(
                                Text(
                                  h,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(
                                    12,
                                    const Color(0xFF51617F),
                                    w: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: bodyH,
                        child: ListView.builder(
                          itemExtent: rowH,
                          itemCount: parts.length,
                          addAutomaticKeepAlives: false,
                          addRepaintBoundaries: true,
                          itemBuilder: (context, i) {
                            final part = parts[i];
                            Widget label(
                              String text, {
                              Color? color,
                              FontWeight fontWeight = FontWeight.w500,
                            }) =>
                                Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(
                                    12.5,
                                    color ?? _W.navy,
                                    w: fontWeight,
                                  ),
                                );
                            return DecoratedBox(
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: Color(0xFFEFF3F9),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  cell(label(fa(i + 1), color: _W.secondary)),
                                  cell(
                                    label(part.title, fontWeight: FontWeight.w600),
                                  ),
                                  cell(
                                    _Pill(
                                      label: part.typeBadge,
                                      bg: part.typeBg,
                                      fg: part.typeFg,
                                    ),
                                  ),
                                  cell(label(part.value)),
                                  cell(
                                    label(
                                      part.blocked,
                                      color: part.blocked == '—'
                                          ? _W.muted
                                          : _W.navy,
                                    ),
                                  ),
                                  cell(label(fa(part.weight))),
                                  cell(label(part.max)),
                                  cell(label(part.current)),
                                  cell(label(part.daily)),
                                  cell(
                                    _Switch(
                                      value: on[i],
                                      onChanged: (v) => onChanged(i, v),
                                    ),
                                  ),
                                  cell(
                                    Container(
                                      height: 22,
                                      width: 26,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDF3FC),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        fa(part.order),
                                        style: _t(
                                          11,
                                          const Color(0xFF253D7A),
                                          w: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  cell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _RowIcon(
                                          icon: Icons.edit_outlined,
                                          color: _W.primary,
                                          onTap: () => onEdit?.call(i),
                                        ),
                                        const SizedBox(width: 4),
                                        _RowIcon(
                                          icon: Icons.delete_outline_rounded,
                                          color: _W.danger,
                                          onTap: () => onDelete?.call(i),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 38,
        height: 22,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? _W.success : const Color(0xFFB9C2D0),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: value ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          width: 16,
          height: 16,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _W.border),
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}

// ============================================================
// ۵) کارت آمار و نمودارها
// ============================================================

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({this.stats});

  final api.WheelStatsModel? stats;

  @override
  Widget build(BuildContext context) {
    final daily = stats?.daily ?? const [];
    final days = [
      for (final p in daily)
        () {
          final s = CommerceFormat.date(DateTime.tryParse(p.date));
          return s.length > 5 ? s.substring(s.length - 5) : s;
        }(),
    ];
    final data = [
      for (final p in daily) [p.spins, p.wins],
    ];
    final rangeText = daily.isEmpty
        ? '۱۴ روز اخیر'
        : '${CommerceFormat.date(DateTime.tryParse(daily.first.date))} تا '
              '${CommerceFormat.date(DateTime.tryParse(daily.last.date))}';

    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _W.border),
        boxShadow: const [_W.cardShadow],
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'آمار و نمودارها',
                style: _t(17, _W.navy, w: FontWeight.w700),
              ),
              const Spacer(),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.inputBackground,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _W.border),
                ),
                child: Row(
                  children: [
                    Text(
                      'روزانه',
                      style: _t(12.5, _W.navy, w: FontWeight.w600),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 17,
                      color: _W.secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.inputBackground,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _W.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 15,
                      color: _W.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(rangeText, style: _t(12, _W.secondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              _Legend(color: _W.primary, label: 'چرخش‌ها'),
              SizedBox(width: 18),
              _Legend(color: _W.success, label: 'برندگان'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 240,
            child: daily.isEmpty
                ? Center(
                    child: Text(
                      'داده‌ای در ۱۴ روز اخیر ثبت نشده است',
                      style: _t(12.5, _W.muted),
                    ),
                  )
                : _BarChart(days: days, data: data),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: _t(12, _W.secondary)),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.days, required this.data});

  final List<String> days;
  final List<List<int>> data;

  @override
  Widget build(BuildContext context) {
    final peak = data.expand((e) => e).fold<int>(0, (m, v) => v > m ? v : m);
    final max = math.max(10, (peak / 4).ceil() * 4);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // محور Y
        SizedBox(
          width: 34,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final v in [max, max * 3 ~/ 4, max ~/ 2, max ~/ 4, 0])
                Text(fa(v), style: _t(10, _W.muted)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: CustomPaint(
            painter: _ChartGridPainter(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < data.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 200,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _bar(data[i][0], _W.primary, max),
                              const SizedBox(width: 3),
                              _bar(data[i][1], _W.success, max),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(days[i], style: _t(9.5, _W.muted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bar(int v, Color color, int max) {
    return Tooltip(
      message: fa(v),
      child: Container(
        width: 9,
        height: (v / max) * 200,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
      ),
    );
  }
}

class _ChartGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFEFF3F9)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = i * size.height / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// ۶) چهار KPI
// ============================================================

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({this.stats});

  final api.WheelStatsModel? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final cards = [
      _KpiData(
        icon: Icons.card_giftcard_rounded,
        tint: _W.successSoft,
        accent: _W.success,
        label: 'کل برندگان',
        value: s == null ? '—' : NumberHelper.toPersianWithComma(s.winners),
      ),
      _KpiData(
        icon: Icons.adjust_rounded,
        tint: _W.dangerSoft,
        accent: _W.danger,
        label: 'کل چرخش‌ها',
        value: s == null ? '—' : NumberHelper.toPersianWithComma(s.totalSpins),
      ),
      _KpiData(
        icon: Icons.savings_outlined,
        tint: _W.orangeSoft,
        accent: _W.orange,
        label: 'هزینه جوایز',
        value: s == null ? '—' : CommerceFormat.money(s.prizeCost),
      ),
      _KpiData(
        icon: Icons.sentiment_dissatisfied_outlined,
        tint: const Color(0xFFEDF1F8),
        accent: const Color(0xFF667085),
        label: 'بدون جایزه',
        value: s == null ? '—' : NumberHelper.toPersianWithComma(s.noPrize),
      ),
    ];

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _KpiCard(data: cards[0])),
            const SizedBox(width: 14),
            Expanded(child: _KpiCard(data: cards[1])),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _KpiCard(data: cards[2])),
            const SizedBox(width: 14),
            Expanded(child: _KpiCard(data: cards[3])),
          ],
        ),
      ],
    );
  }
}

class _KpiData {
  const _KpiData({
    required this.icon,
    required this.tint,
    required this.accent,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color tint;
  final Color accent;
  final String label;
  final String value;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});

  final _KpiData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _W.border),
        boxShadow: const [_W.cardShadow],
      ),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: data.tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(data.icon, size: 22, color: data.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.label, style: _t(11.5, _W.muted)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        data.value,
                        overflow: TextOverflow.ellipsis,
                        style: _t(16.5, _W.navy, w: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
