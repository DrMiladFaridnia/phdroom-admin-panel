// lib/app/widgets/matchmaking/priority/priority_group_card.dart
//
// کارت نمایش یک گروه اولویت با:
// - انتخاب گزینه‌ها (single/multi/range/number) — اعداد کشیدنی (slider)
// - انتخاب اهمیت (بدون «فرقی نمی‌کند» — اگر گزینه فرقی نمی‌کند انتخاب شد، اهمیت خودکار همان است)
// - «خط قرمز» با متن سفید و هشدار قرمز
// - فونت بزرگ‌تر هم‌اندازه بقیه استپ‌ها

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';

class PriorityGroupCard extends StatefulWidget {
  final PriorityGroup group;
  final List<String> selectedValues; // برای multi
  final String? selectedSingle; // برای single
  final int? minValue;
  final int? maxValue;
  final int? numberValue;
  final String importance;
  final String? errorText; // پیام خطای اعتبارسنجی این گروه
  /// جنسیت کاربر پرکنندهٔ فرم (male/female) — برای فیلتر گزینه‌های جنسیتی
  final String? viewerGender;
  final void Function(List<String>) onMultiChanged;
  final void Function(String?) onSingleChanged;
  final void Function(int?) onMinChanged;
  final void Function(int?) onMaxChanged;
  final void Function(int?) onNumberChanged;
  final void Function(String) onImportanceChanged;

  const PriorityGroupCard({
    super.key,
    required this.group,
    this.selectedValues = const [],
    this.selectedSingle,
    this.minValue,
    this.maxValue,
    this.numberValue,
    this.importance = 'no_matter',
    this.errorText,
    this.viewerGender,
    required this.onMultiChanged,
    required this.onSingleChanged,
    required this.onMinChanged,
    required this.onMaxChanged,
    required this.onNumberChanged,
    required this.onImportanceChanged,
  });

  @override
  State<PriorityGroupCard> createState() => _PriorityGroupCardState();
}

class _PriorityGroupCardState extends State<PriorityGroupCard> {
  Color get _primary => context.primary;

  bool get _isNoMatter {
    if (widget.group.type == 'multi') {
      return widget.selectedValues.contains('no_matter');
    }
    if (widget.group.type == 'single') {
      return widget.selectedSingle == 'no_matter';
    }
    return false;
  }

  // گروه‌هایی که درباره «غیرقابل قبول» هستند (مشاغل/قومیت غیرقابل قبول)
  bool get _isNotAcceptable {
    final t = widget.group.title;
    return t.contains('غیرقابل قبول') || t.contains('غیر قابل قبول');
  }

