// نوار بالای استودیوی تقویم شعبه — یک ردیف با ارتفاع ثابت.

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

class StudioToolbar extends StatelessWidget {
  const StudioToolbar({
    super.key,
    required this.branches,
    required this.branchId,
    required this.onBranch,
    required this.anchor,
    required this.view,
    required this.axis,
    required this.onToday,
    required this.onPrev,
    required this.onNext,
    required this.onPickDate,
    required this.onView,
    required this.onAxis,
    required this.onCreate,
    required this.onSettings,
  });

  final List<BranchData> branches;
  final int? branchId;
  final ValueChanged<int?> onBranch;
  final DateTime anchor;
  final StudioViewMode view;
  final StudioAxis axis;
  final VoidCallback onToday;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final ValueChanged<StudioViewMode> onView;
  final ValueChanged<StudioAxis> onAxis;
  final ValueChanged<String> onCreate;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final branchValue = branchId ?? studioAllBranches;
    final branchItems = <(int, String)>[
      (studioAllBranches, 'همه شعب / آنلاین'),
      for (final b in branches)
        if (b.isActive) (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
    ];
    final title = switch (view) {
      StudioViewMode.day => studioDayTitle(anchor),
      StudioViewMode.week => studioWeekTitle(anchor),
      StudioViewMode.month => studioMonthTitle(anchor),
    };

    return Material(
      color: Colors.white,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: StudioVisuals.border)),
        ),
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            SizedBox(
              width: 210,
              child: Center(
                child: AdminDropdown<int>(
                  value: branchItems.any((e) => e.$1 == branchValue)
                      ? branchValue
                      : studioAllBranches,
                  items: branchItems,
                  onChanged: (v) => onBranch(
                    v == null || v == studioAllBranches ? null : v,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _textBtn('امروز', onToday),
            IconButton(
              tooltip: 'قبلی',
              onPressed: onPrev,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: 'بعدی',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_left),
            ),
            InkWell(
              onTap: onPickDate,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    title,
                    style: AdminText.ts(13.5, FontWeight.w800, StudioVisuals.ink),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _seg(
              labels: const ['روزانه', 'هفتگی', 'ماهانه'],
              index: view.index,
              onPick: (i) => onView(StudioViewMode.values[i]),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 190,
              child: Center(
                child: AdminDropdown<String>(
                  value: axis == StudioAxis.counselor ? 'provider' : 'resource',
                  items: const [
                    ('provider', 'بر اساس مشاور'),
                    ('resource', 'بر اساس اتاق و کلاس'),
                  ],
                  onChanged: (v) => onAxis(
                    v == 'resource' ? StudioAxis.resource : StudioAxis.counselor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              tooltip: 'ثبت جدید',
              onSelected: onCreate,
              itemBuilder: (ctx) => const [
                PopupMenuItem(value: 'appointment', child: Text('نوبت جدید')),
                PopupMenuItem(
                  value: 'plan',
                  child: Text('شروع برنامه‌ریزی'),
                ),
                PopupMenuItem(
                  value: 'manual_plan',
                  child: Text('رزرو دستی چند جلسه'),
                ),
                PopupMenuItem(value: 'workshop', child: Text('کلاس / کارگاه')),
                PopupMenuItem(value: 'block', child: Text('مسدودسازی / مرخصی')),
              ],
              child: IgnorePointer(
                child: AdminButton(
                  label: 'ثبت جدید',
                  icon: Icons.add_rounded,
                  onPressed: () {},
                ),
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: AdminButton(
                label: 'شروع برنامه‌ریزی',
                icon: Icons.auto_awesome_rounded,
                onPressed: () => onCreate('plan'),
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: AdminButton(
                label: 'تنظیمات بافر و قوانین',
                icon: Icons.tune_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: onSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textBtn(String label, VoidCallback onTap) {
    return Center(
      child: TextButton(
        onPressed: onTap,
        child: Text(
          label,
          style: AdminText.ts(13, FontWeight.w700, StudioVisuals.focus),
        ),
      ),
    );
  }

  Widget _seg({
    required List<String> labels,
    required int index,
    required ValueChanged<int> onPick,
  }) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: StudioVisuals.mistDeep,
          borderRadius: BorderRadius.circular(StudioVisuals.radiusPill),
          border: Border.all(color: StudioVisuals.border),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              InkWell(
                onTap: () => onPick(i),
                borderRadius: BorderRadius.circular(StudioVisuals.radiusPill),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: index == i ? Colors.white : Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(StudioVisuals.radiusPill),
                    boxShadow: index == i ? StudioVisuals.shadowSoft : null,
                  ),
                  child: Text(
                    labels[i],
                    style: AdminText.ts(
                      12.5,
                      FontWeight.w700,
                      index == i ? StudioVisuals.focus : StudioVisuals.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
