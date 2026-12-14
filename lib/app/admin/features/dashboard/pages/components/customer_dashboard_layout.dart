// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/customer_dashboard_layout.dart
//
// داشبورد متقاضی — زبان بصری «افق جانا»
// چیدمان باز، مسیرمحور، تیپوگرافی تحریری، کارت‌های تصویری سینمایی.
// وجود سکشن‌ها و داده همان رجیستری/اندپوینت‌های customer است؛ فقط نمایش نو است.
// قاعدهٔ null حفظ می‌شود: فیلدِ نبوده ساخته نمی‌شود.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart'
    show TicketRecipients, TicketStatuses;
// کارت‌های آزمونِ این سکشن عین کیت مشترکِ «لیست آزمون‌ها»/«آزمون‌های من» است.
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_shared.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_art.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_grid.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';
import 'package:smart_admin_app/shared/free_purchase/pages/free_purchase.dart';
import 'package:smart_admin_app/shared/support_view/pages/support_view.dart'
    show showSupportTicketDialog;
import 'package:smart_admin_app/shared/personality_tests/pages/exam_purchase_gate.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/services/applicant_browse_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_promo_banner.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_twin_scroll.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_staff_story_bar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

class CustomerDashboardLayout extends StatelessWidget {
  const CustomerDashboardLayout({super.key, required this.dashboard});

  final DashboardProvider dashboard;

  DashboardWidgetDef? _def(String key) {
    for (final w
        in dashboard.context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (w.key == key) return w;
    }
    return null;
  }

  /// باکس فقط وقتی ساخته می‌شود که دادهٔ واقعی داشته باشد؛ loading/error
  /// همچنان دیده می‌شوند تا کاربر اسپینر/تلاش دوباره داشته باشد.
  bool _visible(DashboardWidgetDef? def) =>
      def != null && !dashboardWidgetIsEmpty(dashboard, def);

  /// رندرکننده‌های این چیدمان فقط rows را نشان می‌دهند؛ یک payload که فقط
  /// events دارد باکسی پر نمی‌کند.
  bool _visibleRows(DashboardWidgetDef? def) {
    if (!_visible(def)) return false;
    final payload = dashboard.slot(def!.key).as<CustomerPayload>();
    return payload == null || payload.rows.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final quickCards = _def('customer_quick_cards');
    final quickActions = _def('customer_quick_actions');
    final workflow = _def('customer_workflow');
    final staff = _def('my_staff');
    final activities = _def('customer_activities');
    final requests = _def('my_recent_requests');
    final courses = _def('recommended_courses');
    final exams = _def('my_exams');
    final news = _def('customer_news');

    final quickTiles = quickCards == null
        ? const <CustomerListItem>[]
        : dashboard
                  .slot(quickCards.key)
                  .as<CustomerPayload>()
                  ?.quickActions ??
              const <CustomerListItem>[];

    var step = 0;
    Duration stagger() {
      step += 1;
      return Duration(milliseconds: 55 * step);
    }

    // مسیرمحور: هیرو → سفر → میان‌بر → آمار → استوری
    // → یادگیری → کشف (اخبار|متقاضیان) → تیم/فعالیت → درخواست‌ها
    const gap = 28.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardHeroRow(customerScope: true),
        const SizedBox(height: gap),
        if (_visible(workflow)) ...[
          DashReveal(
            delay: stagger(),
            child: _WorkflowStatusPanel(
              def: workflow!,
              slot: dashboard.slot(workflow.key),
            ),
          ),
          const SizedBox(height: gap),
        ],
        if (quickActions != null && quickTiles.isNotEmpty) ...[
          DashReveal(
            delay: stagger(),
            child: _QuickAccessPanel(def: quickActions, actions: quickTiles),
          ),
          const SizedBox(height: gap),
        ],
        if (_visibleRows(quickCards)) ...[
          DashReveal(
            delay: stagger(),
            child: _KpiRow(
              def: quickCards!,
              slot: dashboard.slot(quickCards.key),
            ),
          ),
          const SizedBox(height: gap),
        ],
        DashReveal(delay: stagger(), child: const StaffStoryBar()),
        if (_visibleRows(courses)) ...[
          const SizedBox(height: gap),
          DashReveal(
            delay: stagger(),
            child: _CoursesSection(
              def: courses!,
              slot: dashboard.slot(courses.key),
            ),
          ),
        ],
        if (_visibleRows(exams)) ...[
          const SizedBox(height: gap),
          DashReveal(
            delay: stagger(),
            child: _ExamsSection(def: exams!, slot: dashboard.slot(exams.key)),
          ),
        ],
        const SizedBox(height: gap),
        DashReveal(
          delay: stagger(),
          child: _DiscoverBand(
            news: _visibleRows(news)
                ? _NewsSection(def: news!, slot: dashboard.slot(news.key))
                : null,
            applicants: const _ApplicantsPreviewSection(),
          ),
        ),
        if (_visibleRows(staff) || _visibleRows(activities)) ...[
          const SizedBox(height: gap),
          DashReveal(
            delay: stagger(),
            child: _TwoColumnSection(
              leftTitle: staff?.title ?? 'تیم من',
              rightTitle: activities?.title ?? 'فعالیت‌ها',
              left: _visibleRows(staff)
                  ? _StaffPanel(def: staff!, slot: dashboard.slot(staff.key))
                  : null,
              right: _visibleRows(activities)
                  ? _ActivitiesPanel(
                      def: activities!,
                      slot: dashboard.slot(activities.key),
                    )
                  : null,
            ),
          ),
        ],
        if (_visibleRows(requests)) ...[
          const SizedBox(height: gap),
          DashReveal(
            delay: stagger(),
            child: _RequestsPanel(
              def: requests!,
              slot: dashboard.slot(requests.key),
            ),
          ),
        ],
        const SizedBox(height: 48),
      ],
    );
  }
}

/// باند کشف: اخبار و متقاضیان — دسکتاپ دو ستون، موبایل پشته.
class _DiscoverBand extends StatelessWidget {
  const _DiscoverBand({this.news, required this.applicants});

  final Widget? news;
  final Widget applicants;

  @override
  Widget build(BuildContext context) {
    if (news == null) return applicants;
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1080;
        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              news!,
              const SizedBox(height: 28),
              applicants,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 11, child: news!),
            const SizedBox(width: 22),
            Expanded(flex: 10, child: applicants),
          ],
        );
      },
    );
  }
}

// ============================================================
// 🧰 قطعات مشترک — ظرف‌ها از اسکرین‌شات، رنگ‌ها از تم
// ============================================================

/// لحن یک آیتم: آیکن + رنگِ تم. رنگ همیشه از `DashPalette` ساخته می‌شود.
class _Tone {
  const _Tone(this.icon, this.color);
  final IconData icon;
  final Color color;
}

/// آیکن + ایندکس طیف تم — رنگ ثابت نیست؛ در runtime از پالت تم خوانده می‌شود.
typedef _ToneSpec = (IconData icon, int spectrum);

const Map<String, _ToneSpec> _keyToneSpecs = {
  'my_courses': (Icons.school_rounded, 3),
  'my_exams': (Icons.assignment_rounded, 5),
  'smart_searches': (Icons.search_rounded, 0),
  'my_requests': (Icons.article_rounded, 4),
  'my_introductions': (Icons.people_alt_rounded, 1),
  'profile': (Icons.person_rounded, 0),
  'wallet': (Icons.account_balance_wallet_rounded, 3),
  'support': (Icons.support_agent_rounded, 2),
  'courses': (Icons.school_rounded, 3),
  'news': (Icons.newspaper_rounded, 2),
  'exams': (Icons.assignment_rounded, 5),
  'subscriptions': (Icons.diamond_rounded, 6),
  'workflow': (Icons.route_rounded, 4),
  'mediator': (Icons.people_alt_rounded, 0),
  'counselor': (Icons.psychology_alt_rounded, 6),
  'clinical': (Icons.medical_information_rounded, 5),
  'course': (Icons.school_rounded, 0),
  'exam': (Icons.assignment_rounded, 5),
  'request': (Icons.article_rounded, 4),
  'document': (Icons.description_rounded, 6),
  'search': (Icons.search_rounded, 0),
};

/// کاشی دسترسی سریع از عنوانِ منو ساخته می‌شود؛ رنگ از طیف تم می‌آید.
const List<(String, _ToneSpec, String)> _tileStyles = [
  ('دوره', (Icons.school_rounded, 3), 'مشاهده و ادامهٔ دوره‌ها'),
  ('آزمون', (Icons.assignment_rounded, 5), 'شرکت در آزمون‌های شخصیت'),
  ('اخبار', (Icons.newspaper_rounded, 2), 'تازه‌ترین اخبار و مطالب'),
  ('اشتراک', (Icons.diamond_rounded, 6), 'مدیریت اشتراک‌ها'),
  ('همسان', (Icons.favorite_rounded, 1), 'تکمیل فرم همسان‌گزینی'),
  ('تناقض', (Icons.fact_check_rounded, 4), 'رفع تناقض‌ها با هوش مصنوعی'),
  ('پرونده', (Icons.folder_open_rounded, 0), 'مشاهده پرونده من'),
  ('جستجو', (Icons.search_rounded, 0), 'یافتن فرصت‌های متناسب'),
  ('درخواست', (Icons.article_rounded, 4), 'پیگیری درخواست‌های من'),
  ('معرفی', (Icons.people_alt_rounded, 1), 'مشاهده معرفی‌های دریافتی'),
  ('پرداخت', (Icons.credit_card_rounded, 3), 'مدیریت پرداخت‌ها'),
  ('کیف', (Icons.account_balance_wallet_rounded, 3), 'مانده و گردش کیف پول'),
  ('پروفایل', (Icons.person_rounded, 0), 'ویرایش اطلاعات شخصی'),
  ('پشتیبانی', (Icons.support_agent_rounded, 2), 'ارتباط با تیم پشتیبانی'),
];