  // عنوان را طوری نشان می‌دهد که کلمه «غیرقابل قبول» زیرش خط قرمز داشته باشد
  Widget _buildTitle(BuildContext context) {
    final text = widget.group.title;
    if (!_isNotAcceptable) {
      return Text(
        text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: context.onSurface,
        ),
      );
    }
    // پیدا کردن محل کلمه «غیرقابل قبول» / «غیر قابل قبول»
    final patterns = ['غیرقابل قبول', 'غیر قابل قبول'];
    String matched = '';
    int idx = -1;
    for (final p in patterns) {
      final i = text.indexOf(p);
      if (i != -1) {
        matched = p;
        idx = i;
        break;
      }
    }
    if (idx == -1 || matched.isEmpty) {
      return Text(
        text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: context.onSurface,
        ),
      );
    }
    final before = text.substring(0, idx);
    final after = text.substring(idx + matched.length);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: before, style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(
            text: matched,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.error,
              decoration: TextDecoration.underline,
              decorationColor: context.error,
              decorationThickness: 2,
            ),
          ),
          TextSpan(text: after, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          color: context.onSurface,
        ),
      ),
    );
  }

  bool get _isRedLine => widget.importance == 'redline';

  @override
  Widget build(BuildContext context) {
    final bool hasError = widget.errorText != null;
    final Color borderColor = hasError
        ? context.error
        : _isRedLine
            ? context.error.withOpacity(0.6)
            : context.outlineVariant;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: hasError || _isRedLine ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor.withOpacity(0.5),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // هدر گروه
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (_isRedLine ? context.error : _primary).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.group.icon,
                    color: _isRedLine ? context.error : _primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitle(context),
                      const SizedBox(height: 2),
                      Text(
                        _groupHint(widget.group),
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          color: _isNotAcceptable
                              ? context.error
                              : context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.surfaceContainerLow),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---------- محتوا بر اساس نوع ----------
                _buildContent(),
                const SizedBox(height: 16),

                // ---------- اهمیت (اگر «فرقی نمی‌کند» انتخاب نشده باشد) ----------
                if (!_isNoMatter) _buildImportanceSelector(),

                // ---------- هشدار خط قرمز ----------
                if (_isRedLine) ...[
                  const SizedBox(height: 12),
                  redLineAlert(
                    'اگر این گزینه را انتخاب کنید، کسی که این مورد را نداشته باشد به شما معرفی نمی‌شود.',
                  ),
                ],
                // ---------- پیام خطای اعتبارسنجی ----------
                if (widget.errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: context.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.error.withOpacity(0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline_rounded, size: 18, color: context.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.errorText!,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              color: context.error,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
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
    );
  }

  String _groupHint(PriorityGroup g) {
    if (_isNotAcceptable) {
      return 'گزینه‌هایی که برایتان قابل قبول نیست را انتخاب کنید';
    }
    switch (g.type) {
      case 'single':
        return 'یک گزینه را انتخاب کنید';
      case 'range':
        return 'بازه دلخواه را مشخص کنید (کشیدنی)';
      case 'number':
        return 'مقدار را با کشیدن تعیین کنید';
      default:
        return 'هر چند گزینه‌ای که قابل قبول است را انتخاب کنید';
    }
  }

  Widget _buildContent() {
    switch (widget.group.type) {
      case 'range':
        return _buildRangeInput();
      case 'number':
        return _buildNumberInput();
      case 'single':
        return _buildChips(single: true);
      default:
        return _buildChips(single: false);
    }
  }

  Widget _buildRangeInput() {
    // اگر «فرقی نمی‌کند» انتخاب شده باشد، فقط پیام نمایش بده
    if (_isNoMatter) {
      return const Text(
        'فرقی نمی‌کند',
        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 15),
      );
    }

    final min = widget.minValue ?? widget.group.min ?? 0;
    final max = widget.maxValue ?? widget.group.max ?? 100;
    final groupMin = widget.group.min ?? 0;
    final groupMax = widget.group.max ?? 100;
    final span = (groupMax - groupMin).abs();
    // برای بازه‌های بزرگ، گام درشت‌تر تا کنترل روان‌تر باشد
    final divisions = span <= 40 ? span : (span <= 100 ? span ~/ 2 : span ~/ 5).clamp(1, 200);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _rangeNumberField(
                label: 'حداقل',
                value: min,
                groupMin: groupMin,
                groupMax: groupMax,
                onCommit: (v) {
                  final clamped = v.clamp(groupMin, max);
                  widget.onMinChanged(clamped);
                  setState(() {});
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _rangeNumberField(
                label: 'حداکثر',
                value: max,
                groupMin: groupMin,
                groupMax: groupMax,
                onCommit: (v) {
                  final clamped = v.clamp(min, groupMax);
                  widget.onMaxChanged(clamped);
                  setState(() {});
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _primary,
            inactiveTrackColor: context.outlineVariant,
            thumbColor: _primary,
            overlayColor: _primary.withValues(alpha: 0.15),
            trackHeight: 8,
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 14,
            ),
          ),
          child: RangeSlider(
            values: RangeValues(
              (min.toDouble() < groupMin.toDouble() ? groupMin.toDouble() : (min.toDouble() > groupMax.toDouble() ? groupMax.toDouble() : min.toDouble())),
              (max.toDouble() < groupMin.toDouble() ? groupMin.toDouble() : (max.toDouble() > groupMax.toDouble() ? groupMax.toDouble() : max.toDouble())),
            ),
            min: groupMin.toDouble(),
            max: groupMax.toDouble(),
            divisions: divisions,
            labels: RangeLabels(fa(min), fa(max)),
            onChanged: (v) {
              widget.onMinChanged(v.start.round());
              widget.onMaxChanged(v.end.round());
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  Widget _rangeNumberField({
    required String label,
    required int value,
    required int groupMin,
    required int groupMax,
    required ValueChanged<int> onCommit,
  }) {
    return TextFormField(
      key: ValueKey('$label-$value'),
      initialValue: '$value',
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
        isDense: true,
        filled: true,
        fillColor: context.cardBackground,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
      onFieldSubmitted: (raw) {
        final parsed = int.tryParse(raw.trim());
        if (parsed == null) return;
        onCommit(parsed.clamp(groupMin, groupMax));
      },
      onChanged: (raw) {
        final parsed = int.tryParse(raw.trim());
        if (parsed == null) return;
        if (parsed >= groupMin && parsed <= groupMax) onCommit(parsed);
      },
    );
  }

  Widget _buildNumberInput() {
    if (_isNoMatter) {
      return const Text(
        'فرقی نمی‌کند',
        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 15),
      );
    }

    final current = widget.numberValue ?? widget.group.min ?? 0;
    final groupMin = widget.group.min ?? 0;
    final groupMax = widget.group.max ?? 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(widget.group.title, style: _labelStyle()),
            const Spacer(),
            _valuePill(fa(current)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _primary,
            inactiveTrackColor: context.outlineVariant,
            thumbColor: _primary,
            overlayColor: _primary.withValues(alpha: 0.15),
            trackHeight: 6,
          ),
          child: Slider(
            value: (current.toDouble() < groupMin.toDouble() ? groupMin.toDouble() : (current.toDouble() > groupMax.toDouble() ? groupMax.toDouble() : current.toDouble())),
            min: groupMin.toDouble(),
            max: groupMax.toDouble(),
            divisions: (groupMax - groupMin).abs(),
            label: fa(current),
            onChanged: (v) {
              widget.onNumberChanged(v.round());
              setState(() {});
            },
          ),
        ),
        Row(
          children: [
            Text(fa(groupMin), style: _labelStyle()),
            const Spacer(),
            Text(fa(groupMax), style: _labelStyle()),
          ],
        ),
      ],
    );
  }

  TextStyle _labelStyle() => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        color: context.onSurfaceVariant,
      );

  Widget _valuePill(String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: context.accentContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _primary.withOpacity(0.3)),
      ),
      child: Text(
        v,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: _primary,
        ),
      ),
    );
  }

  List<PriorityOption> get _visibleOptions =>
      widget.group.optionsFor(widget.viewerGender);

  Widget _buildChips({required bool single}) {
    // «فرقی نمی‌کند» همیشه دیده می‌شود؛ فقط اهمیت مخفی می‌شود.
    final options = _visibleOptions;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.start,
      children: options.map((option) {
        final isSelected = single
            ? widget.selectedSingle == option.id
            : widget.selectedValues.contains(option.id);
        final isRed = widget.importance == 'redline' && isSelected;

        return FilterChip(
          label: Text(
            option.title,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: isRed
                  ? context.cardBackground
                  : isSelected
                      ? context.cardBackground
                      : context.onSurfaceVariant,
            ),
          ),
          selected: isSelected,
          onSelected: (_) {
            if (single) {
              // اگر «فرقی نمی‌کند» انتخاب شد → اهمیت هم فرقی نمی‌کند
              final wasNoMatter = widget.selectedSingle == 'no_matter';
              widget.onSingleChanged(isSelected ? null : option.id);
              if (option.id == 'no_matter' && !isSelected) {
                widget.onImportanceChanged('no_matter');
              } else if (wasNoMatter && !isSelected && option.id != 'no_matter') {
                // از «فرقی نمی‌کند» به گزینه دیگر رفت → اهمیت برگردد
                widget.onImportanceChanged('low');
              }
            } else {
              final next = List<String>.from(widget.selectedValues);
              if (isSelected) {
                next.remove(option.id);
              } else {
                if (option.id == 'no_matter') {
                  // انتخاب «فرقی نمی‌کند» بقیه را پاک می‌کند و اهمیت فرقی نمی‌کند
                  widget.onMultiChanged(['no_matter']);
                  widget.onImportanceChanged('no_matter');
                  return;
                }
                final wasNoMatter = next.contains('no_matter');
                next.remove('no_matter'); // انتخاب گزینه دیگر → حذف فرقی نمی‌کند
                next.add(option.id);
                // اگر قبلا «فرقی نمی‌کند» انتخاب شده بود، اهمیت را به حالت پیش‌فرض برگردان
                if (wasNoMatter) {
                  widget.onImportanceChanged('low');
                }
              }
              widget.onMultiChanged(next);
            }
          },
          backgroundColor: context.cardBackground,
          selectedColor: isRed
              ? context.error
              : _primary,
          checkmarkColor: context.cardBackground,
          side: BorderSide(
            color: isRed
                ? context.error
                : isSelected
                    ? _primary
                    : context.outlineVariant,
            width: 1.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const StadiumBorder(),
        );
      }).toList(),
    );
  }

  Widget _buildImportanceSelector() {
    // بدون «فرقی نمی‌کند» — کاربر فقط از کم تا خط قرمز انتخاب می‌کند
    final options = [
      PriorityImportance.low,
      PriorityImportance.moderate,
      PriorityImportance.important,
      PriorityImportance.redline,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'اهمیت این معیار برای شما:',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            color: context.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.start,
          children: options.map((imp) {
            final isSelected = widget.importance == imp;
            final isRed = imp == 'redline';
            return FilterChip(
              label: Text(
                PriorityImportance.label(imp),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: isRed
                      ? (isSelected
                            ? context.cardBackground
                            : context.error)
                      : isSelected
                          ? context.cardBackground
                          : context.onSurfaceVariant,
                ),
              ),
              selected: isSelected,
              onSelected: (_) {
                widget.onImportanceChanged(imp);
                setState(() {});
              },
              backgroundColor: context.cardBackground,
              selectedColor: isRed
                  ? context.error
                  : _primary,
              checkmarkColor: context.cardBackground,
              side: BorderSide(
                color: isRed
                    ? context.error
                    : isSelected
                        ? _primary
                        : context.outlineVariant,
                width: 1,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: const StadiumBorder(),
            );
          }).toList(),
        ),
      ],
    );
  }
}