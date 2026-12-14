// زبان بصری داشبورد تابان — پیشخوان عملیاتی مرکز مشاوره
// الگوی ترکیب از داشبورد جانا (hero → KPI → دسترسی سریع → نمودار)
// و حس اپ میز پذیرش؛ پالت مستقل (سبز جنگلی + کهربایی) بدون بنفش/کرم کلیشه‌ای.

import 'dart:math' as math;

import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

abstract final class TabanDash {
  static const ink = Color(0xFF0E2A2A);
  static const muted = Color(0xFF5A7370);
  static const mist = Color(0xFFF2F7F5);
  static const line = Color(0xFFD5E4DF);
  static const card = Color(0xFFFFFFFF);

  static const forest = Color(0xFF0D6B56);
  static const forestDeep = Color(0xFF084A3C);
  static const teal = Color(0xFF1A8A9A);
  static const amber = Color(0xFFC47A2C);
  static const coral = Color(0xFFC24B4B);
  static const indigo = Color(0xFF3D5A80);
  static const plum = Color(0xFF6B5B95);

  static const radiusXl = 28.0;
  static const radiusLg = 22.0;
  static const radiusMd = 16.0;
  static const radiusSm = 12.0;

  static const anim = Duration(milliseconds: 280);
  static const animFast = Duration(milliseconds: 180);

  static List<BoxShadow> softLift([Color? accent]) => [
        BoxShadow(
          color: (accent ?? forest).withValues(alpha: 0.12),
          blurRadius: 22,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> floatLift([Color? accent]) => [
        BoxShadow(
          color: (accent ?? forest).withValues(alpha: 0.18),
          blurRadius: 28,
          offset: const Offset(0, 12),
          spreadRadius: -8,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static LinearGradient pageWash() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFFF6FBFA),
          Color(0xFFEDF5F2),
          Color(0xFFF8F4EC),
        ],
        stops: [0, 0.52, 1],
      );

  static LinearGradient heroWash() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFF0D6B56),
          Color(0xFF127A6C),
          Color(0xFF1A8A9A),
        ],
      );

  static Color wash(Color accent, [double alpha = 0.14]) =>
      Color.alphaBlend(accent.withValues(alpha: alpha), card);

  static String greetingForNow() {
    final h = DateTime.now().hour;
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'روز بخیر';
    return 'عصر بخیر';
  }

  static String personaLabel(String code) => switch (code) {
        'receptionist' => 'پذیرش',
        'counselor' => 'مشاور',
        _ => 'مدیریت مرکز',
      };
}

// ─── Reveal ───────────────────────────────────────────────────────────────

class TabanReveal extends StatefulWidget {
  const TabanReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<TabanReveal> createState() => _TabanRevealState();
}

class _TabanRevealState extends State<TabanReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ─── Panel ────────────────────────────────────────────────────────────────