/// واحدِ عددِ کارت آماری — کلمهٔ فارسیِ همان کلید؛ کلیدِ تازه بی‌واحد می‌ماند.
const Map<String, String> _kpiUnits = {
  'my_courses': 'دوره',
  'my_exams': 'آزمون',
  'smart_searches': 'جستجو',
  'my_requests': 'درخواست',
  'my_introductions': 'معرفی',
};

_Tone _toneFromSpec(BuildContext context, _ToneSpec spec) {
  final pal = DashPalette.of(context);
  return _Tone(spec.$1, pal.tone(spec.$2));
}

/// لحن و توضیح یک کاشی/کارت از کلید و عنوانش — رنگ از تم.
(_Tone tone, String hint) _tileStyle(
  BuildContext context,
  String key,
  String title,
) {
  final byKey = _keyToneSpecs[key];
  if (byKey != null) {
    return (_toneFromSpec(context, byKey), _hintFor(title).$2);
  }
  for (final entry in _tileStyles) {
    if (title.contains(entry.$1)) {
      return (_toneFromSpec(context, entry.$2), entry.$3);
    }
  }
  final pal = DashPalette.of(context);
  return (_Tone(Icons.dashboard_rounded, pal.primary), '');
}

_Tone _toneForKey(BuildContext context, String key, {IconData? fallbackIcon}) {
  final spec = _keyToneSpecs[key];
  if (spec != null) return _toneFromSpec(context, spec);
  final pal = DashPalette.of(context);
  return _Tone(
    fallbackIcon ?? Icons.circle_outlined,
    pal.tone(key.hashCode.abs()),
  );
}

(String, String) _hintFor(String title) {
  for (final (match, _, hint) in _tileStyles) {
    if (title.contains(match)) return (match, hint);
  }
  return (title, '');
}

Color _pale(Color accent) => accent.withValues(alpha: 0.12);

BoxDecoration _panel(
  BuildContext context, {
  Color? color,
  double radius = 20,
  Color? borderColor,
  Color? accent,
  bool airy = false,
}) {
  final pal = DashPalette.of(context);
  final a = accent ?? pal.primary;
  final r = radius >= 28 ? DashTokens.radiusXl : (radius >= 24 ? DashTokens.radiusLg : radius.toDouble());
  if (airy) {
    return BoxDecoration(
      color: color ?? pal.card.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(r),
      border: Border.all(
        color: borderColor ?? a.withValues(alpha: 0.1),
      ),
    );
  }
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(r),
    border: Border.all(
      color: borderColor ??
          Color.alphaBlend(
            a.withValues(alpha: 0.1),
            pal.hairline.withValues(alpha: 0.7),
          ),
    ),
    boxShadow: [
      BoxShadow(
        color: a.withValues(alpha: 0.08),
        blurRadius: 28,
        offset: const Offset(0, 14),
        spreadRadius: -10,
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.03),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ],
    gradient: color == null
        ? LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color.alphaBlend(a.withValues(alpha: 0.05), pal.card),
              pal.card,
              Color.alphaBlend(pal.secondary.withValues(alpha: 0.03), pal.card),
            ],
            stops: const [0, 0.5, 1],
          )
        : null,
  );
}

/// مربع آیکن‌دار تصویر: پیش‌فرض پس‌زمینهٔ روشنِ همان رنگ و آیکن پررنگ؛
/// `filled` همان رنگ را پُر می‌کند و آیکن سفید می‌نشیند (KPI و دسترسی سریع).
class _IconSquare extends StatelessWidget {
  const _IconSquare({
    required this.tone,
    this.size = 48,
    this.radius = 14,
    this.filled = false,
  });

  final _Tone tone;
  final double size;
  final double radius;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? tone.color : _pale(tone.color),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: filled
            ? [
                BoxShadow(
                  color: tone.color.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Icon(
        tone.icon,
        size: size * 0.46,
        color: filled ? Colors.white : tone.color,
      ),
    );
  }
}

/// سرِ تحریری بخش‌ها — خط تأکید رنگی، تیتر قوی، لینک مشاهده همه.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accent,
    this.onViewAll,
    this.viewAllLabel = 'مشاهده همه',
    this.viewAllPill = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accent;
  final VoidCallback? onViewAll;
  final String viewAllLabel;
  final bool viewAllPill;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final a = accent ?? pal.primary;
    final compact = MediaQuery.sizeOf(context).width < 520;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: a.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, size: 15, color: a),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          compact ? 18 : 22,
                          FontWeight.w900,
                          pal.ink,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: compact ? 36 : 48,
                  height: 3.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: LinearGradient(
                      colors: [a, a.withValues(alpha: 0.15)],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    compact ? 12 : 13,
                    FontWeight.w500,
                    pal.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          if (onViewAll case final onTap?) ...[
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: compact ? 11 : 14,
                  vertical: compact ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: viewAllPill || compact
                      ? a.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: a.withValues(alpha: viewAllPill || compact ? 0.22 : 0),
                  ),
                ),
                child: _ViewAllLabel(label: viewAllLabel, color: a),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// برچسب «مشاهده همه» + فلشِ سمت چپش (جهتِ خواندنِ راست‌به‌چپ).
class _ViewAllLabel extends StatelessWidget {
  const _ViewAllLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AdminText.ts(12.5, FontWeight.w700, color)),
        const SizedBox(width: 4),
        Icon(Icons.keyboard_arrow_left_rounded, size: 16, color: color),
      ],
    );
  }
}

/// بدنهٔ وضعیت‌دار یک ویت: loading/error همان‌جا؛ خالی = هیچ (باکسِ خالی
/// ساخته نمی‌شود و ردیف به باکسِ همسایه می‌رسد).
Widget _slotBody(
  BuildContext context,
  DashboardProvider dashboard,
  DashboardWidgetDef def,
  WidgetSlot slot,
  Widget Function(CustomerPayload payload) ready,
) {
  if (slot.isLoading || slot.status == SlotStatus.idle) {
    return const WidgetLoadingState();
  }
  if (slot.hasError) {
    return WidgetErrorState(
      message: slot.error,
      onRetry: () => dashboard.retry(def.key),
    );
  }
  final payload = slot.as<CustomerPayload>();
  if (payload == null || payload.rows.isEmpty) return const SizedBox.shrink();
  return ready(payload);
}

void _open(BuildContext context, String? route) {
  final target = route?.trim() ?? '';
  if (target.isEmpty) return;
  context.go(target);
}

/// نقشِ کارت هم‌تیمی → گیرندهٔ تیکت. سامانه فقط واسط و مشاور را به پرونده
/// وصل می‌کند (`RECIPIENT_CASE_FIELD`)؛ بالینی گیرندهٔ تیکتی ندارد، پس `null`
/// می‌ماند و دکمهٔ «ارسال پیام» برایش ساخته نمی‌شود.
String? _staffChatRecipient(String roleKey) => switch (roleKey) {
  'mediator' => TicketRecipients.mediator,
  'counselor' => TicketRecipients.counselor,
  _ => null,
};

/// «ارسال پیام»ِ کارت هم‌تیمی. گفت‌وگوی خصوصیِ این سامانه یک تیکتِ باز با
/// همان گیرنده است (`/customer-dashboard/private-chat?ticketId=`)، پس:
///  • گفت‌وگوی فعالِ واسط/مشاور هست → همان باز می‌شود؛
///  • نیست → دیالوگ «ایجاد تیکت» با گیرندهٔ همین نقش باز می‌شود و بعد از
///    ساخت، مستقیم وارد گفت‌وگوی همان تیکت می‌رویم (عین صفحهٔ پشتیبانی).
Future<void> _openStaffChat(BuildContext context, String recipient) async {
  final service = SupportService();
  int? openTicketId;
  try {
    final paged = await service.listTickets(
      recipient: recipient,
      pageSize: 10,
    );
    for (final ticket in paged.results) {
      // گفت‌وگوی فعال = نه بسته نه حل‌شده؛ ردیف‌های مرتب‌شده از سرور می‌آیند.
      if (ticket.isClosed || ticket.status == TicketStatuses.resolved) continue;
      openTicketId = ticket.id;
      break;
    }
  } catch (_) {
    // فهرست نرسید؛ همان مسیرِ «تیکت تازه» کاربر را بی‌پاسخ نمی‌گذارد.
  }
  if (!context.mounted) return;
  if (openTicketId != null) {
    context.go('/customer-dashboard/private-chat?ticketId=$openTicketId');
    return;
  }
  final created = await showSupportTicketDialog(context, recipient: recipient);
  if (created == null || !context.mounted) return;
  context.go('/customer-dashboard/private-chat?ticketId=${created.id}');
}

