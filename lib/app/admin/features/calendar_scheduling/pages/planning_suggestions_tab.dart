// تب «پیشنهادهای بهبود چینش» در فضای /calendar-scheduling

import 'package:access_actions/access_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scheduling/scheduling.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_suggestions_panel.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

/// تب مستقل پیشنهادها — بازهٔ هفتگی + فیلتر شعبه از نوار بالا.
class PlanningSuggestionsTab extends ConsumerStatefulWidget {
  const PlanningSuggestionsTab({
    super.key,
    this.branchId,
  });

  final int? branchId;

  @override
  ConsumerState<PlanningSuggestionsTab> createState() =>
      _PlanningSuggestionsTabState();
}

class _PlanningSuggestionsTabState
    extends ConsumerState<PlanningSuggestionsTab> {
  late DateTime _weekStart;

  @override
  void initState() {
    super.initState();
    _weekStart = studioWeekStart(DateTime.now());
  }

  String get _from => studioIsoDate(_weekStart);
  String get _to =>
      studioIsoDate(_weekStart.add(const Duration(days: 6)));

  String get _weekTitle {
    final a = Jalali.fromDateTime(_weekStart);
    final b = Jalali.fromDateTime(_weekStart.add(const Duration(days: 6)));
    if (a.year == b.year && a.month == b.month) {
      return '${studioFaNum(a.day)} تا ${studioFaNum(b.day)} '
          '${studioJalaliMonths[a.month - 1]} ${studioFaNum(a.year)}';
    }
    return '${DateHelper.toPersianDateShort(_weekStart)} تا '
        '${DateHelper.toPersianDateShort(_weekStart.add(const Duration(days: 6)))}';
  }

  Future<void> _pickWeek() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _weekStart,
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _weekStart = studioWeekStart(picked));
  }

  @override
  Widget build(BuildContext context) {
    final canSuggest = ref.canAction(SchedulingActions.planSuggest);
    if (!canSuggest) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Text(
            'مجوز پیشنهاد بهبود برنامه را ندارید',
            style: AdminText.ts(13.5, FontWeight.w700, AdminTokens.muted),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminTokens.border),
                boxShadow: StudioVisuals.shadowSoft,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AdminTokens.blue,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'پیشنهادهای بهبود چینش',
                          style: AdminText.ts(
                            14.5,
                            FontWeight.w800,
                            AdminTokens.ink,
                          ),
                        ),
                        Text(
                          'گلوگاه‌ها و what-if برای بازهٔ انتخابی',
                          style: AdminText.ts(
                            11.5,
                            FontWeight.w600,
                            AdminTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'هفته قبل',
                    onPressed: () => setState(() {
                      _weekStart =
                          _weekStart.subtract(const Duration(days: 7));
                    }),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  InkWell(
                    onTap: _pickWeek,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Text(
                        _weekTitle,
                        style: AdminText.ts(
                          13,
                          FontWeight.w800,
                          AdminTokens.ink,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'هفته بعد',
                    onPressed: () => setState(() {
                      _weekStart = _weekStart.add(const Duration(days: 7));
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: PlanningSuggestionsPanel(
                  key: ValueKey('sug-$_from-$_to-${widget.branchId}'),
                  branchId: widget.branchId,
                  dateFrom: _from,
                  dateTo: _to,
                  embedded: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
