import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/timeline/timeline_providers.dart';

/// Filter chip definitions for the unified case timeline.
const _timelineFilters = <(String, String)>[
  ('status', 'وضعیت'),
  ('counselor', 'مشاور'),
  ('session', 'جلسات'),
  ('note', 'یادداشت‌ها'),
  ('assessment', 'آزمون‌ها'),
  ('care_plan', 'برنامه درمان'),
  ('document', 'مدارک'),
  ('consent', 'رضایت‌نامه'),
  ('referral', 'ارجاع'),
  ('invoice', 'صورت‌حساب'),
  ('subscription', 'اشتراک'),
];

(Color, Color, IconData) _styleForType(String eventType) {
  switch (eventType) {
    case 'status_change':
    case 'status_transition':
    case 'opened':
    case 'form_linked':
    case 'intake':
      return (AdminTokens.bluePale, AdminTokens.blue, Icons.swap_horiz_rounded);
    case 'counselor_change':
    case 'counselor_assigned':
      return (
        AdminTokens.indigoPale,
        AdminTokens.indigo,
        Icons.psychology_alt_outlined,
      );
    case 'session_booked':
    case 'session':
      return (AdminTokens.skyPale, AdminTokens.sky, Icons.event_available_outlined);
    case 'session_held':
      return (AdminTokens.greenPale, AdminTokens.green, Icons.event_rounded);
    case 'session_canceled':
      return (AdminTokens.orangePale, AdminTokens.orange, Icons.event_busy_outlined);
    case 'session_no_show':
      return (AdminTokens.redPale, AdminTokens.red, Icons.person_off_outlined);
    case 'note_added':
    case 'note_finalized':
    case 'note_addendum':
      return (AdminTokens.tealPale, AdminTokens.teal, Icons.notes_outlined);
    case 'assessment_assigned':
    case 'assessment':
      return (
        AdminTokens.purplePale,
        AdminTokens.purple,
        Icons.assignment_outlined,
      );
    case 'assessment_completed':
      return (
        AdminTokens.purplePale,
        AdminTokens.purple,
        Icons.assessment_outlined,
      );
    case 'care_plan':
    case 'care_plan_change':
      return (
        AdminTokens.mintPale,
        AdminTokens.mint,
        Icons.medical_services_outlined,
      );
    case 'document':
    case 'document_attached':
      return (
        AdminTokens.bluePale,
        AdminTokens.blue,
        Icons.attach_file_outlined,
      );
    case 'consent':
      return (
        AdminTokens.greenPale,
        AdminTokens.green,
        Icons.verified_user_outlined,
      );
    case 'referral':
      return (AdminTokens.orangePale, AdminTokens.orange, Icons.send_outlined);
    case 'invoice':
      return (
        AdminTokens.indigoPale,
        AdminTokens.indigo,
        Icons.receipt_long_outlined,
      );
    case 'payment':
      return (
        AdminTokens.greenPale,
        AdminTokens.green,
        Icons.payments_outlined,
      );
    case 'subscription':
      return (
        AdminTokens.pinkPale,
        AdminTokens.pink,
        Icons.card_membership_outlined,
      );
    default:
      return (
        AdminTokens.greenPale,
        AdminTokens.green,
        clinicalTimelineIcon(eventType),
      );
  }
}

String _jalaliDayKey(String iso) {
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final j = Jalali.fromDateTime(dt);
  String two(int n) => n < 10 ? '0$n' : '$n';
  return '${j.year}/${two(j.month)}/${two(j.day)}';
}

String _jalaliDayTitle(String iso) {
  final key = _jalaliDayKey(iso);
  if (key.isEmpty) return 'بدون تاریخ';
  final now = DateTime.now();
  final today = _jalaliDayKey(now.toIso8601String());
  final yesterday =
      _jalaliDayKey(now.subtract(const Duration(days: 1)).toIso8601String());
  if (key == today) return 'امروز · $key';
  if (key == yesterday) return 'دیروز · $key';
  return key;
}

