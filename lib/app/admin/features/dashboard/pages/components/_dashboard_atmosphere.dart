// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_dashboard_atmosphere.dart
//
// زبان بصری داشبورد — «میز کار درخشان»
// کاملاً وابسته به پالت تم داینامیک (`context.palette`).
// ساختار داده ثابت؛ فقط شیوهٔ نمایش خلاق و مدرن است.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

// ============================================================
// پالت داشبورد — مشتق از تم داینامیک
// ============================================================

abstract final class DashTokens {
  static const radiusXl = 36.0;
  static const radiusLg = 26.0;
  static const radiusMd = 18.0;
  static const radiusSm = 12.0;
  static const mobileCards = 700.0;
  static const heroHeight = 224.0;

  static List<BoxShadow> softLift(BuildContext context, [Color? tint]) => [
        BoxShadow(
          color: (tint ?? context.primary).withValues(alpha: 0.10),
          blurRadius: 12,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
        BoxShadow(
          color: context.cardShadowColor.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> floatLift(BuildContext context, [Color? tint]) => [
        BoxShadow(
          color: (tint ?? context.primary).withValues(alpha: 0.14),
          blurRadius: 12,
          offset: const Offset(0, 8),
          spreadRadius: -6,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
}

/// پالت رنگی داشبورد از تم فعلی — همهٔ رنگ‌های تزئینی از اینجا می‌آیند.
class DashPalette {
  DashPalette._(this.context);
  final BuildContext context;

  factory DashPalette.of(BuildContext context) => DashPalette._(context);

  Color get primary => context.primary;
  Color get secondary => context.brandSecondary;
  Color get canvas => context.scaffoldBackground;
  Color get card => context.cardBackground;
  Color get ink => context.onSurface;
  Color get muted => context.onSurfaceVariant;
  Color get hairline => context.outlineVariant;
  Color get deep => context.primary800;
  Color get softPrimary => context.primary50;

  Color get success => context.success;
  Color get warning => context.warning;
  Color get error => context.error;
  Color get info => context.info;

  /// طیف رنگ‌های متمایز برای KPI / بج ستون‌ها — از تم، بدون تکرار زودرس.
  List<Color> get spectrum {
    final p = context.palette;
    final raw = <Color>[
      p.primary500,
      p.brandSecondary,
      context.ledgerSky,
      context.ledgerMint,
      p.orange,
      context.ledgerIndigo,
      context.ledgerCoral,
      p.cyan,
      p.purple,
      p.feat,
      p.info,
      p.success,
      p.warning,
      p.pairActionColor,
      p.managerColor,
      p.appsColor,
      p.blue,
      p.green,
      p.red,
      p.viewColor,
    ];
    final out = <Color>[];
    for (final c in raw) {
      if (out.every((e) => _hueDistance(e, c) > 18)) out.add(c);
    }
    while (out.length < 8) {
      out.add(_shift(primary, out.length * 37.0));
    }
    return out;
  }

  Color tone(int index) => spectrum[index % spectrum.length];

  Color wash(Color accent, [double alpha = 0.14]) =>
      Color.alphaBlend(accent.withValues(alpha: alpha), card);

  Color borderOf(Color accent, [double alpha = 0.28]) =>
      accent.withValues(alpha: alpha);

  /// فام نقش نسبت به primary تم.
  Color roleAccent(DashPersonaKind kind) {
    return switch (kind) {
      DashPersonaKind.customer => secondary,
      DashPersonaKind.management => primary,
      DashPersonaKind.mediator => _shift(primary, 38),
      DashPersonaKind.counselor => _shift(primary, 168),
      DashPersonaKind.secretary => _shift(primary, 210),
      DashPersonaKind.clinical => _shift(primary, 268),
      DashPersonaKind.staff => primary,
    };
  }

  Color roleSecondary(DashPersonaKind kind) {
    final a = roleAccent(kind);
    return Color.lerp(a, secondary, 0.45)!;
  }

  Color roleSoft(DashPersonaKind kind) => wash(roleAccent(kind), 0.16);

  static double _hueDistance(Color a, Color b) {
    final ha = HSLColor.fromColor(a).hue;
    final hb = HSLColor.fromColor(b).hue;
    final d = (ha - hb).abs();
    return math.min(d, 360 - d);
  }

  static Color _shift(Color base, double degrees) {
    final hsl = HSLColor.fromColor(base);
    return hsl
        .withHue((hsl.hue + degrees) % 360)
        .withSaturation(hsl.saturation.clamp(0.45, 0.92))
        .withLightness(hsl.lightness.clamp(0.32, 0.58))
        .toColor();
  }
}

/// پرسونای بصری — متن نقش ثابت است؛ رنگ‌ها از تم خوانده می‌شوند.
enum DashPersonaKind {
  customer,
  management,
  mediator,
  counselor,
  secretary,
  clinical,
  staff,
}

class DashPersona {
  const DashPersona({
    required this.kind,
    required this.roleLabel,
    required this.headline,
    required this.subline,
    required this.accent,
    required this.accentSoft,
    required this.secondary,
    required this.icon,
    required this.chips,
  });

  final DashPersonaKind kind;
  final String roleLabel;
  final String headline;
  final String subline;
  final Color accent;
  final Color accentSoft;
  final Color secondary;
  final IconData icon;
  final List<String> chips;

  static DashPersonaKind kindOf(DashboardContextModel? ctx) {
    if (ctx == null) return DashPersonaKind.staff;
    if ((ctx.userType == 'customer')) return DashPersonaKind.customer;
    final caps = ctx.capabilities.map((c) => c.toUpperCase()).toSet();
    final kpiKeys = {for (final w in ctx.inSection('kpi')) w.key};
    // نقش‌های تخصصی را قبل از MANAGEMENT چک کن — بعضی نقش‌ها
    // (مثلاً مشاور) ممکن است قابلیت MANAGEMENT هم داشته باشند و نباید
    // داشبورد مدیر نشان داده شود.
    if (caps.contains('MEDIATOR') || kpiKeys.contains('kpi_mediator')) {
      return DashPersonaKind.mediator;
    }
    if (caps.contains('COUNSELOR') || kpiKeys.contains('kpi_counselor')) {
      return DashPersonaKind.counselor;
    }
    if (caps.contains('SECRETARY') || kpiKeys.contains('kpi_secretary')) {
      return DashPersonaKind.secretary;
    }
    if (caps.contains('CLINICAL') || kpiKeys.contains('kpi_clinical')) {
      return DashPersonaKind.clinical;
    }
    if (caps.contains('MANAGEMENT') ||
        kpiKeys.contains('kpi_management') ||
        kpiKeys.contains('kpi_global') ||
        ctx.contextKind == 'SUPER_ADMIN') {
      return DashPersonaKind.management;
    }
    return DashPersonaKind.staff;
  }

  static DashPersona resolve(BuildContext context, DashboardContextModel? ctx) {
    final kind = kindOf(ctx);
    final pal = DashPalette.of(context);
    final meta = _meta[kind]!;
    return DashPersona(
      kind: kind,
      roleLabel: meta.$1,
      headline: meta.$2,
      subline: meta.$3,
      accent: pal.roleAccent(kind),
      accentSoft: pal.roleSoft(kind),
      secondary: pal.roleSecondary(kind),
      icon: meta.$4,
      chips: meta.$5,
    );
  }

  static const Map<
      DashPersonaKind,
      (String, String, String, IconData, List<String>)> _meta = {
    DashPersonaKind.customer: (
      'متقاضی',
      'مسیر آشنایی شما',
      'گام بعدی را روشن ببینید؛ پرونده، معرفی و یادگیری در یک نگاه.',
      Icons.favorite_rounded,
      ['پرونده من', 'معرفی‌ها', 'مسیر یادگیری'],
    ),
    DashPersonaKind.management: (
      'مدیریت',
      'نبض عملیات مراکز',
      'آمار زنده، ارجاعات و عملکرد مناطق را یک‌جا پایش کنید.',
      Icons.hub_rounded,
      ['KPI مراکز', 'نقشه', 'کاوشگر داده'],
    ),
    DashPersonaKind.mediator: (
      'واسط',
      'میز کار معرفی',
      'پرونده‌های فعال، پیگیری‌ها و معرفی‌های امروز در دسترس‌اند.',
      Icons.handshake_rounded,
      ['پرونده‌ها', 'پیگیری‌ها', 'معرفی امروز'],
    ),
    DashPersonaKind.counselor: (
      'مشاور',
      'فضای جلسات و ارزیابی',
      'جلسات امروز، ارزیابی‌های معوق و پرونده‌های نیازمند اقدام.',
      Icons.psychology_alt_rounded,
      ['جلسات', 'ارزیابی‌ها', 'پرونده‌های من'],
    ),
    DashPersonaKind.secretary: (
      'منشی',
      'هماهنگی ثبت و زمان‌بندی',
      'ثبت‌نام‌ها، نوبت‌ها و جلسات نیازمند هماهنگی را سریع جمع کنید.',
      Icons.event_available_rounded,
      ['ثبت‌نام‌ها', 'زمان‌بندی', 'جلسات امروز'],
    ),
    DashPersonaKind.clinical: (
      'مشاور بالینی',
      'مرکز بررسی بالینی',
      'پرونده‌های در صف بررسی و وضعیت‌های نیازمند دقت بالینی.',
      Icons.medical_services_rounded,
      ['صف بررسی', 'پرونده‌ها', 'یادداشت‌ها'],
    ),
    DashPersonaKind.staff: (
      'کارشناس',
      'میز کار شما',
      'دسترسی سریع به بخش‌های مجاز و خلاصهٔ فعالیت امروز.',
      Icons.workspace_premium_rounded,
      ['دسترسی سریع', 'فعالیت‌ها'],
    ),
  };
}

/// رنگ برچسب: اول معنای وضعیت از تم، وگرنه رنگ یکتای ستون.
Color dashChipColor(
  BuildContext context, {
  required int columnIndex,
  Object? raw,
  String columnKey = '',
}) {
  final pal = DashPalette.of(context);
  final text = '${raw ?? ''} $columnKey'.toLowerCase();
  if (_matchesAny(text, const [
    'موفق',
    'ازدواج',
    'تکمیل',
    'active',
    'paid',
    'تایید',
    'قبول',
    'فعال',
    'approved',
  ])) {
    return pal.success;
  }
  if (_matchesAny(text, const [
    'رد',
    'reject',
    'لغو',
    'ناموفق',
    'منقضی',
    'بسته',
    'cancelled',
    'error',
  ])) {
    return pal.error;
  }
  if (_matchesAny(text, const [
    'در حال',
    'pending',
    'منتظر',
    'بررسی',
    'معرفی',
    'جلسه',
    'waiting',
  ])) {
    return pal.warning;
  }
  if (_matchesAny(text, const ['دختر', 'female', 'خانم'])) {
    return Color.lerp(pal.secondary, pal.error, 0.25)!;
  }
  if (_matchesAny(text, const ['پسر', 'male', 'آقا'])) {
    return pal.info;
  }
  final keyHash = columnKey.hashCode.abs();
  return pal.tone(columnIndex + (keyHash % 5));
}

bool _matchesAny(String text, List<String> keys) =>
    keys.any(text.contains);

// ============================================================
// هیرو خوش‌آمدگویی — ترکیب نامتقارن، نور زنده، تایپوگرافی قوی
// ============================================================

class DashboardWelcomeHero extends StatelessWidget {
  const DashboardWelcomeHero({super.key, this.customerScope = false});

  final bool customerScope;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final persona = DashPersona.resolve(context, dashboard.context);
    final pal = DashPalette.of(context);
    UserModel? user;
    try {
      user = context.watch<AuthProvider>().user;
    } catch (_) {
      user = null;
    }
    final name = _firstName(user);
    final greeting = _greetingForNow();
    final scopeLabel = dashboard.context?.activeContext.label.trim() ?? '';
    final roleLabel = (user?.roleDisplay ?? '').trim().isNotEmpty
        ? user!.roleDisplay!.trim()
        : persona.roleLabel;
    final lastLogin = DateHelper.toPersianDate(
      DateTime.now(),
      format: 'yyyy/MM/dd HH:mm',
    );
    final remaining = _remainingTasks(dashboard, customerScope);
    final deepInk = Color.lerp(persona.accent, Colors.black, 0.42)!;

    return DashReveal(
      delay: Duration.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DashTokens.radiusXl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // پایهٔ گرادیان عمیق
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(persona.accent, deepInk, 0.15)!,
                      Color.lerp(persona.accent, persona.secondary, 0.4)!,
                      Color.lerp(persona.secondary, deepInk, 0.35)!,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            // بافت نور و مدار
            Positioned.fill(
              child: _HeroAuroraLayer(
                accent: Colors.white,
                secondary: persona.secondary,
              ),
            ),
            // شیشهٔ ظریف روی محتوا
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.12),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.18),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            // نوار باریک درخشان بالا
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.0),
                      Colors.white.withValues(alpha: 0.55),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 18),
              child: LayoutBuilder(
                builder: (context, c) {
                  final compact = c.maxWidth < 560;
                  final tall = c.maxHeight.isFinite && c.maxHeight >= 170;
                  final meta = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _GlassChip(
                        icon: Icons.badge_outlined,
                        label: roleLabel,
                      ),
                      _GlassChip(
                        icon: Icons.schedule_rounded,
                        label: lastLogin,
                      ),
                      _GlassChip(
                        icon: remaining <= 0
                            ? Icons.check_circle_outline_rounded
                            : Icons.pending_actions_rounded,
                        label: remaining <= 0
                            ? 'همه کارها انجام شد'
                            : '${NumberHelper.toPersian(remaining)} کار باقی',
                        emphasize: remaining > 0,
                      ),
                    ],
                  );

                  final textBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          _RoleBadge(persona: persona),
                          if (scopeLabel.isNotEmpty &&
                              scopeLabel != 'ثبت نشده') ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: _GlassChip(
                                icon: Icons.place_rounded,
                                label: scopeLabel,
                                solid: true,
                                solidFg: pal.deep,
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      Text(
                        greeting,
                        style: AdminText.ts(
                          compact ? 12 : 13,
                          FontWeight.w600,
                          Colors.white.withValues(alpha: 0.78),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name.isEmpty ? persona.headline : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          compact ? 22 : 28,
                          FontWeight.w900,
                          Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name.isEmpty ? persona.subline : persona.headline,
                        maxLines: compact ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          compact ? 12.5 : 13.5,
                          FontWeight.w500,
                          Colors.white.withValues(alpha: 0.88),
                          height: 1.35,
                        ),
                      ),
                      if (tall) const Spacer() else const SizedBox(height: 14),
                      meta,
                    ],
                  );

                  if (compact) return textBlock;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 7, child: textBlock),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: _HeroOrbitMark(persona: persona),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static int _remainingTasks(DashboardProvider dashboard, bool customerScope) {
    if (customerScope) {
      final wf = dashboard
          .slot('customer_workflow')
          .as<CustomerPayload>()
          ?.workflow;
      if (wf != null) {
        final left = wf.totalCount - wf.doneCount;
        return left < 0 ? 0 : left;
      }
      return 0;
    }

    var n = 0;
    const hints = [
      'pending',
      'need',
      'incomplete',
      'overdue',
      'waiting',
      'todo',
      'open',
      'action',
      'معوق',
      'باقی',
      'نیاز',
      'در انتظار',
    ];
    for (final def in dashboard.widgetsIn('kpi')) {
      final items =
          dashboard.slot(def.key).as<List<KpiItem>>() ?? const <KpiItem>[];
      for (final item in items) {
        final hay = '${item.key} ${item.label}'.toLowerCase();
        if (hints.any(hay.contains)) {
          n += item.value.round().clamp(0, 999);
        }
      }
    }
    if (n > 0) return n;
    for (final def in dashboard.widgetsIn('kpi')) {
      final items =
          dashboard.slot(def.key).as<List<KpiItem>>() ?? const <KpiItem>[];
      for (final item in items.take(2)) {
        n += item.value.round().clamp(0, 99);
      }
      if (n > 0) break;
    }
    return n.clamp(0, 999);
  }

