// lib/app/pages/customer/shop_admin/discounts_admin_targeting.dart
//
// ویرایشگر «قانون هدف» تخفیف (§10.12): مشمول‌ها و مستثناها، چندهدفه، در
// سطح دسته/نوع/سطح نه فقط خودِ کالا. واژگان و گزینه‌ها را بک‌اند از
// رجیستری `item_taxonomy` می‌دهد، پس دامنهٔ تازه (فروشگاه) بدون تغییر در
// این فایل قابل انتخاب می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/services/services/commerce/discounts_admin_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class RuleClause {
  String kind;

  /// موارد انتخاب‌شده با برچسبشان — شناسه‌ها از همین‌ها ساخته می‌شوند.
  final List<TaxonomyOption> picked;

  RuleClause({this.kind = 'ALL', List<TaxonomyOption>? picked})
      : picked = picked ?? [];

  List<Object> get ids => [for (final o in picked) o.value];

  Map<String, dynamic> toJson() => {'kind': kind, 'ids': ids};
}

/// خلاصهٔ قابل‌فهم هدف یک تخفیف برای جدول و کارت جزئیات.
String describeTarget(DiscountModel d, TargetKindsModel kinds) {
  final include = [
    for (final c in _clauses(d.targetRule, 'include', kinds)) _clauseText(c, kinds)
  ];
  final exclude = [
    for (final c in _clauses(d.targetRule, 'exclude', kinds))
      'نباشد: ${_clauseText(c, kinds)}'
  ];
  final parts = [...include, ...exclude];
  if (parts.isEmpty) {
    if (d.targetType == 'ALL' || d.targetType.isEmpty) return 'همه';
    return '${kinds.labelFor(d.targetType)}'
        '${d.targetId == null ? '' : ' · ${d.targetId}'}';
  }
  return parts.join(' + ');
}

List<RuleClause> _clauses(Map<String, dynamic> rule, String key, TargetKindsModel kinds) {
  final raw = rule[key];
  if (raw is! List) return const [];
  return [
    for (final c in raw.whereType<Map<String, dynamic>>())
      RuleClause(
        kind: (c['kind'] ?? 'ALL').toString(),
        picked: [
          for (final id in (c['ids'] as List? ?? const []))
            TaxonomyOption(value: id, label: kinds.optionLabel(id)),
        ],
      )
  ];
}

String _clauseText(RuleClause c, TargetKindsModel kinds) {
  final base = kinds.labelFor(c.kind);
  if (c.picked.isEmpty) return base;
  final names = c.picked
      .take(3)
      .map((o) => o.label.isEmpty ? '${o.value}' : o.label)
      .join('، ');
  final rest = c.picked.length - 3;
  return '$base: $names${rest > 0 ? ' · +$rest' : ''}';
}

extension on TargetKindsModel {
  /// برچسب یک شناسۀ ذخیره‌شده؛ اگر در واژگان نبود خودِ شناسه نشان داده می‌شود.
  String optionLabel(Object value) {
    for (final k in [...kinds, ...categories]) {
      for (final o in k.options) {
        if (o.sameValue(value)) return o.label;
      }
    }
    return value.toString();
  }
}

class TargetRuleEditor extends StatefulWidget {
  const TargetRuleEditor({
    super.key,
    required this.kinds,
    required this.initial,
    required this.onChanged,
  });

  final TargetKindsModel kinds;
  final Map<String, dynamic> initial;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<TargetRuleEditor> createState() => _TargetRuleEditorState();
}

class _TargetRuleEditorState extends State<TargetRuleEditor> {
  final _service = DiscountsAdminService();
  late final List<RuleClause> _include;
  late final List<RuleClause> _exclude;

  @override
  void initState() {
    super.initState();
    _include = _clauses(widget.initial, 'include', widget.kinds).toList();
    _exclude = _clauses(widget.initial, 'exclude', widget.kinds).toList();
  }

