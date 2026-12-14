// داشبورد متقاضی جانا — محتوای دو تصویر مسیر و یادگیری.
// سایدبار و نوار بالا مال شل است. داده از GET /api/v1/dashboard/applicant/

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dashboard_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/support_common/pages/support_common.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/_applicant_dashboard/applicant_dashboard_models.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/_applicant_dashboard/applicant_shared_cards.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/_applicant_dashboard/applicant_story_bar.dart';

abstract final class _C {
  static const bg = Color(0xFFF4F7FB);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B2437);
  static const muted = Color(0xFF6E7A8A);
  static const faint = Color(0xFF9AA6B5);
  static const teal = Color(0xFF099CA6);
  static const tealDeep = Color(0xFF0C5964);
  static const tealDark = Color(0xFF0A4C56);
  static const peach = Color(0xFFE8895C);
  static const orange = Color(0xFFE9783A);
  static const blue = Color(0xFF2F69FF);
  static const blueDeep = Color(0xFF2A46E0);
  static const green = Color(0xFF1FBF86);
  static const mint = Color(0xFFE8F6F3);
  static const mintDeep = Color(0xFF128A6A);
  static const softBlue = Color(0xFFEEF3FF);
  static const softLilac = Color(0xFFF3EEFF);
  static const softSand = Color(0xFFFFF6EE);
  static const cyan = Color(0xFF3EE0C8);
  static const shadow = BoxShadow(
    color: Color(0x0D102033),
    blurRadius: 12,
    offset: Offset(0, 6),
  );
}

String _fa(dynamic value) => value.toString().toPersianDigit();

String _money(num value) {
  final n = value.round().abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < n.length; i++) {
    if (i > 0 && (n.length - i) % 3 == 0) buf.write(',');
    buf.write(n[i]);
  }
  return _fa(buf.toString());
}

double _unit(num value) {
  final d = value.toDouble();
  if (d > 1) return (d / 100).clamp(0, 1).toDouble();
  return d.clamp(0, 1).toDouble();
}

double? _pairFraction(String detail) {
  final match = RegExp(r'(\d+)\D+(\d+)').firstMatch(detail.toEnglishDigit());
  if (match == null) return null;
  final a = int.tryParse(match.group(1)!);
  final b = int.tryParse(match.group(2)!);
  if (a == null || b == null || b <= 0) return null;
  return (a / b).clamp(0.0, 1.0).toDouble();
}

TextStyle _t(double size, FontWeight w, Color c, {double height = 1.35}) =>
    TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

void _go(BuildContext context, String? route) {
  final path = route?.trim() ?? '';
  if (path.isEmpty) return;
  // go به‌جای push تا نوار آدرس مرورگر با مسیر شل هم‌گام بماند.
  context.go(path);
}

String? _companionRecipient(ApplicantCompanion data) {
  final key = data.key.trim();
  if (key == 'mediator') return TicketRecipients.mediator;
  if (key == 'counselor') return TicketRecipients.counselor;
  if (data.tone == 'blue') return TicketRecipients.counselor;
  return TicketRecipients.mediator;
}

Future<void> _openCompanionChat(
  BuildContext context,
  ApplicantCompanion data,
) async {
  final recipient = _companionRecipient(data);
  if (recipient == null) return;
  final service = SupportService();
  int? openTicketId;
  try {
    final paged = await service.listTickets(
      recipient: recipient,
      pageSize: 10,
    );
    for (final ticket in paged.results) {
      if (ticket.isClosed || ticket.status == TicketStatuses.resolved) continue;
      openTicketId = ticket.id;
      break;
    }
  } catch (_) {}
  if (!context.mounted) return;
  if (openTicketId != null) {
    context.go('/customer-dashboard/private-chat?ticketId=$openTicketId');
    return;
  }
  final created = await showSupportTicketDialog(context, recipient: recipient);
  if (created == null || !context.mounted) return;
  context.go('/customer-dashboard/private-chat?ticketId=${created.id}');
}

