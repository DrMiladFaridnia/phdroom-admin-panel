// lib/app/pages/customer/support_view.dart
//
// «پشتیبانی» — موبایل / اپ — عین ماکت درخواست‌های پشتیبانی
// قانون: hatef-ui-from-image + hatef-customer-mobile-ui
// هدر/فوتر از MobilePageScaffold؛ رنگ فقط context.*؛ فونت HatefTy.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_scope.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' show Paged;
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart'
    show CommerceApiException;
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/shimer_placeholder/_shimmer_placeholder.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/shared/support_common/pages/support_common.dart';

export 'package:smart_admin_app/shared/support_common/pages/support_common.dart' show showSupportTicketDialog;

final GlobalKey kSupportLatestTicketsKey = GlobalKey();
final GlobalKey kSupportContactKey = GlobalKey();
final GlobalKey kSupportFaqKey = GlobalKey();

/// تب فیلتر لیست — مطابق ماکت: باز / پاسخ‌داده‌شده / بسته‌شده
enum _TicketTab { open, answered, closed }

class SupportView extends StatefulWidget {
  const SupportView({super.key});

  @override
  State<SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<SupportView> {
  bool _scheduled = false;
  final SupportService _service = SupportService();
  List<TicketModel> _tickets = const [];
  List<TicketCategoryModel> _categories = const [];
  int _ticketsTotal = 0;
  bool _ticketsLoading = true;
  String? _ticketsError;
  Set<String> _caseRecipients = const {};
  _TicketTab _tab = _TicketTab.open;

  @override
  void initState() {
    super.initState();
    _loadTickets();
    _loadCaseRecipients();
  }

  Future<void> _loadCaseRecipients() async {
    try {
      final available = await _service.caseRecipientOptions();
      if (!mounted) return;
      setState(() => _caseRecipients = available);
    } catch (_) {
      if (!mounted) return;
      setState(() => _caseRecipients = const {});
    }
  }

  Future<void> _loadTickets() async {
    setState(() {
      _ticketsLoading = true;
      _ticketsError = null;
    });
    try {
      final results = await Future.wait([
        _service.listTickets(pageSize: 50),
        _service.listCategories(),
      ]);
      if (!mounted) return;
      final page = results.first as Paged<TicketModel>;
      final cats = results.last as Paged<TicketCategoryModel>;
      setState(() {
        _tickets = page.results;
        _ticketsTotal = page.count;
        _categories = cats.results.where((c) => c.isActive).toList();
        _ticketsLoading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _ticketsLoading = false;
        _ticketsError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ticketsLoading = false;
        _ticketsError = 'خطا در دریافت تیکت‌ها؛ اتصال اینترنت را بررسی کنید.';
      });
    }
  }

  void _openTicket(TicketModel t) {
    context.push('/customer-dashboard/private-chat?ticketId=${t.id}');
  }

  Future<void> _openNewTicketSheet([
    String recipient = TicketRecipients.support,
  ]) async {
    // واسط/مشاور: مستقیم گفتگو (بدون فرم عنوان/دسته)
    if (recipient == TicketRecipients.mediator ||
        recipient == TicketRecipients.counselor) {
      try {
        final label = TicketRecipients.fa(recipient);
        final created = await _service.createTicket(
          subject: 'گفتگو با $label',
          description: '',
          recipient: recipient,
        );
        _loadTickets();
        if (!mounted) return;
        context.push('/customer-dashboard/private-chat?ticketId=${created.id}');
      } on CommerceApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
      return;
    }
    final created = await showMobileDialog<TicketModel>(
      context,
      SupportNewTicketDialog(
        service: _service,
        categories: _categories,
        initialRecipient: recipient,
        availableRecipients: _caseRecipients,
        isStaff: false,
      ),
    );
    if (created == null) return;
    _loadTickets();
    if (created.isPrivateThread || created.isDeveloperTicket) {
      if (!mounted) return;
      context.push('/customer-dashboard/private-chat?ticketId=${created.id}');
    }
  }

  bool _matchesTab(TicketModel t, _TicketTab tab) => switch (tab) {
        _TicketTab.open =>
          t.status == TicketStatuses.open ||
              t.status == TicketStatuses.waiting ||
              t.status == TicketStatuses.inProgress,
        _TicketTab.answered => t.status == TicketStatuses.resolved,
        _TicketTab.closed => t.status == TicketStatuses.closed,
      };

  int _countFor(_TicketTab tab) =>
      _tickets.where((t) => _matchesTab(t, tab)).length;

  List<TicketModel> get _filtered =>
      _tickets.where((t) => _matchesTab(t, _tab)).toList();

  String get _userGreetingName {
    try {
      final name =
          (context.read<AuthProvider>().user?.fullName ?? '').trim();
      if (name.isNotEmpty) return name;
    } catch (_) {}
    return '';
  }

  String get _greeting {
    final name = _userGreetingName;
    if (name.isNotEmpty) {
      return 'سلام $name، ما اینجاییم تا به سوالات و درخواست‌های شما رسیدگی کنیم.';
    }
    final intro = supportIntroText(context).trim();
    if (intro.isNotEmpty) return intro;
    return 'ما اینجاییم تا به سوالات و درخواست‌های شما رسیدگی کنیم.';
  }

  Future<void> _openFaqSheet() async {
    final faqs = supportFaqItems(context);
    await showMobileDialog<void>(
      context,
      MobileDialogSheet(
        headerIcon: IconsaxPlusLinear.message_question,
        title: 'پرسش‌های متداول',
        subtitle: 'پاسخ پرتکرارترین سوالات',
        onClose: () => Navigator.of(context, rootNavigator: true).pop(),
        children: [
          for (var i = 0; i < faqs.length; i++) ...[
            if (i > 0) const SizedBox(height: HatefLaw.gapMd),
            Text(
              faqs[i].question,
              style: HatefTy.titleSmall(context),
            ),
            const SizedBox(height: HatefLaw.gapXs),
            Text(
              faqs[i].answer,
              style: HatefTy.bodyMedium(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openContactSheet() async {
    final items = supportContactItems(context);
    await showMobileDialog<void>(
      context,
      MobileDialogSheet(
        headerIcon: IconsaxPlusLinear.headphones,
        title: 'تماس با مرکز پشتیبانی',
        subtitle: 'ساعات پاسخگویی: ۸ تا ۲۰',
        onClose: () => Navigator.of(context, rootNavigator: true).pop(),
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: HatefLaw.gapSm),
            Container(
              padding: const EdgeInsets.all(HatefLaw.gapMd),
              decoration: HatefLaw.card(context),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: HatefLaw.mintChip(context),
                    alignment: Alignment.center,
                    child: supportChannelGlyph(items[i], size: 18),
                  ),
                  const SizedBox(width: HatefLaw.gapMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(items[i].title, style: HatefTy.titleSmall(context)),
                        Text(
                          items[i].value,
                          style: HatefTy.bodySmall(context).copyWith(
                            color: context.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (items[i].note.isNotEmpty)
                          Text(items[i].note, style: HatefTy.bodySmall(context)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final content = Provider.of<StaticContentProvider>(context, listen: false);
    final scope = resolveStaticScope(context);
    content.setScope(centerId: scope.centerId, regionId: scope.regionId);
    if (!_scheduled) {
      _scheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        content.loadKeys(const [
          StaticContentKeys.contactInfo,
          StaticContentKeys.supportIntro,
        ]);
        content.loadCategory(const [
          StaticContentCategories.root,
          StaticContentCategories.faq,
          StaticContentCategories.faqGeneral,
        ]);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: context.primary,
      onRefresh: _loadTickets,
      child: MobilePageScaffold(
        title: 'پشتیبانی',
        showHeader: appChromeModeOf(context),
        backgroundColor: context.scaffoldBackground,
        maxBodyWidth: HatefLaw.readingMaxWidth,
        fullBleedHorizontal: true,
        bodyPadding: const EdgeInsets.only(bottom: HatefLaw.mobileBottomPad),
        body: DefaultTextStyle(
          style: TextStyle(
            fontFamily: AppTypeScale.family,
            color: context.onSurface,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: HatefLaw.gapSm),
              HatefPad(
                child: _SupportHero(
                  brandLabel: 'پشتیبانی ${AppConfig.appName}',
                  greeting: _greeting,
                ),
              ),
              const SizedBox(height: HatefLaw.gapMd),
              HatefPad(
                child: _NewRequestButton(
                  onPressed: () => _openNewTicketSheet(),
                ),
              ),
              const SizedBox(height: HatefLaw.gapMd),
              HatefPad(
                child: _TicketFilterTabs(
                  selected: _tab,
                  openCount: _countFor(_TicketTab.open),
                  answeredCount: _countFor(_TicketTab.answered),
                  closedCount: _countFor(_TicketTab.closed),
                  loading: _ticketsLoading,
                  onChanged: (t) => setState(() => _tab = t),
                ),
              ),
              const SizedBox(height: HatefLaw.gapMd),
              HatefPad(
                child: KeyedSubtree(
                  key: kSupportLatestTicketsKey,
                  child: _TicketCards(
                    tickets: _filtered,
                    total: _ticketsTotal,
                    loading: _ticketsLoading,
                    error: _ticketsError,
                    onRetry: _loadTickets,
                    onOpen: _openTicket,
                    onNewTicket: () => _openNewTicketSheet(),
                  ),
                ),
              ),
              const SizedBox(height: HatefLaw.gapXl),
              HatefPad(
                child: KeyedSubtree(
                  key: kSupportFaqKey,
                  child: _QuickLinkCard(
                    background: context.mintTile,
                    icon: IconsaxPlusLinear.message_question,
                    iconColor: context.primary,
                    title: 'پرسش‌های متداول',
                    subtitle: 'پاسخ‌های آماده به سوالات رایج',
                    onTap: _openFaqSheet,
                  ),
                ),
              ),
              const SizedBox(height: HatefLaw.gapSm),
              HatefPad(
                child: KeyedSubtree(
                  key: kSupportContactKey,
                  child: _QuickLinkCard(
                    background: context.staffCounselorBg,
                    icon: IconsaxPlusLinear.headphones,
                    iconColor: context.onCatalogBadge,
                    title: 'تماس با مرکز پشتیبانی',
                    subtitle: 'ارتباط مستقیم با کارشناسان',
                    onTap: _openContactSheet,
                  ),
                ),
              ),
              const SizedBox(height: HatefLaw.gapSm),
            ],
          ),
        ),
      ),
    );
  }
}

// ── هیرو عنوان + خوش‌آمد + حباب گفتگو (آیکن، نه تصویر ساختگی) ──

class _SupportHero extends StatelessWidget {
  const _SupportHero({
    required this.brandLabel,
    required this.greeting,
  });

  final String brandLabel;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    // RTL: متن راست، حباب‌ها چپ (آخرین فرزند)
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'درخواست‌های پشتیبانی',
                style: HatefTy.titleLarge(context).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: HatefLaw.gapXs),
              Text(
                brandLabel,
                style: HatefTy.labelLarge(context).copyWith(
                  color: context.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: HatefLaw.gapXs),
              Text(
                greeting,
                style: HatefTy.bodySmall(context),
              ),
            ],
          ),
        ),
        const SizedBox(width: HatefLaw.gapSm),
        const _SpeechBubbles(),
      ],
    );
  }
}

class _SpeechBubbles extends StatelessWidget {
  const _SpeechBubbles();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: 18,
            top: 0,
            child: _Bubble(
              size: 40,
              color: context.mintTileStrong,
              iconColor: context.primary,
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 22,
            child: _Bubble(
              size: 34,
              color: context.catalogBadge,
              iconColor: context.onCatalogBadge,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.size,
    required this.color,
    required this.iconColor,
  });

  final double size;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.chat_bubble_rounded, size: size * 0.42, color: iconColor),
    );
  }
}

// ── CTA درخواست جدید ───────────────────────────────────────

class _NewRequestButton extends StatelessWidget {
  const _NewRequestButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
        child: Ink(
          height: 48,
          decoration: BoxDecoration(
            color: context.primary,
            borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 22, color: context.onPrimary),
              const SizedBox(width: 6),
              Text(
                'درخواست جدید',
                style: HatefTy.labelLarge(context).copyWith(
                  color: context.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── تب‌های فیلتر — عرض مساوی، گوشهٔ نرم ۸، اسلاید فعال ──

class _TicketFilterTabs extends StatelessWidget {
  const _TicketFilterTabs({
    required this.selected,
    required this.openCount,
    required this.answeredCount,
    required this.closedCount,
    required this.loading,
    required this.onChanged,
  });

  final _TicketTab selected;
  final int openCount;
  final int answeredCount;
  final int closedCount;
  final bool loading;
  final ValueChanged<_TicketTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <({_TicketTab tab, String label, int count})>[
      (tab: _TicketTab.open, label: 'باز', count: openCount),
      (tab: _TicketTab.answered, label: 'پاسخ‌داده‌شده', count: answeredCount),
      (tab: _TicketTab.closed, label: 'بسته‌شده', count: closedCount),
    ];
    final selectedIndex = items.indexWhere((e) => e.tab == selected).clamp(0, 2);

    return SizedBox(
      height: 40,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = HatefLaw.gapSm;
          final n = items.length;
          final tabW = (constraints.maxWidth - gap * (n - 1)) / n;
          final inactive = context.surfaceContainerLow;

          return Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: inactive,
                          borderRadius:
                              BorderRadius.circular(HatefLaw.radiusSm),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ],
              ),
              AnimatedPositionedDirectional(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                start: selectedIndex * (tabW + gap),
                top: 0,
                bottom: 0,
                width: tabW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.primary,
                    borderRadius: BorderRadius.circular(HatefLaw.radiusSm),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(items[i].tab),
                        child: Center(
                          child: _TabLabel(
                            label: items[i].label,
                            count: items[i].count,
                            active: i == selectedIndex,
                            loading: loading,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.label,
    required this.count,
    required this.active,
    required this.loading,
  });

  final String label;
  final int count;
  final bool active;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final fg = active ? context.onPrimary : context.onSurface;
    final badgeBg = active
        ? context.onPrimary.withValues(alpha: 0.22)
        : context.onSurface.withValues(alpha: 0.08);
    final badgeFg = active ? context.onPrimary : context.onSurfaceVariant;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HatefTy.labelMedium(context).copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          constraints: const BoxConstraints(minWidth: 20),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(HatefLaw.radiusPill),
          ),
          alignment: Alignment.center,
          child: Text(
            loading ? '—' : supportFaNum(count),
            style: HatefTy.labelMedium(context).copyWith(
              color: badgeFg,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

// ── لیست کارت تیکت ─────────────────────────────────────────

class _TicketCards extends StatelessWidget {
  const _TicketCards({
    required this.tickets,
    required this.total,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpen,
    required this.onNewTicket,
  });

  final List<TicketModel> tickets;
  final int total;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<TicketModel> onOpen;
  final VoidCallback onNewTicket;

  @override
  Widget build(BuildContext context) {
    if (loading) return const _TicketSkeletonList();

    if (error != null) {
      return Container(
        padding: const EdgeInsets.all(HatefLaw.gapXl),
        decoration: HatefLaw.card(context),
        child: Column(
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: HatefTy.bodyMedium(context),
            ),
            TextButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh_rounded, color: context.primary),
              label: Text(
                'تلاش دوباره',
                style: HatefTy.labelLarge(context).copyWith(
                  color: context.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (tickets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(HatefLaw.gapXl),
        decoration: HatefLaw.card(context),
        child: Column(
          children: [
            Container(
              width: HatefLaw.featureTile,
              height: HatefLaw.featureTile,
              decoration: HatefLaw.mintChip(context),
              child: Icon(
                IconsaxPlusLinear.ticket_2,
                color: context.primary,
              ),
            ),
            const SizedBox(height: HatefLaw.gapMd),
            Text(
              total == 0
                  ? 'هنوز درخواستی ثبت نشده است'
                  : 'در این وضعیت درخواستی نیست',
              style: HatefTy.titleSmall(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: HatefLaw.gapXs),
            Text(
              total == 0
                  ? 'با «درخواست جدید» شروع کنید.'
                  : 'تب دیگری را انتخاب کنید یا درخواست تازه بسازید.',
              textAlign: TextAlign.center,
              style: HatefTy.bodySmall(context),
            ),
            if (total == 0) ...[
              const SizedBox(height: HatefLaw.gapMd),
              HatefButton(
                label: 'درخواست جدید',
                onPressed: onNewTicket,
                filled: true,
                showChevron: false,
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < tickets.length; i++) ...[
          if (i > 0) const SizedBox(height: HatefLaw.gapSm),
          _TicketCard(
            ticket: tickets[i],
            onTap: () => onOpen(tickets[i]),
          ),
        ],
      ],
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onTap});

  final TicketModel ticket;
  final VoidCallback onTap;

  IconData get _categoryIcon {
    final key =
        '${ticket.categoryName} ${ticket.recipient}'.toLowerCase();
    if (key.contains('پرداخت') ||
        key.contains('کیف') ||
        key.contains('wallet') ||
        key.contains('مالی') ||
        key.contains('اشتراک')) {
      return IconsaxPlusLinear.card;
    }
    if (key.contains('جلسه') ||
        key.contains('نوبت') ||
        key.contains('زمان') ||
        key.contains('calendar')) {
      return IconsaxPlusLinear.calendar;
    }
    if (key.contains('مشاور') || key.contains('counselor')) {
      return IconsaxPlusLinear.message_question;
    }
    if (key.contains('واسط') || key.contains('mediator')) {
      return IconsaxPlusLinear.profile_2user;
    }
    return IconsaxPlusLinear.document_text;
  }

  String get _preview {
    final unread = ticket.lastUnreadBody.trim();
    if (unread.isNotEmpty) return unread;
    final desc = ticket.description.trim();
    if (desc.isNotEmpty) return desc;
    if (ticket.categoryName.isNotEmpty) return ticket.categoryName;
    return ticket.recipientLabel;
  }

  String _dateLabel() {
    final dt = ticket.lastMessageAt ?? ticket.createdAt;
    if (dt == null) return '';
    return DateHelper.toPersianDateShort(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final badge = supportBadgeFor(context, ticket);
    final date = _dateLabel();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
        child: Ink(
          padding: const EdgeInsets.all(HatefLaw.gapMd),
          decoration: HatefLaw.card(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // RTL: راست — آیکن دسته + شناسه + تاریخ
              SizedBox(
                width: 72,
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.surfaceContainerLow,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _categoryIcon,
                        size: 22,
                        color: context.primary,
                      ),
                    ),
                    const SizedBox(height: HatefLaw.gapXs),
                    Text(
                      '#${supportFaNum(ticket.id)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HatefTy.labelMedium(context).copyWith(
                        color: context.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                    if (date.isNotEmpty)
                      Text(
                        date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HatefTy.bodySmall(context).copyWith(
                          fontSize: 10,
                          height: 1.3,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: HatefLaw.gapSm),
              // وسط — نشان وضعیت + عنوان + پیش‌نمایش
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badge.bg,
                        borderRadius:
                            BorderRadius.circular(HatefLaw.radiusSm),
                      ),
                      child: Text(
                        badge.label,
                        style: HatefTy.labelMedium(context).copyWith(
                          color: badge.fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: HatefLaw.gapXs),
                    Text(
                      ticket.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HatefTy.titleSmall(context).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: HatefTy.bodySmall(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: HatefLaw.gapSm),
              // چپ — فلش جلو `<`
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: context.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: context.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── لینک سریع FAQ / تماس ───────────────────────────────────

class _QuickLinkCard extends StatelessWidget {
  const _QuickLinkCard({
    required this.background,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color background;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // RTL: آیکن راست، متن وسط، فلش چپ
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: HatefLaw.gapMd,
            vertical: HatefLaw.gapMd,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.surfaceContainerLowest.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: HatefLaw.gapMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: HatefTy.titleSmall(context).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(subtitle, style: HatefTy.bodySmall(context)),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                color: context.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── اسکلت بارگذاری ─────────────────────────────────────────

class _TicketSkeletonList extends StatelessWidget {
  const _TicketSkeletonList();

  @override
  Widget build(BuildContext context) {
    final bone = context.surfaceContainerHigh;
    return Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: HatefLaw.gapSm),
          Container(
            padding: const EdgeInsets.all(HatefLaw.gapMd),
            decoration: HatefLaw.card(context),
            child: Row(
              children: [
                ShimmerPlaceholder(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bone,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: HatefLaw.gapMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerPlaceholder(width: 88, height: 16, color: bone),
                      const SizedBox(height: HatefLaw.gapXs),
                      ShimmerPlaceholder(
                        width: double.infinity,
                        height: 14,
                        color: bone,
                      ),
                      const SizedBox(height: HatefLaw.gapXs),
                      ShimmerPlaceholder(width: 160, height: 12, color: bone),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