  void _emit() {
    // شرط بدون گزینه هرگز نمی‌خورد؛ ارسالش خطای خاموش می‌سازد.
    List<Map<String, dynamic>> keep(List<RuleClause> src) => [
          for (final c in src)
            if (c.kind == 'ALL' || c.ids.isNotEmpty) c.toJson(),
        ];
    final include = keep(_include);
    final exclude = keep(_exclude);
    widget.onChanged({
      if (include.isNotEmpty) 'include': include,
      if (exclude.isNotEmpty) 'exclude': exclude,
    });
  }

  void _add(List<RuleClause> target) {
    setState(() {
      target.add(RuleClause());
      _emit();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _group('مشمول‌ها', _include, Icons.inbox_rounded, AdminTokens.blue,
            () => _add(_include)),
        const SizedBox(height: 10),
        _group('مستثناها', _exclude, Icons.block_rounded, AdminTokens.red,
            () => _add(_exclude)),
        if (_include.any((c) => c.kind != 'ALL' && c.ids.isEmpty) ||
            _exclude.any((c) => c.kind != 'ALL' && c.ids.isEmpty))
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'شرطی که گزینه‌ای ندارد ارسال نمی‌شود — دست‌کم یک مورد انتخاب کنید.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  Widget _group(
    String title,
    List<RuleClause> clauses,
    IconData icon,
    Color color,
    VoidCallback onAdd,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const Spacer(),
            AdminButton(
              label: 'افزودن شرط',
              icon: Icons.add_rounded,
              kind: AdminButtonKind.ghost,
              onPressed: onAdd,
            ),
          ],
        ),
        if (clauses.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'شرطی نیست.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
            ),
          ),
        for (var i = 0; i < clauses.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _clauseRow(clauses, i),
          ),
      ],
    );
  }

  Widget _clauseRow(List<RuleClause> clauses, int index) {
    final clause = clauses[index];
    final pickable = clause.kind != 'ALL' && widget.kinds.isPickable(clause.kind);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFF),
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: AdminDropdown<String>(
                  value: clause.kind,
                  items: [
                    for (final k in widget.kinds.selectable) (k.kind, k.label),
                  ],
                  onChanged: (v) => setState(() {
                    clause.kind = v ?? 'ALL';
                    clause.picked.clear();
                    _emit();
                  }),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => setState(() {
                  clauses.removeAt(index);
                  _emit();
                }),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: 'حذف شرط',
              ),
            ],
          ),
          if (clause.kind != 'ALL')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: pickable
                  ? AdminOptionPicker(
                      label: widget.kinds.labelFor(clause.kind),
                      icon: Icons.category_outlined,
                      searchHint: 'جستجوی ${widget.kinds.labelFor(clause.kind)}…',
                      selected: clause.picked,
                      onChanged: (rows) => setState(() {
                        clause.picked
                          ..clear()
                          ..addAll(rows);
                        _emit();
                      }),
                      load: (q) =>
                          _service.taxonomyOptions(clause.kind, q: q),
                    )
                  : _RawIdsField(
                      initial: clause.ids,
                      onChanged: (ids) => setState(() {
                        clause.picked
                          ..clear()
                          ..addAll([
                            for (final id in ids)
                              TaxonomyOption(value: id, label: '$id'),
                          ]);
                        _emit();
                      }),
                    ),
            ),
        ],
      ),
    );
  }
}

/// دامنه‌ای که هنوز گزینه‌ای اعلام نکرده — شناسه‌ها دستی وارد می‌شوند.
class _RawIdsField extends StatefulWidget {
  const _RawIdsField({required this.initial, required this.onChanged});

  final List<Object> initial;
  final ValueChanged<List<Object>> onChanged;

  @override
  State<_RawIdsField> createState() => _RawIdsFieldState();
}

class _RawIdsFieldState extends State<_RawIdsField> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initial.map((e) => e.toString()).join('، '),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _push() {
    widget.onChanged([
      for (final part in _ctrl.text
          .replaceAll('،', ',')
          .split(RegExp(r'[\s,]+')))
        if (part.trim().isNotEmpty) part.trim(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(width: 2),
        Expanded(
          child: TextField(
            controller: _ctrl,
            onChanged: (_) => _push(),
            style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'شناسه‌ها، با ویرگول جدا کنید',
              hintStyle: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: DialogKit.inputBorder),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            ),
          ),
        ),
      ],
    );
  }
}
