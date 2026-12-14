// Helpers to render assessment scoring_schema as path_wizard-style questions.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

/// One rendered question derived from instrument scoring_schema.questions.
class AssessmentQuestionSpec {
  const AssessmentQuestionSpec({
    required this.key,
    required this.label,
    required this.type,
    required this.options,
    this.hint = '',
  });

  final String key;
  final String label;
  /// select | scale | text | boolean | multiselect
  final String type;
  final List<({String value, String label, num? score})> options;
  final String hint;
}

List<MapEntry<String, dynamic>> _questionEntries(dynamic raw) {
  if (raw is Map) {
    return [
      for (final entry in raw.entries)
        MapEntry('${entry.key}', entry.value),
    ];
  }
  if (raw is List) {
    final out = <MapEntry<String, dynamic>>[];
    var index = 0;
    for (final item in raw) {
      index += 1;
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final key = '${map['key'] ?? map['id'] ?? map['name'] ?? 'q$index'}';
        out.add(MapEntry(key, map));
      } else {
        out.add(MapEntry('q$index', {'label': '$item', 'type': 'text'}));
      }
    }
    return out;
  }
  return const [];
}

List<AssessmentQuestionSpec> assessmentQuestionsFromSchema(
  Map<String, dynamic> schema,
) {
  final entries = _questionEntries(schema['questions']);
  if (entries.isEmpty) return const [];
  final sharedLabels = schema['option_labels'] is Map
      ? Map<String, dynamic>.from(schema['option_labels'] as Map)
      : const <String, dynamic>{};
  final out = <AssessmentQuestionSpec>[];
  var index = 0;
  for (final entry in entries) {
    index += 1;
    final key = entry.key;
    final conf = entry.value;
    final map = conf is Map
        ? Map<String, dynamic>.from(conf)
        : <String, dynamic>{};

    final label = '${map['label'] ?? map['text'] ?? map['title'] ?? 'سؤال $index'}';
    final hint = '${map['hint'] ?? map['placeholder'] ?? ''}';
    var type = '${map['type'] ?? ''}'.toLowerCase();

    final options = <({String value, String label, num? score})>[];
    final opts = map['options'];
    if (opts is Map) {
      for (final o in opts.entries) {
        final value = '${o.key}';
        final score = o.value is num ? o.value as num : num.tryParse('${o.value}');
        final optLabel = _optionLabel(
          value,
          score,
          questionLabels: map['option_labels'],
          sharedLabels: sharedLabels,
        );
        options.add((value: value, label: optLabel, score: score));
      }
    } else if (opts is List) {
      for (final o in opts) {
        if (o is Map) {
          final value = '${o['value'] ?? o['key'] ?? ''}';
          final score = o['score'] is num
              ? o['score'] as num
              : num.tryParse('${o['score'] ?? ''}');
          final explicit = '${o['label'] ?? ''}'.trim();
          final optLabel = explicit.isEmpty
              ? _optionLabel(
                  value,
                  score,
                  questionLabels: map['option_labels'],
                  sharedLabels: sharedLabels,
                )
              : explicit;
          options.add((value: value, label: optLabel, score: score));
        } else {
          options.add((value: '$o', label: '$o', score: null));
        }
      }
    }

    if (type.isEmpty) {
      if (options.isNotEmpty) {
        type = 'select';
      } else if (map['scale_min'] != null || map['min'] != null) {
        type = 'scale';
      } else {
        type = 'text';
      }
    }

    // Normalize scale range into options when only min/max given.
    if (type == 'scale' && options.isEmpty) {
      final min = (map['scale_min'] ?? map['min'] ?? 0) as num;
      final max = (map['scale_max'] ?? map['max'] ?? 10) as num;
      for (var i = min.toInt(); i <= max.toInt(); i++) {
        options.add((value: '$i', label: '$i', score: i));
      }
    }

    out.add(
      AssessmentQuestionSpec(
        key: key,
        label: label,
        type: type,
        options: options,
        hint: hint,
      ),
    );
  }
  return out;
}

String _optionLabel(
  String value,
  num? score, {
  dynamic questionLabels,
  Map<String, dynamic> sharedLabels = const {},
}) {
  if (questionLabels is Map && questionLabels[value] != null) {
    final text = '${questionLabels[value]}'.trim();
    if (text.isNotEmpty) return text;
  }
  if (sharedLabels[value] != null) {
    final text = '${sharedLabels[value]}'.trim();
    if (text.isNotEmpty) return text;
  }
  return _defaultOptionLabel(value, score);
}

String _defaultOptionLabel(String value, num? score) {
  // Common Likert / frequency labels for 0–3 style instruments.
  switch (value) {
    case '0':
      return 'هرگز / اصلاً';
    case '1':
      return 'چند روز';
    case '2':
      return 'بیش از نیمی از روزها';
    case '3':
      return 'تقریباً هر روز';
    case 'true':
    case 'yes':
      return 'بله';
    case 'false':
    case 'no':
      return 'خیر';
    default:
      if (score != null && '$score' != value) {
        return '$value (نمره $score)';
      }
      return value;
  }
}

