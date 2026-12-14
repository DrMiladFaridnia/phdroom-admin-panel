// بازرس چپ — فقط وقتی یک کارت انتخاب شده باشد.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

class StudioLeftInspector extends StatelessWidget {
  const StudioLeftInspector({
    super.key,
    required this.collapsed,
    required this.onToggle,
    required this.selection,
    required this.feed,
    required this.clients,
    required this.providers,
    required this.services,
    required this.resources,
    required this.freeRooms,
    required this.suggestedRoomId,
    required this.workshop,
    required this.busy,
    required this.onClose,
    this.onRoom,
    this.onOnline,
    this.onAttendance,
    this.onStatus,
    required this.onOpenCase,
    this.onWorkshopAttendance,
    this.expandWidth = false,
  });

  final bool collapsed;
  /// در شیت موبایل عرض کامل بگیرد.
  final bool expandWidth;
  final VoidCallback onToggle;
  final StudioSelection selection;
  final CalendarFeedData feed;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final List<ResourceData> resources;
  final List<ResourceData> freeRooms;
  final int? suggestedRoomId;
  final GroupEventData? workshop;
  final bool busy;
  final VoidCallback onClose;
  final ValueChanged<int>? onRoom;
  final VoidCallback? onOnline;
  final ValueChanged<String>? onAttendance;
  final ValueChanged<String>? onStatus;
  final VoidCallback onOpenCase;
  final void Function(int registrationId, bool present)? onWorkshopAttendance;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return Container(
        width: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(right: BorderSide(color: AdminTokens.border)),
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: IconButton(
            tooltip: 'باز کردن جزئیات',
            onPressed: onToggle,
            icon: const Icon(Icons.chevron_right, size: 18),
          ),
        ),
      );
    }
    return Container(
      width: expandWidth ? double.infinity : 320,
      decoration: BoxDecoration(
        color: Colors.white,
        border: expandWidth
            ? null
            : Border(right: BorderSide(color: AdminTokens.border)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'بستن',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 18),
                ),
                Expanded(
                  child: Text(
                    selection.kind == 'workshop'
                        ? 'کلاس'
                        : selection.kind == 'block'
                            ? 'مسدودسازی'
                            : 'نوبت',
                    style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink),
                  ),
                ),
                if (!expandWidth)
                  IconButton(
                    tooltip: 'جمع کردن',
                    onPressed: onToggle,
                    icon: const Icon(Icons.chevron_left, size: 18),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (busy) const LinearProgressIndicator(minHeight: 2),
                if (selection.kind == 'appointment') _appointment(context),
                if (selection.kind == 'workshop') _workshopBody(context),
                if (selection.kind == 'block') _blockBody(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  CalendarAppointmentItem? get _appt {
    for (final item in feed.appointments) {
      if (item.id == selection.id && item.startAt == selection.startAt) return item;
    }
    return null;
  }

  Widget _appointment(BuildContext context) {
    final item = _appt;
    if (item == null) {
      return Text('این نوبت در بازه فعلی نیست', style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted));
    }
    final start = studioParseLocal(item.startAt);
    final end = studioParseLocal(item.endAt);
    final roomItems = <(int, String)>[
      for (final room in freeRooms)
        if (room.isActive && !room.nameCorrupted)
          (
            room.id,
            () {
              final name = room.name.trim();
              if (name.isEmpty) return 'اتاق آزاد';
              var q = 0;
              for (final cu in name.codeUnits) {
                if (cu == 0x3F || cu == 0xFFFD) q++;
              }
              if (q >= 3 && q * 2 >= name.length) return 'اتاق آزاد';
              return room.id == suggestedRoomId ? '$name · پیشنهادی' : name;
            }(),
          ),
    ];
    final currentRoom = item.resourceId;
    if (currentRoom != null &&
        currentRoom > 0 &&
        roomItems.every((e) => e.$1 != currentRoom)) {
      final name = studioResourceName(resources, currentRoom);
      roomItems.insert(0, (currentRoom, name.isEmpty ? 'اتاق فعلی' : name));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line('مراجع', studioClientName(clients, item.clientId, fallback: item.clientName)),
        _line('خدمت', studioServiceName(services, item.serviceId)),
        _line('مشاور', studioProviderName(providers, item.providerId)),
        _line(
          'زمان',
          start == null
              ? '—'
              : '${CommerceFormat.dateTime(start)}${end == null ? '' : ' – ${CommerceFormat.time(end)}'}',
        ),
        _line('وضعیت', studioStatusLabel(item.status)),
        _line('حضور', studioStatusLabel(item.attendance.isEmpty ? 'unknown' : item.attendance)),
        _line('نحوه', studioModeLabel(item.mode)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (studioPaymentLabel(item.paymentStatus).isNotEmpty)
              _pill(studioPaymentLabel(item.paymentStatus), AdminTokens.orange),
            if (item.packageLabel.trim().isNotEmpty)
              _pill(item.packageLabel.trim(), AdminTokens.purple),
            if (item.consentOk != null)
              _pill(
                item.consentOk! ? 'رضایت‌نامه تأیید شده' : 'رضایت‌نامه ناقص',
                item.consentOk! ? AdminTokens.green : AdminTokens.orange,
              ),
          ],
        ),
        if (onRoom != null && item.mode != 'online' && roomItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'اعضای آزاد گروه منابع این بازه',
            style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink),
          ),
          const SizedBox(height: 6),
          AdminDropdown<int>(
            value: currentRoom != null && roomItems.any((e) => e.$1 == currentRoom)
                ? currentRoom
                : roomItems.first.$1,
            items: roomItems,
            onChanged: (v) {
              if (v != null && v != currentRoom) onRoom!(v);
            },
          ),
        ],
        if (onOnline != null && item.mode == 'online') ...[
          const SizedBox(height: 12),
          AdminButton(
            label: 'ساخت / ورود به اتاق آنلاین',
            icon: Icons.videocam_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: onOnline,
          ),
        ],
        if ((onAttendance != null || onStatus != null) &&
            !studioStatusIsTerminal(item.status)) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (onAttendance != null && studioCanSetAttendanceStatus(item.status))
                AdminButton(
                  label: 'ثبت حضور',
                  icon: Icons.check_circle_outline,
                  kind: AdminButtonKind.ghost,
                  onPressed: () => onAttendance!('present'),
                ),
              if (onAttendance != null && studioCanSetAttendanceStatus(item.status))
                AdminButton(
                  label: 'عدم حضور',
                  icon: Icons.person_off_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: () => onAttendance!('absent'),
                ),
              if (onStatus != null && studioCanCompleteStatus(item.status))
                AdminButton(
                  label: 'تکمیل',
                  icon: Icons.task_alt_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: () => onStatus!('documented'),
                ),
              if (onStatus != null && studioCanCancelStatus(item.status))
                AdminButton(
                  label: 'کنسل',
                  icon: Icons.cancel_outlined,
                  kind: AdminButtonKind.danger,
                  onPressed: () => onStatus!('cancelled'),
                ),
            ],
          ),
        ],
        if ((item.caseId ?? 0) > 0 || (item.clientId ?? 0) > 0) ...[
          const SizedBox(height: 8),
          AdminButton(
            label: 'باز کردن پرونده',
            icon: Icons.folder_open_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: onOpenCase,
          ),
        ],
      ],
    );
  }

  Widget _workshopBody(BuildContext context) {
    CalendarWorkshopItem? item;
    for (final row in feed.workshops) {
      if (row.id == selection.id && row.startAt == selection.startAt) item = row;
    }
    if (item == null) {
      return Text('این کلاس در بازه فعلی نیست', style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted));
    }
    final workshopItem = item;
    final start = studioParseLocal(workshopItem.startAt);
    final end = studioParseLocal(workshopItem.endAt);
    final regs = workshop?.registrations ?? const <GroupRegistrationData>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line('عنوان', workshopItem.title),
        _line('مدرس', studioProviderName(providers, workshopItem.providerId)),
        _line(
          'ظرفیت',
          '${studioFaNum(workshopItem.enrolled)}/${studioFaNum(workshopItem.capacity)} نفر',
        ),
        _line(
          'زمان',
          start == null
              ? '—'
              : '${CommerceFormat.dateTime(start)}${end == null ? '' : ' – ${CommerceFormat.time(end)}'}',
        ),
        const SizedBox(height: 10),
        AdminButton(
          label: 'باز کردن کارگاه',
          icon: Icons.open_in_new_rounded,
          kind: AdminButtonKind.ghost,
          onPressed: () => context.go(
            '/calendar-scheduling/workshops/${workshopItem.id}',
          ),
        ),
        const SizedBox(height: 10),
        Text('ثبت‌نام‌شدگان', style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink)),
        const SizedBox(height: 6),
        if (regs.isEmpty)
          Text(
            'فهرست ثبت‌نام خالی است یا هنوز بارگذاری نشده',
            style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
          ),
        for (final reg in regs)
          if (!reg.isCancelled)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: reg.attendance == 'present',
              title: Text(
                studioClientName(clients, reg.clientId),
                style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
              ),
              subtitle: Text(
                reg.attendance == 'present'
                    ? 'حاضر'
                    : reg.attendance == 'absent'
                        ? 'غایب'
                        : 'حضور نامشخص',
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
              ),
              onChanged: onWorkshopAttendance == null
                  ? null
                  : (v) => onWorkshopAttendance!(reg.id, v ?? false),
            ),
      ],
    );
  }

  Widget _blockBody() {
    CalendarBlockItem? item;
    for (final row in feed.blocks) {
      if (row.id == selection.id && row.startAt == selection.startAt) item = row;
    }
    if (item == null) {
      return Text('این مسدودسازی در بازه فعلی نیست', style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted));
    }
    final start = studioParseLocal(item.startAt);
    final end = studioParseLocal(item.endAt);
    final who = item.ownerType == 'resource'
        ? studioResourceName(resources, item.ownerId)
        : studioProviderName(providers, item.ownerId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line('عنوان', item.title),
        _line('برای', who.isEmpty ? '—' : who),
        _line('دلیل', item.reason.trim().isEmpty ? '—' : item.reason.trim()),
        _line(
          'زمان',
          start == null
              ? '—'
              : '${CommerceFormat.dateTime(start)}${end == null ? '' : ' – ${CommerceFormat.time(end)}'}',
        ),
      ],
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted)),
          ),
          Expanded(
            child: Text(value, style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink)),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      ),
      child: Text(label, style: AdminText.ts(11, FontWeight.w700, color)),
    );
  }
}