IconData _iconOf(String name) {
  switch (name) {
    case 'verified':
      return Icons.verified_outlined;
    case 'psychology':
      return Icons.psychology_outlined;
    case 'favorite':
      return Icons.favorite_border_rounded;
    case 'chat':
      return Icons.chat_bubble_outline_rounded;
    case 'calendar':
      return Icons.calendar_month_outlined;
    case 'wallet':
      return Icons.account_balance_wallet_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'lightbulb':
      return Icons.lightbulb_outline_rounded;
    case 'shield':
      return Icons.shield_outlined;
    case 'route':
      return Icons.route_rounded;
    case 'tune':
      return Icons.tune_rounded;
    case 'help':
      return Icons.help_outline_rounded;
    case 'bookmark':
      return Icons.bookmark_border_rounded;
    case 'note':
      return Icons.edit_note_rounded;
    case 'quiz':
    default:
      return Icons.quiz_outlined;
  }
}

class ApplicantDashboardView extends StatefulWidget {
  const ApplicantDashboardView({super.key, this.service});

  final DashboardService? service;

  @override
  State<ApplicantDashboardView> createState() => _ApplicantDashboardViewState();
}

class _ApplicantDashboardViewState extends State<ApplicantDashboardView> {
  late final DashboardService _service = widget.service ?? DashboardService();
  ApplicantDashboardData? _data;
  String _error = '';
  bool _loading = true;
  CancelToken? _cancel;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    _cancel?.cancel();
    final token = CancelToken();
    _cancel = token;
    final gen = ++_gen;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final raw = await _service.fetchApplicantDashboard(cancelToken: token);
      if (!mounted || gen != _gen || token.isCancelled) return;
      final parsed = ApplicantDashboardData.fromJson(raw);
      if (!mounted || gen != _gen) return;
      setState(() {
        _data = parsed;
        _loading = false;
        _error = '';
      });
    } on DashboardApiException catch (e) {
      if (!mounted || gen != _gen || token.isCancelled) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || gen != _gen || token.isCancelled) return;
      setState(() {
        _error = 'بارگذاری داشبورد ناموفق بود.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const ColoredBox(
        color: _C.bg,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_data == null) {
      return ColoredBox(
        color: _C.bg,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error.isEmpty ? 'داده‌ای نیست' : _error,
                style: _t(15, FontWeight.w600, _C.muted),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _reload,
                child: Text('تلاش دوباره', style: _t(14, FontWeight.w700, Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final d = _data!;
    final companions = [
      ...d.companions,
      if (d.companions.isEmpty && !d.companion.empty) d.companion,
    ].where((c) => !c.empty).toList(growable: false);
    final showCourse = !d.featuredCourse.empty;
    final showWorkshop = !d.workshop.empty;
    final showAppointment = !d.nextAppointment.empty;

    // CustomScrollView + sliverهای جدا: اسکرول کل Column یک‌جا رنگ نمی‌شود.
    final sections = <Widget>[
      RepaintBoundary(
        child: _WelcomeCard(
          header: d.header,
          caseStatus: d.caseStatus,
          selfKnowledge: d.selfKnowledge,
          actions: d.welcomeActions,
        ),
      ),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Row2(
          aFlex: 58,
          bFlex: 42,
          a: ApplicantRoadmapCard(workflow: d.workflow),
          b: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StageCard(data: d.currentStage),
              const SizedBox(height: 16),
              ApplicantNextStepCard(data: d.nextStep),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Row2(
          aFlex: 50,
          bFlex: 50,
          a: _AssessmentsCard(data: d.assessments),
          b: _MatchCard(data: d.matchSuggestion),
        ),
      ),
      if (companions.isNotEmpty) ...[
        const SizedBox(height: 16),
        RepaintBoundary(
          child: companions.length == 1
              ? _CompanionCard(data: companions.first)
              : _Row2(
                  aFlex: 50,
                  bFlex: 50,
                  a: _CompanionCard(data: companions[0]),
                  b: _CompanionCard(data: companions[1]),
                ),
        ),
      ],
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Card(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: ApplicantStoryBar(
            title: d.storiesSection.title,
            viewAllLabel: d.storiesSection.label,
            viewAllRoute: d.storiesSection.route,
            adminStyle: true,
            showViewAll: false,
          ),
        ),
      ),
      if (showCourse || showWorkshop) ...[
        const SizedBox(height: 16),
        RepaintBoundary(
          child: showCourse && showWorkshop
              ? _Row2(
                  aFlex: 58,
                  bFlex: 42,
                  a: _CourseCard(data: d.featuredCourse),
                  b: _WorkshopCard(data: d.workshop),
                )
              : showCourse
                  ? _CourseCard(data: d.featuredCourse)
                  : _WorkshopCard(data: d.workshop),
        ),
      ],
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Row2(
          aFlex: 55,
          bFlex: 45,
          a: ApplicantWeekCard(
            data: d.week,
            calendarLabel: d.calendarButton.label,
            calendarRoute: d.calendarButton.route,
          ),
          b: _WalletCard(data: d.wallet),
        ),
      ),
      if (showAppointment) ...[
        const SizedBox(height: 16),
        RepaintBoundary(
          child: _AppointmentCard(data: d.nextAppointment),
        ),
      ],
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: _C.bg,
        child: RefreshIndicator(
          color: _C.teal,
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 36),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => sections[index],
                    childCount: sections.length,
                    addAutomaticKeepAlives: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row2 extends StatelessWidget {
  const _Row2({
    required this.aFlex,
    required this.bFlex,
    required this.a,
    required this.b,
  });

  final int aFlex;
  final int bFlex;
  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 900) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [a, const SizedBox(height: 16), b],
        );
      }
      // داخل ScrollView ارتفاع نامحدود است؛ stretch باعث hasSize error می‌شود.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: aFlex, child: a),
          const SizedBox(width: 16),
          Expanded(flex: bFlex, child: b),
        ],
      );
    });
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = _C.card,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [_C.shadow],
      ),
      padding: padding,
      child: child,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.fg,
    required this.bg,
    this.icon,
    this.onTap,
    this.shadow = false,
  });

  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      elevation: 0,
      shadowColor: const Color(0x14102033),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: fg.withValues(alpha: shadow ? 0.08 : 0.16)),
            boxShadow: shadow ? const [_C.shadow] : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Text(label, style: _t(12, FontWeight.w800, fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.header,
    required this.caseStatus,
    required this.selfKnowledge,
    required this.actions,
  });

  final ApplicantHeader header;
  final ApplicantChip caseStatus;
  final ApplicantChip selfKnowledge;
  final List<ApplicantAction> actions;

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      gradient: const LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [Color(0xFF17B7C0), Color(0xFF099CA6), Color(0xFF0C5964)],
      ),
      child: LayoutBuilder(builder: (context, c) {
        final stacked = c.maxWidth < 640;
        final copy = _copy(context);
        final chips = _chips(context);
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [copy, const SizedBox(height: 12), chips],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 62, child: copy),
            const SizedBox(width: 16),
            SizedBox(width: 230, child: chips),
          ],
        );
      }),
    );
  }

  Widget _copy(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          header.greeting,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _t(24, FontWeight.w900, Colors.white, height: 1.25),
        ),
        const SizedBox(height: 6),
        Text(
          header.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _t(
            13,
            FontWeight.w500,
            Colors.white.withValues(alpha: 0.9),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          header.heroTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _t(16, FontWeight.w800, Colors.white, height: 1.4),
        ),
        const SizedBox(height: 4),
        Text(
          header.heroSubtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _t(
            12,
            FontWeight.w500,
            Colors.white.withValues(alpha: 0.82),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final action in actions)
              _WelcomeButton(
                label: action.label,
                ghost: action.style == 'ghost',
                onTap: () => _go(context, action.route),
              ),
          ],
        ),
      ],
    );
  }

  Widget _chips(BuildContext context) {
    final knowledge = _pairFraction(selfKnowledge.detail);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (caseStatus.label.isNotEmpty)
          _FloatChip(
            bg: const Color(0xFFE5F7F1),
            title: caseStatus.label,
            detail: caseStatus.detail,
            mark: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: _C.green, shape: BoxShape.circle),
              child: Icon(
                caseStatus.done ? Icons.check_rounded : Icons.folder_open_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
            onTap: () => _go(context, caseStatus.route),
          ),
        if (caseStatus.label.isNotEmpty && selfKnowledge.label.isNotEmpty)
          const SizedBox(height: 8),
        if (selfKnowledge.label.isNotEmpty)
          _FloatChip(
            bg: Colors.white,
            title: selfKnowledge.label,
            detail: selfKnowledge.detail,
            bar: knowledge ?? (selfKnowledge.done ? 1 : 0.35),
            mark: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: _C.softLilac,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.auto_awesome_rounded, size: 15, color: Color(0xFF7C6AE8)),
            ),
            onTap: () => _go(context, selfKnowledge.route),
          ),
      ],
    );
  }
}

