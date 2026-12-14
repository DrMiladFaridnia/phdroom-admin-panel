// lib/app/widgets/jalali_date_picker/jalali_grid_picker_dialog.dart
//
// دیالوگ تقویم گریدی سه‌مرحله‌ای شمسی (سال ⌅ ماه ⌅ روز [+ ساعت])
//
// این ویجت از پروژه smart_admin_core (showKitJalaliDatePicker در
// shared/dialogs/dialog_kit/dialog_kit.dart) منتقل شده و برای صفحات
// غیرموبایل استفاده می‌شود. صفحات موبایل همان چرخ‌شی
// JalaliWheelPickerDialog را می‌بینند. ورودی/خروجی این دیالوگ دقیقاً
// هم‌خانواده چرخ‌شی است تا کلاس ریسپانسیو JalaliDateTimePickerDialog
// بتواند بین دو نمای گریدی و چرخ‌شی سوییچ کند.

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/_color_palette.dart';

// ============================================================
// 📌 دیالوگ تقویم گریدی شمسی (مناسب دسکتاپ/تبلت)
// ============================================================

class JalaliGridPickerDialog extends StatefulWidget {
  final DateTime? initial;
  final bool includeTime;
  final DateTime? minDate;
  final DateTime? maxDate;

  const JalaliGridPickerDialog({
    super.key,
    this.initial,
    this.includeTime = true,
    this.minDate,
    this.maxDate,
  });

  @override
  State<JalaliGridPickerDialog> createState() => _JalaliGridPickerDialogState();
}

enum _PickerStage { year, month, day, time }

class _JalaliGridPickerDialogState extends State<JalaliGridPickerDialog> {
  late int _year;
  late int _month;
  late int? _day;
  late int _hour;
  late int _minute;
  late int _viewYear;
  late int _viewMonth;
  late int _yearGridStart;
  _PickerStage _stage = _PickerStage.year;

