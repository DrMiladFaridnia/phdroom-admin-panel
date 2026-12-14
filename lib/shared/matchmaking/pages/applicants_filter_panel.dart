// lib/app/pages/customer/applicants_filter_panel.dart
//
// پنل فیلتر مرورگر متقاضیان — ساخته‌شده از رجیستری بک‌اند
// (/customers/applicants/schema/). فقط دیالوگ دسکتاپ از این می‌سازد
// (موبایل صفحهٔ تمام‌صفحهٔ خودش را دارد: applicants_filter_mobile.dart).
// - choice/json → چک‌باکس چندانتخابی (مثل شیت فیلتر پرونده‌ها)
// - number → دو ورودی حداقل/حداکثر
// - text/geo → ورودی متن
// استایل ورودی‌ها از kitInputDecoration کیت دیالوگ می‌آید تا با
// بقیهٔ دیالوگ‌های پنل یکی باشد.
// فیلترهای فقط-آقا/فقط-خانم از بک‌اند حذف شده‌اند؛ اینجا فقط رندر می‌شود.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';

const String _kFont = 'Vazirmatn';

/// فیلتر مجازی «سن» — در ranges بک‌اند هست ولی در filters خیر.
final ApplicantFilterDef _ageFilter = ApplicantFilterDef(
  field: 'age',
  label: 'سن (سال)',
  kind: 'number',
  section: 'مشخصات فردی',
);

class ApplicantsFilterPanel extends StatefulWidget {
  final ApplicantsSchema schema;
  final ApplicantsFilterValues values;

  const ApplicantsFilterPanel({
    super.key,
    required this.schema,
    required this.values,
  });

  @override
  State<ApplicantsFilterPanel> createState() => _ApplicantsFilterPanelState();
}

class _ApplicantsFilterPanelState extends State<ApplicantsFilterPanel> {
  late final List<ApplicantFilterDef> _defs;

  @override
  void initState() {
    super.initState();
    _defs = [
      _ageFilter,
      ...widget.schema.filters.where((f) => f.field != 'age'),
    ];
  }

  List<ApplicantFilterDef> _forSection(String section) =>
      _defs.where((f) => f.section == section).toList();

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final section in widget.schema.sections) {
      final defs = _forSection(section);
      if (defs.isEmpty) continue;
      final buf = <ApplicantFilterDef>[];
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: context.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                section,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
      for (var i = 0; i < defs.length; i++) {
        final def = defs[i];
        if (def.isRange) {
          _flushText(children, buf);
          children.add(_rangeRow(def));
        } else if (def.isMulti) {
          _flushText(children, buf);
          children.add(_multiRow(def));
        } else {
          // text / geo → دو در دو ردیف کنار هم
          buf.add(def);
        }
      }
      _flushText(children, buf);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  /// ردیف‌های متنیِ انباشته‌شده را به‌صورت جفتی (دو فیلد در یک سطر) آزاد می‌کند.
  void _flushText(List<Widget> children, List<ApplicantFilterDef> buf) {
    if (buf.isEmpty) return;
    for (var i = 0; i < buf.length; i += 2) {
      final first = buf[i];
      final second = i + 1 < buf.length ? buf[i + 1] : null;
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: _textField(first)),
              const SizedBox(width: 12),
              if (second != null)
                Expanded(child: _textField(second))
              else
                const Expanded(child: SizedBox()),
            ],
          ),
        ),
      );
    }
    buf.clear();
  }

  /// تزئینات یکنواخت ورودی‌ها — همان توکن‌های کیت دیالوگ (کارت سفید،
  /// بردر کم‌رنگ، فوکوس پرایمری) با لیبل شناور فارسی.
  InputDecoration _decoration({String? label, String? hint}) {
    final base = kitInputDecoration(context, hintText: hint);
    return base.copyWith(
      labelText: label,
      labelStyle: TextStyle(
        fontFamily: _kFont,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: context.onSurfaceVariant,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: _kFont,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: context.primary,
      ),
    );
  }

  Widget _textField(ApplicantFilterDef def) {
    return TextFormField(
      key: ValueKey('applicants_${def.field}'),
      initialValue: widget.values.single(def.field),
      textDirection: TextDirection.rtl,
      style: const TextStyle(
        fontFamily: _kFont,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      decoration: _decoration(label: def.label),
      onChanged: (v) => widget.values.setSingle(def.field, v.trim()),
    );
  }

  Widget _rangeRow(ApplicantFilterDef def) {
    final range = widget.schema.rangeFor(def.field);
    final current = widget.values.range(def.field);
    final label = def.field == 'age' ? 'سن (سال)' : def.label;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _numberBox('$label — حداقل', current['min']!, (v) {
                  setState(
                    () => widget.values.setRange(def.field, v, current['max']),
                  );
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberBox('$label — حداکثر', current['max']!, (v) {
                  setState(
                    () => widget.values.setRange(def.field, current['min'], v),
                  );
                }),
              ),
            ],
          ),
          if (range != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'بازهٔ مجاز: ${_fa(range.min.toString())} تا ${_fa(range.max.toString())}',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 10,
                  color: context.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _numberBox(String hint, String value, ValueChanged<String> onChanged) {
    return TextFormField(
      initialValue: value,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: _kFont,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      decoration: _decoration(hint: hint),
      onChanged: onChanged,
    );
  }

  Widget _multiRow(ApplicantFilterDef def) {
    final selected = widget.values.multi(def.field);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            def.label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in def.options)
                FilterChip(
                  selected: selected.contains(o.value),
                  showCheckmark: false,
                  label: Text(
                    o.label,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected.contains(o.value)
                          ? context.primary
                          : context.onSurfaceVariant,
                    ),
                  ),
                  selectedColor: context.accentContainer.withValues(
                    alpha: 0.55,
                  ),
                  backgroundColor: context.inputBackground,
                  side: BorderSide(
                    color: selected.contains(o.value)
                        ? context.primary.withValues(alpha: 0.55)
                        : context.outlineVariant.withValues(alpha: 0.7),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                  onSelected: (_) => setState(
                    () => widget.values.toggleMulti(def.field, o.value),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

const _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _fa(String input) {
  final buf = StringBuffer();
  for (final ch in input.runes) {
    final code = ch - 0x30;
    buf.write(
      (code >= 0 && code <= 9) ? _faDigits[code] : String.fromCharCode(ch),
    );
  }
  return buf.toString();
}