/// «۲ ساعت پیش» — فاصلهٔ نسبی از تاریخ ISO همان رکورد؛ تاریخِ بی‌فرمت
/// هرگز خام نمایش داده نمی‌شود و اسلات خالی هم نمی‌ماند (jalali می‌آید).
String _relativeTime(String? iso, String jalaliFallback) {
  final parsed = iso == null ? null : DateTime.tryParse(iso);
  if (parsed == null) return jalaliFallback;
  final diff = DateTime.now().difference(parsed.toLocal());
  String ago(String unit) => '${NumberHelper.toPersian(unit)} پیش';
  if (diff.inMinutes < 1) return 'همین حالا';
  if (diff.inMinutes < 60) return ago('${diff.inMinutes} دقیقه');
  if (diff.inHours < 24) return ago('${diff.inHours} ساعت');
  if (diff.inDays < 30) return ago('${diff.inDays} روز');
  return jalaliFallback;
}

// ============================================================
// 1️⃣ ردیف کارت‌های آماری (دوره‌ها ۶ · آزمون‌ها ۴ · جستجو ۱۲ …)
// ============================================================

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    return _slotBody(context, dashboard, def, slot, (payload) {
      // «جلسات من» از ردیف کارت‌ها برداشته شده (تصمیم کاربر).
      final rows = payload.rows
          .where((row) => row.key != 'my_sessions')
          .toList();
      if (rows.isEmpty) return const SizedBox.shrink();
      final persona = DashPersona.resolve(context, dashboard.context);
      final pal = DashPalette.of(context);
      final used = <int>{};
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: Icons.auto_graph_rounded,
            title: 'نمای کلی مسیر شما',
            subtitle: 'دوره‌ها، آزمون‌ها و درخواست‌ها در یک نگاه',
            accent: persona.accent,
          ),
          DashboardTwinScroll(
            itemCount: rows.length,
            itemHeight: 168,
            itemBuilder: (index) {
              var colorIndex =
                  rows[index].key.hashCode.abs() % pal.spectrum.length;
              while (used.contains(colorIndex) &&
                  used.length < pal.spectrum.length) {
                colorIndex = (colorIndex + 1) % pal.spectrum.length;
              }
              used.add(colorIndex);
              return KeyedSubtree(
                key: ValueKey('customer-kpi-${rows[index].key}'),
                child: _KpiCard(
                  row: rows[index],
                  accent: pal.tone(colorIndex),
                ),
              );
            },
          ),
        ],
      );
    });
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.row, required this.accent});

  final CustomerListItem row;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final (tone, _) = _tileStyle(context, row.key, row.title);
    // کارت‌های KPI متقاضی لینک ندارند (تصمیم کاربر: فقط عدد، نه ناوبری).
    final unit = _kpiUnits[row.key] ?? '';
    return DashMetricCard(
      label: row.title,
      value: row.trailing.isEmpty ? '—' : row.trailing,
      unit: unit,
      icon: tone.icon,
      accent: accent,
    );
  }
}

// ============================================================
// 2️⃣ مسیر آشنایی شما (stepper افقی + نوارِ قدم بعدی)
// ============================================================

/// ابعادِ ثابتِ ردیفِ مراحل — قطر دایره، هالهٔ مرحلهٔ جاری و عرضِ هر گره.
abstract final class _JourneyMetrics {
  static const double dot = 52;
  static const double halo = 68;
  static const double nodeWidth = 104;
  static const double linkWidth = 22;
  static const double mobileBreakpoint = 640;

  /// flexِ همان اعداد وقتی ردیف کشیده می‌شود (نسبتِ مرحله به خطِ اتصال).
  static const int nodeFlex = 104;
  static const int linkFlex = 22;
}

/// «مسیر آشنایی شما» — کارت سفر با حلقهٔ پیشرفت، مسیر افقی/عمودی، و CTA قدم بعدی.
class _WorkflowStatusPanel extends StatelessWidget {
  const _WorkflowStatusPanel({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    if (slot.isLoading) return const WidgetLoadingState();
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => dashboard.retry(def.key),
      );
    }
    final wf = slot.as<CustomerPayload>()?.workflow;
    if (wf == null || wf.stages.isEmpty) return const SizedBox.shrink();
    final persona = DashPersona.resolve(context, dashboard.context);
    final accent = persona.accent;
    final next = wf.nextStep;
    final pal = DashPalette.of(context);
    final deep = Color.lerp(accent, Colors.black, 0.42)!;
    final glow = Color.lerp(accent, persona.secondary, 0.35)!;

    return Container(
      key: const ValueKey('customer-workflow-panel'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DashTokens.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.lerp(accent, deep, 0.18)!,
            Color.lerp(glow, deep, 0.22)!,
            deep,
          ],
          stops: const [0.0, 0.48, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.28),
            blurRadius: 36,
            offset: const Offset(0, 18),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.85, -0.6),
                    radius: 1.1,
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: -40,
            bottom: -50,
            child: IgnorePointer(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _JourneyHeader(
                  title: def.title,
                  wf: wf,
                  accent: accent,
                  onDark: true,
                ),
                const SizedBox(height: 18),
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 16, 14, 12),
                  decoration: BoxDecoration(
                    color: pal.card.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: _JourneyTrack(stages: wf.stages, accent: accent),
                ),
                if (next != null) ...[
                  const SizedBox(height: 16),
                  _JourneyNextStep(step: next, accent: accent),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// سرِ باکس: آیکن + عنوان/زیرعنوان و حلقهٔ پیشرفت درصدی.
class _JourneyHeader extends StatelessWidget {
  const _JourneyHeader({
    required this.title,
    required this.wf,
    required this.accent,
    this.onDark = false,
  });

  final String title;
  final CustomerWorkflowStatus wf;
  final Color accent;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final titleColor = onDark ? Colors.white : pal.ink;
    final subColor = onDark
        ? Colors.white.withValues(alpha: 0.78)
        : pal.muted;
    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: onDark ? 0.16 : 0.0),
            gradient: onDark
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, Color.lerp(accent, pal.deep, 0.28)!],
                  ),
            borderRadius: BorderRadius.circular(18),
            border: onDark
                ? Border.all(color: Colors.white.withValues(alpha: 0.28))
                : null,
            boxShadow: onDark
                ? null
                : [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.38),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                      spreadRadius: -2,
                    ),
                  ],
          ),
          child: const Icon(Icons.route_rounded, size: 26, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(20, FontWeight.w900, titleColor),
              ),
              const SizedBox(height: 5),
              Text(
                'مراحل پرونده‌ات را دنبال کن و قدم بعدی را بشناس',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w500,
                  subColor,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final progress = _JourneyProgress(
      wf: wf,
      accent: accent,
      onDark: onDark,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              const SizedBox(height: 18),
              Center(child: progress),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            const SizedBox(width: 18),
            progress,
          ],
        );
      },
    );
  }
}

/// حلقهٔ پیشرفت + برچسب مراحل تکمیل‌شده.
class _JourneyProgress extends StatelessWidget {
  const _JourneyProgress({
    required this.wf,
    required this.accent,
    this.onDark = false,
  });

  final CustomerWorkflowStatus wf;
  final Color accent;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final value = (wf.percent.clamp(0, 100)) / 100.0;
    final ring = onDark ? Colors.white : accent;
    final label = onDark ? Colors.white.withValues(alpha: 0.72) : pal.muted;
    final ink = onDark ? Colors.white : pal.ink;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 16, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: onDark
            ? Colors.white.withValues(alpha: 0.12)
            : null,
        gradient: onDark
            ? null
            : LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  pal.wash(accent, 0.22),
                  pal.wash(accent, 0.06),
                  pal.card,
                ],
              ),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.22)
              : pal.borderOf(accent, 0.28),
        ),
        boxShadow: onDark
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    backgroundColor: ring.withValues(alpha: 0.18),
                    valueColor: AlwaysStoppedAnimation(ring),
                  ),
                ),
                Text(
                  NumberHelper.toPersian('${wf.percent}٪'),
                  style: AdminText.ts(15, FontWeight.w900, ring),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پیشرفت مسیر',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12, FontWeight.w700, label),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberHelper.toPersian(
                    '${wf.doneCount} از ${wf.totalCount} مرحله',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(14, FontWeight.w900, ink),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: ring.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation(ring),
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

/// مسیر مراحل — دسکتاپ افقی؛ موبایل عمودی و لمس‌پذیر.
class _JourneyTrack extends StatelessWidget {
  const _JourneyTrack({required this.stages, required this.accent});

  final List<CustomerWorkflowStage> stages;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < _JourneyMetrics.mobileBreakpoint;
        if (mobile) {
          return Column(
            key: const ValueKey('customer-workflow-track'),
            children: [
              for (final (index, stage) in stages.indexed)
                _JourneyMobileStep(
                  stage: stage,
                  number: index + 1,
                  accent: accent,
                  isLast: index == stages.length - 1,
                  previousDone: index == 0 ? true : stages[index - 1].isDone,
                ),
            ],
          );
        }

        final needed =
            stages.length * _JourneyMetrics.nodeWidth +
            (stages.length - 1) * _JourneyMetrics.linkWidth;
        final stretch = constraints.maxWidth >= needed;

        final children = <Widget>[];
        for (final (index, stage) in stages.indexed) {
          if (index > 0) {
            final link = _JourneyLink(
              done: stages[index - 1].isDone,
              accent: accent,
            );
            children.add(
              stretch
                  ? Expanded(flex: _JourneyMetrics.linkFlex, child: link)
                  : SizedBox(width: _JourneyMetrics.linkWidth, child: link),
            );
          }
          final node = _JourneyNode(
            stage: stage,
            number: index + 1,
            accent: accent,
          );
          children.add(
            stretch
                ? Expanded(flex: _JourneyMetrics.nodeFlex, child: node)
                : SizedBox(width: _JourneyMetrics.nodeWidth, child: node),
          );
        }

        final row = Row(
          key: const ValueKey('customer-workflow-track'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
        if (stretch) return row;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: row,
        );
      },
    );
  }
}

