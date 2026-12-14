// lib/app/widgets/matchmaking/priority/priority_selector.dart
//
// انتخابگر اولویت‌ها (V4) — در دو استپ جدا
// - فیلتر گروه‌ها بر اساس جنسیت (آقا: خودرو/درآمد/منزل مخفی)
// - مدیریت مقادیر multi/single/range/number و اهمیت

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_group_card.dart';

class PrioritySelector extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;
  final List<PriorityGroup> groups; // گروه‌های این بخش
  final Map<String, String> errorTexts; // خطاهای فیلدها
  final Map<String, GlobalKey> fieldKeys; // کلیدهای اسکرول
  final void Function(String field)? onGroupTap;

  const PrioritySelector({
    super.key,
    required this.formData,
    required this.onChanged,
    required this.groups,
    this.errorTexts = const {},
    this.fieldKeys = const {},
    this.onGroupTap,
  });

  @override
  State<PrioritySelector> createState() => _PrioritySelectorState();
}

class _PrioritySelectorState extends State<PrioritySelector> {
  late MatchmakingFormData _data;
  late List<PriorityGroup> _groups;

  @override
  void initState() {
    super.initState();
    _data = widget.formData;
    _groups = widget.groups;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrubGenderOptions());
  }

  @override
  void didUpdateWidget(PrioritySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    _data = widget.formData;
    _groups = widget.groups;
    if (oldWidget.formData.gender != widget.formData.gender) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrubGenderOptions());
    }
  }

  /// گزینه‌هایی که برای جنسیت فعلی مجاز نیستند (مثل «ملبس نبودن» برای مرد) را پاک کن.
  void _scrubGenderOptions() {
    final gender = _data.gender;
    if (gender == null || gender.isEmpty) return;
    var changed = false;
    for (final g in _groups) {
      final allowed = g.optionsFor(gender).map((o) => o.id).toSet();
      if (g.type == 'single') {
        final cur = _data.prioritySingleValues[g.field];
        if (cur != null && cur.isNotEmpty && !allowed.contains(cur)) {
          _data.prioritySingleValues.remove(g.field);
          changed = true;
        }
      } else if (g.type == 'multi') {
        final cur = _data.priorityMultiValues[g.field];
        if (cur == null || cur.isEmpty) continue;
        final next = cur.where(allowed.contains).toList();
        if (next.length != cur.length) {
          _data.priorityMultiValues[g.field] = next;
          changed = true;
        }
      }
    }
    if (changed) _notify();
  }

  void _notify() {
    widget.onChanged(_data);
    setState(() {});
  }

  List<PriorityGroup> get _visibleGroups {
    final gender = _data.gender;
    return _groups
        .where((g) {
          if (g.gender == 'male' && gender != 'male') return false;
          if (g.gender == 'female' && gender != 'female') return false;
          return true;
        })
        // گزینه‌های مخصوص جنسیت دیگر (مثل ملبس برای مرد) از خود گروه حذف شوند.
        .map((g) => g.forViewer(gender))
        .toList();
  }

  // ---------- خواندن مقادیر ----------

  List<String> _multi(String field) => _data.priorityMultiValues[field] ?? [];
  String _single(String field) => _data.prioritySingleValues[field] ?? '';
  int? _num(String field) => _data.priorityNumberValues[field];
  int? _numPair(String field, String suffix) =>
      _data.priorityNumberValues['${field}_$suffix'];
  String _importance(String field) =>
      _data.priorityImportances[field] ?? '';

  // ---------- نوشتن مقادیر ----------

  void _setMulti(String field, List<String> values) {
    _data.priorityMultiValues[field] = values;
    _notify();
  }

  void _setSingle(String field, String? value) {
    if (value == null || value.isEmpty) {
      _data.prioritySingleValues.remove(field);
    } else {
      _data.prioritySingleValues[field] = value;
    }
    _notify();
  }

  void _setNum(String field, int? value) {
    if (value == null || value == -1) {
      _data.priorityNumberValues.remove(field);
    } else {
      _data.priorityNumberValues[field] = value;
    }
    _notify();
  }

  void _setNumPair(String field, String suffix, int? value) {
    if (value == null || value == -1) {
      _data.priorityNumberValues.remove('${field}_$suffix');
    } else {
      _data.priorityNumberValues['${field}_$suffix'] = value;
    }
    _notify();
  }

  void _setImportance(String field, String value) {
    _data.priorityImportances[field] = value;
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    final groups = _visibleGroups;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...groups.map((group) {
          final errorText = widget.errorTexts[group.field];
          final groupKey = widget.fieldKeys.putIfAbsent(group.field, () => GlobalKey());
          return GestureDetector(
            key: groupKey,
            onTap: widget.onGroupTap == null ? null : () => widget.onGroupTap!(group.field),
            child: PriorityGroupCard(
              group: group,
              viewerGender: _data.gender,
              selectedValues: _multi(group.field),
              selectedSingle: _single(group.field).isEmpty
                  ? null
                  : _single(group.field),
              minValue: _numPair(group.field, 'min'),
              maxValue: _numPair(group.field, 'max'),
              numberValue: _num(group.field),
              importance: _importance(group.field).isEmpty
                  ? 'no_matter'
                  : _importance(group.field),
              errorText: errorText,
              onMultiChanged: (v) => _setMulti(group.field, v),
              onSingleChanged: (v) => _setSingle(group.field, v),
              onMinChanged: (v) => _setNumPair(group.field, 'min', v),
              onMaxChanged: (v) => _setNumPair(group.field, 'max', v),
              onNumberChanged: (v) => _setNum(group.field, v),
              onImportanceChanged: (v) => _setImportance(group.field, v),
            ),
          );
        }),
      ],
    );
  }
}