Map<String, dynamic> assessmentQuestionAsField(AssessmentQuestionSpec q) {
  return {
    'key': q.key,
    'label': q.label,
    'placeholder': q.hint,
    'required': true,
    'type': switch (q.type) {
      'text' || 'textarea' => q.type == 'textarea' ? 'textarea' : 'text',
      'boolean' => 'boolean',
      'multiselect' => 'multiselect',
      'number' => 'number',
      _ => 'select',
    },
    'options': [
      for (final o in q.options) {'value': o.value, 'label': o.label},
    ],
  };
}

/// Live preview of total score from current answers + schema scales.
double? assessmentPreviewTotal(
  Map<String, dynamic> schema,
  Map<String, dynamic> answers,
) {
  final questions = assessmentQuestionsFromSchema(schema);
  if (questions.isEmpty) return null;
  final byKey = {for (final q in questions) q.key: q};
  final scales = schema['scales'];
  List<String> items = questions.map((q) => q.key).toList();
  var method = 'sum';
  if (scales is Map && scales['total'] is Map) {
    final total = Map<String, dynamic>.from(scales['total'] as Map);
    final rawItems = total['items'];
    if (rawItems is List && rawItems.isNotEmpty) {
      items = rawItems.map((e) => '$e').toList();
    }
    method = '${total['method'] ?? 'sum'}';
  }
  if (items.isEmpty) return null;

  final scores = <double>[];
  for (final key in items) {
    final q = byKey[key];
    final ans = answers[key];
    if (q == null || ans == null) continue;
    ({String value, String label, num? score})? match;
    for (final o in q.options) {
      if (o.value == '$ans') match = o;
    }
    if (match != null && match.score != null) {
      scores.add(match.score!.toDouble());
    } else if (ans is num) {
      scores.add(ans.toDouble());
    } else {
      final parsed = double.tryParse('$ans');
      if (parsed != null) scores.add(parsed);
    }
  }
  if (scores.isEmpty) return null;
  if (method == 'mean') {
    return scores.reduce((a, b) => a + b) / scores.length;
  }
  return scores.reduce((a, b) => a + b);
}

/// Readable question/answer pairs for result dialogs (Persian labels, not keys).
List<({String question, String answer})> assessmentReadableAnswers(
  Map<String, dynamic> schema,
  Map<String, dynamic> answers,
) {
  final questions = assessmentQuestionsFromSchema(schema);
  final byKey = {for (final q in questions) q.key: q};
  final out = <({String question, String answer})>[];
  var index = 0;
  for (final entry in answers.entries) {
    index += 1;
    final q = byKey[entry.key];
    final question = q == null || q.label.trim().isEmpty
        ? 'سؤال $index'
        : q.label.trim();
    var answer = '${entry.value}';
    if (q != null) {
      for (final o in q.options) {
        if (o.value == '${entry.value}') {
          answer = o.label;
          break;
        }
      }
    }
    if (answer == 'true' || answer == 'yes') answer = 'بله';
    if (answer == 'false' || answer == 'no') answer = 'خیر';
    out.add((question: question, answer: answer));
  }
  return out;
}

/// Compact chip-based question block when FormBuilderFieldEditor is too heavy.
class AssessmentQuestionEditor extends StatelessWidget {
  const AssessmentQuestionEditor({
    super.key,
    required this.question,
    required this.answers,
    required this.onChanged,
  });

  final AssessmentQuestionSpec question;
  final Map<String, dynamic> answers;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final field = assessmentQuestionAsField(question);
    if (question.type == 'scale' && question.options.isNotEmpty) {
      final current = '${answers[question.key] ?? ''}';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            question.label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
            ),
          ),
          if (question.hint.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              question.hint,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in question.options)
                ChoiceChip(
                  label: Text(o.label),
                  selected: current == o.value,
                  onSelected: (_) {
                    answers[question.key] = o.value;
                    onChanged();
                  },
                ),
            ],
          ),
        ],
      );
    }
    return FormBuilderFieldEditor(
      field: field,
      answers: answers,
      onChanged: onChanged,
    );
  }
}

class AssessmentScoreSummaryCard extends StatelessWidget {
  const AssessmentScoreSummaryCard({
    super.key,
    required this.totalScore,
    this.instrumentName,
    this.answered = 0,
    this.totalQuestions = 0,
  });

  final double? totalScore;
  final String? instrumentName;
  final int answered;
  final int totalQuestions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTokens.bluePale,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminTokens.blue.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.analytics_outlined, color: AdminTokens.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  instrumentName == null || instrumentName!.isEmpty
                      ? 'خلاصه نتیجه'
                      : 'خلاصه · $instrumentName',
                  style: adminCellStyle(bold: true),
                ),
                const SizedBox(height: 4),
                Text(
                  totalScore == null
                      ? 'پس از پاسخ به سؤال‌ها، نمره نمایش داده می‌شود'
                      : 'نمره تقریبی: ${totalScore!.toStringAsFixed(totalScore! == totalScore!.roundToDouble() ? 0 : 1)}'
                          ' · پاسخ‌داده‌شده: $answered از $totalQuestions',
                  style: adminSoftCellStyle(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