/// مرحلهٔ عمودی موبایل — دایره + خط اتصال + کارت عنوان.
class _JourneyMobileStep extends StatelessWidget {
  const _JourneyMobileStep({
    required this.stage,
    required this.number,
    required this.accent,
    required this.isLast,
    required this.previousDone,
  });

  final CustomerWorkflowStage stage;
  final int number;
  final Color accent;
  final bool isLast;
  final bool previousDone;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final route = stage.route ?? '';
    final tappable = stage.isCurrent && route.isNotEmpty;
    final ink = stage.isCurrent
        ? accent
        : (stage.isDone ? pal.ink : pal.muted);

    final card = Container(
      margin: EdgeInsetsDirectional.only(bottom: isLast ? 0 : 4),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: stage.isCurrent
            ? pal.wash(accent, 0.14)
            : (stage.isDone ? pal.wash(accent, 0.05) : pal.card),
        border: Border.all(
          color: stage.isCurrent
              ? pal.borderOf(accent, 0.4)
              : pal.borderOf(accent, 0.12),
          width: stage.isCurrent ? 1.4 : 1,
        ),
        boxShadow: stage.isCurrent
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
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
                Text(
                  stage.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(13.5, FontWeight.w800, ink),
                ),
                const SizedBox(height: 4),
                Text(
                  stage.isCurrent
                      ? 'مرحله فعلی'
                      : (stage.isDone ? 'انجام‌شده' : 'پیش رو'),
                  style: AdminText.ts(
                    11,
                    FontWeight.w700,
                    stage.isCurrent
                        ? accent
                        : (stage.isDone
                            ? Color.lerp(accent, pal.success, 0.35)!
                            : pal.muted),
                  ),
                ),
              ],
            ),
          ),
          if (tappable)
            Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: accent),
        ],
      ),
    );

    Widget body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 44,
          child: Column(
            children: [
              _JourneyDot(stage: stage, number: number, accent: accent),
              if (!isLast)
                Container(
                  width: 3,
                  height: 28,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: previousDone && (stage.isDone || stage.isCurrent)
                          ? [accent, accent.withValues(alpha: 0.35)]
                          : [
                              pal.hairline,
                              pal.hairline.withValues(alpha: 0.4),
                            ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: card),
      ],
    );

    if (stage.detail.isNotEmpty) {
      body = Tooltip(message: stage.detail, preferBelow: false, child: body);
    }
    if (!tappable) return body;
    return GestureDetector(
      onTap: () => _open(context, route),
      behavior: HitTestBehavior.opaque,
      child: body,
    );
  }
}

class _JourneyDot extends StatelessWidget {
  const _JourneyDot({
    required this.stage,
    required this.number,
    required this.accent,
  });

  final CustomerWorkflowStage stage;
  final int number;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    if (stage.isDone) {
      return Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [accent, Color.lerp(accent, Colors.black, 0.18)!],
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
      );
    }
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pal.card,
        border: Border.all(
          color: stage.isCurrent ? accent : pal.hairline,
          width: stage.isCurrent ? 2.4 : 1.6,
        ),
        boxShadow: stage.isCurrent
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Text(
        NumberHelper.toPersian('$number'),
        style: AdminText.ts(
          13,
          FontWeight.w800,
          stage.isCurrent ? accent : pal.muted,
        ),
      ),
    );
  }
}

/// خطِ اتصالِ دو مرحله؛ هم‌قدِ دایرهٔ هاله‌دار تا وسطش رویِ وسطِ دایره بیفتد.
class _JourneyLink extends StatelessWidget {
  const _JourneyLink({required this.done, required this.accent});

  final bool done;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return SizedBox(
      height: _JourneyMetrics.halo,
      child: Center(
        child: Container(
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: done
                ? LinearGradient(
                    colors: [
                      accent.withValues(alpha: 0.25),
                      accent,
                      accent.withValues(alpha: 0.25),
                    ],
                  )
                : null,
            color: done ? null : pal.hairline,
          ),
        ),
      ),
    );
  }
}

/// یک مرحلهٔ افقی دسکتاپ: دایره + عنوان + برچسب وضعیت.
class _JourneyNode extends StatelessWidget {
  const _JourneyNode({
    required this.stage,
    required this.number,
    required this.accent,
  });

  final CustomerWorkflowStage stage;
  final int number;
  final Color accent;

  Widget _circle(BuildContext context) {
    final pal = DashPalette.of(context);
    if (stage.isDone) {
      return Container(
        width: _JourneyMetrics.dot,
        height: _JourneyMetrics.dot,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, Color.lerp(accent, Colors.black, 0.16)!],
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.38),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.check_rounded, size: 24, color: Colors.white),
      );
    }
    final current = stage.isCurrent;
    final circle = Container(
      width: _JourneyMetrics.dot,
      height: _JourneyMetrics.dot,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pal.card,
        border: Border.all(
          color: current ? accent : pal.hairline,
          width: current ? 2.8 : 1.8,
        ),
        boxShadow: current
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.26),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Text(
        NumberHelper.toPersian('$number'),
        style: AdminText.ts(
          18,
          FontWeight.w900,
          current ? accent : pal.muted,
        ),
      ),
    );
    if (!current) return circle;
    return Container(
      width: _JourneyMetrics.halo,
      height: _JourneyMetrics.halo,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accent.withValues(alpha: 0.22),
            accent.withValues(alpha: 0.02),
          ],
        ),
      ),
      child: circle,
    );
  }

  Widget _status(BuildContext context) {
    final pal = DashPalette.of(context);
    if (stage.isCurrent) {
      return Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: 0.18),
              accent.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Text(
          'مرحله فعلی',
          style: AdminText.ts(11, FontWeight.w800, accent),
        ),
      );
    }
    return Text(
      stage.isDone ? 'انجام‌شده' : 'پیش رو',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AdminText.ts(11.5, FontWeight.w600, pal.muted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final route = stage.route ?? '';
    final tappable = stage.isCurrent && route.isNotEmpty;
    Widget node = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _JourneyMetrics.halo,
          child: Center(child: _circle(context)),
        ),
        const SizedBox(height: 12),
        Text(
          stage.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(
            12.5,
            FontWeight.w800,
            stage.isCurrent ? accent : pal.ink,
          ),
        ),
        const SizedBox(height: 6),
        Center(child: _status(context)),
      ],
    );
    if (stage.detail.isNotEmpty) {
      node = Tooltip(message: stage.detail, preferBelow: false, child: node);
    }
    if (!tappable) return node;
    return GestureDetector(
      onTap: () => _open(context, route),
      behavior: HitTestBehavior.opaque,
      child: node,
    );
  }
}

/// نوارِ پایین: «قدم بعدی» با سطح شیشه‌ای روشن روی کارت سفر.
class _JourneyNextStep extends StatelessWidget {
  const _JourneyNextStep({required this.step, required this.accent});

  final CustomerWorkflowNextStep step;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Container(
      key: const ValueKey('customer-workflow-next-step'),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 16, 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            Colors.white.withValues(alpha: 0.2),
            Color.lerp(accent, pal.secondary, 0.4)!.withValues(alpha: 0.55),
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final stack = c.maxWidth < 480;
          final text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'قدم بعدی',
                style: AdminText.ts(
                  11.5,
                  FontWeight.w700,
                  Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                step.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(16, FontWeight.w900, Colors.white),
              ),
              if (step.hint.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  step.hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    12,
                    FontWeight.w500,
                    Colors.white.withValues(alpha: 0.86),
                    height: 1.4,
                  ),
                ),
              ],
            ],
          );
          final icon = Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
            child: const Icon(
              Icons.rocket_launch_rounded,
              size: 24,
              color: Colors.white,
            ),
          );
          final action = step.hasAction
              ? _JourneyActionButton(
                  label: step.actionLabel ?? 'ادامه',
                  route: step.actionRoute!,
                  accent: accent,
                  onDark: true,
                )
              : null;

          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: 12),
                    Expanded(child: text),
                  ],
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  action,
                ],
              ],
            );
          }
          return Row(
            children: [
              icon,
              const SizedBox(width: 14),
              Expanded(child: text),
              if (action != null) ...[const SizedBox(width: 12), action],
            ],
          );
        },
      ),
    );
  }
}

class _JourneyActionButton extends StatelessWidget {
  const _JourneyActionButton({
    required this.label,
    required this.route,
    required this.accent,
    this.onDark = false,
  });

  final String label;
  final String route;
  final Color accent;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('customer-workflow-action'),
      onTap: () => _open(context, route),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 18,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: onDark ? Colors.white : accent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: onDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                13.5,
                FontWeight.w800,
                onDark ? accent : Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.keyboard_arrow_left_rounded,
              size: 20,
              color: onDark ? accent : Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 3️⃣ دسترسی سریع (پنج کاشیِ ثابتِ سروری، یک ردیف)
// ============================================================

class _QuickAccessPanel extends StatelessWidget {
  const _QuickAccessPanel({required this.def, required this.actions});

