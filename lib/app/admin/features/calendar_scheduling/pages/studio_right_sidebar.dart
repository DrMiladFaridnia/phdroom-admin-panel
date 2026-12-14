// نوار راست استودیو — ماه کوچک، مشاوران، منابع، لیست انتظار.

import 'package:flutter/material.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

class StudioRightSidebar extends StatelessWidget {
  const StudioRightSidebar({
    super.key,
    required this.collapsed,
    required this.onToggle,
    required this.anchor,
    required this.busyDays,
    required this.onPickDay,
    required this.providers,
    required this.hiddenProviders,
    required this.onShift,
    required this.onToggleProvider,
    required this.onEditProvider,
    required this.resources,
    required this.poolTags,
    required this.onCreateResource,
    required this.waitlist,
    required this.waitlistLabel,
  });

  final bool collapsed;
  final VoidCallback onToggle;
  final DateTime anchor;
  final Set<String> busyDays;
  final ValueChanged<DateTime> onPickDay;
  final List<ProviderSummary> providers;
  final Set<int> hiddenProviders;
  final bool Function(int providerId) onShift;
  final ValueChanged<int> onToggleProvider;
  final ValueChanged<ProviderSummary> onEditProvider;
  final List<ResourceData> resources;
  final Map<int, List<String>> poolTags;
  final VoidCallback onCreateResource;
  final List<WaitlistEntryData> waitlist;
  final String Function(WaitlistEntryData entry) waitlistLabel;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return _Rail(icon: Icons.chevron_left, tooltip: 'باز کردن نوار', onTap: onToggle);
    }
    return Container(
      width: 292,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: AdminTokens.border)),
      ),
      child: Column(
        children: [
          _Head(title: 'شعبه', onToggle: onToggle),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: _MiniMonth(
              anchor: anchor,
              busyDays: busyDays,
              onPickDay: onPickDay,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              children: [
                _SectionTitle('مشاوران'),
                if (providers.isEmpty)
                  Text(
                    'مشاوری ثبت نشده',
                    style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
                  ),
                for (final row in providers)
                  _CounselorRow(
                    name: row.fullName.trim().isEmpty ? 'مشاور' : row.fullName.trim(),
                    visible: !hiddenProviders.contains(row.id),
                    onShift: onShift(row.id),
                    onToggle: () => onToggleProvider(row.id),
                    onEdit: () => onEditProvider(row),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(child: _SectionTitle('اتاق و تجهیزات')),
                    TextButton.icon(
                      onPressed: onCreateResource,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('منبع جدید'),
                    ),
                  ],
                ),
                if (resources.isEmpty)
                  Text(
                    'منبعی برای این شعبه نیست',
                    style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
                  ),
                for (final row in resources)
                  _ResourceRow(
                    resource: row,
                    pools: poolTags[row.id] ?? const [],
                  ),
                const SizedBox(height: 12),
                _SectionTitle('لیست انتظار'),
                if (waitlist.isEmpty)
                  Text(
                    'کسی در انتظار نیست',
                    style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
                  ),
                for (final entry in waitlist)
                  Draggable<StudioDragData>(
                    data: StudioDragData.waitlist(entry),
                    feedback: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        color: AdminTokens.tealPale,
                        child: Text(
                          waitlistLabel(entry),
                          style: AdminText.ts(12, FontWeight.w700, AdminTokens.teal),
                        ),
                      ),
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        color: AdminTokens.headerBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AdminTokens.border),
                      ),
                      child: Text(
                        waitlistLabel(entry),
                        style: AdminText.ts(12, FontWeight.w600, AdminTokens.ink),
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

class _Rail extends StatelessWidget {
  const _Rail({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: AdminTokens.border)),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.title, required this.onToggle});
  final String title;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          const SizedBox(width: 10),
          Text(title, style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink)),
          const Spacer(),
          IconButton(
            tooltip: 'جمع کردن',
            onPressed: onToggle,
            icon: const Icon(Icons.chevron_right, size: 18),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Text(text, style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink)),
    );
  }
}

class _MiniMonth extends StatelessWidget {
  const _MiniMonth({
    required this.anchor,
    required this.busyDays,
    required this.onPickDay,
  });

  final DateTime anchor;
  final Set<String> busyDays;
  final ValueChanged<DateTime> onPickDay;

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(anchor);
    final first = Jalali(j.year, j.month, 1).toDateTime();
    final start = studioWeekStart(first);
    const headers = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AdminTokens.headerBg,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        children: [
          Text(
            studioMonthTitle(anchor),
            style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final h in headers)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: AdminText.ts(10.5, FontWeight.w700, AdminTokens.muted),
                    ),
                  ),
                ),
            ],
          ),
          for (var r = 0; r < 6; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _DayDot(
                      day: start.add(Duration(days: r * 7 + c)),
                      inMonth: Jalali.fromDateTime(
                            start.add(Duration(days: r * 7 + c)),
                          ).month ==
                          j.month,
                      selected: studioSameDay(
                        start.add(Duration(days: r * 7 + c)),
                        anchor,
                      ),
                      busy: busyDays.contains(
                        studioIsoDate(start.add(Duration(days: r * 7 + c))),
                      ),
                      onTap: () => onPickDay(start.add(Duration(days: r * 7 + c))),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.busy,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(day);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AdminTokens.blue : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(
                NumberHelper.toPersian(j.day),
                style: AdminText.ts(
                  10.5,
                  FontWeight.w700,
                  selected
                      ? Colors.white
                      : (inMonth ? AdminTokens.ink : AdminTokens.muted),
                ),
              ),
            ),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: busy ? AdminTokens.teal : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounselorRow extends StatelessWidget {
  const _CounselorRow({
    required this.name,
    required this.visible,
    required this.onShift,
    required this.onToggle,
    required this.onEdit,
  });

  final String name;
  final bool visible;
  final bool onShift;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Checkbox(
            value: visible,
            visualDensity: VisualDensity.compact,
            onChanged: (_) => onToggle(),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: onShift ? AdminTokens.green : AdminTokens.muted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
            ),
          ),
          IconButton(
            tooltip: 'شیفت و مرخصی',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 16),
          ),
        ],
      ),
    );
  }
}

class _ResourceRow extends StatelessWidget {
  const _ResourceRow({required this.resource, required this.pools});
  final ResourceData resource;
  final List<String> pools;

  @override
  Widget build(BuildContext context) {
    final type = resource.typeTitleFa.trim().isEmpty ? 'منبع' : resource.typeTitleFa.trim();
    final name = resource.name.trim().isEmpty ? type : resource.name.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
            ),
          ),
          Text(
            '${studioFaNum(resource.capacity)} نفر',
            style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AdminTokens.bluePale,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              type,
              style: AdminText.ts(10, FontWeight.w700, AdminTokens.blue),
            ),
          ),
          if (pools.isNotEmpty) ...[
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                pools.first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(10, FontWeight.w600, AdminTokens.purple),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