Map<String, List<CaseTimelineEventData>> _groupByJalaliDay(
  List<CaseTimelineEventData> rows,
) {
  final map = <String, List<CaseTimelineEventData>>{};
  for (final row in rows) {
    final key = _jalaliDayKey(row.createdAt);
    (map[key] ??= []).add(row);
  }
  return map;
}

/// Unified chronological feed for one clinical case (workspace Timeline tab).
class TimelineTab extends ConsumerStatefulWidget {
  const TimelineTab({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends ConsumerState<TimelineTab> {
  final Set<String> _selectedTypes = {};
  int _page = 1;
  static const _pageSize = 40;

  CaseTimelineQuery _query(BuildContext context) {
    final key = caseWorkspaceKey(context, caseId: widget.caseId);
    final types = _selectedTypes.toList()..sort();
    return CaseTimelineQuery(
      key: key,
      page: _page,
      pageSize: _pageSize,
      types: types,
    );
  }

  void _toggleType(String type) {
    setState(() {
      if (_selectedTypes.contains(type)) {
        _selectedTypes.remove(type);
      } else {
        _selectedTypes.add(type);
      }
      _page = 1;
    });
  }

  Future<void> _openEvent(
    BuildContext context,
    CaseTimelineEventData ev,
  ) async {
    final (pale, color, icon) = _styleForType(ev.eventType);
    final title = ev.eventLabel.trim().isEmpty ? 'رویداد' : ev.eventLabel.trim();
    final payloadTitle = ev.payload['title']?.toString().trim() ?? '';
    final lines = <String>[
      if (ev.actorName.trim().isNotEmpty) 'عامل: ${ev.actorName.trim()}',
      if (ev.fromStatus.trim().isNotEmpty || ev.toStatus.trim().isNotEmpty)
        'وضعیت: ${ev.fromStatus} → ${ev.toStatus}'.trim(),
      if (payloadTitle.isNotEmpty && payloadTitle != title)
        'عنوان: $payloadTitle',
      if (ev.note.trim().isNotEmpty) ev.note.trim(),
      'زمان: ${formBuilderJalaliDate(ev.createdAt)}',
      if (ev.refType.isNotEmpty) 'نوع مرجع: ${_refTypeFa(ev.refType)}',
    ];

    await showAdminDialog<void>(
      context,
      title: title,
      subtitle: _categoryFa(ev.eventType),
      icon: icon,
      width: 480,
      height: 360,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pale,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  line,
                  style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                ),
              ),
            if (lines.isEmpty)
              Text(
                'جزئیات بیشتری ثبت نشده است.',
                style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
              ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  String _categoryFa(String eventType) {
    for (final entry in _timelineFilters) {
      final group = entry.$1;
      // Match via known prefixes / exact groups used by backend.
      if (eventType == group ||
          eventType.startsWith('${group}_') ||
          (group == 'status' &&
              (eventType == 'opened' ||
                  eventType == 'intake' ||
                  eventType == 'form_linked' ||
                  eventType == 'status_change' ||
                  eventType == 'status_transition')) ||
          (group == 'counselor' && eventType.contains('counselor')) ||
          (group == 'session' && eventType.startsWith('session')) ||
          (group == 'note' && eventType.startsWith('note')) ||
          (group == 'assessment' && eventType.startsWith('assessment')) ||
          (group == 'care_plan' && eventType.startsWith('care_plan')) ||
          (group == 'document' && eventType.startsWith('document')) ||
          (group == 'invoice' &&
              (eventType == 'invoice' || eventType == 'payment'))) {
        return entry.$2;
      }
    }
    return 'رویداد پرونده';
  }

  String _refTypeFa(String refType) {
    switch (refType) {
      case 'case':
      case 'case_status':
        return 'پرونده';
      case 'counselor':
        return 'مشاور';
      case 'session':
        return 'جلسه';
      case 'booking':
        return 'رزرو';
      case 'note':
      case 'party_note':
        return 'یادداشت';
      case 'assessment':
        return 'آزمون';
      case 'care_plan':
        return 'برنامه درمان';
      case 'homework':
        return 'تکلیف';
      case 'document':
        return 'مدرک';
      case 'consent':
        return 'رضایت‌نامه';
      case 'referral':
        return 'ارجاع';
      case 'invoice':
        return 'صورت‌حساب';
      case 'payment':
        return 'پرداخت';
      case 'subscription':
        return 'اشتراک';
      case 'intake':
        return 'پذیرش';
      default:
        return refType;
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query(context);
    final async = ref.watch(caseTimelineProvider(query));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              FilterChip(
                label: const Text('همه'),
                selected: _selectedTypes.isEmpty,
                onSelected: (_) {
                  setState(() {
                    _selectedTypes.clear();
                    _page = 1;
                  });
                },
                selectedColor: AdminTokens.greenPale,
                checkmarkColor: AdminTokens.green,
                labelStyle: AdminText.ts(
                  12,
                  FontWeight.w700,
                  _selectedTypes.isEmpty ? AdminTokens.green : AdminTokens.ink,
                ),
                side: BorderSide(
                  color: _selectedTypes.isEmpty
                      ? AdminTokens.green
                      : AdminTokens.border,
                ),
              ),
              const SizedBox(width: 8),
              for (final (code, label) in _timelineFilters) ...[
                FilterChip(
                  label: Text(label),
                  selected: _selectedTypes.contains(code),
                  onSelected: (_) => _toggleType(code),
                  selectedColor: AdminTokens.greenPale,
                  checkmarkColor: AdminTokens.green,
                  labelStyle: AdminText.ts(
                    12,
                    FontWeight.w700,
                    _selectedTypes.contains(code)
                        ? AdminTokens.green
                        : AdminTokens.ink,
                  ),
                  side: BorderSide(
                    color: _selectedTypes.contains(code)
                        ? AdminTokens.green
                        : AdminTokens.border,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => tabEmpty(
            icon: Icons.timeline_rounded,
            title: 'بارگذاری خط زمانی ناموفق بود',
            subtitle: 'دوباره این زبانه را باز کنید.',
          ),
          data: (page) {
            if (page.results.isEmpty) {
              return tabEmpty(
                icon: Icons.timeline_rounded,
                title: 'هنوز رویدادی در خط زمانی نیست',
                subtitle:
                    'جلسات، یادداشت‌ها، آزمون‌ها، مدارک و تغییرات پرونده اینجا دیده می‌شوند.',
              );
            }
            final groups = _groupByJalaliDay(page.results);
            final keys = groups.keys.toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final dayKey in keys) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
                    child: Text(
                      _jalaliDayTitle(
                        groups[dayKey]!.first.createdAt,
                      ),
                      style: AdminText.ts(
                        12.5,
                        FontWeight.w800,
                        AdminTokens.muted,
                      ),
                    ),
                  ),
                  for (final ev in groups[dayKey]!)
                    _TimelineEventTile(
                      event: ev,
                      onTap: () => _openEvent(context, ev),
                    ),
                ],
                if (page.totalPages > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: page.hasPrevious
                            ? () => setState(() => _page = _page - 1)
                            : null,
                        child: const Text('قبلی'),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${page.currentPage} / ${page.totalPages}',
                          style: AdminText.ts(
                            12.5,
                            FontWeight.w700,
                            AdminTokens.muted,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: page.hasNext
                            ? () => setState(() => _page = _page + 1)
                            : null,
                        child: const Text('بعدی'),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TimelineEventTile extends StatelessWidget {
  const _TimelineEventTile({required this.event, required this.onTap});

  final CaseTimelineEventData event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (pale, color, icon) = _styleForType(event.eventType);
    final title =
        event.eventLabel.trim().isEmpty ? 'رویداد' : event.eventLabel.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AdminTokens.surface(context, radius: 16),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(
            title,
            style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (event.actorName.trim().isNotEmpty)
                Text(
                  'عامل: ${event.actorName}',
                  style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                ),
              if (event.note.trim().isNotEmpty)
                Text(
                  event.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                ),
              Text(
                formBuilderJalaliDate(event.createdAt),
                style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
              ),
            ],
          ),
          trailing: Icon(
            Icons.chevron_left_rounded,
            color: color.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
