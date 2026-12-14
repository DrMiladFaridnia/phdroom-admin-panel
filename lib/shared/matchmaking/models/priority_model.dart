// lib/app/models/matchmaking/priority_model.dart
//
// مدل اولویت‌های ازدواج (V4) منطبق با جدول Priority در بکند
// هر گروه یک فیلد ارزش (تک‌انتخابی/چندانتخابی/بازه) + یک فیلد اهمیت دارد.
// اهمیت: no_matter | low | medium | high | very_high | redline

import 'package:flutter/material.dart';

class PriorityGroup {
  /// کلید فیلد در بکند (مثلاً spouse_history)
  final String field;

  /// عنوان گروه برای نمایش
  final String title;

  /// آیکون
  final IconData icon;

  /// نوع انتخاب: single | multi | range | number
  final String type;

  /// فقط برای آقایان / خانم‌ها (male | female | all)
  final String gender;

  /// گزینه‌های انتخابی
  final List<PriorityOption> options;

  /// فیلد عددی همراه (مثلاً income_min)
  final String? numberField;

  /// حداقل/حداکثر برای range/number
  final int? min;
  final int? max;

  const PriorityGroup({
    required this.field,
    required this.title,
    required this.icon,
    this.type = 'multi',
    this.gender = 'all',
    this.options = const [],
    this.numberField,
    this.min,
    this.max,
  });

  /// کلید فیلد اهمیت مربوطه در بکند
  String get importanceField => '${field}_importance';

  /// گزینه‌های مجاز برای جنسیت پرکنندهٔ فرم (male/female).
  /// گزینه‌های مخصوص جنسیت دیگر (مثل «ملبس نبودن» فقط برای زن) حذف می‌شوند.
  List<PriorityOption> optionsFor(String? viewerGender) {
    return options.where((o) {
      if (o.gender == 'all') return true;
      if (viewerGender == null || viewerGender.isEmpty) return false;
      return o.gender == viewerGender;
    }).toList();
  }

  /// کپی گروه با گزینه‌های فیلترشده بر اساس جنسیت بیننده.
  PriorityGroup forViewer(String? viewerGender) {
    return PriorityGroup(
      field: field,
      title: title,
      icon: icon,
      type: type,
      gender: gender,
      options: optionsFor(viewerGender),
      numberField: numberField,
      min: min,
      max: max,
    );
  }
}

class PriorityOption {
  final String id;
  final String title;

  /// فقط برای آقایان / خانم‌ها (male | female | all)
  final String gender;

  const PriorityOption({
    required this.id,
    required this.title,
    this.gender = 'all',
  });
}

/// مقادیر اهمیت
class PriorityImportance {
  static const noMatter = 'no_matter';
  static const low = 'low';
  static const moderate = 'moderate';
  static const important = 'important';
  static const redline = 'redline';

  /// تمام ۵ مقدار اهمیت (مطابق مدل جنگو)
  static const List<String> allValues = [
    noMatter,
    low,
    moderate,
    important,
    redline,
  ];

  /// مقادیر قابل نمایش در فرم اهمیت (بدون «فرقی نمی‌کند») — از کم تا خط قرمز
  static const List<String> values = [
    low,
    moderate,
    important,
    redline,
  ];

  static String label(String? v) {
    switch (v) {
      case noMatter:
        return 'فرقی نمی‌کند';
      case low:
        return 'اهمیت کمی دارد';
      case moderate:
        return 'نسبتاً مهم است';
      case important:
        return 'مهم است';
      case redline:
        return 'خط قرمز';
      default:
        return 'انتخاب نشده';
    }
  }
}