class _WelcomeButton extends StatelessWidget {
  const _WelcomeButton({required this.label, required this.onTap, this.ghost = false});

  final String label;
  final VoidCallback onTap;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final bg = ghost ? _C.tealDark : Colors.white;
    final fg = ghost ? Colors.white : _C.tealDeep;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ghost) ...[
                Icon(Icons.chat_bubble_outline_rounded, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Text(label, style: _t(12.5, FontWeight.w800, fg)),
              if (!ghost) ...[
                const SizedBox(width: 6),
                Icon(Icons.arrow_back_rounded, size: 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatChip extends StatelessWidget {
  const _FloatChip({
    required this.bg,
    required this.title,
    required this.detail,
    required this.mark,
    required this.onTap,
    this.bar,
  });

  final Color bg;
  final String title;
  final String detail;
  final Widget mark;
  final VoidCallback onTap;
  final double? bar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      elevation: bg == Colors.white ? 0 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: bg == Colors.white
                ? const [
                    BoxShadow(
                      color: Color(0x140C3040),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _t(12.5, FontWeight.w800, _C.ink)),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _fa(detail),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _t(10.5, FontWeight.w500, _C.muted, height: 1.35),
                      ),
                    ],
                    if (bar != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: bar!.clamp(0, 1).toDouble(),
                          minHeight: 4,
                          backgroundColor: const Color(0xFFE4EEF0),
                          color: _C.green,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              mark,
            ],
          ),
        ),
      ),
    );
  }
}