  static const _hoursList = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
    20, 21, 22, 23,
  ];
  static const _minutesList = [
    0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55,
  ];

  /// محدودهٔ سال — همان قانون چرخ‌شی: از سال minDate (یا امروز) تا
  /// سال maxDate (یا امروز+۴۰).
  late final List<int> _yearsList;

  Jalali? get _minJalali =>
      widget.minDate == null ? null : widget.minDate!.toJalali();

  Jalali? get _maxJalali =>
      widget.maxDate == null ? null : widget.maxDate!.toJalali();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = now.toJalali();
    final initial = widget.initial ?? now;
    final base = initial.toJalali();

    final minYear = _minJalali?.year ?? today.year;
    final maxYear = _maxJalali?.year ?? today.year + 40;
    final start = minYear < maxYear ? minYear : maxYear;
    _yearsList = List.generate((maxYear - start).abs() + 1, (i) => start + i);

    _year = _clampYear(base.year);
    _month = base.month;
    _day = base.day;
    if (!_isDayAllowed(_year, _month, _day!)) _day = null;
    _hour = initial.hour;
    _minute = (initial.minute ~/ 5) * 5;
    _viewYear = _year;
    _viewMonth = _month;

    const perPage = 12;
    final idx = _year - _yearsList.first;
    _yearGridStart = (idx ~/ perPage) * perPage;
  }

  int _clampYear(int y) {
    if (y < _yearsList.first) return _yearsList.first;
    if (y > _yearsList.last) return _yearsList.last;
    return y;
  }

  int _monthDays(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    return Jalali(year, month, 1).isLeapYear() ? 30 : 29;
  }

  /// مثل _withinBounds در چرخ‌شی: روز فقط داخل بازه minDate/maxDate مجاز است.
  bool _isDayAllowed(int year, int month, int day) {
    final min = _minJalali;
    final max = _maxJalali;
    if (min != null) {
      if (year < min.year) return false;
      if (year == min.year && month < min.month) return false;
      if (year == min.year && month == min.month && day < min.day) return false;
    }
    if (max != null) {
      if (year > max.year) return false;
      if (year == max.year && month > max.month) return false;
      if (year == max.year && month == max.month && day > max.day) return false;
    }
    return true;
  }

  void _pickYear(int y) {
    setState(() {
      _year = y;
      _viewYear = y;
      final maxDay = _monthDays(y, _month);
      if (_day != null && _day! > maxDay) _day = maxDay;
      _stage = _PickerStage.month;
    });
  }

  void _pickMonth(int m) {
    setState(() {
      _month = m;
      _viewMonth = m;
      final maxDay = _monthDays(_year, m);
      if (_day != null && _day! > maxDay) _day = maxDay;
      if (_day != null && !_isDayAllowed(_year, m, _day!)) _day = null;
      _stage = _PickerStage.day;
    });
  }

  void _shiftMonth(int delta) {
    var y = _viewYear;
    var m = _viewMonth + delta;
    if (m < 1) {
      m = 12;
      y--;
    } else if (m > 12) {
      m = 1;
      y++;
    }
    if (y < _yearsList.first || y > _yearsList.last) return;
    setState(() {
      _viewYear = y;
      _viewMonth = m;
    });
  }

  void _confirm() {
    if (_day == null) return;
    // مرحله تاریخ → ساعت (مثل دکمه «ادامه» چرخ‌شی)
    if (widget.includeTime && _stage != _PickerStage.time) {
      setState(() => _stage = _PickerStage.time);
      return;
    }
    final selected = Jalali(_year, _month, _day!).toDateTime();
    // ساعت/دقیقه همیشه از _hour/_minute (مقدار اولیه) می‌آید — دقیقاً مثل
    // چرخ‌شی؛ وقتی includeTime=false است کاربر ساعت را نمی‌بیند ولی زمان
    // مقدار اولیه حفظ می‌شود.
    final result = DateTime(
      selected.year,
      selected.month,
      selected.day,
      _hour,
      _minute,
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        width: 430,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            const SizedBox(height: 14),
            _buildStageBar(context),
            const SizedBox(height: 12),
            SizedBox(
              // نمای روز در ماه‌های ۳۱ روزه‌ای که اواخر هفته شروع می‌شود
              // به ۶ سطر نیاز دارد؛ ارتفاع ثابت ۲۹۶ سطر آخر را می‌برید.
              height: switch (_stage) {
                _PickerStage.day => 348,
                _PickerStage.time => 420,
                _ => 296,
              },
              child: switch (_stage) {
                _PickerStage.year => _buildYearGrid(context),
                _PickerStage.month => _buildMonthGrid(context),
                _PickerStage.day => _buildDayView(context),
                _PickerStage.time => _buildTimeView(context),
              },
            ),
            const SizedBox(height: 12),
            _buildSelectionRow(context),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      textStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                    child: const Text('انصراف'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _day == null ? null : _confirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      textStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w700),
                    ),
                    child: Text(
                      widget.includeTime && _stage != _PickerStage.time
                          ? 'ادامه'
                          : 'تأیید',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (_stage != _PickerStage.year)
          InkWell(
            onTap: () => setState(() => _stage = switch (_stage) {
                  _PickerStage.time => _PickerStage.day,
                  _PickerStage.day => _PickerStage.month,
                  _PickerStage.month => _PickerStage.year,
                  _PickerStage.year => _PickerStage.year,
                }),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.arrow_back_rounded, size: 20),
            ),
          ),
        if (_stage != _PickerStage.year) const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.calendar_month_outlined,
              color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('انتخاب تاریخ',
                  style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.2)),
              Text('ابتدا سال، سپس ماه و بعد روز را انتخاب کنید',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
            ],
          ),
        ),
        InkWell(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: context.palette.onSurfaceVariant.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.close_rounded,
                size: 20, color: context.palette.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildStageBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    bool accessible(_PickerStage s) => switch (s) {
          _PickerStage.year => true,
          _PickerStage.month => _year > 0,
          _PickerStage.day => _year > 0 && _month > 0,
          _PickerStage.time => _day != null,
        };
    Widget seg(_PickerStage s, String label) {
      final active = _stage == s;
      final done = s.index < _stage.index;
      return Expanded(
        child: InkWell(
          onTap: accessible(s) ? () => setState(() => _stage = s) : null,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: active || done ? colorScheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active || done
                    ? Colors.white
                    : context.palette.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    final stages = <Widget>[
      seg(_PickerStage.year, '۱. سال'),
      const SizedBox(width: 3),
      seg(_PickerStage.month, '۲. ماه'),
      const SizedBox(width: 3),
      seg(_PickerStage.day, '۳. روز'),
    ];
    if (widget.includeTime) {
      stages
        ..add(const SizedBox(width: 3))
        ..add(seg(_PickerStage.time, '۴. ساعت'));
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.palette.onSurfaceVariant.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: stages),
    );
  }

  Widget _buildYearGrid(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const perPage = 12;
    final pages = (_yearsList.length / perPage).ceil();
    final page = (_yearGridStart ~/ perPage).clamp(0, pages - 1);
    final items = _yearsList.skip(page * perPage).take(perPage).toList();
    return Column(
      children: [
        _buildPager(context,
            canPrev: page > 0,
            canNext: page < pages - 1,
            title: '${_fa(items.first)} – ${_fa(items.last)}',
            onPrev: () => setState(() => _yearGridStart = (page - 1) * perPage),
            onNext: () => setState(() => _yearGridStart = (page + 1) * perPage)),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.35,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: items.map((y) {
              final selected = y == _year;
              return InkWell(
                onTap: () => _pickYear(y),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? colorScheme.primary : null,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: selected
                            ? colorScheme.primary
                            : context.palette.onSurfaceVariant
                                .withValues(alpha: 0.35)),
                  ),
                  child: Center(
                    child: Text(
                      _fa(y),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected
                            ? Colors.white
                            : context.palette.onSurface,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.9,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(12, (i) {
        final m = i + 1;
        final selected = m == _month;
        return InkWell(
          onTap: () => _pickMonth(m),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              color: selected ? colorScheme.primary : null,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: selected
                      ? colorScheme.primary
                      : context.palette.onSurfaceVariant
                          .withValues(alpha: 0.35)),
            ),
            child: Center(
              child: Text(
                _monthName(m),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? Colors.white : context.palette.onSurface,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildDayView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final today = DateTime.now().toJalali();
    // شنبه = ستون ۰؛ weekday فلاتر شنبه را ۶ می‌دهد، پس (۶+۱)%۷ = ۰
    final offset =
        (Jalali(_viewYear, _viewMonth, 1).toDateTime().weekday + 1) % 7;
    final total = _monthDays(_viewYear, _viewMonth);
    // فقط سطرهای لازم رندر می‌شوند تا سطر آخر از کادر بیرون نزند.
    final int cells = ((offset + total + 6) ~/ 7) * 7;
    return Column(
      children: [
        _buildPager(context,
            canPrev: !(_viewYear == _yearsList.first && _viewMonth == 1),
            canNext: !(_viewYear == _yearsList.last && _viewMonth == 12),
            title: '${_monthName(_viewMonth)} ${_fa(_viewYear)}',
            onPrev: () => _shiftMonth(-1),
            onNext: () => _shiftMonth(1)),
        const SizedBox(height: 8),
        Row(
          children: const [
            'ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج',
          ].map((w) => Expanded(
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
              )).toList(),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 3,
              childAspectRatio: 1.2,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cells,
            itemBuilder: (_, i) {
              final day = i - offset + 1;
              if (day < 1 || day > total) return const SizedBox.shrink();
              final dt = Jalali(_viewYear, _viewMonth, day);
              final allowed = _isDayAllowed(_viewYear, _viewMonth, day);
              final isToday = dt.year == today.year &&
                  dt.month == today.month &&
                  dt.day == today.day;
              final selected = _day == day &&
                  _viewYear == _year &&
                  _viewMonth == _month;
              return InkWell(
                onTap: allowed
                    ? () => setState(() {
                          _year = _viewYear;
                          _month = _viewMonth;
                          _day = day;
                        })
                    : null,
                customBorder: const CircleBorder(),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.primary
                        : isToday
                            ? colorScheme.primary.withValues(alpha: 0.12)
                            : null,
                    shape: BoxShape.circle,
                    border: isToday && !selected
                        ? Border.all(color: colorScheme.primary, width: 1.2)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _fa(day),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: selected || isToday
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: !allowed
                          ? context.palette.onSurfaceVariant
                              .withValues(alpha: 0.35)
                          : selected
                              ? Colors.white
                              : context.palette.onSurface,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // مرحله ساعت — گرید کلیکی (دسکتاپ)؛ بدون چرخ‌شی سخت
  Widget _buildTimeView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final presets = <(String, int, int)>[
      ('الان', now.hour, (now.minute ~/ 5) * 5),
      ('۰۹:۰۰', 9, 0),
      ('۱۲:۰۰', 12, 0),
      ('۱۵:۰۰', 15, 0),
      ('۱۸:۰۰', 18, 0),
      ('۲۱:۰۰', 21, 0),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              '${_fa(_hour.toString().padLeft(2, '0'))}:${_fa(_minute.toString().padLeft(2, '0'))}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 42,
                fontWeight: FontWeight.w900,
                color: colorScheme.primary,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final p in presets)
                ActionChip(
                  label: Text(
                    p.$1,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  onPressed: () => setState(() {
                    _hour = p.$2;
                    _minute = p.$3;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'ساعت',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            flex: 3,
            child: GridView.builder(
              itemCount: _hoursList.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, i) {
                final h = _hoursList[i];
                final selected = h == _hour;
                return _TimeChip(
                  label: _fa(h.toString().padLeft(2, '0')),
                  selected: selected,
                  onTap: () => setState(() => _hour = h),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'دقیقه',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            flex: 2,
            child: GridView.builder(
              itemCount: _minutesList.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, i) {
                final m = _minutesList[i];
                final selected = m == _minute;
                return _TimeChip(
                  label: _fa(m.toString().padLeft(2, '0')),
                  selected: selected,
                  onTap: () => setState(() => _minute = m),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPager(
    BuildContext context, {
    required bool canPrev,
    required bool canNext,
    required String title,
    required VoidCallback onPrev,
    required VoidCallback onNext,
  }) {
    // آیکون‌های جهت‌دار فلاتر در RTL آینه‌ای می‌شوند: در سمت راست
    // فلش به راست (قبلی) و در سمت چپ فلش به چپ (بعدی) دیده می‌شود.
    Widget arrow(bool next) {
      final enabled = next ? canNext : canPrev;
      return InkWell(
        onTap: enabled ? (next ? onNext : onPrev) : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            next ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            size: 22,
            color: enabled
                ? context.palette.onSurface
                : context.palette.onSurfaceVariant.withValues(alpha: 0.35),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // فرزند اول در RTL سمت راست: فلش «قبلی»
        arrow(false),
        Text(title,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.palette.onSurface,
            )),
        // فرزند آخر در RTL سمت چپ: فلش «بعدی»
        arrow(true),
      ],
    );
  }

  Widget _buildSelectionRow(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Widget chip(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
              )),
        );

    final dayText = _day == null
        ? 'روز را انتخاب کنید'
        : '${_fa(_day!)} ${_monthName(_month)} ${_fa(_year)}';
    final timeText =
        widget.includeTime ? ' — ${_fa(_hour.toString().padLeft(2, '0'))}:${_fa(_minute.toString().padLeft(2, '0'))}' : '';
    return Row(
      children: [
        chip(_fa(_year)),
        const SizedBox(width: 6),
        if (_stage != _PickerStage.year) chip(_monthName(_month)),
        const Spacer(),
        Text(
          _stage == _PickerStage.day || _stage == _PickerStage.time
              ? '$dayText$timeText'
              : '',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  static String _monthName(int month) {
    const names = [
      'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
      'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
    ];
    return names[month - 1];
  }

  static String _fa(Object n) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return n.toString().split('').map((c) {
      final idx = '0123456789'.indexOf(c);
      return idx >= 0 ? fa[idx] : c;
    }).join();
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primary
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? Colors.white : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