  final DashboardWidgetDef def;
  final List<CustomerListItem> actions;

  /// سقفِ کاشی = یک ردیف (تصمیم کاربر: پنج دکمهٔ کنارِ هم).
  static const int tileCount = 5;

  /// کاشی‌ها عیناً همان میان‌برهای `customer_quick_cards` اند؛ منو جایگزین
  /// نمی‌شود و ترتیب/عنوان/قفل را سرور می‌گوید. «پروندهٔ من» بی‌`route`
  /// می‌آید (همراه `locked_message`) وقتی متقاضی به آن مرحله نرسیده باشد.
  List<_QuickTileData> _tiles(BuildContext context) {
    final picked = <_QuickTileData>[];
    final seen = <String>{};
    for (final action in actions) {
      final name = action.title.trim();
      if (name.isEmpty || !seen.add(name)) continue;
      final (tone, hint) = _tileStyle(context, action.key, name);
      picked.add(
        _QuickTileData(
          title: name,
          url: action.route ?? '',
          key: action.key,
          tone: tone,
          hint: hint,
          lockedMessage: (action.data['locked_message'] ?? '').toString(),
        ),
      );
      if (picked.length == tileCount) break;
    }
    return picked;
  }

  List<_QuickTileData> _colorize(BuildContext context, List<_QuickTileData> picked) {
    final pal = DashPalette.of(context);
    final used = <int>{};
    final out = <_QuickTileData>[];
    for (final (index, tile) in picked.indexed) {
      var colorIndex = index;
      while (used.contains(colorIndex) && used.length < pal.spectrum.length) {
        colorIndex = (colorIndex + 1) % pal.spectrum.length;
      }
      used.add(colorIndex);
      out.add(
        _QuickTileData(
          title: tile.title,
          url: tile.url,
          key: tile.key,
          tone: _Tone(tile.tone.icon, pal.tone(colorIndex)),
          hint: tile.hint,
          lockedMessage: tile.lockedMessage,
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final tiles = _colorize(context, _tiles(context));
    if (tiles.isEmpty) return const SizedBox.shrink();
    final persona = DashPersona.resolve(
      context,
      context.watch<DashboardProvider>().context,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.bolt_rounded,
          title: def.title.isEmpty ? 'دسترسی سریع' : def.title,
          subtitle: 'میان‌برهای روزمره مسیر آشنایی — یک لمس تا مقصد',
          accent: persona.accent,
        ),
        DashboardTwinScroll(
          itemCount: tiles.length,
          itemHeight: _QuickAccessTile.height,
          maxColumnsDesktop: _QuickAccessPanel.tileCount,
          itemBuilder: (index) => KeyedSubtree(
            key: ValueKey('customer-quick-${tiles[index].title}'),
            child: _QuickAccessTile(tile: tiles[index]),
          ),
        ),
      ],
    );
  }
}

class _QuickTileData {
  const _QuickTileData({
    required this.title,
    required this.url,
    this.key = '',
    required this.tone,
    this.hint = '',
    this.lockedMessage = '',
  });
  final String title;
  final String url;
  final String key;
  final _Tone tone;
  final String hint;

  /// پیامِ قفل — فقط از `locked_message`ِ سرور پر می‌شود؛ کلاینت چیزی
  /// نمی‌سازد. بی‌متن، کاشیِ بی‌مسیر فقط بی‌اقدام است.
  final String lockedMessage;
}

class _QuickAccessTile extends StatefulWidget {
  const _QuickAccessTile({required this.tile});

  static const double height = 104;

  final _QuickTileData tile;

  @override
  State<_QuickAccessTile> createState() => _QuickAccessTileState();
}

class _QuickAccessTileState extends State<_QuickAccessTile> {
  bool _hovered = false;

  void _tap(BuildContext context) {
    final tile = widget.tile;
    if (tile.url.isNotEmpty) {
      _open(context, tile.url);
      return;
    }
    if (tile.lockedMessage.isEmpty) return;
    ToastService().showErrorGlobal(tile.lockedMessage);
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final tone = tile.tone;
    final hint = tile.hint;
    final locked = tile.url.isEmpty;
    final pal = DashPalette.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => _tap(context),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: _QuickAccessTile.height,
          alignment: Alignment.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashTokens.radiusMd),
            border: Border.all(
              color: pal.borderOf(tone.color, _hovered ? 0.5 : 0.2),
              width: _hovered ? 1.4 : 1,
            ),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                pal.wash(tone.color, 0.22),
                pal.wash(tone.color, 0.06),
                pal.card,
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
            boxShadow: _hovered
                ? DashTokens.floatLift(context, tone.color)
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tone.color,
                      Color.lerp(tone.color, pal.deep, 0.24)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: tone.color.withValues(alpha: _hovered ? 0.42 : 0.3),
                      blurRadius: _hovered ? 16 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(
                  locked ? Icons.lock_rounded : tone.icon,
                  size: 22,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tile.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(13.5, FontWeight.w800, pal.ink),
                    ),
                    if (hint.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(11, FontWeight.w500, pal.muted),
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pal.wash(tone.color, _hovered ? 0.2 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  locked
                      ? Icons.lock_rounded
                      : Icons.arrow_back_ios_new_rounded,
                  size: 12,
                  color: locked ? pal.muted : tone.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 4️⃣ «واسط و مشاور من» کنار «آخرین فعالیت‌های من»
// ============================================================

/// دو پنل تمام‌عرض با تب — دیگر کنار هم نیستند.
class _TwoColumnSection extends StatefulWidget {
  const _TwoColumnSection({
    this.right,
    this.left,
    this.leftTitle = 'تیم من',
    this.rightTitle = 'فعالیت‌ها',
  });

  final Widget? right;
  final Widget? left;
  final String leftTitle;
  final String rightTitle;

  @override
  State<_TwoColumnSection> createState() => _TwoColumnSectionState();
}

class _TwoColumnSectionState extends State<_TwoColumnSection> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final right = widget.right;
    final left = widget.left;
    if (right == null && left == null) return const SizedBox.shrink();
    if (right == null || left == null) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: 16),
        child: right ?? left!,
      );
    }

