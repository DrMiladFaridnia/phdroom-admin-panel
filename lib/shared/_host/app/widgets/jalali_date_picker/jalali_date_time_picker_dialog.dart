// lib/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart
//
// دیالوگ انتخاب تاریخ + ساعت شمسی — نقطهٔ ورود ریسپانسیو کل اپ
//
//   final picked = await showDialog<DateTime>(
//     context: context,
//     builder: (_) => JalaliDateTimePickerDialog(
//       initial: value,
//       includeTime: false,
//       title: 'انتخاب تاریخ تولد',
//     ),
//   );
//
// رفتار ریسپانسیو (سایز صفحه، نه پلتفرم):
//   • عرض < ۶۴۰ → JalaliWheelPickerDialog (چرخ‌شی مدرن شیت‌مانند)
//   • عرض >= ۶۴۰ → JalaliGridPickerDialog (گرید دسکتاپ)

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_grid_picker_dialog.dart';

class JalaliDateTimePickerDialog extends StatelessWidget {
  final DateTime? initial;
  final bool includeTime;
  final DateTime? minDate;
  final DateTime? maxDate;
  final String? title;
  final String? subtitle;
  final String? confirmLabel;

  /// آستانهٔ موبایل — هم‌ارز AdminTokens.mobileBreakpoint (۶۴۰).
  static const double mobileBreakpoint = 640;

  const JalaliDateTimePickerDialog({
    super.key,
    this.initial,
    this.includeTime = true,
    this.minDate,
    this.maxDate,
    this.title,
    this.subtitle,
    this.confirmLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < mobileBreakpoint;
    if (isMobile) {
      return JalaliWheelPickerDialog(
        initial: initial,
        includeTime: includeTime,
        minDate: minDate,
        maxDate: maxDate,
        title: title,
        subtitle: subtitle,
        confirmLabel: confirmLabel,
      );
    }
    return JalaliGridPickerDialog(
      initial: initial,
      includeTime: includeTime,
      minDate: minDate,
      maxDate: maxDate,
    );
  }
}

/// نمای موبایل — شیت سفید با چرخ‌شی سه‌ستونه (روز / ماه / سال).
class JalaliWheelPickerDialog extends StatefulWidget {
  final DateTime? initial;
  final bool includeTime;
  final DateTime? minDate;
  final DateTime? maxDate;
  final String? title;
  final String? subtitle;
  final String? confirmLabel;

  const JalaliWheelPickerDialog({
    super.key,
    this.initial,
    this.includeTime = true,
    this.minDate,
    this.maxDate,
    this.title,
    this.subtitle,
    this.confirmLabel,
  });

  @override
  State<JalaliWheelPickerDialog> createState() =>
      _JalaliWheelPickerDialogState();
}

class _JalaliWheelPickerDialogState extends State<JalaliWheelPickerDialog> {
  static const double _itemExtent = 44;
  static const int _visibleCount = 5;

  int _step = 0; // ۰ = تاریخ، ۱ = ساعت
  String? _errorText;
  late int _year, _month, _day, _hour, _minute;
  late List<int> _daysList;

  late FixedExtentScrollController _yearController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _dayController;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  List<int> get _yearsList {
    final now = DateTime.now().toJalali();
    final minYear = widget.minDate?.toJalali().year ?? now.year;
    final maxYear = widget.maxDate?.toJalali().year ?? now.year + 40;
    final start = minYear < maxYear ? minYear : maxYear;
    return List.generate((maxYear - start).abs() + 1, (i) => start + i);
  }

  Jalali? get _minJalali =>
      widget.minDate == null ? null : widget.minDate!.toJalali();

  Jalali? get _maxJalali =>
      widget.maxDate == null ? null : widget.maxDate!.toJalali();