class _Cta extends StatelessWidget {
  const _Cta({
    required this.label,
    required this.onTap,
    this.bg = _C.blue,
    this.fg = Colors.white,
    this.expand = true,
    this.arrow = true,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final bool expand;
  final bool arrow;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _t(13, FontWeight.w800, fg),
    );
    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
        ],
        if (expand) Flexible(child: text) else text,
        if (arrow) ...[
          const SizedBox(width: 6),
          Icon(Icons.arrow_back_rounded, size: 16, color: fg),
        ],
      ],
    );
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: expand ? SizedBox(width: double.infinity, child: row) : row,
        ),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F7FB),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(13, FontWeight.w700, _C.ink),
          ),
        ),
      ),
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE7F6F3),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(label, style: _t(12, FontWeight.w800, _C.teal)),
        ),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({required this.data});

  final ApplicantStageCard data;

  @override
  Widget build(BuildContext context) {
    return _Card(
      color: const Color(0xFFF4F7FF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 16, color: _C.blue),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  data.eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12, FontWeight.w600, _C.muted),
                ),
              ),
              const SizedBox(width: 8),
              if (data.badge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(_fa(data.badge), style: _t(11, FontWeight.w800, _C.blue)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            data.empty ? 'مرحلهٔ جاری هنوز مشخص نیست' : data.title,
            style: _t(20, FontWeight.w900, _C.blue, height: 1.35),
          ),
          const SizedBox(height: 8),
          Text(
            data.empty ? 'با ساخت پرونده، جزئیات همین‌جا می‌آید.' : data.detail,
            style: _t(13, FontWeight.w500, _C.muted, height: 1.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Cta(
                label: data.cta,
                expand: false,
                onTap: () => _go(context, data.route),
              ),
              if (data.footnote.isNotEmpty) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 8, color: _C.green),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          data.footnote,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _t(12, FontWeight.w700, _C.green, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

(Color, Color) _assessTone(String tone) {
  switch (tone) {
    case 'mint':
      return (const Color(0xFFE5F6EF), _C.green);
    case 'sand':
      return (_C.softSand, _C.peach);
    case 'lilac':
      return (_C.softLilac, const Color(0xFF8B6CFF));
    case 'blue':
    default:
      return (const Color(0xFFEEF1FF), _C.blue);
  }
}

class _AssessmentsCard extends StatelessWidget {
  const _AssessmentsCard({required this.data});

  final ApplicantAssessments data;

  @override
  Widget build(BuildContext context) {
    final items = data.items.take(4).toList(growable: false);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(data.title, style: _t(16, FontWeight.w900, _C.ink))),
              _SeeAll(
                label: data.viewAllLabel,
                onTap: () => _go(context, data.viewAllRoute),
              ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (var r = 0; r < (items.length / 2).ceil(); r++) ...[
              if (r > 0) const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _AssessmentTile(item: items[r * 2])),
                  const SizedBox(width: 10),
                  Expanded(
                    child: r * 2 + 1 < items.length
                        ? _AssessmentTile(item: items[r * 2 + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AssessmentTile extends StatelessWidget {
  const _AssessmentTile({required this.item});

  final ApplicantAssessmentItem item;

  @override
  Widget build(BuildContext context) {
    final tone = _assessTone(item.tone);
    return Material(
      color: tone.$1,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _go(context, item.route),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(_iconOf(item.icon), size: 16, color: tone.$2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13, FontWeight.w800, _C.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _fa(item.status),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11.5, FontWeight.w600, _C.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              if (item.done) ...[
                const SizedBox(width: 6),
                Icon(Icons.check_rounded, size: 16, color: tone.$2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.data});

  final ApplicantAppointment data;

  @override
  Widget build(BuildContext context) {
    final showDate = data.day > 0 || data.month.isNotEmpty;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(data.title, style: _t(16, FontWeight.w900, _C.ink))),
              if (data.badge.isNotEmpty)
                _Pill(label: _fa(data.badge), fg: _C.green, bg: const Color(0xFFE5F8EF)),
            ],
          ),
          const SizedBox(height: 14),
          if (data.empty)
            Text(data.detail, style: _t(13, FontWeight.w600, _C.muted))
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showDate)
                  Container(
                    width: 68,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _C.softBlue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _fa(data.day),
                          style: _t(26, FontWeight.w900, _C.blue, height: 1),
                        ),
                        const SizedBox(height: 2),
                        Text(data.month, style: _t(12, FontWeight.w700, _C.blueDeep)),
                      ],
                    ),
                  ),
                if (showDate) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data.sessionTitle, style: _t(15, FontWeight.w800, _C.ink)),
                      if (data.consultant.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(data.consultant, style: _t(12, FontWeight.w500, _C.muted)),
                      ],
                      if (data.time.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded, size: 15, color: _C.green),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _fa(data.time),
                                style: _t(12.5, FontWeight.w700, _C.green),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 14),
          if (!data.empty)
            Row(
              children: [
                Expanded(
                  flex: 6,
                  child: _Cta(
                    label: data.primaryCta,
                    onTap: () => _go(context, data.primaryRoute),
                  ),
                ),
                if (data.secondaryCta.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: _GhostButton(
                      label: data.secondaryCta,
                      onTap: () => _go(context, data.secondaryRoute),
                    ),
                  ),
                ],
              ],
            ),
          if (data.footnote.isNotEmpty && !data.empty) ...[
            const SizedBox(height: 10),
            Text(
              data.footnote,
              textAlign: TextAlign.center,
              style: _t(11.5, FontWeight.w500, _C.faint),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({required this.data});

  final ApplicantCompanion data;

  @override
  Widget build(BuildContext context) {
    final isBlue = data.tone == 'blue' || data.key == 'counselor';
    final bg = isBlue ? const Color(0xFFEEF3FF) : _C.mint;
    final accent = isBlue ? _C.blue : _C.teal;
    final deep = isBlue ? _C.blueDeep : _C.mintDeep;
    final iconBg = isBlue ? const Color(0xFFDCE6FF) : const Color(0xFFE5F6F3);
    return _Card(
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(data.title, style: _t(16, FontWeight.w900, _C.ink)),
              ),
              if (data.badge.isNotEmpty)
                _Pill(label: _fa(data.badge), fg: deep, bg: Colors.white),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.sender,
                            style: _t(12.5, FontWeight.w800, _C.ink),
                          ),
                          if (data.senderMeta.isNotEmpty)
                            Text(
                              _fa(data.senderMeta),
                              style: _t(11, FontWeight.w500, _C.faint),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isBlue
                            ? Icons.psychology_outlined
                            : Icons.handshake_outlined,
                        size: 16,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  data.body.isEmpty
                      ? (isBlue
                          ? 'هنوز مشاوری به پرونده‌ات تخصیص داده نشده.'
                          : 'هنوز واسطی به پرونده‌ات تخصیص داده نشده.')
                      : data.body,
                  style: _t(12.5, FontWeight.w500, _C.ink, height: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Cta(
              label: data.cta.isNotEmpty
                  ? data.cta
                  : (isBlue ? 'گفتگو با مشاور' : 'گفتگو با واسط'),
              expand: false,
              arrow: false,
              icon: Icons.chat_bubble_outline_rounded,
              bg: accent,
              onTap: () => _openCompanionChat(context, data),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.data});

  final ApplicantMatch data;

  @override
  Widget build(BuildContext context) {
    final showCta = data.cta.trim().isNotEmpty && data.route.trim().isNotEmpty;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(data.title, style: _t(16, FontWeight.w900, _C.ink)),
              ),
              if (data.badge.isNotEmpty)
                _Pill(
                  label: data.badge,
                  fg: data.hasIntroduction
                      ? _C.green
                      : const Color(0xFF7C6AE8),
                  bg: data.hasIntroduction
                      ? const Color(0xFFE5F8EF)
                      : _C.softLilac,
                  icon: data.hasIntroduction
                      ? Icons.favorite_rounded
                      : Icons.lock_outline_rounded,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.headline,
                      style: _t(14.5, FontWeight.w800, _C.ink, height: 1.45),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.body,
                      style: _t(12.5, FontWeight.w500, _C.muted, height: 1.55),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _PairArt(),
            ],
          ),
          if (showCta) ...[
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Cta(
                label: data.cta,
                expand: false,
                onTap: () => _go(context, data.route),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PairArt extends StatelessWidget {
  const _PairArt();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 92,
      child: Stack(
        children: [
          const Positioned(right: 4, top: 4, child: _Slip(bg: Color(0xFFDDF3EA), fg: Color(0xFF1AAE86))),
          const Positioned(left: 6, top: 16, child: _Slip(bg: Color(0xFFFFE4D4), fg: Color(0xFFE8895C))),
          Positioned(
            left: 42,
            top: 30,
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.favorite_rounded, size: 16, color: Color(0xFFE36B8A)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Slip extends StatelessWidget {
  const _Slip({required this.bg, required this.fg});

  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 72,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_rounded, size: 15, color: fg),
          ),
          const SizedBox(height: 8),
          Container(
            width: 26,
            height: 4,
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 18,
            height: 4,
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.data});

  final ApplicantCourse data;

  @override
  Widget build(BuildContext context) {
    final fraction = data.total > 0 ? (data.done / data.total).clamp(0, 1).toDouble() : _unit(data.percent);
    final lessons = data.total > 0 ? '${_fa(data.done)} درس از ${_fa(data.total)}' : '';
    final percent = data.percent > 0
        ? '${_fa(data.percent)}٪'
        : (data.total > 0 ? '${_fa((fraction * 100).round())}٪' : '');
    final artCaption = data.caption.trim().isEmpty ? 'گفت‌وگو، یک مهارت است.' : data.caption.trim();
    return _Card(
      padding: const EdgeInsets.all(18),
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF5B7CFF), Color(0xFF3D5AFE), Color(0xFF2A46E6)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.eyebrow,
                  style: _t(12, FontWeight.w700, Colors.white.withValues(alpha: 0.82)),
                ),
                const SizedBox(height: 8),
                Text(data.title, style: _t(20, FontWeight.w900, Colors.white, height: 1.4)),
                if (data.meta.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _fa(data.meta),
                    style: _t(12, FontWeight.w500, Colors.white.withValues(alpha: 0.88)),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (lessons.isNotEmpty)
                      Flexible(
                        child: Text(
                          lessons,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(12, FontWeight.w700, Colors.white),
                        ),
                      ),
                    const Spacer(),
                    if (percent.isNotEmpty)
                      Text(percent, style: _t(12, FontWeight.w800, Colors.white)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: fraction.clamp(0, 1).toDouble(),
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    color: _C.cyan,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Cta(
                      label: data.cta,
                      expand: false,
                      arrow: false,
                      icon: Icons.play_arrow_rounded,
                      bg: Colors.white,
                      fg: _C.blueDeep,
                      onTap: () => _go(context, data.route),
                    ),
                    InkWell(
                      onTap: () => _go(context, data.allRoute),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Text(data.allLabel, style: _t(12.5, FontWeight.w700, Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          _CourseArt(caption: artCaption),
        ],
      ),
    );
  }
}

class _CourseArt extends StatelessWidget {
  const _CourseArt({required this.caption});

  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      height: 176,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE6D6), Color(0xFFFFD0B8)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              width: 70,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE7EDF2),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            top: 38,
            left: 14,
            child: Container(
              width: 62,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFD7F6EA),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 50,
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(color: _C.peach, shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
            ),
          ),
          const Positioned(
            bottom: 36,
            left: 0,
            right: 0,
            child: Icon(Icons.menu_book_rounded, color: Colors.white, size: 40),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Text(
              caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: _t(10, FontWeight.w700, const Color(0xFF8A5A42), height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkshopCard extends StatelessWidget {
  const _WorkshopCard({required this.data});

  final ApplicantWorkshop data;

  @override
  Widget build(BuildContext context) {
    return _Card(
      color: const Color(0xFFFFF1E8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (data.badge.isNotEmpty)
                _Pill(label: data.badge, fg: _C.peach, bg: Colors.white),
              const Spacer(),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.quiz_outlined, size: 18, color: _C.peach),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(data.title, style: _t(17, FontWeight.w900, _C.ink, height: 1.4)),
          if (data.detail.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              data.detail,
              style: _t(12.5, FontWeight.w500, _C.muted, height: 1.45),
            ),
          ],
          const SizedBox(height: 16),
          _Cta(
            label: data.cta,
            bg: _C.orange,
            onTap: () => _go(context, data.route),
          ),
        ],
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.data});

  final ApplicantWallet data;

  @override
  Widget build(BuildContext context) {
    return _Card(
      color: _C.mint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(data.title, style: _t(15.5, FontWeight.w900, _C.ink))),
              if (data.badge.isNotEmpty)
                _Pill(
                  label: data.badge,
                  fg: _C.green,
                  bg: Colors.white,
                  icon: Icons.check_rounded,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (data.daysLeft != null)
            Text(
              '${_fa(data.daysLeft)} ${data.daysLabel}',
              style: _t(12, FontWeight.w600, _C.muted),
            ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  _money(data.balance),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(28, FontWeight.w900, _C.mintDeep, height: 1),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(data.balanceLabel, style: _t(12, FontWeight.w600, _C.muted)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Cta(
                  label: data.chargeLabel,
                  bg: _C.teal,
                  arrow: false,
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () => _go(context, data.chargeRoute),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GhostButton(
                  label: data.manageLabel,
                  onTap: () => _go(context, data.manageRoute),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