  static String _firstName(UserModel? user) {
    final full = (user?.fullName ?? '').trim();
    if (full.isNotEmpty) return full.split(RegExp(r'\s+')).first;
    return (user?.username ?? '').trim();
  }

  static String _greetingForNow() {
    final h = DateTime.now().hour;
    if (h < 5) return 'شب بخیر';
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'روز بخیر';
    if (h < 21) return 'عصر بخیر';
    return 'شب بخیر';
  }
}

class _HeroAuroraLayer extends StatefulWidget {
  const _HeroAuroraLayer({required this.accent, required this.secondary});
  final Color accent;
  final Color secondary;

  @override
  State<_HeroAuroraLayer> createState() => _HeroAuroraLayerState();
}

class _HeroAuroraLayerState extends State<_HeroAuroraLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return CustomPaint(
          painter: _HeroAuroraPainter(
            t: _c.value,
            accent: widget.accent,
            secondary: widget.secondary,
          ),
        );
      },
    );
  }
}

class _HeroAuroraPainter extends CustomPainter {
  _HeroAuroraPainter({
    required this.t,
    required this.accent,
    required this.secondary,
  });
  final double t;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final sway = math.sin(t * math.pi * 2);

    final a = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.28),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(
            size.width * (0.14 + 0.03 * sway),
            size.height * 0.18,
          ),
          radius: size.width * 0.46,
        ),
      );
    canvas.drawRect(Offset.zero & size, a);

    final b = Paint()
      ..shader = RadialGradient(
        colors: [
          secondary.withValues(alpha: 0.34),
          secondary.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(
            size.width * (0.9 - 0.04 * sway),
            size.height * 0.88,
          ),
          radius: size.width * 0.4,
        ),
      );
    canvas.drawRect(Offset.zero & size, b);

    // مدارهای ظریف
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.12);
    final cx = size.width * 0.82;
    final cy = size.height * 0.42;
    for (var i = 0; i < 3; i++) {
      final r = 28.0 + i * 18 + 4 * sway;
      canvas.drawCircle(Offset(cx, cy), r, ring);
    }

    // خطوط مورب ظریف
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.08);
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.48 + i * 0.07);
      canvas.drawLine(
        Offset(x + 8 * sway, -12),
        Offset(x + 48, size.height + 12),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeroAuroraPainter old) =>
      old.t != t || old.accent != accent || old.secondary != secondary;
}