    final pal = DashPalette.of(context);
    final titles = [widget.leftTitle, widget.rightTitle];
    final bodies = [left, right];
    final icons = [
      Icons.groups_rounded,
      Icons.history_toggle_off_rounded,
    ];
    final accents = [pal.primary, pal.info];

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  pal.wash(pal.primary, 0.16),
                  pal.wash(pal.secondary, 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: pal.borderOf(pal.primary, 0.26)),
              boxShadow: [
                BoxShadow(
                  color: pal.primary.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < 2; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          gradient: _tab == i
                              ? LinearGradient(
                                  colors: [
                                    accents[i],
                                    Color.lerp(accents[i], pal.deep, 0.18)!,
                                  ],
                                )
                              : null,
                          color: _tab == i ? null : Colors.transparent,
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: _tab == i
                              ? [
                                  BoxShadow(
                                    color: accents[i].withValues(alpha: 0.32),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[i],
                              size: 16,
                              color: _tab == i ? Colors.white : pal.muted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                titles[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AdminText.ts(
                                  13,
                                  FontWeight.w800,
                                  _tab == i ? Colors.white : pal.muted,
                                ),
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
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: bodies[_tab],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffPanel extends StatelessWidget {
  const _StaffPanel({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  /// کاری که این نفر در سامانه و بیرون از آن با این پرونده دارد.
  static const Map<String, String> _duties = {
    'mediator':
        'هماهنگی معرفی‌ها، پیگیری درخواست‌ها و رساندنِ پاسخِ طرف مقابل به شما '
        'بر عهدهٔ این نفر است.',
    'counselor':
        'همراه شما در شناخت معیارها، انتخاب بهترین گزینه و پیگیریِ جلسات '
        'مشاوره.',
    'clinical':
        'ارزیابی بالینی، پیگیری نتایج آزمون‌ها و نظارت بر روندِ درمانِ شما.',
  };

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: _panel(context, radius: 28, accent: pal.primary, airy: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: Icons.groups_rounded,
            title: 'واسط و مشاور من',
            subtitle:
                'تیم اختصاصی شما در مسیر تصمیم‌گیری و موفقیت، همراهتان هستند.',
            accent: pal.primary,
          ),
          const SizedBox(height: 14),
          _slotBody(context, dashboard, def, slot, (payload) {
            final rows = payload.rows;
            if (rows.isEmpty) return const _StaffEmptyBox();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < rows.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _staffCard(context, rows[i], def.route)),
                      if (i + 1 < rows.length) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _staffCard(context, rows[i + 1], def.route),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _staffCard(
    BuildContext context,
    CustomerListItem row,
    String? route,
  ) {
    return SizedBox(
      height: _StaffCard.height,
      child: _StaffCard(
        row: row,
        route: route,
        tone: _toneForKey(
          context,
          row.key,
          fallbackIcon: Icons.support_agent_rounded,
        ),
        duty: _duties[row.key] ?? _duties['mediator']!,
      ),
    );
  }
}

class _StaffEmptyBox extends StatelessWidget {
  const _StaffEmptyBox();

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 140),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pal.wash(pal.primary, 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.group_off_outlined,
            size: 30,
            color: pal.muted.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          Text(
            'خالی',
            style: AdminText.ts(13, FontWeight.w600, pal.muted),
          ),
        ],
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.row,
    required this.route,
    required this.tone,
    required this.duty,
  });

  /// دو کارتِ کنار هم هم‌اندازه‌اند؛ بلندای متنِ نقش آن را عوض نمی‌کند.
  static const double height = 228;

  final CustomerListItem row;
  final String? route;
  final _Tone tone;
  final String duty;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            pal.wash(tone.color, 0.22),
            pal.wash(tone.color, 0.06),
            pal.card,
          ],
          stops: const [0, 0.45, 1],
        ),
        border: Border.all(color: pal.borderOf(tone.color, 0.28)),
        boxShadow: [
          BoxShadow(
            color: tone.color.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tone.color,
                      Color.lerp(tone.color, pal.deep, 0.22)!,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tone.color.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(tone.icon, size: 28, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(15.5, FontWeight.w900, pal.ink),
                    ),
                    if (row.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: tone.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: tone.color.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tone.icon, size: 12, color: tone.color),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                row.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AdminText.ts(
                                  11.5,
                                  FontWeight.w700,
                                  tone.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            duty,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              12.5,
              FontWeight.w500,
              pal.ink,
              height: 1.65,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              if (_staffChatRecipient(row.key) case final recipient?) ...[
                Expanded(
                  child: _MiniButton(
                    label: 'ارسال پیام',
                    icon: Icons.chat_bubble_outline_rounded,
                    filled: true,
                    accent: tone.color,
                    onPressed: () => _openStaffChat(context, recipient),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _MiniButton(
                  label: 'مشاهده پرونده',
                  icon: Icons.folder_open_rounded,
                  filled: false,
                  accent: tone.color,
                  onPressed: () => _open(context, route),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.filled,
    required this.accent,
    required this.onPressed,
    this.icon,
    this.pale = false,
  });

  final String label;
  final bool filled;
  final Color accent;
  final VoidCallback onPressed;
  final IconData? icon;

  /// قرصِ کم‌رنگِ تصویر (دکمهٔ «مشاهده جزئیات»): رنگِ تم ۱۲٪، بی‌کادر.
  final bool pale;

  @override
  Widget build(BuildContext context) {
    final foreground = filled && !pale ? Colors.white : accent;
    final pal = DashPalette.of(context);
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 40,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          gradient: filled && !pale
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent,
                    Color.lerp(accent, pal.deep, 0.18)!,
                  ],
                )
              : null,
          color: pale
              ? _pale(accent)
              : (filled ? null : pal.card),
          borderRadius: BorderRadius.circular(12),
          border: filled || pale
              ? null
              : Border.all(color: accent.withValues(alpha: 0.7)),
          boxShadow: filled && !pale
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(11.5, FontWeight.w800, foreground),
              ),
            ),
            if (icon case final leading?) ...[
              const SizedBox(width: 5),
              Icon(leading, size: 14, color: foreground),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivitiesPanel extends StatelessWidget {
  const _ActivitiesPanel({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    final accent = pal.primary;
    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: _panel(context, radius: 28, accent: accent, airy: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.history_toggle_off_rounded,
            title: 'آخرین فعالیت‌های من',
            subtitle: 'مرور سریع آخرین فعالیت‌های شما در پلتفرم',
            accent: accent,
          ),
          _slotBody(context, dashboard, def, slot, (payload) {
            final rows = payload.rows.take(6).toList();
            return Column(
              children: [
                for (final (index, row) in rows.indexed)
                  _ActivityRow(
                    row: row,
                    tone: _toneForKey(
                      context,
                      (row.data['kind'] ?? row.key).toString(),
                      fallbackIcon: Icons.circle_outlined,
                    ),
                    isLast: index == rows.length - 1,
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.row,
    required this.tone,
    required this.isLast,
  });

  final CustomerListItem row;
  final _Tone tone;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final when = _relativeTime(
      (row.data['date'] ?? '').toString(),
      row.trailing,
    );
    return GestureDetector(
      onTap: () => _open(context, row.route),
      child: Container(
        margin: EdgeInsetsDirectional.only(bottom: isLast ? 0 : 10),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [
              pal.wash(tone.color, 0.18),
              pal.card,
            ],
          ),
          border: Border.all(color: pal.borderOf(tone.color, 0.2)),
          boxShadow: [
            BoxShadow(
              color: tone.color.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone.color,
                boxShadow: [
                  BoxShadow(
                    color: tone.color.withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(color: pal.card, width: 2),
              ),
            ),
            const SizedBox(width: 10),
            _IconSquare(tone: tone, size: 42, radius: 13, filled: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(13, FontWeight.w800, pal.ink),
                  ),
                  if (row.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      row.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(11, FontWeight.w500, pal.muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: pal.wash(tone.color, 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.borderOf(tone.color, 0.18)),
                ),
                child: Text(
                  when,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(10.5, FontWeight.w700, tone.color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 5️⃣ درخواست‌های اخیر (جدول)
// ============================================================

class _RequestsPanel extends StatelessWidget {
  const _RequestsPanel({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  /// «مشاهده همه» و هر لینک معرفی/درخواست → پروندهٔ من
  /// (`/customer-dashboard/my-case`).
  static const String _myCaseRoute = '/customer-dashboard/my-case';

  void _openAll(BuildContext context) => _open(context, _myCaseRoute);

  void _openDetail(BuildContext context, CustomerListItem row) =>
      _open(context, _myCaseRoute);

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    final accent = pal.primary;
    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: _panel(context, radius: 28, accent: accent, airy: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.inbox_rounded,
            title: 'درخواست‌های اخیر',
            subtitle: 'آخرین درخواست‌هایی که ثبت کرده‌اید',
            accent: accent,
            onViewAll: () => _openAll(context),
            viewAllLabel: 'مشاهده همه درخواست‌ها',
            viewAllPill: true,
          ),
          _slotBody(context, dashboard, def, slot, (payload) {
            if (payload.rows.isEmpty) return const SizedBox.shrink();
            final width = MediaQuery.sizeOf(context).width;
            if (width < 720) {
              return Column(
                children: [
                  for (final (i, row) in payload.rows.take(6).indexed) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _RequestMobileCard(
                      row: row,
                      accent: accent,
                      onOpen: () => _openDetail(context, row),
                    ),
                  ],
                ],
              );
            }
            return AdminTableBox(
              columns: const [
                AdminColumn('درخواست', flex: 4),
                AdminColumn('تاریخ ثبت', flex: 2),
                AdminColumn('وضعیت', flex: 2),
                AdminColumn(
                  'عملیات',
                  flex: 2,
                  alignment: AlignmentDirectional.centerEnd,
                ),
              ],
              rows: [
                for (final row in payload.rows.take(6))
                  AdminRowData(
                    dense: true,
                    cells: [
                      Text(
                        row.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminCellStyle(bold: true),
                      ),
                      Text(
                        row.trailing,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: adminSoftCellStyle(),
                      ),
                      _StatusChip(
                        label: row.subtitle,
                        color: _statusColor(context, row.data['status']),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: _MiniButton(
                          label: 'مشاهده جزئیات',
                          icon: Icons.keyboard_arrow_left_rounded,
                          filled: true,
                          pale: true,
                          accent: accent,
                          onPressed: () => _openDetail(context, row),
                        ),
                      ),
                    ],
                    mobile: [
                      AdminMobileField('درخواست', row.title, isText: false),
                      AdminMobileField('تاریخ ثبت', row.trailing),
                      AdminMobileField(
                        'وضعیت',
                        _StatusChip(
                          label: row.subtitle,
                          color: _statusColor(context, row.data['status']),
                        ),
                        isText: false,
                      ),
                    ],
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// کارت درخواست برای عرض‌های باریک — خواناتر از جدول فشرده.
class _RequestMobileCard extends StatelessWidget {
  const _RequestMobileCard({
    required this.row,
    required this.accent,
    required this.onOpen,
  });

  final CustomerListItem row;
  final Color accent;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final statusColor = _statusColor(context, row.data['status']);
    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [pal.wash(accent, 0.12), pal.card],
        ),
        border: Border.all(color: pal.borderOf(accent, 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(13.5, FontWeight.w800, pal.ink),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(label: row.subtitle, color: statusColor),
            ],
          ),
          if (row.trailing.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              row.trailing,
              style: AdminText.ts(11.5, FontWeight.w500, pal.muted),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _MiniButton(
              label: 'مشاهده جزئیات',
              icon: Icons.keyboard_arrow_left_rounded,
              filled: true,
              accent: accent,
              onPressed: onOpen,
            ),
          ),
        ],
      ),
    );
  }
}

/// رنگ چیپ از کد وضعیتِ بک‌اند + پالت تم داینامیک.
Color _statusColor(BuildContext context, Object? code) {
  final pal = DashPalette.of(context);
  final byCode = {
    'approved': pal.success,
    'mediator_approved': pal.info,
    'pending': pal.warning,
    'mediator_pending': pal.warning,
    'rejected': pal.error,
    'cancelled': pal.muted,
  };
  return byCode['${code ?? ''}'] ?? pal.tone(2);
}

/// چیپ وضعیت — قرصِ روشن با نقطهٔ رنگی در سمت راستِ برچسب.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const Text('—');
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 11,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: _pale(color),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(11, FontWeight.w800, color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 6️⃣ آخرین دوره‌ها (اسلایدر کارتی)
// ============================================================

class _CoursesSection extends StatelessWidget {
  const _CoursesSection({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    final accent = pal.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.menu_book_rounded,
          title: 'آخرین دوره‌ها',
          subtitle:
              'جدیدترین دوره‌های آموزشی برای رشد فردی و ساختن رابطه‌ای پایدارتر',
          accent: accent,
          onViewAll: () => _open(context, def.route),
          viewAllLabel: 'مشاهده همه دوره‌ها',
          viewAllPill: true,
        ),
        _slotBody(context, dashboard, def, slot, (payload) {
          return _CardStrip(
            cardHeight: _MediaCard.height,
            children: [
              for (final row in payload.rows)
                _MediaCard(
                  key: ValueKey('customer-course-${row.title}'),
                  row: row,
                  badge: row.data['is_free'] == true ? 'رایگان' : '',
                  badgeColor: pal.success,
                  summary: row.subtitle,
                  meta: _courseDuration(row),
                  trailing: _coursePrice(context, row),
                  actionLabel: 'مشاهده دوره',
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget? _courseDuration(CustomerListItem row) {
    final duration = (row.data['duration_label'] ?? '').toString();
    if (duration.isEmpty) return null;
    return _MetaText(
      icon: Icons.play_circle_outline_rounded,
      text: NumberHelper.toPersian(duration),
    );
  }

  Widget? _coursePrice(BuildContext context, CustomerListItem row) {
    if (row.data['is_free'] == true) return null;
    final price = (row.data['price'] as num?)?.toInt() ?? 0;
    if (price <= 0) return null;
    return Text(
      '${faNumber(price)} تومان',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AdminText.ts(12.5, FontWeight.w800, Colors.white),
    );
  }
}

// ============================================================
// 7️⃣ آزمون‌های شخصیت — همان کارت‌های کاتالوگ «لیست آزمون‌ها»
// ============================================================

/// رکورد ویت `my_exams` → مدل `Exam` با `kind: store`. بک‌اند همین فیلدها را
/// مثل اندپوینت `/personality-tests/exams/` می‌فرستد (قیمت، تعداد سوال، نوع،
/// پوشش اشتراک، has_access)، پس کارت هیچ مقداری از سر درنمی‌آورد؛ جایی که
/// فیلد نباشد برچسبش رسم نمی‌شود (قاعدهٔ null همین فایل).
Exam _examFromRow(CustomerListItem row) {
  final data = row.data;
  final type = (data['exam_type'] ?? '').toString();
  return Exam(
    id: (data['exam_id'] ?? '').toString(),
    title: row.title,
    subtitle: (data['description'] ?? '').toString(),
    // کارتِ کاتالوگ نوار پیشرفت ندارد؛ وضعیت فقط «دسترسی هست یا نه».
    status: ExamStatus.ready,
    purchased: data['has_access'] == true,
    progress: 0,
    reportReady: false,
    lastActivityAt:
        DateTime.tryParse((data['created_at'] ?? '').toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    // مدل Exam تصویر ندارد؛ اگر بکند روزی field داد، همین‌جا می‌نشیند.
    illustration: (data['image'] ?? '').toString(),
    artGradient: examGradientForType(type),
    kind: ExamKind.store,
    examType: type,
    typeLabel: (data['exam_type_display'] ?? type).toString(),
    price: _examPriceOf(data['price']),
    isFree: data['is_free'] == true,
    questionCount: (data['question_count'] as num?)?.toInt() ?? 0,
    subscriptionCovered: data['subscription_covered'] == true,
  );
}

/// `price` یا عدد است یا رشتهٔ Decimal بکند («150000») — هر دو خوانده می‌شود.
int _examPriceOf(Object? value) => switch (value) {
  num() => value.toInt(),
  String() => int.tryParse(value) ?? (double.tryParse(value)?.round() ?? 0),
  _ => 0,
};

/// اقدام دکمهٔ اصلی کارت — عینِ قاعدهٔ صفحهٔ «لیست آزمون‌ها»:
/// دسترسی فعال → ویزارد همان نوع؛ رایگان یا زیر پوشش اشتراک → دریافت
/// مستقیمِ دسترسی (بدون چرخهٔ سبد/پرداخت)؛ بقیه → سبد خرید.
/// دادهٔ داشبورد از ویت می‌آید (نه examStoreProvider)، پس بعد از خرید همان
/// کلید retry می‌شود تا کارت به «شروع آزمون» برود.
Future<void> _examCardAction(
  BuildContext context, {
  required DashboardProvider dashboard,
  required String widgetKey,
  required Exam exam,
}) async {
  if (exam.purchased) {
    final wizard = examWizardRoute(exam.examType);
    if (wizard == null) {
      ToastService().showInfoGlobal('ویزارد این نوع آزمون بعداً وصل می‌شود.');
      return;
    }
    context.push(wizard);
    return;
  }

  final cart = context.read<CartProvider>();

  if (exam.numericId > 0 &&
      (FreePurchase.isFreeExam(exam) || exam.isSubscriptionPurchase)) {
    // لمس دوباره را خود FreePurchase گارد می‌کند (سفارش تکراری نمی‌سازد)
    final (ok, message) = await FreePurchase.purchaseExam(
      exam.numericId,
      title: exam.title,
      viaSubscription: exam.isSubscriptionPurchase,
    );
    if (!ok) {
      ToastService().showErrorGlobal(message);
      return;
    }
    if (!context.mounted) return;
    // دسترسی که گرفته شد در سبد نمی‌ماند
    cart.remove(CommerceCartItem.typeTest, exam.numericId);
    ToastService().showSuccessGlobal(message);
    dashboard.retry(widgetKey);
    return;
  }

  // دکمهٔ کناری/اصلی فقط به سبد اضافه می‌کند؛ از داشبورد به سبد نمی‌رویم.
  if (cart.isTestInCart(exam.numericId)) {
    ToastService().showInfoGlobal('این آزمون قبلاً در سبد خرید شماست.');
    return;
  }
  final added = cart.add(
    CommerceCartItem(
      itemType: CommerceCartItem.typeTest,
      referenceId: exam.numericId,
      title: exam.title,
      thumbnail: ExamArt.imageUrl(exam.illustration),
      displayPrice: exam.effectivePrice,
      metadata: {'exam_type': exam.examType},
    ),
  );
  if (added) {
    ToastService().showSuccessGlobal('آزمون به سبد خرید اضافه شد');
  } else {
    ToastService().showInfoGlobal('این آزمون قبلاً در سبد خرید شماست.');
  }
}

/// جزئیات آزمون روی خودِ داشبورد — عین کاتالوگ، بدون ترک صفحه.
void _showExamDetails(
  BuildContext context, {
  required DashboardProvider dashboard,
  required String widgetKey,
  required Exam exam,
}) {
  final pal = DashPalette.of(context);
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: pal.card,
      title: Text(
        exam.title,
        style: AdminText.ts(16, FontWeight.w800, pal.ink),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (exam.subtitle.isNotEmpty)
            Text(
              exam.subtitle,
              style: AdminText.ts(13, FontWeight.w400, pal.muted),
            ),
          const SizedBox(height: 12),
          Text(
            [
              'قیمت: ${exam.priceLabel}',
              if (exam.questionsLabel.isNotEmpty) exam.questionsLabel,
              if (exam.typeLabel.isNotEmpty) 'نوع: ${exam.typeLabel}',
              if (exam.showsSubscriptionCoverage) 'پوشش اشتراک',
            ].join('\n'),
            style: AdminText.ts(13, FontWeight.w700, pal.ink),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            'بستن',
            style: AdminText.ts(13, FontWeight.w600, pal.muted),
          ),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            _examCardAction(
              context,
              dashboard: dashboard,
              widgetKey: widgetKey,
              exam: exam,
            );
          },
          style: FilledButton.styleFrom(backgroundColor: pal.primary),
          child: Text(exam.storeActionLabel),
        ),
      ],
    ),
  );
}

class _ExamsSection extends StatelessWidget {
  const _ExamsSection({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    final accent = pal.secondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.psychology_alt_rounded,
          title: 'آزمون‌های شخصیت',
          subtitle: 'با انجام این آزمون‌ها، خود و روابط‌تان را بهتر بشناسید.',
          accent: accent,
          onViewAll: () => _open(context, def.route),
          viewAllLabel: 'مشاهده همه آزمون‌ها',
          viewAllPill: true,
        ),
        _slotBody(context, dashboard, def, slot, (payload) {
          final exams = [for (final row in payload.rows) _examFromRow(row)];
          // «در سبد خرید» بودن از CartProvider خوانده می‌شود تا با هر
          // افزودن/برداشتن، متن دکمهٔ کارت همان‌جا عوض شود.
          return Consumer<CartProvider>(
            builder: (context, cart, _) => LayoutBuilder(
              builder: (context, box) => ExamGrid(
                // همان قاعدهٔ کاتالوگ: چهار آزمون در ردیف، و اگر چهار
                // کارت ۲۶۰پیکسلی جا نشد سه/دو/یکی.
                columns: ExamSizes.storeColumns(box.maxWidth),
                exams: [
                  for (final exam in exams)
                    exam.copyWith(
                      inCart: !exam.purchased &&
                          cart.isTestInCart(exam.numericId),
                    ),
                ],
                onOpen:
                    (exam) => _examCardAction(
                      context,
                      dashboard: dashboard,
                      widgetKey: def.key,
                      exam: exam,
                    ),
                // «اطلاعات» = دیالوگ همین‌جا؛ دکمهٔ کناری = افزودن به سبد
                onDetails: (exam) => _showExamDetails(
                  context,
                  dashboard: dashboard,
                  widgetKey: def.key,
                  exam: exam,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ============================================================
// 8️⃣ آخرین اخبار (اسلایدر کارتی با چیپ دسته روی جِلد)
// ============================================================

class _NewsSection extends StatelessWidget {
  const _NewsSection({required this.def, required this.slot});

  final DashboardWidgetDef def;
  final WidgetSlot slot;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.read<DashboardProvider>();
    final pal = DashPalette.of(context);
    final accent = pal.tone(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.newspaper_rounded,
          title: 'آخرین اخبار',
          subtitle: 'تازه‌ترین مطالب و اخبار حوزهٔ ازدواج، روابط و رشد فردی',
          accent: accent,
          onViewAll: () => _open(context, def.route),
          viewAllLabel: 'مشاهده همه اخبار',
          viewAllPill: true,
        ),
        _slotBody(context, dashboard, def, slot, (payload) {
          return _CardStrip(
            cardHeight: _MediaCard.height,
            children: [
              for (final row in payload.rows)
                _MediaCard(
                  key: ValueKey('customer-news-${row.title}'),
                  row: row,
                  badge: (row.data['category'] ?? '').toString(),
                  summary: row.subtitle,
                  trailing: row.trailing.isEmpty
                      ? null
                      : _MetaText(
                          icon: Icons.calendar_month_outlined,
                          text: row.trailing,
                        ),
                  actionLabel: 'مطالعه خبر',
                ),
            ],
          );
        }),
      ],
    );
  }
}

/// آیکن + متنِ کمکی؛ آیکن در تصویر سمتِ راستِ متن نشسته (فرزندِ اول در RTL).
class _MetaText extends StatelessWidget {
  const _MetaText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final color = IconTheme.of(context).color ?? pal.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(11.5, FontWeight.w500, color),
          ),
        ),
      ],
    );
  }
}

/// کارت تصویری تمام‌سطح — تصویر غالب، متن و اکشن روی گرادیان شیشه‌ای.
class _MediaCard extends StatelessWidget {
  const _MediaCard({
    super.key,
    required this.row,
    required this.actionLabel,
    this.meta,
    this.trailing,
    this.badge = '',
    this.badgeColor,
    this.summary = '',
  });

  static const double height = 300;

  final CustomerListItem row;
  final String actionLabel;

  /// سطرِ میانی (مدت دوره) — فقط از فیلد واقعی سرویس پر می‌شود.
  final Widget? meta;

  /// انتهای ردیفِ پایین: قیمت یا تاریخ، سمت راست.
  final Widget? trailing;

  /// چیپ روی جِلد: دستهٔ خبر یا «رایگان»ِ دوره. بی‌فیلد ساخته نمی‌شود.
  final String badge;
  final Color? badgeColor;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final primary = pal.primary;
    final chip = badgeColor ?? primary;
    return GestureDetector(
      onTap: () => _open(context, row.route),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 12),
              spreadRadius: -6,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimageWidget(
              imagePath: row.imagePath,
              fit: BoxFit.cover,
              width: double.infinity,
              height: height,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.88),
                    ],
                    stops: const [0, 0.28, 0.58, 1],
                  ),
                ),
              ),
            ),
            if (badge.isNotEmpty)
              PositionedDirectional(
                top: 14,
                start: 14,
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: chip.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: chip.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    badge,
                    style: AdminText.ts(
                      10.5,
                      FontWeight.w800,
                      Colors.white,
                    ),
                  ),
                ),
              ),
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      15,
                      FontWeight.w900,
                      Colors.white,
                      height: 1.3,
                    ),
                  ),
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w500,
                        Colors.white.withValues(alpha: 0.82),
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (meta != null || trailing != null) ...[
                    const SizedBox(height: 10),
                    DefaultTextStyle(
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w600,
                        Colors.white.withValues(alpha: 0.88),
                      ),
                      child: IconTheme(
                        data: IconThemeData(
                          color: Colors.white.withValues(alpha: 0.85),
                          size: 15,
                        ),
                        child: Row(
                          children: [
                            if (meta case final line?) Expanded(child: line),
                            if (trailing case final end?) ...[
                              if (meta != null) const SizedBox(width: 8),
                              Flexible(child: end),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            actionLabel,
                            style: AdminText.ts(
                              12,
                              FontWeight.w800,
                              Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_left_rounded,
                            size: 16,
                            color: Colors.white,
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
      ),
    );
  }
}

/// ردیف افقی کارت‌ها با فلش‌های گرد دو سر — همان اسلایدر اسکرین‌شات.
///
/// عرض و ارتفاع کارت را همین ظرف می‌سازد (نه خودِ کارت): در تصویر هر ردیف
/// دقیقاً چهار کارتِ هم‌قد دارد، پس نصف‌کارت و ردیفِ پله‌شده نمی‌تواند
/// ساخته شود. گامِ اسکرول هم از همان عرضِ اندازه‌گیری‌شده می‌آید.
class _CardStrip extends StatefulWidget {
  const _CardStrip({required this.children, required this.cardHeight});

  final List<Widget> children;
  final double cardHeight;

  @override
  State<_CardStrip> createState() => _CardStripState();
}

class _CardStripState extends State<_CardStrip> {
  final ScrollController _scroll = ScrollController();

  static const double _spacing = 14;

  /// قطر فلش + فاصله‌اش از کارت؛ عرضِ واقعیِ ردیف از این کم می‌شود.
  static const double _arrowSlot = 44;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      (_scroll.offset + delta).clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  static int _visibleCards(double width) {
    if (width >= 900) return 4;
    if (width >= 680) return 3;
    if (width >= 420) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 1200.0;
        final showArrows = full >= 560;
        final track = showArrows ? full - _arrowSlot * 2 : full;
        final visible = _visibleCards(track);
        final cardWidth = (track - _spacing * (visible - 1)) / visible;
        final step = cardWidth + _spacing;
        final strip = SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsetsDirectional.only(
            top: 4,
            bottom: 4,
            start: showArrows ? 0 : 2,
            end: showArrows ? 0 : 2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, card) in widget.children.indexed)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == widget.children.length - 1 ? 0 : _spacing,
                  ),
                  child: SizedBox(
                    width: cardWidth,
                    height: widget.cardHeight,
                    child: card,
                  ),
                ),
            ],
          ),
        );
        if (!showArrows) return strip;
        return Row(
          children: [
            // RTL: فرزندِ اول سمت راست می‌نشیند؛ آفستِ صاف هم لبهٔ راست است.
            _StripArrow(
              icon: Icons.keyboard_arrow_right_rounded,
              onTap: () => _nudge(-step),
            ),
            Expanded(child: strip),
            _StripArrow(
              icon: Icons.keyboard_arrow_left_rounded,
              onTap: () => _nudge(step),
            ),
          ],
        );
      },
    );
  }
}

class _StripArrow extends StatelessWidget {
  const _StripArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Ink(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  pal.wash(pal.primary, 0.2),
                  pal.card,
                ],
              ),
              border: Border.all(color: pal.borderOf(pal.primary, 0.28)),
              boxShadow: [
                BoxShadow(
                  color: pal.primary.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 18, color: pal.primary),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۹️⃣ پیش‌نمایش متقاضیان — ۵ کارت از /customers/applicants/
// ============================================================

class _ApplicantsPreviewSection extends StatefulWidget {
  const _ApplicantsPreviewSection();

  static const String _allRoute = '/customer-dashboard/applicants';
  static const int _previewCount = 5;

  @override
  State<_ApplicantsPreviewSection> createState() =>
      _ApplicantsPreviewSectionState();
}

class _ApplicantsPreviewSectionState extends State<_ApplicantsPreviewSection> {
  bool _loading = true;
  String? _error;
  List<ApplicantRow> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ApplicantBrowseService().list(
      page: 1,
      pageSize: _ApplicantsPreviewSection._previewCount,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final data = Map<String, dynamic>.from(result['data'] as Map);
      final rows = (data['items'] as List? ?? const [])
          .map((e) => ApplicantRow.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      setState(() {
        _items = rows;
        _loading = false;
      });
    } else {
      setState(() {
        _error = '${result['error'] ?? 'خطا در دریافت متقاضیان'}';
        _items = const [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          icon: Icons.favorite_rounded,
          title: 'متقاضیان پیشنهادی',
          subtitle: 'نمونه‌ای از متقاضیان هم‌سطح برای آشنایی اولیه',
          accent: pal.secondary,
          onViewAll: () =>
              _open(context, _ApplicantsPreviewSection._allRoute),
          viewAllLabel: 'مشاهده همه',
          viewAllPill: true,
        ),
        if (_loading)
          const WidgetLoadingState()
        else if (_error != null)
          WidgetErrorState(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          SizedBox(
            height: 80,
            child: Center(
              child: Text(
                'متقاضی‌ای برای نمایش نیست',
                style: AdminText.ts(13, FontWeight.w500, pal.muted),
              ),
            ),
          )
        else
          _CardStrip(
            cardHeight: 320,
            children: [
              for (final row in _items)
                ApplicantCard(
                  key: ValueKey('customer-applicant-${row.id}'),
                  row: row,
                ),
            ],
          ),
      ],
    );
  }
}