  bool _withinBounds(int year, int month, int day) {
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

  void _clampSelection() {
    final min = _minJalali;
    final max = _maxJalali;

    if (max != null) {
      if (_year > max.year) {
        _year = max.year;
        _month = max.month;
        _day = max.day;
        return;
      }
      if (_year == max.year) {
        if (_month > max.month) {
          _month = max.month;
          _day = max.day;
        } else if (_month == max.month && _day > max.day) {
          _day = max.day;
        }
      }
    }

    if (min != null) {
      if (_year < min.year) {
        _year = min.year;
        _month = min.month;
        _day = min.day;
        return;
      }
      if (_year == min.year) {
        if (_month < min.month) {
          _month = min.month;
          _day = min.day;
        } else if (_month == min.month && _day < min.day) {
          _day = min.day;
        }
      }
    }
  }

  static const _monthsList = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
  static const _hoursList = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
    20, 21, 22, 23,
  ];
  static const _minutesList = [
    0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55,
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initial = widget.initial ?? now;
    final j = initial.toJalali();
    _year = j.year;
    _month = j.month;
    _day = j.day;
    _clampSelection();
    _hour = initial.hour;
    _minute = (initial.minute ~/ 5) * 5;
    _daysList = _getDaysList(_year, _month);

    final years = _yearsList;
    _yearController = FixedExtentScrollController(
      initialItem: years.indexOf(_year).clamp(0, years.length - 1),
    );
    _monthController = FixedExtentScrollController(
      initialItem: _monthsList.indexOf(_month).clamp(0, _monthsList.length - 1),
    );
    _dayController = FixedExtentScrollController(
      initialItem: _daysList.indexOf(_day).clamp(0, _daysList.length - 1),
    );
    _hourController = FixedExtentScrollController(
      initialItem: _hoursList.indexOf(_hour).clamp(0, _hoursList.length - 1),
    );
    _minuteController = FixedExtentScrollController(
      initialItem:
          _minutesList.indexOf(_minute).clamp(0, _minutesList.length - 1),
    );
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _dayController.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  int _getJalaliMonthDays(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    return Jalali(year, month, 1).isLeapYear() ? 30 : 29;
  }

  List<int> _getDaysList(int year, int month) =>
      List.generate(_getJalaliMonthDays(year, month), (i) => i + 1);

  String _monthName(int month) {
    const names = [
      'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
      'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
    ];
    return names[month - 1];
  }

  String _fa(Object n) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return n.toString().split('').map((c) {
      final idx = '0123456789'.indexOf(c);
      return idx >= 0 ? fa[idx] : c;
    }).join();
  }

  void _updateDayList() {
    final newDays = _getDaysList(_year, _month);
    if (_day > newDays.length) _day = newDays.length;
    _daysList = newDays;
  }