class TabanPanel extends StatelessWidget {
  const TabanPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.accent,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final a = accent ?? TabanDash.forest;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: TabanDash.card,
        borderRadius: BorderRadius.circular(TabanDash.radiusLg),
        border: Border.all(color: TabanDash.line.withValues(alpha: 0.9)),
        boxShadow: TabanDash.softLift(a),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            TabanDash.wash(a, 0.08),
            TabanDash.card,
            Color.alphaBlend(a.withValues(alpha: 0.02), TabanDash.card),
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TabanDash.radiusLg),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 28,
              right: 28,
              child: Container(
                height: 2.5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(
                    colors: [
                      a.withValues(alpha: 0),
                      a.withValues(alpha: 0.85),
                      a.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class TabanSectionHeader extends StatelessWidget {
  const TabanSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accent,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final a = accent ?? TabanDash.forest;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [a, Color.lerp(a, TabanDash.forestDeep, 0.3)!],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: a.withValues(alpha: 0.32),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(16.5, FontWeight.w900, TabanDash.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12, FontWeight.w500, TabanDash.muted),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

// ─── Metric card ──────────────────────────────────────────────────────────

class TabanMetricCard extends StatefulWidget {
  const TabanMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
    this.compact = false,
    this.deltaPct,
    this.sparkline = const [],
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final bool compact;
  /// Percent change vs yesterday (Hatef-style ↑/↓ chip). Null hides chip.
  final double? deltaPct;
  /// Mini 7/30-day series rendered under the value (Bahar Neko KPI feel).
  final List<int> sparkline;

  @override
  State<TabanMetricCard> createState() => _TabanMetricCardState();
}

class _TabanMetricCardState extends State<TabanMetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final pad = widget.compact ? 12.0 : 14.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.02 : 1,
        duration: TabanDash.animFast,
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(TabanDash.radiusMd),
            child: AnimatedContainer(
              duration: TabanDash.animFast,
              padding: EdgeInsets.all(pad),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TabanDash.radiusMd),
                border: Border.all(
                  color: widget.accent
                      .withValues(alpha: _hovered ? 0.5 : 0.22),
                  width: _hovered ? 1.4 : 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    TabanDash.wash(widget.accent, 0.28),
                    TabanDash.wash(widget.accent, 0.06),
                    TabanDash.card,
                  ],
                ),
                boxShadow: _hovered
                    ? TabanDash.floatLift(widget.accent)
                    : [
                        BoxShadow(
                          color: widget.accent.withValues(alpha: 0.1),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
              ),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  PositionedDirectional(
                    end: -6,
                    top: -4,
                    child: Icon(
                      widget.icon,
                      size: widget.compact ? 42 : 52,
                      color: widget.accent.withValues(alpha: 0.1),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: widget.compact ? 36 : 42,
                        height: widget.compact ? 36 : 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              widget.accent,
                              Color.lerp(
                                widget.accent,
                                TabanDash.forestDeep,
                                0.25,
                              )!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: widget.accent.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.icon,
                          size: widget.compact ? 17 : 19,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: widget.compact ? 10 : 14),
                      Text(
                        widget.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          widget.compact ? 20 : 24,
                          FontWeight.w900,
                          TabanDash.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          widget.compact ? 11.5 : 12.5,
                          FontWeight.w600,
                          TabanDash.muted,
                        ),
                      ),
                      if (widget.deltaPct != null) ...[
                        const SizedBox(height: 8),
                        _DeltaChip(pct: widget.deltaPct!),
                      ],
                      if (widget.sparkline.length >= 2) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: widget.compact ? 22 : 28,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _SparklinePainter(
                              values: widget.sparkline,
                              color: widget.accent,
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.color});

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;
    final minV = values.reduce(math.min).toDouble();
    final maxV = values.reduce(math.max).toDouble();
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);
    final dx = size.width / (values.length - 1);
    final path = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * dx;
      final y = size.height - ((values[i] - minV) / span) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(size.width, size.height);
    fill.close();
    canvas.drawPath(
      fill,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.pct});

  final double pct;

  @override
  Widget build(BuildContext context) {
    final up = pct >= 0;
    final color = up ? TabanDash.forest : TabanDash.coral;
    final abs = pct.abs();
    final label = abs == abs.roundToDouble()
        ? abs.round().toString()
        : abs.toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: TabanDash.wash(color, 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '$label٪',
            style: AdminText.ts(11, FontWeight.w800, color),
          ),
        ],
      ),
    );
  }
}

// ─── Hero ─────────────────────────────────────────────────────────────────

class TabanDeskHero extends StatelessWidget {
  const TabanDeskHero({
    super.key,
    required this.userName,
    required this.centerName,
    required this.personaLabel,
    required this.remainingTasks,
    required this.onRefresh,
    this.compact = false,
    this.asOf = '',
  });

  final String userName;
  final String centerName;
  final String personaLabel;
  final int remainingTasks;
  final VoidCallback onRefresh;
  final bool compact;
  final String asOf;