class _HeroOrbitMark extends StatefulWidget {
  const _HeroOrbitMark({required this.persona});
  final DashPersona persona;

  @override
  State<_HeroOrbitMark> createState() => _HeroOrbitMarkState();
}

class _HeroOrbitMarkState extends State<_HeroOrbitMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final angle = _c.value * math.pi * 2;
        return SizedBox(
          width: 118,
          height: 118,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: angle,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                      width: 1.4,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.45),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Transform.rotate(
                angle: -angle * 0.65,
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.38),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.persona.accent.withValues(alpha: 0.4),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: Icon(
                  widget.persona.icon,
                  size: 32,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.persona});
  final DashPersona persona;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(persona.icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            persona.roleLabel,
            style: AdminText.ts(12, FontWeight.w800, Colors.white),
          ),
        ],
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({
    required this.label,
    this.icon,
    this.emphasize = false,
    this.solid = false,
    this.solidFg,
  });

  final String label;
  final IconData? icon;
  final bool emphasize;
  final bool solid;
  final Color? solidFg;

  @override
  Widget build(BuildContext context) {
    final fg = solid ? (solidFg ?? Colors.black87) : Colors.white;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: solid
            ? Colors.white.withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: emphasize ? 0.32 : 0.20),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: solid ? 0.0 : 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AdminText.ts(11.5, FontWeight.w700, fg),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// پنل / هدر / متریک