  void _onYearChanged(int value) {
    setState(() {
      _year = value;
      _errorText = null;
      _clampSelection();
      _updateDayList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final index = _daysList.indexOf(_day);
        if (index >= 0) _dayController.jumpToItem(index);
      });
    });
  }

  void _onMonthChanged(int value) {
    setState(() {
      _month = value;
      _errorText = null;
      _clampSelection();
      _updateDayList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final index = _daysList.indexOf(_day);
        if (index >= 0) _dayController.jumpToItem(index);
      });
    });
  }

  void _confirm() {
    if (widget.includeTime && _step == 0) {
      setState(() => _step = 1);
      return;
    }
    if (!_withinBounds(_year, _month, _day)) {
      setState(
        () => _errorText = 'تاریخ انتخاب‌شده خارج از محدودهٔ مجاز است',
      );
      return;
    }
    final selected = Jalali(_year, _month, _day).toDateTime();
    Navigator.pop(
      context,
      DateTime(
        selected.year,
        selected.month,
        selected.day,
        widget.includeTime ? _hour : 0,
        widget.includeTime ? _minute : 0,
      ),
    );
  }

  String get _headerTitle {
    if (_step == 1) return 'انتخاب ساعت';
    return widget.title ?? 'انتخاب تاریخ';
  }

  String? get _headerSubtitle {
    if (_step == 1) return 'ساعت و دقیقه را انتخاب کنید';
    return widget.subtitle;
  }

  String get _buttonLabel {
    if (widget.includeTime && _step == 0) return 'ادامه';
    return widget.confirmLabel ?? 'تأیید';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final years = _yearsList;

    return Dialog(
      alignment: Alignment.bottomCenter,
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _headerTitle,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                            height: 1.3,
                          ),
                        ),
                        if (_headerSubtitle != null &&
                            _headerSubtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            _headerSubtitle!,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              height: 1.6,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (_step == 1) {
                        setState(() => _step = 0);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    icon: Icon(
                      _step == 1
                          ? Icons.arrow_forward_rounded
                          : Icons.close_rounded,
                      color: Colors.grey.shade700,
                    ),
                    tooltip: _step == 1 ? 'بازگشت' : 'بستن',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_step == 0)
                SizedBox(
                  height: _itemExtent * _visibleCount,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _SelectionBand(color: colorScheme.primary),
                      Row(
                        children: [
                          Expanded(
                            child: _DrumColumn(
                              items: _daysList,
                              selected: _day,
                              controller: _dayController,
                              labelBuilder: (v) => _fa(v),
                              onChanged: (v) => setState(() {
                                _day = v;
                                _errorText = null;
                              }),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: _DrumColumn(
                              items: _monthsList,
                              selected: _month,
                              controller: _monthController,
                              labelBuilder: _monthName,
                              onChanged: _onMonthChanged,
                            ),
                          ),
                          Expanded(
                            child: _DrumColumn(
                              items: years,
                              selected: _year,
                              controller: _yearController,
                              labelBuilder: (v) => _fa(v),
                              onChanged: _onYearChanged,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: _itemExtent * _visibleCount,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _SelectionBand(color: colorScheme.primary),
                      Row(
                        children: [
                          Expanded(
                            child: _DrumColumn(
                              items: _hoursList,
                              selected: _hour,
                              controller: _hourController,
                              labelBuilder: (v) =>
                                  _fa(v.toString().padLeft(2, '0')),
                              onChanged: (v) => setState(() => _hour = v),
                            ),
                          ),
                          const Text(
                            ':',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF111827),
                            ),
                          ),
                          Expanded(
                            child: _DrumColumn(
                              items: _minutesList,
                              selected: _minute,
                              controller: _minuteController,
                              labelBuilder: (v) =>
                                  _fa(v.toString().padLeft(2, '0')),
                              onChanged: (v) => setState(() => _minute = v),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _confirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(_buttonLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionBand extends StatelessWidget {
  const _SelectionBand({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: _JalaliWheelPickerDialogState._itemExtent,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: color, width: 1.5),
            bottom: BorderSide(color: color, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _DrumColumn extends StatelessWidget {
  const _DrumColumn({
    required this.items,
    required this.selected,
    required this.controller,
    required this.labelBuilder,
    required this.onChanged,
  });

  final List<int> items;
  final int selected;
  final FixedExtentScrollController controller;
  final String Function(int) labelBuilder;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: _JalaliWheelPickerDialogState._itemExtent,
      diameterRatio: 1.35,
      perspective: 0.002,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: (index) {
        if (index >= 0 && index < items.length) onChanged(items[index]);
      },
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: items.length,
        builder: (context, index) {
          final value = items[index];
          final isSelected = value == selected;
          final distance = (items.indexOf(selected) - index).abs();
          final opacity = isSelected
              ? 1.0
              : distance == 1
                  ? 0.45
                  : 0.22;
          return Center(
            child: Text(
              labelBuilder(value),
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: isSelected ? 20 : 16,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: Color.fromRGBO(17, 24, 39, opacity),
              ),
            ),
          );
        },
      ),
    );
  }
}
