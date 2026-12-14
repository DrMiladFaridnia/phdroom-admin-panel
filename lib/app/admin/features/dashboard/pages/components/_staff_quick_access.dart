// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_staff_quick_access.dart
//
// دسترسی سریع نقش‌محور — رنگ کاشی‌ها از DashPalette تم داینامیک.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_twin_scroll.dart';

String _normalizeFa(String text) => text
    .replaceAll('\u200c', '')
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .trim();

class _QuickTone {
  const _QuickTone(this.icon, this.colorIndex, this.hint);
  final IconData icon;
  final int colorIndex;
  final String hint;
}

class _QuickSpec {
  const _QuickSpec(this.keywords, this.tone);
  final List<String> keywords;
  final _QuickTone tone;
}

List<_QuickSpec> _specsFor(DashPersonaKind kind) {
  switch (kind) {
    case DashPersonaKind.mediator:
      return const [
        _QuickSpec(['پرونده', 'متقاضی'], _QuickTone(Icons.folder_shared_rounded, 0, 'پرونده‌های فعال و پیگیری')),
        _QuickSpec(['معرفی', 'همسان'], _QuickTone(Icons.handshake_rounded, 1, 'معرفی‌ها و پیشنهادها')),
        _QuickSpec(['جلسه', 'زمان'], _QuickTone(Icons.event_rounded, 2, 'جلسات و هماهنگی‌ها')),
        _QuickSpec(['پیام', 'تیکت', 'پشتیبانی'], _QuickTone(Icons.forum_rounded, 3, 'گفت‌وگو با متقاضیان')),
        _QuickSpec(['گزارش', 'آمار'], _QuickTone(Icons.insights_rounded, 4, 'خلاصه عملکرد معرفی')),
      ];
    case DashPersonaKind.counselor:
    case DashPersonaKind.clinical:
      return const [
        _QuickSpec(['پرونده', 'متقاضی'], _QuickTone(Icons.psychology_alt_rounded, 0, 'پرونده‌های تحت مشاوره')),
        _QuickSpec(['جلسه', 'زمان'], _QuickTone(Icons.event_available_rounded, 2, 'جلسات امروز و آینده')),
        _QuickSpec(['ارزیابی', 'آزمون'], _QuickTone(Icons.rate_review_rounded, 3, 'ارزیابی‌های معوق')),
        _QuickSpec(['پیام', 'تیکت', 'پشتیبانی'], _QuickTone(Icons.chat_bubble_outline_rounded, 4, 'ارتباط با تیم و متقاضی')),
        _QuickSpec(['دوره', 'آموزش'], _QuickTone(Icons.school_rounded, 5, 'منابع و دوره‌های مرتبط')),
      ];
    case DashPersonaKind.secretary:
      return const [
        _QuickSpec(['ثبت', 'ثبت‌نام', 'متقاضی'], _QuickTone(Icons.person_add_alt_1_rounded, 0, 'ثبت‌نام و تکمیل پرونده')),
        _QuickSpec(['جلسه', 'زمان', 'نوبت'], _QuickTone(Icons.schedule_rounded, 1, 'زمان‌بندی جلسات')),
        _QuickSpec(['پرونده'], _QuickTone(Icons.folder_open_rounded, 2, 'پرونده‌های نیازمند اقدام')),
        _QuickSpec(['سفارش', 'پرداخت'], _QuickTone(Icons.receipt_long_rounded, 3, 'سفارش‌ها و پیگیری مالی')),
        _QuickSpec(['اخبار', 'خبر'], _QuickTone(Icons.campaign_rounded, 4, 'اطلاعیه‌های مرکز')),
      ];
    case DashPersonaKind.customer:
    case DashPersonaKind.management:
    case DashPersonaKind.staff:
      return const [
        _QuickSpec(['متقاضی'], _QuickTone(Icons.people_alt_rounded, 0, 'جستجو و مدیریت متقاضیان')),
        _QuickSpec(['سفارش'], _QuickTone(Icons.receipt_long_rounded, 1, 'ثبت و پیگیری سفارش‌ها')),
        _QuickSpec(['دوره'], _QuickTone(Icons.school_rounded, 2, 'مدیریت دوره‌های آموزشی')),
        _QuickSpec(['اشتراک'], _QuickTone(Icons.workspace_premium_rounded, 3, 'اشتراک‌ها و پنل‌های کاربران')),
        _QuickSpec(['اخبار', 'خبر'], _QuickTone(Icons.article_rounded, 4, 'اخبار و اطلاعیه‌ها')),
      ];
  }
}