// ============================================================

class DashPanel extends StatelessWidget {
  const DashPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(18),
    this.accent,
    this.rail = false,
    this.gradientWash = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final bool rail;
  final bool gradientWash;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final a = accent ?? pal.primary;
    return Container(
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(DashTokens.radiusLg),
        border: Border.all(color: pal.hairline.withValues(alpha: 0.85)),
        boxShadow: DashTokens.softLift(context, a),
        gradient: gradientWash
            ? LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  pal.wash(a, 0.07),
                  pal.card,
                  Color.alphaBlend(a.withValues(alpha: 0.02), pal.card),
                ],
                stops: const [0.0, 0.55, 1.0],
              )
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DashTokens.radiusLg),
        child: Stack(
          children: [
            // نوار باریک بالا به‌جای rail کلاسیک
            Positioned(
              top: 0,
              left: 24,
              right: 24,
              child: Container(
                height: 2.5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(
                    colors: [
                      a.withValues(alpha: 0.0),
                      a.withValues(alpha: 0.85),
                      a.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            if (rail)
              PositionedDirectional(
                start: 0,
                top: 22,
                bottom: 22,
                child: Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: a,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            Padding(
              padding: padding.add(
                rail
                    ? const EdgeInsetsDirectional.only(start: 6)
                    : EdgeInsets.zero,
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class DashSectionHeader extends StatelessWidget {
  const DashSectionHeader({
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
    final pal = DashPalette.of(context);
    final a = accent ?? pal.primary;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [a, Color.lerp(a, pal.deep, 0.28)!],
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: a.withValues(alpha: 0.34),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Icon(icon, size: 21, color: context.onPrimary),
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
                  style: AdminText.ts(17.5, FontWeight.w900, pal.ink),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12, FontWeight.w500, pal.muted),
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

class DashMetricCard extends StatefulWidget {
  const DashMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.unit = '',
    this.changePercent,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color accent;
  final int? changePercent;
  final VoidCallback? onTap;

  @override
  State<DashMetricCard> createState() => _DashMetricCardState();
}

class _DashMetricCardState extends State<DashMetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final change = widget.changePercent;
    final hasChange = change != null;
    final isUp = hasChange && change >= 0;
    final badgeColor = !hasChange
        ? pal.muted
        : (isUp ? pal.success : pal.error);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.02 : 1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashTokens.radiusMd),
              border: Border.all(
                color: pal.borderOf(widget.accent, _hovered ? 0.55 : 0.24),
                width: _hovered ? 1.4 : 1,
              ),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  pal.wash(widget.accent, 0.26),
                  pal.wash(widget.accent, 0.05),
                  pal.card,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
              boxShadow: _hovered
                  ? DashTokens.floatLift(context, widget.accent)
                  : [
                      BoxShadow(
                        color: widget.accent.withValues(alpha: 0.11),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // موج تزئینی پایین
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 28,
                  child: CustomPaint(
                    painter: _MetricWavePainter(
                      color: widget.accent.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                PositionedDirectional(
                  end: -8,
                  top: -6,
                  child: Icon(
                    widget.icon,
                    size: 56,
                    color: widget.accent.withValues(alpha: 0.09),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.accent,
                                Color.lerp(widget.accent, pal.deep, 0.22)!,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: widget.accent.withValues(alpha: 0.38),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.icon,
                            size: 20,
                            color: context.onPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (hasChange)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: badgeColor.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isUp
                                      ? Icons.trending_up_rounded
                                      : Icons.trending_down_rounded,
                                  size: 13,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${isUp ? '+' : ''}$change٪',
                                  style: AdminText.ts(
                                    11,
                                    FontWeight.w800,
                                    badgeColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(12, FontWeight.w700, pal.muted),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            widget.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(28, FontWeight.w900, pal.ink),
                          ),
                        ),
                        if (widget.unit.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Padding(
                            padding:
                                const EdgeInsetsDirectional.only(bottom: 5),
                            child: Text(
                              widget.unit,
                              style: AdminText.ts(
                                12,
                                FontWeight.w700,
                                widget.accent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _sparkValue(widget.value, change),
                        minHeight: 3.5,
                        backgroundColor:
                            widget.accent.withValues(alpha: 0.12),
                        color: widget.accent.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _sparkValue(String value, int? change) {
    if (change != null) {
      return (change.abs() / 40).clamp(0.18, 0.92).toDouble();
    }
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    final n = int.tryParse(digits) ?? 0;
    if (n <= 0) return 0.22;
    return (0.2 + (n % 70) / 100).clamp(0.22, 0.9);
  }
}

class _MetricWavePainter extends CustomPainter {
  _MetricWavePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.1,
        size.width * 0.5,
        size.height * 0.45,
      )
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.85,
        size.width,
        size.height * 0.35,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MetricWavePainter old) => old.color != color;
}

class DashStatusChip extends StatelessWidget {
  const DashStatusChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const Text('—');
    final pal = DashPalette.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: pal.wash(color, 0.16),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: pal.borderOf(color, 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(11.5, FontWeight.w800, color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// انیمیشن ورود + بوم پس‌زمینه
// ============================================================

class DashReveal extends StatefulWidget {
  const DashReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 560),
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  @override
  State<DashReveal> createState() => _DashRevealState();
}

class _DashRevealState extends State<DashReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curve =
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = curve;
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.055),
      end: Offset.zero,
    ).animate(curve);
    _scale = Tween<double>(begin: 0.975, end: 1).animate(curve);
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}

class DashCanvas extends StatelessWidget {
  const DashCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final persona = DashPersona.resolve(
      context,
      context.select<DashboardProvider, DashboardContextModel?>(
        (d) => d.context,
      ),
    );
    final pal = DashPalette.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(
                      persona.accent.withValues(alpha: 0.07),
                      pal.canvas,
                    ),
                    pal.canvas,
                    Color.alphaBlend(
                      persona.secondary.withValues(alpha: 0.05),
                      pal.canvas,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // نقاط ریز بافت
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _CanvasDotPainter(
                color: persona.accent.withValues(alpha: 0.035),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: -50,
          top: 60,
          child: IgnorePointer(
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    persona.accent.withValues(alpha: 0.14),
                    persona.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: -60,
          top: 420,
          child: IgnorePointer(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    persona.secondary.withValues(alpha: 0.12),
                    persona.secondary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: 40,
          top: 860,
          child: IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    persona.accent.withValues(alpha: 0.10),
                    persona.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _CanvasDotPainter extends CustomPainter {
  _CanvasDotPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 28.0;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasDotPainter old) => old.color != color;
}