  @override
  Widget build(BuildContext context) {
    // Slim operational header — Bahar Neko density, Taban forest identity.
    // No giant empty aurora blob; greeting + attention + refresh only.
    final greeting = TabanDash.greetingForNow();
    final name = userName.isEmpty ? 'همکار گرامی' : userName;
    final center = centerName.isEmpty ? 'تابان' : centerName;
    final padH = compact ? 14.0 : 18.0;
    final padV = compact ? 12.0 : 14.0;

    return Container(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          compact ? TabanDash.radiusMd : TabanDash.radiusLg,
        ),
        gradient: TabanDash.heroWash(),
        boxShadow: TabanDash.softLift(TabanDash.forestDeep),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 40 : 44,
            height: compact ? 40 : 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
            child: Icon(
              Icons.dashboard_customize_rounded,
              color: Colors.white,
              size: compact ? 20 : 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting، $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    compact ? 15 : 17,
                    FontWeight.w900,
                    Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'پیشخوان $center · $personaLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    12,
                    FontWeight.w600,
                    Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          if (remainingTasks > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: Text(
                '$remainingTasks نیازمند توجه',
                style: AdminText.ts(11.5, FontWeight.w800, Colors.white),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (!compact && asOf.isNotEmpty) ...[
            Text(
              asOf.length > 16 ? asOf.substring(0, 16) : asOf,
              style: AdminText.ts(
                11,
                FontWeight.w600,
                Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(width: 6),
          ],
          IconButton(
            tooltip: 'بازنشانی',
            onPressed: onRefresh,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}

// ─── Quick access ─────────────────────────────────────────────────────────

class TabanQuickTile {
  const TabanQuickTile({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
}

class TabanQuickAccess extends StatelessWidget {
  const TabanQuickAccess({
    super.key,
    required this.tiles,
    this.compact = false,
  });

  final List<TabanQuickTile> tiles;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSectionHeader(
          icon: Icons.bolt_rounded,
          title: 'دسترسی سریع',
          subtitle: 'میان‌برهای روزمرهٔ مرکز',
          accent: TabanDash.amber,
        ),
        if (compact)
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tiles.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) => SizedBox(
                width: 108,
                child: _QuickCard(tile: tiles[i], compact: true),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 900
                  ? 5
                  : c.maxWidth >= 640
                      ? 4
                      : 3;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tiles.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                ),
                itemBuilder: (context, i) => _QuickCard(tile: tiles[i]),
              );
            },
          ),
      ],
    );
  }
}

class _QuickCard extends StatefulWidget {
  const _QuickCard({required this.tile, this.compact = false});

  final TabanQuickTile tile;
  final bool compact;

  @override
  State<_QuickCard> createState() => _QuickCardState();
}

class _QuickCardState extends State<_QuickCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tile;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: t.onTap,
          borderRadius: BorderRadius.circular(TabanDash.radiusMd),
          child: AnimatedContainer(
            duration: TabanDash.animFast,
            padding: EdgeInsets.all(widget.compact ? 12 : 14),
            decoration: BoxDecoration(
              color: TabanDash.card,
              borderRadius: BorderRadius.circular(TabanDash.radiusMd),
              border: Border.all(
                color: t.accent.withValues(alpha: _hovered ? 0.45 : 0.18),
              ),
              boxShadow: _hovered
                  ? TabanDash.floatLift(t.accent)
                  : TabanDash.softLift(t.accent),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TabanDash.wash(t.accent, 0.22),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(t.icon, size: 18, color: t.accent),
                ),
                const Spacer(),
                Text(
                  t.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12.5, FontWeight.w800, TabanDash.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Pulse / ops strip ────────────────────────────────────────────────────

class TabanPulseChip {
  const TabanPulseChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
}

class TabanPulseStrip extends StatelessWidget {
  const TabanPulseStrip({
    super.key,
    required this.chips,
    this.title = 'نبض امروز',
    this.subtitle = 'مواردی که از API داشبورد میز می‌آیند و قبلاً کمتر دیده می‌شدند',
  });

  final List<TabanPulseChip> chips;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    if (chips.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSectionHeader(
          icon: Icons.monitor_heart_outlined,
          title: title,
          subtitle: subtitle,
          accent: TabanDash.coral,
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in chips)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: c.onTap,
                  borderRadius: BorderRadius.circular(TabanDash.radiusSm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: TabanDash.wash(c.accent, 0.16),
                      borderRadius: BorderRadius.circular(TabanDash.radiusSm),
                      border: Border.all(
                        color: c.accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(c.icon, size: 18, color: c.accent),
                        const SizedBox(width: 8),
                        Text(
                          c.label,
                          style: AdminText.ts(
                            12,
                            FontWeight.w600,
                            c.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          c.value,
                          style: AdminText.ts(
                            14,
                            FontWeight.w900,
                            c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ─── Alert tiles ──────────────────────────────────────────────────────────

class TabanAlertTile {
  const TabanAlertTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
}

class TabanAlertsGrid extends StatelessWidget {
  const TabanAlertsGrid({
    super.key,
    required this.items,
    this.compact = false,
  });

  final List<TabanAlertTile> items;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSectionHeader(
          icon: Icons.notifications_active_outlined,
          title: 'هشدارهای عملیاتی',
          subtitle: 'کارهایی که باید امروز بسته شوند',
          accent: TabanDash.coral,
        ),
        if (compact)
          Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _AlertRow(item: items[i]),
              ],
            ],
          )
        else
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 900
                  ? math.min(items.length, 4)
                  : c.maxWidth >= 640
                      ? 2
                      : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: cols == 1 ? 3.6 : 2.2,
                ),
                itemBuilder: (context, i) => _AlertRow(item: items[i]),
              );
            },
          ),
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.item});

  final TabanAlertTile item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(TabanDash.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TabanDash.card,
            borderRadius: BorderRadius.circular(TabanDash.radiusMd),
            border: Border.all(color: item.accent.withValues(alpha: 0.22)),
            boxShadow: TabanDash.softLift(item.accent),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: TabanDash.wash(item.accent, 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(13, FontWeight.w700, TabanDash.ink),
                ),
              ),
              Text(
                item.value,
                style: AdminText.ts(22, FontWeight.w900, item.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Action inbox (Hatef cartable pattern) ────────────────────────────────

class TabanActionInboxCard extends StatelessWidget {
  const TabanActionInboxCard({
    super.key,
    required this.inbox,
    required this.onOpen,
    this.height = 340,
    this.compact = false,
  });

  final DeskActionInbox inbox;
  final void Function(String path) onOpen;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TabanPanel(
      height: compact ? null : height,
      accent: TabanDash.amber,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DeskStrings.actionInboxTitle,
                  style: AdminText.ts(15, FontWeight.w900, TabanDash.ink),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: TabanDash.wash(TabanDash.forest, 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${inbox.total} مورد',
                  style: AdminText.ts(12, FontWeight.w800, TabanDash.forest),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!compact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F8F7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      'اقدام مورد نیاز',
                      style:
                          AdminText.ts(12, FontWeight.w700, TabanDash.muted),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'مسئول',
                      style:
                          AdminText.ts(12, FontWeight.w700, TabanDash.muted),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      'تعداد',
                      textAlign: TextAlign.center,
                      style:
                          AdminText.ts(12, FontWeight.w700, TabanDash.muted),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      'اولویت',
                      textAlign: TextAlign.center,
                      style:
                          AdminText.ts(12, FontWeight.w700, TabanDash.muted),
                    ),
                  ),
                ],
              ),
            ),
          if (compact) ...[
            for (final r in inbox.rows)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _ActionInboxMobileRow(
                  row: r,
                  onTap: () => onOpen(r.path),
                ),
              ),
            if (inbox.rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'اقدام معلقی نیست — عالی!',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                ),
              ),
          ] else
            Expanded(
              child: inbox.rows.isEmpty
                  ? Center(
                      child: Text(
                        'اقدام معلقی نیست — عالی!',
                        style:
                            AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: inbox.rows.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: TabanDash.line),
                      itemBuilder: (_, i) {
                        final r = inbox.rows[i];
                        final high = r.priority == 'بالا';
                        return InkWell(
                          onTap: () => onOpen(r.path),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    r.action,
                                    style: AdminText.ts(
                                      13.5,
                                      FontWeight.w800,
                                      TabanDash.ink,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    r.responsible,
                                    style: AdminText.ts(
                                      13,
                                      FontWeight.w600,
                                      TabanDash.muted,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 44,
                                  child: Text(
                                    '${r.count}',
                                    textAlign: TextAlign.center,
                                    style: AdminText.ts(
                                      15,
                                      FontWeight.w900,
                                      TabanDash.ink,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 64,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: TabanDash.wash(
                                          high
                                              ? TabanDash.amber
                                              : TabanDash.teal,
                                          0.2,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        r.priority,
                                        style: AdminText.ts(
                                          11.5,
                                          FontWeight.w800,
                                          high
                                              ? TabanDash.amber
                                              : TabanDash.teal,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_left_rounded,
                                  size: 16,
                                  color: TabanDash.muted,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => onOpen(inbox.linkPath),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
              label: Text(
                inbox.linkLabel.isEmpty
                    ? 'مشاهده میز پذیرش'
                    : inbox.linkLabel,
                style: AdminText.ts(13, FontWeight.w800, TabanDash.forest),
              ),
              style: TextButton.styleFrom(foregroundColor: TabanDash.forest),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionInboxMobileRow extends StatelessWidget {
  const _ActionInboxMobileRow({required this.row, required this.onTap});

  final DeskActionInboxRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final high = row.priority == 'بالا';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TabanDash.wash(
              high ? TabanDash.amber : TabanDash.teal,
              0.1,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (high ? TabanDash.amber : TabanDash.teal)
                  .withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.action,
                      style: AdminText.ts(13.5, FontWeight.w800, TabanDash.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${row.responsible} · ${row.priority}',
                      style:
                          AdminText.ts(11.5, FontWeight.w600, TabanDash.muted),
                    ),
                  ],
                ),
              ),
              Text(
                '${row.count}',
                style: AdminText.ts(
                  20,
                  FontWeight.w900,
                  high ? TabanDash.amber : TabanDash.forest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Distribution bars (Hatef stage pattern) ──────────────────────────────

class TabanDistributionCard extends StatelessWidget {
  const TabanDistributionCard({
    super.key,
    required this.title,
    required this.data,
    this.accent = TabanDash.teal,
    this.height = 340,
    this.colors,
    this.compact = false,
  });

  final String title;
  final DeskDistribution data;
  final Color accent;
  final double height;
  final List<Color>? colors;
  final bool compact;

  static const _defaults = [
    Color(0xFF7DD3C0),
    Color(0xFF1A8A9A),
    Color(0xFF0D6B56),
    Color(0xFFC47A2C),
    Color(0xFFC24B4B),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = colors ?? _defaults;
    final maxV = data.bars.fold<int>(1, (m, b) => b.value > m ? b.value : m);
    final body = data.bars.isEmpty
        ? Center(
            child: Text(
              'داده‌ای نیست',
              style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
            ),
          )
        : Column(
            children: [
              for (var i = 0; i < data.bars.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: compact ? 96 : 118,
                          child: Text(
                            data.bars[i].label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(
                              12.5,
                              FontWeight.w700,
                              TabanDash.ink,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: data.bars[i].value / maxV,
                              minHeight: compact ? 10 : 12,
                              backgroundColor: const Color(0xFFEEF4F2),
                              color: palette[i % palette.length],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${data.bars[i].value}',
                            textAlign: TextAlign.end,
                            style: AdminText.ts(
                              13.5,
                              FontWeight.w900,
                              TabanDash.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );

    return TabanPanel(
      height: compact ? null : height,
      accent: accent,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AdminText.ts(15, FontWeight.w900, TabanDash.ink),
                ),
              ),
              Text(
                '${data.total}',
                style: AdminText.ts(14, FontWeight.w900, accent),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (compact)
            SizedBox(height: 160, child: body)
          else
            Expanded(child: body),
        ],
      ),
    );
  }
}

// ─── Insights strip ───────────────────────────────────────────────────────

class TabanInsightsStrip extends StatelessWidget {
  const TabanInsightsStrip({super.key, required this.insights});

  final List<DeskInsight> insights;

  @override
  Widget build(BuildContext context) {
    if (insights.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanSectionHeader(
          icon: Icons.auto_awesome_rounded,
          title: DeskStrings.insightsTitle,
          subtitle: 'شاخص‌های ترکیبی از دادهٔ واقعی مرکز',
          accent: TabanDash.indigo,
        ),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 900;
            final cards = [
              for (var i = 0; i < insights.length; i++)
                _InsightTile(
                  insight: insights[i],
                  accent: [
                    TabanDash.teal,
                    TabanDash.coral,
                    TabanDash.forest,
                    TabanDash.amber,
                  ][i % 4],
                ),
            ];
            if (wide) {
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: cards[i]),
                  ],
                ],
              );
            }
            return SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cards.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => SizedBox(width: 168, child: cards[i]),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.insight, required this.accent});

  final DeskInsight insight;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TabanDash.radiusMd),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            TabanDash.wash(accent, 0.22),
            TabanDash.card,
          ],
        ),
        boxShadow: TabanDash.softLift(accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            insight.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(12, FontWeight.w600, TabanDash.muted),
          ),
          const SizedBox(height: 6),
          Text(
            insight.value,
            style: AdminText.ts(22, FontWeight.w900, accent),
          ),
          const SizedBox(height: 4),
          Text(
            insight.hint,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(11, FontWeight.w500, TabanDash.muted),
          ),
        ],
      ),
    );
  }
}

// ─── Today schedule ───────────────────────────────────────────────────────

class TabanTodayScheduleCard extends StatelessWidget {
  const TabanTodayScheduleCard({
    super.key,
    required this.items,
    required this.onOpenReception,
    this.height = 320,
    this.compact = false,
  });

  final List<DeskScheduleItem> items;
  final VoidCallback onOpenReception;
  final double height;
  final bool compact;

  String _hm(String iso) {
    if (iso.length >= 16) return iso.substring(11, 16);
    return iso;
  }

  @override
  Widget build(BuildContext context) {
    return TabanPanel(
      height: compact ? null : height,
      accent: TabanDash.indigo,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DeskStrings.todayScheduleTitle,
                  style: AdminText.ts(15, FontWeight.w900, TabanDash.ink),
                ),
              ),
              TextButton(
                onPressed: onOpenReception,
                child: Text(
                  'میز پذیرش',
                  style: AdminText.ts(12.5, FontWeight.w700, TabanDash.forest),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'نوبتی برای امروز ثبت نشده',
                textAlign: TextAlign.center,
                style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
              ),
            )
          else if (compact)
            for (final s in items.take(5))
              _ScheduleRow(item: s, time: _hm(s.startAt))
          else
            Expanded(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) =>
                    _ScheduleRow(item: items[i], time: _hm(items[i].startAt)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({required this.item, required this.time});

  final DeskScheduleItem item;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: TabanDash.wash(TabanDash.indigo, 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TabanDash.indigo.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: TabanDash.indigo,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              time,
              style: AdminText.ts(12.5, FontWeight.w900, Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.code.isEmpty ? 'نوبت #${item.bookingId}' : item.code,
                  style: AdminText.ts(13.5, FontWeight.w800, TabanDash.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (item.providerLabel.isNotEmpty) item.providerLabel,
                    if (item.resourceLabel.isNotEmpty) item.resourceLabel,
                    item.status,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(11.5, FontWeight.w500, TabanDash.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hourly load ──────────────────────────────────────────────────────────

class TabanHourlyLoadCard extends StatelessWidget {
  const TabanHourlyLoadCard({
    super.key,
    required this.buckets,
    this.height = 180,
  });

  final List<DeskHourlyBucket> buckets;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxC = buckets.fold<int>(1, (m, b) => b.count > m ? b.count : m);
    return TabanPanel(
      height: height,
      accent: TabanDash.plum,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DeskStrings.hourlyLoadTitle,
            style: AdminText.ts(14.5, FontWeight.w900, TabanDash.ink),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: buckets.isEmpty
                ? Center(
                    child: Text(
                      'بار ساعتی ثبت نشده',
                      style:
                          AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final b in buckets)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: (b.count / maxC)
                                          .clamp(0.08, 1.0),
                                      widthFactor: 1,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              TabanDash.teal,
                                              TabanDash.forest,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${b.hour}',
                                  style: AdminText.ts(
                                    9.5,
                                    FontWeight.w600,
                                    TabanDash.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Period mini stats ────────────────────────────────────────────────────

class TabanPeriodChips extends StatelessWidget {
  const TabanPeriodChips({super.key, required this.period});

  final DeskPeriodExtras period;

  @override
  Widget build(BuildContext context) {
    return TabanPulseStrip(
      title: 'خلاصهٔ بازه',
      subtitle: 'شاخص‌های تجمعی دورهٔ انتخاب‌شده',
      chips: [
        TabanPulseChip(
          label: DeskStrings.completedToday,
          value: '${period.completedSessions}',
          icon: Icons.task_alt_rounded,
          accent: TabanDash.forest,
        ),
        TabanPulseChip(
          label: DeskStrings.periodNoShows,
          value: '${period.noShows}',
          icon: Icons.person_off_outlined,
          accent: TabanDash.coral,
        ),
        TabanPulseChip(
          label: DeskStrings.periodNewIntakes,
          value: '${period.newIntakes}',
          icon: Icons.person_add_alt_1_outlined,
          accent: TabanDash.teal,
        ),
        TabanPulseChip(
          label: DeskStrings.periodOpenCases,
          value: '${period.openCases}',
          icon: Icons.folder_open_rounded,
          accent: TabanDash.indigo,
        ),
      ],
    );
  }
}

// ─── Counselor performance (Taban staff table) ────────────────────────────

class TabanCounselorPerfCard extends StatelessWidget {
  const TabanCounselorPerfCard({
    super.key,
    required this.rows,
    this.compact = false,
  });

  final List<DeskCounselorPerfRow> rows;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TabanPanel(
      accent: TabanDash.indigo,
      height: compact ? 260 : 300,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DeskStrings.counselorPerfTitle,
            style: AdminText.ts(14.5, FontWeight.w800, TabanDash.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'جلسات، درآمد و اشغال امروز',
            style: AdminText.ts(12, FontWeight.w500, TabanDash.muted),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      'هنوز جلسه‌ای برای مشاوران ثبت نشده',
                      style:
                          AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                    ),
                  )
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: TabanDash.wash(TabanDash.indigo, 0.1),
                          borderRadius:
                              BorderRadius.circular(TabanDash.radiusSm),
                          border: Border.all(
                            color: TabanDash.indigo.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  TabanDash.wash(TabanDash.indigo, 0.35),
                              child: Text(
                                r.label.isEmpty ? '#' : r.label.substring(0, 1),
                                style: AdminText.ts(
                                  12,
                                  FontWeight.w800,
                                  TabanDash.indigo,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AdminText.ts(
                                      13,
                                      FontWeight.w800,
                                      TabanDash.ink,
                                    ),
                                  ),
                                  Text(
                                    '${r.sessions} جلسه · اشغال ${r.occupancyPct.round()}٪',
                                    style: AdminText.ts(
                                      11.5,
                                      FontWeight.w500,
                                      TabanDash.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _money(r.revenue),
                              style: AdminText.ts(
                                12.5,
                                FontWeight.w800,
                                TabanDash.amber,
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
    );
  }

  static String _money(int v) {
    if (v <= 0) return '۰';
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final fromEnd = s.length - i;
      buf.write(s[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(',');
    }
    return buf.toString();
  }
}

// ─── Follow-ups cartable ──────────────────────────────────────────────────

class TabanFollowupsCard extends StatelessWidget {
  const TabanFollowupsCard({
    super.key,
    required this.rows,
    required this.onOpen,
    this.compact = false,
  });

  final List<DeskFollowupRow> rows;
  final void Function(String path) onOpen;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TabanPanel(
      accent: TabanDash.coral,
      height: compact ? 260 : 300,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DeskStrings.followupsTitle,
            style: AdminText.ts(14.5, FontWeight.w800, TabanDash.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'پرونده‌ها و یادداشت‌های معوق',
            style: AdminText.ts(12, FontWeight.w500, TabanDash.muted),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      'پیگیری معوقی نیست',
                      style:
                          AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                    ),
                  )
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: TabanDash.line.withValues(alpha: 0.7),
                    ),
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      final high = r.priority == 'بالا';
                      return InkWell(
                        onTap: () => onOpen(r.path),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AdminText.ts(
                                        13,
                                        FontWeight.w800,
                                        TabanDash.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${r.ageDays} روز · ${r.kind == 'note' ? 'یادداشت' : 'پرونده'}',
                                      style: AdminText.ts(
                                        11.5,
                                        FontWeight.w500,
                                        TabanDash.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: TabanDash.wash(
                                    high ? TabanDash.coral : TabanDash.teal,
                                    0.18,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  r.priority,
                                  style: AdminText.ts(
                                    11,
                                    FontWeight.w800,
                                    high ? TabanDash.coral : TabanDash.teal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Secondary KPI strip (waitlist / active / alerts) ─────────────────────

class TabanSecondaryMetrics extends StatelessWidget {
  const TabanSecondaryMetrics({
    super.key,
    required this.items,
  });

  final List<({String label, String value, IconData icon, Color accent, VoidCallback? onTap})>
      items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final item in items)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(TabanDash.radiusSm),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: TabanDash.card,
                  borderRadius: BorderRadius.circular(TabanDash.radiusSm),
                  border: Border.all(color: TabanDash.line),
                  boxShadow: TabanDash.softLift(item.accent),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 16, color: item.accent),
                    const SizedBox(width: 8),
                    Text(
                      item.value,
                      style: AdminText.ts(14, FontWeight.w900, TabanDash.ink),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.label,
                      style:
                          AdminText.ts(12, FontWeight.w600, TabanDash.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