class StaffQuickAccess extends StatelessWidget {
  const StaffQuickAccess({super.key});

  @override
  Widget build(BuildContext context) {
    final persona = DashPersona.resolve(
      context,
      context.watch<DashboardProvider>().context,
    );
    final entries = _accessibleLeaves(context, persona.kind);
    if (entries.isEmpty) return const SizedBox.shrink();

    return DashPanel(
      accent: persona.accent,
      padding: const EdgeInsetsDirectional.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.bolt_rounded,
            title: 'دسترسی سریع',
            subtitle: 'میان‌برهای روزمرۀ نقش «${persona.roleLabel}»',
            accent: persona.accent,
          ),
          _QuickGrid(entries: entries),
        ],
      ),
    );
  }

  List<_QuickEntry> _accessibleLeaves(
    BuildContext context,
    DashPersonaKind kind,
  ) {
    final menus = context.watch<SidebarMenuProvider>().menus;
    final leaves = <({String title, String url})>[];
    for (final group in menus) {
      for (final node in group.menu ?? const <SidebarNode>[]) {
        _collect(node, leaves);
      }
    }

    final specs = _specsFor(kind);
    final result = <_QuickEntry>[];
    for (final spec in specs) {
      for (final entry in leaves) {
        final title = _normalizeFa(entry.title);
        if (spec.keywords.any((k) => title.contains(_normalizeFa(k)))) {
          if (!result.any((r) => r.url == entry.url)) {
            result.add(_QuickEntry(entry.title, entry.url, spec.tone));
          }
          break;
        }
      }
    }

    if (result.length < 3) {
      for (final entry in leaves) {
        if (result.any((r) => r.url == entry.url)) continue;
        result.add(
          _QuickEntry(
            entry.title,
            entry.url,
            _QuickTone(Icons.apps_rounded, result.length, 'ورود سریع به بخش'),
          ),
        );
        if (result.length >= 5) break;
      }
    }
    return result;
  }

  void _collect(SidebarNode node, List<({String title, String url})> out) {
    if (!node.isAllowed) return;
    if (node.children.isEmpty) {
      if (node.url.isNotEmpty && node.url != '#') {
        out.add((title: node.title, url: node.url));
      }
      return;
    }
    for (final child in node.children) {
      _collect(child, out);
    }
  }
}

class _QuickEntry {
  const _QuickEntry(this.title, this.url, this.tone);
  final String title;
  final String url;
  final _QuickTone tone;
}

class _QuickGrid extends StatelessWidget {
  const _QuickGrid({required this.entries});

  final List<_QuickEntry> entries;

  @override
  Widget build(BuildContext context) {
    final shown = entries.take(5).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return DashboardTwinScroll(
      itemCount: shown.length,
      itemHeight: 104,
      itemBuilder: (index) =>
          _QuickTile(entry: shown[index], tone: shown[index].tone),
    );
  }
}

class _QuickTile extends StatefulWidget {
  const _QuickTile({required this.entry, required this.tone});

  final _QuickEntry entry;
  final _QuickTone tone;

  @override
  State<_QuickTile> createState() => _QuickTileState();
}

class _QuickTileState extends State<_QuickTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final accent = pal.tone(widget.tone.colorIndex);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => context.go(widget.entry.url),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashTokens.radiusMd),
            border: Border.all(
              color: pal.borderOf(accent, _hovered ? 0.5 : 0.2),
              width: _hovered ? 1.4 : 1,
            ),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                pal.wash(accent, 0.22),
                pal.wash(accent, 0.06),
                pal.card,
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
            boxShadow: _hovered ? DashTokens.floatLift(context, accent) : null,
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
                    colors: [accent, Color.lerp(accent, pal.deep, 0.24)!],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: _hovered ? 0.42 : 0.3),
                      blurRadius: _hovered ? 16 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(widget.tone.icon, size: 22, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(13.5, FontWeight.w800, pal.ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.tone.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(11, FontWeight.w500, pal.muted),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pal.wash(accent, _hovered ? 0.2 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 12,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
