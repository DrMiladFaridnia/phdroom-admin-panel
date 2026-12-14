// lib/app/pages/matchmaking/views/case_detail_view.dart
//
// نسخهٔ داده-محور صفحه «جزئیات پرونده».
// ساختار و استایل دقیقاً مطابق نسخهٔ قبلی حفظ شده است؛ فقط داده‌ها
// از بک‌اند (پایان‌نقطهٔ جزئیات پرونده) خوانده و در همین ساختار نمایش داده می‌شوند.

import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/session_service.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_table.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/secretary_setup_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/role_action_hub_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_picker_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/course_exam_assign_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/province_city_picker.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_section.dart'
    show StrictnessResultArgs;
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ============================================================
// ?? ???????? ????? ???? (Sample Data)
// ============================================================

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(Object? value) {
  var result = '';
  for (final ch in value.toString().split('')) {
    final parsed = int.tryParse(ch);
    result += parsed != null ? _faDigits[parsed] : ch;
  }
  return result;
}

String _faPercent(int value) => '${_faNum(value)}%';

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

// ============================================================
// ?? ???????? ?????
// ============================================================

Map<String, dynamic> _mapOf(dynamic v) =>
    v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : {});

Map<String, dynamic> _subMap(Map<String, dynamic>? parent, String key) {
  if (parent == null) return const {};
  final v = parent[key];
  return _mapOf(v);
}

String _str(dynamic v, {String fallback = ''}) {
  if (v == null) return fallback;
  return v.toString();
}

String _faSafe(String s) {
  if (RegExp(r'[a-zA-Z]').hasMatch(s)) return '-';
  return s;
}

String _trimmed(dynamic v) {
  if (v == null) return '';
  if (v is List) {
    if (v.isEmpty) return '';
    return v.map((e) => _trimmed(e)).where((e) => e.isNotEmpty).join('، ');
  }
  final s = v.toString().trim();
  if (s.isEmpty || s == 'None' || s == '-1') return '';
  return s;
}

/// تبدیل فعل‌های اول‌شخص به سوم‌شخص (مطابق منطق بکند: _to_third_person).
/// «پیش خرید کرده‌ام» → «پیش خرید کرده است» | «دارم» → «دارد»
String _faThirdPerson(String text) {
  var out = text.trim();
  const zwnj = '\u200c';
  for (final past in const ['کرده', 'نداده', 'داده', 'گفته']) {
    for (final ending in ['$past$zwnj' 'ام', '$past' 'ام']) {
      if (out.endsWith(ending)) {
        out = '${out.substring(0, out.length - ending.length)}$past است';
        return out;
      }
    }
  }
  // «ندارم» قبل از «دارم» چون «ندارم» به «دارم» ختم هم می‌شود.
  if (out.endsWith('ندارم')) {
    out = '${out.substring(0, out.length - 5)}ندارد';
  } else if (out.endsWith('دارم')) {
    out = '${out.substring(0, out.length - 4)}دارد';
  }
  for (final (src, dst) in const [
    ('می\u200cکنم', 'می\u200cکند'),
    ('می\u200cدهم', 'می\u200cدهد'),
    ('می\u200cگیرم', 'می\u200cگیرد'),
  ]) {
    if (out.endsWith(src)) {
      out = '${out.substring(0, out.length - src.length)}$dst';
      break;
    }
  }
  return out;
}

/// اگر مقدار خودش فعل دارد «است» به آن اضافه نمی‌شود
/// (خطای «... آرایش ملایم می‌کند است.» خروجی بکند تکرار نشود).
bool _endsWithFaVerb(String text) {
  return RegExp(
    '(می\u200cکند|می\u200cدهد|می\u200cگیرد|می\u200cخواند|می\u200cرود|'
    'می\u200cآید|می\u200cشود|می\u200cباشد|دارد|ندارد|است|هست)\$',
  ).hasMatch(text);
}

List<dynamic> _listOf(dynamic v) => v is List ? v : const [];

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  return DateHelper.parseApi(v.toString());
}

class _InfoItem {
  const _InfoItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

enum _ColorType { cyan, blue, purple, orange, red, green }

class _CategoryCard {
  const _CategoryCard(this.title, this.description, this.icon, this.colorType);
  final String title;
  final String description;
  final IconData icon;
  final _ColorType colorType;
}

enum _Level {
  necessary,
  important,
  preferred;

  String get label => switch (this) {
    _Level.necessary => 'ضروری',
    _Level.important => 'مهم',
    _Level.preferred => 'ترجیحی',
  };

  Color bg(BuildContext context) => switch (this) {
    _Level.necessary => context.palette.errorContainer,
    _Level.important => context.palette.warningContainer,
    _Level.preferred => context.palette.infoContainer,
  };

  Color fg(BuildContext context) => switch (this) {
    _Level.necessary => context.palette.error,
    _Level.important => context.palette.warning,
    _Level.preferred => context.palette.info,
  };
}

class _PriorityRow {
  const _PriorityRow(this.criterion, this.stars, this.value, this.level);
  final String criterion;
  final int stars;
  final String value;
  final _Level level;
}

class _RadarItem {
  const _RadarItem(this.label, this.percent, this.icon, this.colorType);
  final String label;
  final int percent;
  final IconData icon;
  final _ColorType colorType;
}

class _TimelineItem {
  const _TimelineItem(this.title, this.date, this.icon, this.colorType);
  final String title;
  final String date;
  final IconData icon;
  final _ColorType colorType;
}

// ============================================================
// ?? ??? ????? ?????? (????? JSON ?????????? ?????? ??????)
// ============================================================

class _CompareRow {
  const _CompareRow({
    required this.label,
    required this.applicant,
    required this.priority,
    required this.importance,
    this.pkey = '',
    this.fkey = '',
    this.prioritySentence = '',
    this.specSentence = '',
  });
  final String label;
  final String applicant;
  final String priority;
  final String importance;
  final String pkey;
  final String fkey;

  /// جملهٔ روان فارسی دربارهٔ اولویتِ خودِ متقاضی (ستون اولویت).
  final String prioritySentence;

  /// جملهٔ روان فارسی دربارهٔ مشخصات خودِ متقاضی (ستون مشخصات).
  final String specSentence;

  bool get isEmpty => applicant == '-' && priority == '-';

  /// اگر اولویت «فرقی نمی‌کند» باشد true.
  bool get isNoCondition =>
      importance.contains('فرقی') ||
      priority.contains('فرقی') ||
      prioritySentence.contains('فرقی') ||
      prioritySentence.contains('شرط خاصی');
}

class _CaseData {
  const _CaseData(this.raw, {this.isOwnCase = false});

  /// true وقتی متقاضی پروندهٔ خودش را می‌بیند (توکن مشتری)
  final bool isOwnCase;

  final Map<String, dynamic> raw;

  Map<String, dynamic> get customer => _mapOf(raw['customer']);
  Map<String, dynamic> get extra => _mapOf(customer['extra_data']);

  String get caseNumber => _str(raw['case_number']);
  int? get caseId {
    final id = raw['id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }
  String get currentStep => _str(raw['current_step']);
  String get currentStepLabel =>
      _str(raw['current_step_label'], fallback: currentStep);
  String get statusDisplay => _str(raw['status_display']);

  bool get isClosed => currentStep == 'CLOSED' || currentStep == 'CANCELLED';

  /// پرونده فعال است؟ (پرونده‌های رد/بسته/لغو شده is_active=false دارند)
  bool get isActive {
    final v = raw['is_active'];
    if (v is bool) return v;
    return !isClosed;
  }

  /// سوییچ اشتراک موسسه/مرکز — اگر false باشد اسلات عکس پروفایل نشان داده نمی‌شود.
  bool get profilePhotoAllowed {
    final v = raw['profile_photo_allowed'];
    if (v is bool) return v;
    // سازگاری با payloadهای قدیمی: اگر کلید photo در پروفایل تخت آمده باشد.
    if (extra.containsKey('photo')) return true;
    return false;
  }

  /// درخواست‌های ویرایش در انتظار تایید واسط.
  List<Map<String, dynamic>> get pendingEditRequests {
    final v = raw['pending_edit_requests'];
    if (v is! List) return const [];
    return v
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  bool hasPendingEdit(String scope) =>
      pendingEditRequests.any((e) => e['scope']?.toString() == scope);

  String get fullName => _str(customer['full_name'], fallback: 'بدون نام');
  String get customerCode => _str(customer['code']);
  String get customerPhone => _str(customer['phone']);
  String get gender => _str(customer['gender']);
  String get genderLabel => gender == 'male'
      ? 'مرد'
      : gender == 'female'
          ? 'زن'
          : 'نامشخص';
  DateTime? get customerBirthDate => _parseDate(customer['birth_date']);
  int? get age => customerBirthDate?.year == null
      ? null
      : DateTime.now().year -
          customerBirthDate!.year -
          ((DateTime.now().month < customerBirthDate!.month ||
                  (DateTime.now().month == customerBirthDate!.month &&
                      DateTime.now().day < customerBirthDate!.day))
              ? 1
              : 0);

  String get customerCity => profileValue('city') == '-'
      ? '-'
      : profileValue('city');

  int? get caseCenterId {
    final c = raw['center'];
    if (c is Map) {
      final id = c['id'];
      if (id is int) return id;
      if (id is num) return id.toInt();
    }
    final id = raw['center_id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }

  int? get caseRegionId {
    final r = raw['region'];
    if (r is Map) {
      final id = r['id'];
      if (id is int) return id;
      if (id is num) return id.toInt();
    }
    final id = raw['region_id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }

  double get strictness =>
      raw['strictness'] is num ? (raw['strictness'] as num).toDouble() : 0;

  Map<String, double> get strictnessSections {
    final v = raw['strictness_sections'];
    if (v is! Map) return const {};
    return v.map(
      (k, val) => MapEntry(
        k.toString(),
        val is num ? val.toDouble() : 0,
      ),
    );
  }

  List<dynamic> get aiChatSummary => _listOf(raw['ai_chat_summary']);

  int get aiStepCount => aiChatSummary.fold<int>(
    0,
    (sum, s) => sum + _listOf(_mapOf(s)['steps']).length,
  );

  Map<String, dynamic>? get mediatorSession =>
      raw['mediator_session'] is Map ? _mapOf(raw['mediator_session']) : null;

  Map<String, dynamic>? get mediatorAssessment =>
      _subMap(mediatorSession, 'assessment').isEmpty
          ? null
          : _subMap(mediatorSession, 'assessment');

  Map<String, dynamic>? get counselorSession =>
      raw['counselor_session'] is Map ? _mapOf(raw['counselor_session']) : null;

  Map<String, dynamic>? get counselorAssessment =>
      _subMap(counselorSession, 'assessment').isEmpty
          ? null
          : _subMap(counselorSession, 'assessment');

  Map<String, dynamic>? get clinicalDecision =>
      raw['clinical_decision'] is Map ? _mapOf(raw['clinical_decision']) : null;

  List<dynamic> get psychiatricReferrals => _listOf(raw['psychiatric_referrals']);
  List<dynamic> get workflowHistory => _listOf(raw['workflow_history']);
  List<dynamic> get statusHistory => _listOf(raw['status_history']);
  List<dynamic> get caseSessions => _listOf(raw['sessions']);
  List<dynamic> get courseExamAssignments => _listOf(raw['course_exam_assignments']);

  // ---------- مشخصات فردی ----------

  String profileRaw(String key) {
    if (key == 'birth_date') {
      return customerBirthDate == null
          ? ''
          : DateHelper.toPersianDateShort(customerBirthDate!);
    }
    if (key == 'gender') return gender;
    return _trimmed(extra[key]);
  }

  String profileValue(String key) {
    final raw = profileRaw(key);
    if (raw.isNotEmpty) {
      final labeled = _profileValueLabels[key];
      if (labeled != null) {
        final v = extra[key];
        if (v is List) {
          final parts = v
              .map((e) => _faSafe(labeled[e.toString()] ?? e.toString()))
              .where((s) => s.isNotEmpty && s != 'None' && s != '-1')
              .toList();
          return parts.isEmpty ? '—' : parts.join('، ');
        }
        return labeled[raw] ?? _faSafe(raw);
      }
      return _faSafe(raw);
    }
    switch (key) {
      case 'birth_date':
        return customerBirthDate == null ? '-' : DateHelper.toPersianDateShort(customerBirthDate!);
      case 'gender':
        return genderLabel;
      default:
        return '-';
    }
  }

  List<({String label, String key})> get profileFields {
    final filtered = <({String label, String key})>[];
    for (final (label, key) in _profileFields) {
      if (_maleOnlyProfileKeys.contains(key) && gender != 'male') continue;
      if (_femaleOnlyProfileKeys.contains(key) && gender != 'female') continue;
      filtered.add((label: label, key: key));
    }
    return filtered;
  }

  bool get hasPersonal {
    for (final f in profileFields) {
      if (profileRaw(f.key).isNotEmpty) return true;
    }
    return false;
  }

  // ---------- اولویت‌ها ----------

  List<PriorityGroup> get priorityGroups =>
      PriorityData.allGroups.where((g) => _showPriority(g)).toList();

  bool _showPriority(PriorityGroup g) {
    if (g.gender == 'all') return true;
    return g.gender == gender;
  }

  PriorityGroup? groupByField(String field) {
    for (final g in PriorityData.allGroups) {
      if (g.field == field) return g;
    }
    return null;
  }

  String importanceFieldOf(String field) =>
      _importanceFieldMap[field] ?? '${field}_importance';

  String groupImportance(PriorityGroup g) {
    final v = extra[importanceFieldOf(g.field)];
    if (v == null || v.toString().trim().isEmpty || v.toString() == 'None') {
      return 'فرقی نمی‌کند';
    }
    return PriorityImportance.label(v.toString());
  }

  int importanceWeight(PriorityGroup g) {
    final v = extra[importanceFieldOf(g.field)];
    return _importanceWeightMap[v?.toString()] ?? 0;
  }

  String groupValue(PriorityGroup g) {
    final data = extra;
    final opts = g.options;

    if (g.type == 'range' || g.type == 'number') {
      final mn = data['${g.field}_min'];
      final mx = data['${g.field}_max'];
      if (g.type == 'number') {
        final m = mn;
        if (m is num && m > 0) return 'حداقل $m میلیون';
        return '-';
      }
      final a = mn is num ? mn.toInt() : -1;
      final b = mx is num ? mx.toInt() : -1;
      if (a >= 0 && b >= 0) return 'بین $a تا $b';
      if (a >= 0) return 'حداقل $a';
      if (b >= 0) return 'حداکثر $b';
      return '-';
    }

    final v = data[g.field];
    if (v == null) return '-';
    if (v is List) {
      if (v.isEmpty) return '-';
      return v.map((e) => _faSafe(_optionTitle(opts, e.toString()))).join('، ');
    }
    final id = v.toString().trim();
    if (id.isEmpty || id == 'None' || id == '-1') return '-';
    if (opts.isNotEmpty) return _faSafe(_optionTitle(opts, id));
    return _faSafe(id);
  }

  String _optionTitle(List<PriorityOption> opts, String id) {
    for (final o in opts) {
      if (o.id == id) return o.title;
    }
    final clean = id.replaceFirst(RegExp(r'^.*_no_matter$'), 'no_matter');
    for (final o in opts) {
      if (o.id == clean) return o.title;
    }
    for (final o in opts) {
      if (o.id == 'no_matter' && (id == 'no_matter' || id.endsWith('_no_matter'))) {
        return o.title;
      }
    }
    for (final o in opts) {
      if (id.endsWith('_${o.id}') || o.id.endsWith('_$id')) {
        return o.title;
      }
    }
    return id;
  }

  List<PriorityGroup> get filledPriorityGroups =>
      priorityGroups.where((g) => groupValue(g) != '-').toList();

  bool get hasPriorities => filledPriorityGroups.isNotEmpty;

  // ---------- مقایسه ----------

  List<_CompareRow> get compareRows {
    final rows = <_CompareRow>[];
    final ownerName = fullName == 'بدون نام' ? 'متقاضی' : fullName;
    final city = profileValue('city');
    for (final f in _compareFields) {
      final group = groupByField(f.fkey);
      if (group == null) continue;
      final applicant = profileValue(f.pkey);
      final priority = groupValue(group);
      if (applicant == '-' && priority == '-') continue;
      final importanceLabel = groupImportance(group);
      final rawImp = _trimmed(extra[importanceFieldOf(group.field)]);
      // جملات اختصاصی هر معیار از دیکشنری متمرکز (کپی customers/priority_sentences.py)
      final built = _buildPriorityText(
        key: _compareDictKey[f.fkey] ?? '',
        ownerName: ownerName,
        targetName: 'خودش',
        ownerVal: priority,
        targetVal: applicant,
        importance: rawImp,
        ownerCity: city,
        targetCity: city,
      );
      var prioritySentence = built.priority;
      if (prioritySentence.isEmpty) {
        prioritySentence = _comparePrioritySentence(f.label, priority, importanceLabel);
      }
      var specSentence = built.answer;
      if (specSentence.isEmpty) {
        specSentence = _compareSpecSentence(f.label, applicant);
      }
      rows.add(
        _CompareRow(
          label: f.label,
          applicant: applicant,
          priority: priority,
          importance: importanceLabel,
          pkey: f.pkey,
          fkey: f.fkey,
          prioritySentence: prioritySentence,
          specSentence: specSentence,
        ),
      );
    }
    return rows;
  }

  /// ????? ?????? ????? - fallback ???? ????? ?? ??????? ????.
  ///
  /// الگو: «در اولویت «X»، {مقدار} برای خودش {اهمیت} بوده است.»
  String _comparePrioritySentence(String title, String value, String importance) {
    final cleanValue = (value == '-') ? '' : value.trim();
    final hasNoMatter = importance.contains('فرقی') || cleanValue.contains('فرقی');
    if (cleanValue.isEmpty && !hasNoMatter) {
      return 'در اولویت «$title»، شرط خاصی ثبت نشده است.';
    }
    if (hasNoMatter) {
      return 'در اولویت «$title»، خودش شرط خاصی قائل نشده است.';
    }
    final String importancePhrase;
    if (importance.contains('خط قرمز')) {
      importancePhrase = 'خط قرمز بوده است';
    } else if (importance.contains('خیلی') || importance.contains('بسیار')) {
      importancePhrase = 'خیلی مهم بوده است';
    } else if (importance.contains('نسبتاً') || importance.contains('متوسط')) {
      importancePhrase = 'نسبتاً مهم بوده است';
    } else if (importance.contains('مهم') || importance.contains('زیاد')) {
      importancePhrase = 'مهم بوده است';
    } else if (importance.contains('کم')) {
      importancePhrase = 'کم‌اهمیت بوده است';
    } else {
      importancePhrase = 'در نظر گرفته شده است';
    }
    if (cleanValue.isEmpty) {
      return 'در اولویت «$title»، این موضوع برای خودش $importancePhrase.';
    }
    return 'در اولویت «$title»، $cleanValue برای خودش $importancePhrase.';
  }

  /// ????? ?????? ????? - fallback ???? ????? ?? ??????? ????.
  String _compareSpecSentence(String title, String value) {
    final cleanValue = (value == '-') ? '' : value.trim();
    if (cleanValue.isEmpty) return '';
    // اگر مقدار خودش فعل دارد «است» اضافه نمی‌شود (مثل «گاهی اوقات آرایش ملایم می‌کند»)
    if (_endsWithFaVerb(cleanValue)) return 'خودش $cleanValue';
    return 'خودش ${_faThirdPerson(cleanValue)} است.';
  }

  bool get hasComparison => compareRows.isNotEmpty;

  // ---------- اهمیت (برای مرتب‌سازی کارت‌ها) ----------

  /// سه اولویت برتر بر اساس وزن اهمیت؛ خط قرمزها اول و در نبودشان
  /// اولویت‌های پایین‌تر (مهم → متوسط → کم) کارت‌ها را پر می‌کنند.
  List<PriorityGroup> get topPriorityGroups {
    final sorted = filledPriorityGroups.toList()
      ..sort((a, b) => importanceWeight(b).compareTo(importanceWeight(a)));
    return sorted.take(3).toList();
  }

  // ---------- عبارات آماده برای انتقال اطلاعات به واسط/مشاور ----------
}

const Map<String, int> _importanceWeightMap = {
  'no_matter': 0,
  'low': 5,
  'moderate': 20,
  'important': 65,
  'redline': 100,
};

// ============================================================
// ?? ???? ???? (Main View)
// ============================================================

/// خروجی جمع‌بندی هوشمند (از سرویس مدل زبانی بک‌اند)
class _AiSummary {
  const _AiSummary({
    this.analysis = '',
    this.strengths = const [],
    this.sensitivities = const [],
    this.review = const [],
    this.counselorAnalysis = '',
  });

  final String analysis;
  final List<String> strengths;
  final List<String> sensitivities;
  final List<String> review;
  final String counselorAnalysis;

  bool get isEmpty =>
      analysis.isEmpty &&
      strengths.isEmpty &&
      sensitivities.isEmpty &&
      review.isEmpty &&
      counselorAnalysis.isEmpty;

  factory _AiSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const _AiSummary();
    List<String> toStringList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : const [];
    return _AiSummary(
      analysis: (json['analysis']?.toString() ?? '').trim(),
      strengths: toStringList(json['strengths']),
      sensitivities: toStringList(json['sensitivities']),
      review: toStringList(json['review']),
      counselorAnalysis: (json['counselor_analysis']?.toString() ?? '').trim(),
    );
  }
}

Map<String, dynamic> _casePayload(Map<String, dynamic> raw) {
  if (raw['id'] != null) return raw;
  final nested = raw['data'];
  if (nested is Map) return Map<String, dynamic>.from(nested);
  return raw;
}

int? _payloadCaseId(Map<String, dynamic> raw) {
  final id = raw['id'];
  if (id is int) return id;
  if (id is num) return id.toInt();
  return int.tryParse('$id');
}

class CaseDetailView extends StatefulWidget {
  const CaseDetailView({super.key, this.caseId});

  /// شناسه پرونده؛ در صورت نبود، اولین پروندهٔ متقاضی بارگذاری می‌شود.
  final int? caseId;

  @override
  State<CaseDetailView> createState() => _CaseDetailViewState();
}

class _CaseDetailViewState extends State<CaseDetailView> {
  _CaseData? _data;
  _AiSummary? _aiSummary;
  bool _loading = true;
  bool _smartSearchLocked = false;
  String? _smartSearchLockMessage;
  String? _smartSearchLockCode;
  bool _summaryLoading = false;
  String? _error;
  int _fullRefreshKey = 0;
  /// ریل بینش چپ (جمع‌بندی هوشمند) — باز/بسته مشترک با صفحات پرونده
  bool _insightRailOpen = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void didUpdateWidget(CaseDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    }
  }

  /// `silent` در بازخوانی پس از ویرایش، اسکرول و وضعیت صفحه حفظ می‌شود.
  Future<void> _loadData({bool silent = false}) async {
    if (!silent) _fullRefreshKey++;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      int? caseId = widget.caseId;
      final center = Provider.of<CenterProvider>(context, listen: false);

      // اگر شناسه پرونده داده نشده باشد، پروندهٔ خودِ متقاضی از
      // پایان‌نقطهٔ مشتری‌محور دریافت می‌شود.
      if (caseId == null) {
        final myResp = await ApiClient().dio.get('/matchmaking/my-case/detail/');
        if (myResp.data is! Map<String, dynamic>) {
          if (silent) return;
          setState(() {
            _loading = false;
            _error = 'پرونده‌ای برای این متقاضی یافت نشد.';
          });
          return;
        }
        if (!mounted) return;
        setState(() {
          _data = _CaseData(
            Map<String, dynamic>.from(myResp.data),
            isOwnCase: true,
          );
          _loading = false;
        });
        _probeSmartSearch();
        _loadSummaryIfReady();
        return;
      }
      if (!mounted) return;
      final scopeReady = await waitForConcreteCenterScope(context);
      if (!mounted) return;
      if (!scopeReady) {
        setState(() {
          _loading = false;
          _error =
              'دامنهٔ مرکز هنوز آماده نیست. دکمهٔ تلاش مجدد را بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
        });
        return;
      }
      // دوباره از provider بخوان (بعد از hydrate ممکن است عوض شده باشد)
      final scoped = Provider.of<CenterProvider>(context, listen: false);

      final resp = await ApiClient().dio.get(
        '/matchmaking/cases/$caseId/',
        queryParameters: {
          'center_id': scoped.centerId,
          'region_id': scoped.regionId,
        },
      );
      if (resp.data is! Map<String, dynamic>) {
        if (silent) return;
        setState(() {
          _loading = false;
          _error = 'پاسخ سرور نامعتبر است.';
        });
        return;
      }
      if (!mounted) return;
      final payload = _casePayload(Map<String, dynamic>.from(resp.data));
      final returnedId = _payloadCaseId(payload);
      if (caseId != null && returnedId != null && returnedId != caseId) {
        setState(() {
          _loading = false;
          _error = 'پاسخ سرور با این پرونده هم‌خوان نیست.';
        });
        return;
      }
      setState(() {
        _data = _CaseData(payload);
        _loading = false;
      });
      _loadSummaryIfReady();
      _loadWorkflowRuntime();
    } catch (e) {
      if (!mounted) return;
      if (silent) {
        if (context.mounted) {
          ToastService().showErrorGlobal('ذخیره انجام شد اما بازخوانی ناموفق بود');
        }
        return;
      }
      setState(() {
        _loading = false;
        _error = e is DioException
            ? e.friendlyMessage
            : 'خطا در دریافت اطلاعات پرونده';
      });
    }
  }

  /// دریافت جمع‌بندی هوشمند از سرویس مدل زبانی بک‌اند
  static const _smartSearchLockCodes = {
    'FEATURE_NOT_AVAILABLE',
    'SUBSCRIPTION_REQUIRED',
    'SUBSCRIPTION_QUOTA_EXCEEDED',
    'SUBSCRIPTION_COOLDOWN',
    'INTRODUCTION_IN_PROGRESS',
    'CASE_BLOCKED',
    'WORKFLOW_PENDING',
  };

  /// باگ ۷/۲۴/۳۵ — قفل پیشنهاد با کد واقعی (cooldown ≠ بدون اشتراک).
  Future<void> _probeSmartSearch() async {
    if (widget.caseId != null) return;
    try {
      await ApiClient().dio.get('/matchmaking/my-case/suggest-check/');
      if (!mounted) return;
      setState(() {
        _smartSearchLocked = false;
        _smartSearchLockMessage = null;
        _smartSearchLockCode = null;
      });
    } on DioException catch (e) {
      final raw = e.apiError?.errors?['code'];
      final code = raw is List && raw.isNotEmpty
          ? raw.first.toString()
          : raw?.toString();
      if (code == null || !_smartSearchLockCodes.contains(code) || !mounted) {
        return;
      }
      setState(() {
        _smartSearchLocked = true;
        _smartSearchLockMessage = e.friendlyMessage;
        _smartSearchLockCode = code;
      });
    } catch (_) {}
  }

  /// اگر مشخصات/اولویت خالی باشد LLM صدا زده نمی‌شود و باکس چپ مخفی می‌ماند.
  void _loadSummaryIfReady() {
    final data = _data;
    if (data == null || (!data.hasPersonal && !data.hasPriorities)) {
      if (!mounted) return;
      setState(() {
        _aiSummary = const _AiSummary();
        _summaryLoading = false;
      });
      return;
    }
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    if (mounted) {
      setState(() {
        _summaryLoading = true;
        _aiSummary = null;
      });
    }
    try {
      final int? caseId = widget.caseId;
      final String path;
      if (caseId == null) {
        path = '/matchmaking/my-case/summary/';
      } else {
        path = '/matchmaking/cases/$caseId/smart-summary/';
        // center context is handled via headers on the interceptor chain
      }
      final resp = await ApiClient().dio.get(
        path,
        options: Options(
          connectTimeout: const Duration(seconds: 15),
          // تولید اولین تحلیل (بدون کش) ممکن است بیش از ۳۰ ثانیه طول بکشد؛
          // هم‌راستا با تایم‌اوت پایهٔ کلاینت (۵ دقیقه) تنظیم شده است.
          receiveTimeout: const Duration(seconds: 300),
        ),
      );
      if (!mounted) return;
      setState(() {
        _aiSummary = _AiSummary.fromJson(
          resp.data is Map<String, dynamic> ? resp.data : null,
        );
        _summaryLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _aiSummary = const _AiSummary();
        _summaryLoading = false;
      });
    }
  }

  /// بارگذاری مسیر و مرحلهٔ جاری از گردش‌کار همین پرونده.
  /// فقط پرونده‌های کارکنانی؛ پروندهٔ خودِ مشتری به این پایان‌نقطهٔ
  /// کارکنانی دسترسی ندارد و استپرِ داینامک برای او نمی‌آید.
  Future<void> _loadWorkflowRuntime() async {
    final caseId = widget.caseId;
    final data = _data;
    if (caseId == null || data == null || data.isOwnCase) return;

    final center = Provider.of<CenterProvider>(context, listen: false);
    if (!mounted) return;
    await Provider.of<CaseProvider>(context, listen: false).loadCaseWorkflow(
      caseId: caseId,
      centerId: center.centerId,
      regionId: center.regionId,
    );
  }

  void _suggestOptions() {
    final data = _data;
    if (data == null) return;
    final customerId = data.customer['id'];
    int? cid;
    if (customerId is int) {
      cid = customerId;
    } else if (customerId is num) {
      cid = customerId.toInt();
    }
    if (cid == null) return;
    final int resolvedCustomerId = cid;

    // خود متقاضی: پیش‌بررسی سمت سرور (گردش‌کار، معرفی در جریان، اشتراک و
    // فاصلهٔ مصرف) — پیام مناسب هر حالت از همان‌جا برمی‌گردد.
    if (data.isOwnCase) {
      _suggestCheckThenOpen(resolvedCustomerId);
      return;
    }

    // اگر در مرحله‌ای هستیم که فردی به این متقاضی معرفی شده،
    // همان‌جا پیام نمایش می‌دهیم و به صفحهٔ جستجو نمی‌رویم.
    final caseId = widget.caseId ?? data.caseId;
    if (caseId != null) {
      _checkIntroductionBeforeSuggest(caseId: caseId, resolvedCustomerId: resolvedCustomerId);
      return;
    }

    _staffPrecheckThenOpen(resolvedCustomerId);
  }

  /// پیش‌بررسی «پیشنهاد گزینه» برای خود متقاضی (توکن مشتری):
  /// در صورت عدم مجوز، پیام بک‌اند (گردش‌کار/معرفی/اشتراک/سهمیه/فاصلهٔ
  /// مصرف) همان‌جا به‌صورت خطا نمایش داده می‌شود.
  Future<void> _suggestCheckThenOpen(int resolvedCustomerId) async {
    try {
      final resp = await ApiClient().dio.get('/matchmaking/my-case/suggest-check/');
      if (!mounted) return;
      // ResponseInterceptor پوشش {success,data} را باز می‌کند؛
      // بعد از آن resp.data همان {allowed, quota} است.
      final raw = resp.data;
      if (raw is Map && raw['allowed'] == true) {
        _suggestQuotaToast(raw);
        _openSmartSearch(resolvedCustomerId);
        return;
      }
      final msg = raw is Map ? raw['message'] : null;
      ToastService().showErrorGlobal(
        (msg is String && msg.trim().isNotEmpty)
            ? msg
            : 'در حال حاضر امکان پیشنهاد گزینه وجود ندارد',
      );
    } on DioException catch (e) {
      if (!mounted) return;
      final raw = e.response?.data;
      String? msg;
      if (raw is Map) {
        msg = raw['message']?.toString();
        if (msg == null || msg.trim().isEmpty) {
          msg = raw['detail']?.toString();
        }
      }
      ToastService().showErrorGlobal(
        (msg != null && msg.trim().isNotEmpty)
            ? msg
            : 'در حال حاضر امکان پیشنهاد گزینه وجود ندارد',
      );
    } catch (_) {
      if (!mounted) return;
      ToastService().showErrorGlobal('خطا در بررسی مجوز پیشنهاد گزینه');
    }
  }

  /// نوار اطلاع سهمیه از پاسخ suggest-check: «شما N جستجوی دیگر دارید»
  /// یا «هر M روز یک‌بار» — فقط برای خود متقاضی و فقط وقتی gate فعال باشد.
  void _suggestQuotaToast(dynamic data) {
    if (data is! Map) return;
    final quota = data['quota'];
    if (quota is! Map || quota['gated'] != true) return;
    final interval = quota['interval_days'] is num
        ? (quota['interval_days'] as num).toInt()
        : null;
    if (quota['unlimited'] == true) {
      ToastService().showInfoGlobal(
        interval != null
            ? 'جستجوی هوشمند برای شما نامحدود است (هر ${_faNum(interval)} روز یک‌بار).'
            : 'جستجوی هوشمند برای شما نامحدود است.',
      );
      return;
    }
    final remaining = quota['remaining'] is num
        ? (quota['remaining'] as num).toInt()
        : null;
    if (remaining == null) return;
    ToastService().showInfoGlobal(
      interval != null
          ? 'شما تا پایان دورهٔ اشتراک ${_faNum(interval)} روز یک‌بار می‌توانید جستجو کنید؛ '
                'در حال حاضر ${_faNum(remaining)} جستجوی دیگر دارید.'
          : 'شما در حال حاضر ${_faNum(remaining)} جستجوی دیگر می‌توانید انجام دهید.',
    );
  }

  Future<void> _checkIntroductionBeforeSuggest({
    required int caseId,
    required int resolvedCustomerId,
  }) async {
    try {
      final status = await AcquaintanceService().caseAcquaintanceStatus(caseId: caseId);
      if (!mounted) return;
      if (status['success'] == true) {
        final raw = status['data'];
        if (raw is Map<String, dynamic>) {
          final activeRequest = raw['active_request'];
          final meeting = raw['meeting'];
          final finalResult = raw['final_result'];
          final receivedCount = raw['received_requests_count'] is num
              ? (raw['received_requests_count'] as num).toInt()
              : 0;
          if (finalResult is Map<String, dynamic> &&
              finalResult['status'] == 'married') {
            ToastService().showErrorGlobal(
              'این متقاضی ازدواج کرده و پرونده‌اش بسته شده است؛ '
              'امکان جستجوی هوشمند وجود ندارد.',
            );
            return;
          }
          final hasIntroduction = activeRequest is Map<String, dynamic> ||
              meeting is Map<String, dynamic> ||
              receivedCount > 0;
          if (hasIntroduction) {
            ToastService().showErrorGlobal(
              'این متقاضی در مرحلهٔ معرفی است؛ فردی به او معرفی شده است. لطفاً روند معرفی را از بخش «درخواست‌ها» پیگیری کنید.',
            );
            return;
          }
        }
      }
      if (mounted) _staffPrecheckThenOpen(resolvedCustomerId);
    } catch (_) {
      if (mounted) _staffPrecheckThenOpen(resolvedCustomerId);
    }
  }

  /// پیش‌بررسی سمت سرور برای دکمه‌های کارشناسی («پیشنهاد گزینه» و
  /// «تحلیل دو نفره»): اگر اطلاعات متقاضی تکمیل نباشد یا پرونده قفل/رد شده
  /// باشد، پیام همان‌جا در همین صفحه نمایش داده می‌شود (false برمی‌گردد) و
  /// کاربر به صفحهٔ دیگری نمی‌رود.
  Future<bool> _staffPrecheckAllowed(int customerId, {int? partnerId}) async {
    try {
      final resp = await ApiClient().dio.get(
        '/customers/admin/smart-search/precheck/',
        queryParameters: {
          'customer_id': customerId,
          'partner_id': ?partnerId,
        },
      );
      if (!mounted) return false;
      // ResponseInterceptor پوشش را باز می‌کند → {allowed, message}
      final raw = resp.data;
      if (raw is Map && raw.containsKey('allowed')) {
        if (raw['allowed'] == true) return true;
        final msg = raw['message']?.toString().trim();
        ToastService().showErrorGlobal(
          (msg != null && msg.isNotEmpty)
              ? msg
              : 'در حال حاضر امکان این عملیات وجود ندارد',
        );
        return false;
      }
      return true; // پاسخ غیرمنتظره: کاربر را بلاک نمی‌کنیم
    } catch (_) {
      return true; // خطای شبکه: مقصد خودش پیام را نشان می‌دهد
    }
  }

  Future<void> _staffPrecheckThenOpen(int resolvedCustomerId) async {
    if (await _staffPrecheckAllowed(resolvedCustomerId)) {
      if (mounted) _openSmartSearch(resolvedCustomerId);
    }
  }

  void _openSmartSearch(int resolvedCustomerId) {
    // 🚫 پرونده‌های رد/بسته/لغو شده (مثل رد توسط بالینی یا روانپزشک)
    // دیگر اجازه استفاده از جستجوی هوشمند را ندارند.
    if (_data != null && !_data!.isActive) {
      ToastService().showErrorGlobal(
        'این پرونده رد/بسته شده است و امکان استفاده از جستجوی هوشمند وجود ندارد',
      );
      return;
    }
    // موبایل/دسکتاپ به‌صورت خودکار (smart_search_mobile_view برای اپ، دسکتاپ برای وب)
    // خود متقاضی بدون customerId می‌رود تا مسیر «جستجوی خودش» (یک گزینه) طی شود.
    final own = _data?.isOwnCase ?? false;
    context.go(
      own
          ? '/matchmaking/smart-search?caseId=${widget.caseId}'
          : '/matchmaking/smart-search?customerId=$resolvedCustomerId'
                '&caseId=${widget.caseId}',
    );
  }

  /// تحلیل دو نفره: نفر اول = مشتری همین پرونده؛ نفر دوم از لیست
  /// مشتریان جنس مخالف انتخاب می‌شود و سپس داشبورد تحلیل دو نفره باز می‌شود.
  Future<void> _openPairAnalysis() async {
    final data = _data;
    if (data == null) return;

    final customerId = data.customer['id'];
    int? cid;
    if (customerId is int) {
      cid = customerId;
    } else if (customerId is num) {
      cid = customerId.toInt();
    }
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }

    // نفر دوم = جنس مخالف
    final oppositeGender = data.gender == 'male' ? 'female' : 'male';

    final selected = await _pickSecondCustomer(oppositeGender);
    if (selected == null || !mounted) return;

    // پیش‌بررسی سمت سرور: اگر اطلاعات نفر دوم (یا همین متقاضی) تکمیل نباشد،
    // پیام همان‌جا در همین صفحه نمایش داده می‌شود و به تحلیل دو نفره نمی‌رویم.
    if (!await _staffPrecheckAllowed(cid, partnerId: selected.id)) return;
    if (!mounted) return;

    context.go(
      '/customer-dashboard/pair-analysis',
      extra: PairAnalysisArgs(
        customerAId: cid,
        customerBId: selected.id,
      ),
    );
  }

  /// دیالوگ انتخاب نفر دوم (همان استایل دیالوگ ایجاد پرونده جدید)
  Future<AdminCandidateOption?> _pickSecondCustomer(String gender) {
    return showPairAnalysisPickerDialog(context, gender: gender);
  }

  /// تشخیص سخت‌گیری: باز کردن صفحه «نتیجه جلسه خواستگاری»
  /// — هنگام بازگشت، استیت کل صفحه بی‌صدا تازه می‌شود تا ادیت‌های
  /// انجام‌شده در آن صفحه همین‌جا هم منعکس شود.
  Future<void> _openRedlineDiagnosis() async {
    final data = _data;
    if (data == null) return;

    final customerId = data.customer['id'];
    int? cid;
    if (customerId is int) {
      cid = customerId;
    } else if (customerId is num) {
      cid = customerId.toInt();
    }
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }

    // پیش‌بررسی: اگر پروفایل/اولویت ناقص باشد پیام همین‌جاست، نه در صفحهٔ مقصد.
    if (!await _redlinePrecheckAllowed(cid)) return;
    if (!mounted) return;

    await context.push(
      '/customer-dashboard/strictness-result',
      extra: StrictnessResultArgs(
        customerId: cid,
        customerName: data.fullName,
      ),
    );
    if (mounted) await _loadData(silent: true);
  }

  /// پیش‌بررسی تشخیص سخت‌گیری: خود متقاضی از my، کارشناس از admin.
  /// پاسخ پس از باز شدن پوشش اینترسپتور: {allowed, message}.
  Future<bool> _redlinePrecheckAllowed(int customerId) async {
    try {
      final own = _data?.isOwnCase ?? false;
      final resp = await ApiClient().dio.get(
        own
            ? '/customers/my/redline-diagnosis/'
            : '/customers/admin/redline-diagnosis/',
        queryParameters: own ? null : {'customer_id': customerId},
      );
      if (!mounted) return false;
      final raw = resp.data;
      if (raw is Map && raw.containsKey('allowed')) {
        if (raw['allowed'] == true) return true;
        final msg = raw['message']?.toString().trim();
        ToastService().showErrorGlobal(
          (msg != null && msg.isNotEmpty)
              ? msg
              : 'در حال حاضر امکان تشخیص سخت‌گیری وجود ندارد',
        );
        return false;
      }
      return true;
    } on DioException catch (e) {
      if (!mounted) return false;
      final body = e.response?.data;
      String? msg;
      if (body is Map) {
        msg = body['message']?.toString();
        if (msg == null || msg.trim().isEmpty) {
          msg = body['detail']?.toString();
        }
      }
      msg ??= e.friendlyMessage;
      ToastService().showErrorGlobal(
        (msg != null && msg.trim().isNotEmpty)
            ? msg
            : 'خطا در بررسی مجوز تشخیص سخت‌گیری',
      );
      return false;
    } catch (_) {
      return true;
    }
  }

  /// گزارش معرفی‌های این پرونده (استایل گزارش گزینه‌های معرفی‌شده).
  /// اگر هیچ معرفی‌ای ثبت نشده باشد، همان‌جا پیام نمایش داده می‌شود و
  /// صفحهٔ گزارش باز نمی‌شود.
  void _openIntroReport() async {
    final caseId = widget.caseId ?? _data?.caseId;
    if (caseId == null) return;
    final own = _data?.isOwnCase ?? false;
    try {
      final service = AcquaintanceService();
      final results = own
          ? await Future.wait<Map<String, dynamic>>([
              service.myCaseAcquaintanceStatus(),
              service.myCancelledRequests(),
              service.mySearchBlocks(),
            ])
          : await Future.wait<Map<String, dynamic>>([
              service.caseAcquaintanceStatus(caseId: caseId),
              service.caseCancelledRequests(caseId: caseId),
              service.caseSearchBlocks(caseId: caseId),
            ]);
      if (!mounted) return;
      if (_introReportHasNoData(results)) {
        ToastService().showInfoGlobal(
          'معرفی یا بلاکی برای نمایش وجود ندارد.',
        );
        return;
      }
    } catch (_) {
      ToastService().showInfoGlobal(
        'معرفی یا بلاکی برای نمایش وجود ندارد.',
      );
      return;
    }
    context.push('/matchmaking/cases/$caseId/intro-report');
  }


  Future<void> _decideEditRequest(int requestId, {required bool approve}) async {
    final caseId = widget.caseId ?? _data?.caseId;
    if (caseId == null) return;
    final action = approve ? 'approve' : 'reject';
    try {
      final center = Provider.of<CenterProvider>(context, listen: false);
      await ApiClient().dio.post(
        'matchmaking/cases/$caseId/edit-requests/$requestId/$action/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      if (!mounted) return;
      ToastService().showSuccessGlobal(
        approve ? 'درخواست ویرایش تایید شد' : 'درخواست ویرایش رد شد',
      );
      await _loadData(silent: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showErrorGlobal('خطا در تصمیم‌گیری درخواست ویرایش');
    }
  }

  /// تشخیص خالی بودن گزارش معرفی: فقط وقتی هر سه پایان‌نقطه موفق باشند
  /// و هیچ رکوردی نباشد، گزارش واقعاً خالی است.
  bool _introReportHasNoData(List<Map<String, dynamic>> results) {
    if (results[0]['success'] != true) return false;
    final raw = results[0]['data'];
    if (raw is Map<String, dynamic>) {
      if (raw['active_request'] is Map) return false;
      if (raw['meeting'] is Map) return false;
      for (final key in ['received_requests', 'request_history']) {
        final v = raw[key];
        if (v is List && v.isNotEmpty) return false;
      }
      final rc = raw['received_requests_count'];
      if (rc is num && rc > 0) return false;
    }
    for (final r in results.skip(1)) {
      if (r['success'] != true) return false;
      final d = r['data'];
      if (d is List && d.isNotEmpty) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (_loading) {
      return Scaffold(
        backgroundColor: p.scaffoldBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _data == null) {
      return Scaffold(
        backgroundColor: p.scaffoldBackground,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                IconsaxPlusLinear.danger,
                size: 56,
                color: p.error.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error ?? 'پرونده یافت نشد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadData,
                icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data!;

    return Scaffold(
      backgroundColor: p.scaffoldBackground,
      body: CaseDetailPageBackdrop(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // باکس «جمع‌بندی هوشمند پرونده» وقتی خالی است یا خطا داده
              // نمایش داده نمی‌شود؛ فقط حین بارگذاری یا وجود محتوا جایگاهش پر می‌ماند.
              final showSummary =
                  _summaryLoading || (_aiSummary != null && !_aiSummary!.isEmpty);

              final mainContent = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SmartSearchLock(
                    locked: _smartSearchLocked,
                    message: _smartSearchLockMessage,
                    code: _smartSearchLockCode,
                    child: _HeroCard(data: data, onRefresh: _loadData, onSuggest: _suggestOptions, onPairAnalysis: _openPairAnalysis, onRedlineDiagnosis: _openRedlineDiagnosis, onIntroReport: _openIntroReport),
                  ),
                  if (data.pendingEditRequests.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _PendingEditRequestsCard(
                      data: data,
                      onDecide: _decideEditRequest,
                    ),
                  ],
                  const SizedBox(height: 24),

                  _RightColumn(
                    topPriorities: data.topPriorityGroups,
                    data: data,
                  ),
                  const SizedBox(height: 20),

                  _TabsSection(
                    data: data,
                    caseId: widget.caseId,
                    isOwnCase: widget.caseId == null,
                    fullRefreshKey: _fullRefreshKey,
                  ),
                ],
              );

              return SingleChildScrollView(
                // پدینگ بالایی صفر است تا باکس هدرِ صفحه (breadcrumb) بدون فاصله
                // به محتوای صفحه بچسبد.
                padding: CaseDetailTokens.pagePadDesktop,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1536),
                    child: CaseDetailSplitBody(
                      main: mainContent,
                      showInsight: showSummary,
                      insightOpen: _insightRailOpen,
                      onOpenInsight: () =>
                          setState(() => _insightRailOpen = true),
                      onCloseInsight: () =>
                          setState(() => _insightRailOpen = false),
                      insightTitle: 'جمع‌بندی هوشمند پرونده',
                      insightSubtitle: 'بینش خودکار پرونده',
                      openButtonLabel: 'نمایش جمع‌بندی هوشمند',
                      insight: _SmartSummaryPanel(
                        data: data,
                        aiSummary: _aiSummary,
                        loading: _summaryLoading,
                        includeHeader: false,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}


// ============================================================
// درخواست‌های ویرایش در انتظار تایید واسط
// ============================================================

class _PendingEditRequestsCard extends StatelessWidget {
  const _PendingEditRequestsCard({
    required this.data,
    required this.onDecide,
  });

  final _CaseData data;
  final Future<void> Function(int requestId, {required bool approve}) onDecide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = data.pendingEditRequests;
    if (items.isEmpty) return const SizedBox.shrink();

    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.isOwnCase
                ? 'درخواست‌های ویرایش در انتظار تایید'
                : 'درخواست‌های ویرایش متقاضی',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.isOwnCase
                ? 'پس از تایید واسط، تغییرات اعمال می‌شود.'
                : 'تایید یا رد هر درخواست را همین‌جا ثبت کنید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: p.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in items) ...[
            _PendingEditRequestRow(
              item: item,
              canDecide: !data.isOwnCase,
              onDecide: onDecide,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PendingEditRequestRow extends StatelessWidget {
  const _PendingEditRequestRow({
    required this.item,
    required this.canDecide,
    required this.onDecide,
  });

  final Map<String, dynamic> item;
  final bool canDecide;
  final Future<void> Function(int requestId, {required bool approve}) onDecide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scopeLabel = item['scope_label']?.toString() ?? 'ویرایش';
    final changes = item['proposed_changes'];
    final changeCount = changes is Map ? changes.length : 0;
    final idRaw = item['id'];
    final id = idRaw is int
        ? idRaw
        : idRaw is num
            ? idRaw.toInt()
            : int.tryParse('$idRaw');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scopeLabel,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  changeCount > 0
                      ? '$changeCount فیلد برای تغییر'
                      : 'در انتظار تایید واسط',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (canDecide && id != null) ...[
            TextButton(
              onPressed: () => onDecide(id, approve: false),
              child: Text(
                'رد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.error,
                ),
              ),
            ),
            const SizedBox(width: 4),
            FilledButton(
              onPressed: () => onDecide(id, approve: true),
              style: FilledButton.styleFrom(
                backgroundColor: p.primary500,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              child: const Text(
                'تایید',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ] else
            Text(
              'در انتظار تایید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.warning,
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// 2) کارت هدر پرونده (Hero Card)
// ============================================================

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.data,
    required this.onRefresh,
    this.onSuggest,
    this.onPairAnalysis,
    this.onRedlineDiagnosis,
    this.onIntroReport,
  });
  final _CaseData data;
  final VoidCallback onRefresh;
  final VoidCallback? onSuggest;
  final VoidCallback? onPairAnalysis;
  final VoidCallback? onRedlineDiagnosis;
  final VoidCallback? onIntroReport;

  @override
  Widget build(BuildContext context) {
    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(28, 28, 32, 28),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 640;
          final avatar = _HeroAvatar(data: data);
          final details = _HeroDetails(data: data);
          if (!horizontal) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: avatar),
                const SizedBox(height: 24),
                details,
                const SizedBox(height: 24),
                _HeroButtons(
                    data: data,
                    onRefresh: onRefresh,
                    onSuggest: onSuggest,
                    onPairAnalysis: onPairAnalysis,
                    onRedlineDiagnosis: onRedlineDiagnosis,
                    onIntroReport: onIntroReport),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: 176, child: Center(child: avatar)),
                  const SizedBox(width: 32),
                  Expanded(child: details),
                ],
              ),
              const SizedBox(height: 24),
              _HeroButtons(
                  data: data,
                  onRefresh: onRefresh,
                  onSuggest: onSuggest,
                  onPairAnalysis: onPairAnalysis,
                  onRedlineDiagnosis: onRedlineDiagnosis,
                  onIntroReport: onIntroReport),
            ],
          );
        },
      ),
    );
  }
}

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final initial = data.fullName.isEmpty
        ? '؟'
        : data.fullName.trim().characters.first;
    final photoUrl = _casePhotoUrl(data);
    return CaseDetailHeroAvatar(
      initial: initial,
      size: 150,
      image: photoUrl == null
          ? null
          : CachedNetImage(
              photoUrl,
              fit: BoxFit.cover,
              width: 150,
              height: 150,
            ),
    );
  }
}

class _HeroDetails extends StatelessWidget {
  const _HeroDetails({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wrapHorizontal = constraints.maxWidth >= 600;
        final infoRow = _buildInfoRow(context);
        final badge = _StatusBadge(data: data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          data.fullName,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: p.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(IconsaxPlusLinear.verify, size: 22, color: p.primary500),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                badge,
              ],
            ),
            const SizedBox(height: 6),
            Text(
              data.caseNumber.isNotEmpty
                  ? 'کد پرونده: ${data.caseNumber}'
                  : (data.customerCode.isNotEmpty
                      ? 'کد پرونده: ${data.customerCode}'
                      : 'کد پرونده: ---'),
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.onSurfaceVariant,
              ),
            ),
            ..._buildInfoSection(wrapHorizontal, infoRow),
          ],
        );
      },
    );
  }

  List<_InfoItem> get _items {
    // باگ ۳۲ — بعد ازدواج لیبل پروفایل «مجرد» گمراه‌کننده است.
    final marital = data.currentStep == 'MARRIED'
        ? 'متأهل (ازدواج موفق)'
        : data.profileValue('marital_status');
    return [
      _InfoItem(
        IconsaxPlusLinear.calendar_1,
        data.age != null ? '${_faNum(data.age!)} ساله' : 'سن نامشخص',
      ),
      _InfoItem(
        IconsaxPlusLinear.heart,
        'وضعیت تأهل: ${marital == '—' ? 'نامشخص' : marital}',
      ),
      _InfoItem(IconsaxPlusLinear.profile, data.genderLabel),
      _InfoItem(
        IconsaxPlusLinear.location,
        data.customerCity == '—' ? 'شهر نامشخص' : data.customerCity,
      ),
      _InfoItem(
        IconsaxPlusLinear.calendar_edit,
        'شماره تماس: ${data.customerPhone.isEmpty ? '---' : data.customerPhone}',
      ),
    ];
  }

  Widget _buildInfoRow(BuildContext context) {
    final p = context.palette;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final item in _items)
          CaseDetailInfoChip(
            icon: item.icon,
            label: item.label,
            color: p.primary500,
          ),
      ],
    );
  }

  List<Widget> _buildInfoSection(
    bool horizontal,
    Widget infoRow,
  ) {
    return [
      const SizedBox(height: 24),
      infoRow,
    ];
  }
}

class _SmartSearchLock extends InheritedWidget {
  const _SmartSearchLock({
    required this.locked,
    required this.message,
    this.code,
    required super.child,
  });

  final bool locked;
  final String? message;
  final String? code;

  static _SmartSearchLock? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SmartSearchLock>();

  String get chipSuffix {
    switch (code) {
      case 'SUBSCRIPTION_COOLDOWN':
        return 'فاصله مصرف';
      case 'SUBSCRIPTION_QUOTA_EXCEEDED':
        return 'سهمیه تمام';
      case 'INTRODUCTION_IN_PROGRESS':
        return 'معرفی فعال';
      case 'CASE_BLOCKED':
        return 'مسدود';
      case 'WORKFLOW_PENDING':
        return 'در انتظار گردش‌کار';
      case 'FEATURE_NOT_AVAILABLE':
        return 'خارج از پلن';
      case 'SUBSCRIPTION_REQUIRED':
        return 'بدون اشتراک';
      default:
        return locked ? 'قفل' : '';
    }
  }

  @override
  bool updateShouldNotify(_SmartSearchLock oldWidget) =>
      locked != oldWidget.locked ||
      message != oldWidget.message ||
      code != oldWidget.code;
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.data});
  final _CaseData data;

  Color _color(BuildContext context) {
    final p = context.palette;
    if (data.isClosed) return p.error;
    switch (data.currentStep) {
      case 'MEDIATOR_PENDING':
      case 'COUNSELOR_PENDING':
      case 'CLINICAL_PENDING':
      case 'PSYCHIATRIC_PENDING':
        return p.warning;
      case 'MARRIED':
        return p.success;
      default:
        return p.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = _SmartSearchLock.maybeOf(context);
    final locked =
        lock?.locked == true && data.currentStep == 'SMART_SEARCH';
    final base = data.currentStepLabel.isNotEmpty
        ? data.currentStepLabel
        : data.statusDisplay;
    final suffix = lock?.chipSuffix ?? '';
    return CaseDetailStatusBadge(
      wide: true,
      color: locked ? context.palette.warning : _color(context),
      label: locked && suffix.isNotEmpty ? '$base · $suffix' : base,
    );
  }
}

class _HeroButtons extends StatelessWidget {
  const _HeroButtons({
    required this.data,
    required this.onRefresh,
    this.onSuggest,
    this.onPairAnalysis,
    this.onRedlineDiagnosis,
    this.onIntroReport,
  });
  final _CaseData data;
  final VoidCallback onRefresh;
  final VoidCallback? onSuggest;
  final VoidCallback? onPairAnalysis;
  final VoidCallback? onRedlineDiagnosis;
  final VoidCallback? onIntroReport;

  bool get _isSecretaryStage =>
      data.currentStep == MatchmakingConstants.stepDashboard ||
      data.currentStep == MatchmakingConstants.stepFormCompleted ||
      data.currentStep == MatchmakingConstants.stepAiReviewed ||
      data.currentStep == MatchmakingConstants.stepSecretaryPending;

  bool _secretaryOnly(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final codes = auth.roles.map((r) => r.code.toLowerCase()).toSet();
    if (!codes.contains('secretary')) return false;
    if (auth.user?.isSuperuser == true) return false;
    const experts = {'manager', 'counselor', 'mediator', 'clinical'};
    return codes.intersection(experts).isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // باگ ۱۴ — منشی دکمه‌هایی را می‌بیند که API رد می‌کند.
    final hideExpertCtas = _secretaryOnly(context);
    final lock = _SmartSearchLock.maybeOf(context);
    // M84 — بعد ازدواج/بستن/لغو پیشنهاد گزینه باید قفل باشد، نه فقط اشتراک.
    const terminalSteps = {
      'MARRIED',
      'CLOSED',
      'CANCELLED',
      'REJECTED_BY_CLINICAL',
      'REJECTED_BY_PSYCHIATRIST',
    };
    const introBusy = {
      'request_sent',
      'request_received',
      'meeting',
      'matched',
    };
    final terminalLocked = terminalSteps.contains(data.currentStep);
    final introLocked = introBusy.contains(
      _str(data.raw['acquaintance_status']),
    );
    final suggestLocked =
        lock?.locked == true || terminalLocked || introLocked;
    final lockMessage = terminalLocked
        ? 'در وضعیت فعلی پرونده امکان پیشنهاد گزینه وجود ندارد.'
        : introLocked
            ? 'معرفی در جریان است؛ ابتدا همان مسیر را ادامه دهید.'
            : (lock?.message ?? 'این قابلیت در اشتراک فعال شما نیست.');
    // مشتری پروندهٔ خودش را می‌بیند: دکمهٔ نقش (عملیات کارکنان) و تحلیل دو
    // نفره برای او نمایش داده نمی‌شوند.
    final roleButton = data.isOwnCase ? null : _roleActionButton(context);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        ?roleButton,
        if (!hideExpertCtas)
          _solidButton(
            context,
            166,
            suggestLocked ? 'پیشنهاد گزینه (قفل)' : 'پیشنهاد گزینه',
            suggestLocked ? p.onSurfaceVariant : p.appsColor,
            suggestLocked ? Icons.lock_rounded : IconsaxPlusLinear.magic_star,
            suggestLocked ? p.surface : p.onAppsColor,
            onTap: suggestLocked
                ? () => ToastService().showErrorGlobal(lockMessage)
                : onSuggest,
          ),
        if (!data.isOwnCase && !hideExpertCtas)
          _solidButton(
            context,
            156,
            'تحلیل دو نفره',
            p.pairActionColor,
            Icons.compare_arrows_rounded,
            p.onPairActionColor,
            onTap: onPairAnalysis,
          ),
        if (!hideExpertCtas)
          _solidButton(
            context,
            156,
            'تشخیص سخت‌گیری',
            p.redlineColor,
            Icons.tune_rounded,
            p.onRedlineColor,
            onTap: onRedlineDiagnosis,
          ),
        _solidButton(
          context,
          166,
          'گزارش معرفی‌ها',
          p.primary500,
          IconsaxPlusLinear.send_2,
          Colors.white,
          onTap: onIntroReport,
        ),
      ],
    );
  }

  Widget _secretaryButton(BuildContext context) {
    final p = context.palette;
    return CaseDetailActionButton(
      width: 190,
      label: 'تنظیم جلسه اول (منشی)',
      icon: IconsaxPlusLinear.calendar_edit,
      color: p.primary500,
      textColor: p.onPrimary,
      onTap: () {
        final runtime = Provider.of<CaseProvider>(context, listen: false)
            .caseWorkflow;
        showSecretarySetupDialog(
          context,
          caseId: data.raw['id'] is int
              ? data.raw['id'] as int
              : (data.raw['id'] is num ? (data.raw['id'] as num).toInt() : 0),
          caseNumber: data.caseNumber,
          caseCenterId: data.caseCenterId,
          caseRegionId: data.caseRegionId,
          mediatorRoleId: runtime?.stepByCode(CaseFeature.mediator)?.roleId,
          counselorRoleId: runtime?.stepByCode(CaseFeature.counselor)?.roleId,
          onSuccess: onRefresh,
        );
      },
    );
  }

  Widget _solidButton(
    BuildContext context,
    double width,
    String label,
    Color color,
    IconData icon,
    Color textColor, {
    VoidCallback? onTap,
  }) {
    return CaseDetailActionButton(
      width: width,
      label: label,
      icon: icon,
      color: color,
      textColor: textColor,
      onTap: onTap,
    );
  }

  /// دکمهٔ نقش‌محور: بر اساس گردش‌کار **همین پرونده** ساخته می‌شود.
  /// مدیر/سوپریوزر → اکشن مربوط به مرحلهٔ فعلی پرونده؛
  /// پرسنل → فقط هاب مرحله‌ای که Roleشان روی همان مرحلهٔ Workflow نشسته
  /// (`is_actor` را سرور حساب می‌کند) و مسئولِ همین پرونده هستند.
  /// ویژگیِ نبود در گردش‌کار هرگز دکمه‌ای نمی‌سازد.
  Widget? _roleActionButton(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user == null) return null;

    final roleCodes = auth.roles.map((r) => r.code).toSet();
    final isManager = user.isSuperuser || roleCodes.contains('manager');
    final runtime = context.watch<CaseProvider>().caseWorkflow;
    final workflowDriven = runtime != null && runtime.steps.isNotEmpty;

    final assignedMediatorId = _idOf(data.raw['assigned_mediator']);
    final assignedCounselorId = _idOf(data.raw['assigned_counselor']);
    final assignedClinicalId = _idOf(data.raw['assigned_clinical']);

    // منشی در مرحلهٔ اولیه به‌جای هاب نقش، جلسهٔ اول را ست می‌کند.
    final secretaryStep = runtime?.stepByCode(CaseFeature.secretary);
    final isSecretary = _isSecretaryStage &&
        (workflowDriven
            ? secretaryStep != null &&
                secretaryStep.enabled &&
                !secretaryStep.isSkipped &&
                secretaryStep.isActor
            : (isManager || roleCodes.contains('secretary')));
    if (isSecretary) {
      return _secretaryButton(context);
    }

    final CaseRole? role;
    if (workflowDriven) {
      if (isManager) {
        role = _roleFromWorkflow(runtime, data.currentStep);
      } else {
        final med = runtime.stepByCode(CaseFeature.mediator);
        final cou = runtime.stepByCode(CaseFeature.counselor);
        if (med != null &&
            med.enabled &&
            !med.isSkipped &&
            med.isActor &&
            assignedMediatorId == user.id) {
          role = CaseRole.mediator;
        } else if (cou != null &&
            cou.enabled &&
            !cou.isSkipped &&
            cou.isActor &&
            assignedCounselorId == user.id) {
          role = CaseRole.counselor;
        } else if (cou != null &&
            cou.enabled &&
            !cou.isSkipped &&
            cou.isClinicalActor &&
            cou.boolSetting('allow_clinical', or: true) &&
            assignedClinicalId == user.id) {
          role = CaseRole.clinical;
        } else {
          role = null;
        }
      }
    } else if (roleCodes.contains('mediator') &&
        assignedMediatorId == user.id) {
      role = CaseRole.mediator;
    } else if (roleCodes.contains('counselor') &&
        assignedCounselorId == user.id) {
      role = CaseRole.counselor;
    } else if (roleCodes.contains('clinical') &&
        assignedClinicalId == user.id) {
      role = CaseRole.clinical;
    } else {
      role = null;
    }

    if (role == null) return null;

    final p = context.palette;
    final roleTitle = _roleTitleFor(role, runtime);
    final (label, icon) = switch (role) {
      CaseRole.mediator => ('عملیات $roleTitle', IconsaxPlusLinear.people),
      CaseRole.counselor =>
        ('عملیات $roleTitle', IconsaxPlusLinear.message_question),
      CaseRole.clinical => ('عملیات $roleTitle', IconsaxPlusLinear.health),
    };

    return _solidButton(
      context,
      176,
      label,
      p.primary500,
      icon,
      Colors.white,
      onTap: () => _openRoleHub(context, role!),
    );
  }

  void _openRoleHub(BuildContext context, CaseRole role) {
    final runtime = context.read<CaseProvider>().caseWorkflow;
    showRoleActionHubDialog(
      context,
      caseId: data.caseId ?? 0,
      role: role,
      roleTitle: _roleTitleFor(role, runtime),
    );
  }

  /// نقش هاب برای مرحلهٔ فعلی، بر اساس گردش‌کار همین پرونده.
  /// اگر پاسخ گردش‌کار هنوز نیست، نگاشت ثابتِ قدیمی نگه‌دارندهٔ رفتار است.
  CaseRole? _roleFromWorkflow(CaseWorkflowRuntime? runtime, String step) {
    final code = runtime?.currentStep?.code;
    if (code != null) {
      if (code == CaseFeature.mediator) return CaseRole.mediator;
      if (code == CaseFeature.counselor) {
        // بالینی و روان‌پزشک زیرمجموعهٔ مشاورند؛ تمایز از وضعیت داخلی.
        final isClinical = step == MatchmakingConstants.stepClinicalPending ||
            step == MatchmakingConstants.stepClinicalDone;
        return isClinical ? CaseRole.clinical : CaseRole.counselor;
      }
      return null;
    }
    return _roleForStep(step);
  }

  /// عنوان نقشِ این ویژگی از گردش‌کار پرونده؛ نبودش = پیش‌فرض سامانه.
  String _roleTitleFor(CaseRole role, CaseWorkflowRuntime? runtime) {
    final code = switch (role) {
      CaseRole.mediator => CaseFeature.mediator,
      CaseRole.counselor => CaseFeature.counselor,
      CaseRole.clinical => CaseFeature.counselor,
    };
    final title = runtime?.stepByCode(code)?.roleTitle ?? '';
    if (title.isNotEmpty) return title;
    return switch (role) {
      CaseRole.mediator => 'واسط',
      CaseRole.counselor => 'مشاور',
      CaseRole.clinical => 'بالینی',
    };
  }

  /// نگاشت ثابت مرحله → نقش؛ تنها در صورت نبودِ پاسخ گردش‌کار استفاده می‌شود.
  CaseRole? _roleForStep(String step) {
    if (step == MatchmakingConstants.stepMediatorPending ||
        step == MatchmakingConstants.stepMediatorDone) {
      return CaseRole.mediator;
    }
    if (step == MatchmakingConstants.stepCounselorPending ||
        step == MatchmakingConstants.stepCounselorDone) {
      return CaseRole.counselor;
    }
    if (step == MatchmakingConstants.stepClinicalPending ||
        step == MatchmakingConstants.stepClinicalDone) {
      return CaseRole.clinical;
    }
    return null;
  }

  int? _idOf(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is Map) {
      final id = v['id'];
      if (id is int) return id;
      if (id is num) return id.toInt();
    }
    return null;
  }
}

// ============================================================
// 3) ??? ???????? ?????? (Smart Summary Panel)
// ============================================================

class _SmartSummaryPanel extends StatelessWidget {
  const _SmartSummaryPanel({
    required this.data,
    this.aiSummary,
    this.loading = false,
    this.includeHeader = true,
  });
  final _CaseData data;
  final _AiSummary? aiSummary;
  final bool loading;
  /// وقتی داخل CaseDetailInsightRail است هدر تکراری نشان داده نشود
  final bool includeHeader;

  @override
  Widget build(BuildContext context) {
    final summary = aiSummary;
    final children = <Widget>[];
    if (includeHeader) {
      children.add(const _SummaryHeader());
    }
    if (loading) {
      if (includeHeader) children.add(const SizedBox(height: 12));
      children.add(const _SummaryLoading());
    } else {
      final sections = <Widget>[];
      final analysis = _AnalysisBox(summary: summary, loading: false);
      if (analysis.hasContent) sections.add(analysis);
      final strengths = _StrengthsBox(summary: summary, loading: false);
      if (strengths.hasContent) sections.add(strengths);
      final sensitivities = _SensitivitiesBox(summary: summary, loading: false);
      if (sensitivities.hasContent) sections.add(sensitivities);
      final review = _ReviewCard(summary: summary, loading: false);
      if (review.hasContent) sections.add(review);
      final counselor = _CounselorCard(counselorAnalysis: summary?.counselorAnalysis ?? '');
      if (counselor.hasContent) sections.add(counselor);
      if (sections.isEmpty) {
        children.add(const _SummaryErrorBox());
      }
      for (var i = 0; i < sections.length; i++) {
        if (children.isNotEmpty || i > 0) {
          children.add(const SizedBox(height: 16));
        }
        children.add(sections[i]);
      }
    }
    if (includeHeader) {
      children.add(const SizedBox(height: 8));
      return CaseDetailPanel(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CaseDetailSectionHeader(
      icon: IconsaxPlusLinear.magic_star,
      title: 'جمع‌بندی هوشمند پرونده',
      color: p.primary500,
    );
  }
}

/// حالت بارگذاری برای باکس‌های جمع‌بندی هوشمند
class _SummaryLoading extends StatelessWidget {
  const _SummaryLoading();

  @override
  Widget build(BuildContext context) {
    return const CaseDetailSummaryLoading();
  }
}

/// ???? ??? - ???? ????? ??? ????? ????/?????? ?????????
class _SummaryErrorBox extends StatelessWidget {
  const _SummaryErrorBox();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: p.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(IconsaxPlusLinear.warning_2, size: 22, color: p.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'خطا در برقراری ارتباط با موتور هوشمند',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ???? ????? ????????? ???? ????? ??? ?????
class _AiMarkdown extends StatelessWidget {
  const _AiMarkdown({required this.text, required this.accent});
  final String text;
  final Color accent;

static const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';
  static String _faNum(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (final c in s.split('')) {
      final i = int.tryParse(c);
      b.write(i != null ? _faDigits[i] : c);
    }
    return b.toString();
  }

  List<TextSpan> _spans(String input, TextStyle base, TextStyle strong) {
    final spans = <TextSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*');
    var last = 0;
    for (final m in re.allMatches(input)) {
      if (m.start > last) {
        spans.add(TextSpan(text: input.substring(last, m.start)));
      }
      spans.add(TextSpan(text: m.group(1), style: strong));
      last = m.end;
    }
    if (last < input.length) {
      spans.add(TextSpan(text: input.substring(last)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final base = TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 13,
      height: 1.9,
      color: p.onSurfaceVariant,
    );
    final strong = base.copyWith(fontWeight: FontWeight.w800, color: accent);
    final lines = text.trim().split('\n');
    final children = <Widget>[];
    var orderedIndex = 0;

    for (final raw in lines) {
      final line = raw.trimRight();

      // --- ?? ???????? ---
      if (RegExp(r'^-{3,}$').hasMatch(line.trim()) ||
          RegExp(r'^\*{3,}$').hasMatch(line.trim())) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Container(height: 1, color: accent.withValues(alpha: 0.25)),
        ));
        continue;
      }

      // --- ???? ---
      final heading = RegExp(r'^#{1,4}\s+(.*)$').firstMatch(line);
      if (heading != null) {
        final hText = heading.group(1)?.trim() ?? '';
        children.add(
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accent.withValues(alpha: 0.18),
                  accent.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border(
                right: BorderSide(color: accent, width: 4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: _spans(
                        hText,
                        base.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: p.onSurface,
                        ),
                        strong,
                      ),
                    ),
                    style: base,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // --- ??????? ---
      if (line.startsWith('>')) {
        final quoteText = line.replaceFirst(RegExp(r'^>\s?'), '').trim();
        if (quoteText.isNotEmpty) {
          children.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  right: BorderSide(color: accent.withValues(alpha: 0.6), width: 3),
                ),
              ),
              child: Text.rich(
                TextSpan(
                  children: _spans(
                    quoteText,
                    base.copyWith(fontStyle: FontStyle.italic),
                    strong.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
                style: base,
              ),
            ),
          );
        }
        continue;
      }

      // --- ???? ???? ---
      final numbered = RegExp(r'^\d+[\.\)]\s+(.*)$').firstMatch(line);
      if (numbered != null) {
        orderedIndex += 1;
        final itemText = numbered.group(1)?.trim() ?? '';
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _faNum(orderedIndex),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: _spans(itemText, base, strong)),
                      style: base,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // --- ???? ??????? ---
      if (line.startsWith('- ') || line.startsWith('* ')) {
        final itemText = line.replaceFirst(RegExp(r'^[-*]\s'), '');
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: _spans(itemText, base, strong)),
                      style: base,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      if (line.trim().isEmpty) {
        children.add(const SizedBox(height: 4));
        continue;
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text.rich(
            TextSpan(children: _spans(line, base, strong)),
            style: base,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

/// ????? ????? ????? (?? ???? ????? ??? ??????)
class _AnalysisBox extends StatelessWidget {
  const _AnalysisBox({this.summary, this.loading = false});
  final _AiSummary? summary;
  final bool loading;

  /// ??? ??? ??? ?????? ????? ????? (??? ????? ??? ??????)
  bool get hasContent => (summary?.analysis.isNotEmpty ?? false) || loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = summary?.analysis ?? '';
    return CaseDetailInsightBox(
      accent: p.primary500,
      title: 'تحلیل هوشمند',
      icon: IconsaxPlusLinear.magic_star,
      child: loading
          ? const _SummaryLoading()
          : _AiMarkdown(text: text, accent: p.primary500),
    );
  }
}

class _BulletItem extends StatelessWidget {
  const _BulletItem({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                height: 1.8,
                color: p.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StrengthsBox extends StatelessWidget {
  const _StrengthsBox({this.summary, this.loading = false});
  final _AiSummary? summary;
  final bool loading;

  /// ??? ??? ??? ?????? ????? ????? (??? ????? ??? ??????)
  bool get hasContent => (summary?.strengths.isNotEmpty ?? false) || loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = summary?.strengths ?? const <String>[];
    return CaseDetailInsightBox(
      accent: p.success,
      title: 'ظرفیت‌های همسری',
      icon: IconsaxPlusLinear.tick_circle,
      child: loading
          ? const _SummaryLoading()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in items) _BulletItem(text: s, color: p.success),
              ],
            ),
    );
  }
}

class _SensitivitiesBox extends StatelessWidget {
  const _SensitivitiesBox({this.summary, this.loading = false});
  final _AiSummary? summary;
  final bool loading;

  /// ??? ??? ??? ?????? ????? ????? (??? ????? ??? ??????)
  bool get hasContent => (summary?.sensitivities.isNotEmpty ?? false) || loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = summary?.sensitivities ?? const <String>[];
    return CaseDetailInsightBox(
      accent: p.error,
      title: 'حساسیت‌ها',
      icon: IconsaxPlusLinear.warning_2,
      child: loading
          ? const _SummaryLoading()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in items) _BulletItem(text: s, color: p.error),
              ],
            ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({this.summary, this.loading = false});
  final _AiSummary? summary;
  final bool loading;

  /// ??? ??? ??? ?????? ????? ????? (??? ????? ??? ??????)
  bool get hasContent => (summary?.review.isNotEmpty ?? false) || loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = summary?.review ?? const <String>[];
    return CaseDetailInsightBox(
      accent: p.info,
      title: 'موارد نیازمند بررسی',
      icon: IconsaxPlusLinear.search_normal_1,
      child: loading
          ? const _SummaryLoading()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in items) _BulletItem(text: s, color: p.info),
              ],
            ),
    );
  }
}

class _CounselorCard extends StatelessWidget {
  const _CounselorCard({this.counselorAnalysis = ''});
  final String counselorAnalysis;

  /// ??? ??? ??? ?????? ????? ????? (????? ??? ?????)
  bool get hasContent => counselorAnalysis.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = counselorAnalysis.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return CaseDetailInsightBox(
      accent: p.feat,
      title: 'تحلیل فرم مشاور',
      icon: IconsaxPlusLinear.note_1,
      child: _AiMarkdown(text: text, accent: p.feat),
    );
  }
}

// ============================================================
// 4) ???? ???? - ? ???? (? ?????? ??? + ? ?????? ???? ?????? ?? ???? ?????????)
// ============================================================

class _RightColumn extends StatelessWidget {
  const _RightColumn({required this.data, required this.topPriorities});
  final _CaseData data;
  final List<PriorityGroup> topPriorities;

  @override
  Widget build(BuildContext context) {
    final cards = <_CategoryCard>[];
    final colors = [
      _ColorType.red,
      _ColorType.orange,
      _ColorType.purple,
      _ColorType.cyan,
      _ColorType.blue,
      _ColorType.green,
    ];
    final priorities = topPriorities;
    final ownerName = data.fullName == 'بدون نام' ? 'متقاضی' : data.fullName;
    final city = data.profileValue('city');
    // ????? ??????? ?????? ? ?????? ?? ??????? ?????? (priority_sentences)
    final builtRows =
        <({String priority, String answer, String value, String imp, String applicant, String? pkey})>[];
    for (var i = 0; i < priorities.length && i < 3; i++) {
      final g = priorities[i];
      final value = data.groupValue(g);
      final imp = data.groupImportance(g);
      final pkey = _specPkeyOf(g.field);
      final applicant = pkey == null ? '-' : data.profileValue(pkey);
      final built = _buildPriorityText(
        key: _dictKeyForField(g.field),
        ownerName: ownerName,
        targetName: 'خودش',
        ownerVal: value,
        targetVal: applicant,
        importance: _trimmed(data.extra[data.importanceFieldOf(g.field)]),
        ownerCity: city,
        targetCity: city,
      );
      builtRows.add((
        priority: built.priority,
        answer: built.answer,
        value: value,
        imp: imp,
        applicant: applicant,
        pkey: pkey,
      ));
    }
    // ? ???? ???: ?????????? ??? (?? ????? ??? ????????? ????????)
    for (var i = 0; i < builtRows.length; i++) {
      final b = builtRows[i];
      var desc = b.priority;
      if (desc.isEmpty) {
        desc = data._comparePrioritySentence(priorities[i].title, b.value, b.imp);
      }
      cards.add(
        _CategoryCard(priorities[i].title, desc, priorities[i].icon, colors[i]),
      );
    }
    // ۳ کارت دوم: مشخصات فردی همان اولویت‌ها — رنگ هماهنگ با کارت اولویت متناظر
    for (var i = 0; i < builtRows.length; i++) {
      final b = builtRows[i];
      final title = b.pkey == null ? 'مشخصات مرتبط' : 'مشخصات ${priorities[i].title}';
      var desc = b.answer;
      if (desc.isEmpty && b.applicant != '-') {
        desc = data._compareSpecSentence(priorities[i].title, b.applicant);
      }
      if (desc.isEmpty) desc = 'مشخصات فردی مرتبط با این اولویت ثبت نشده است';
      cards.add(
        _CategoryCard(
          title,
          desc,
          b.pkey == null ? IconsaxPlusLinear.profile : _profileIcon(b.pkey!),
          colors[i],
        ),
      );
    }
    // ??? ???? ?? ? ???? ??? ?? ???????? ??????? ?? ??
    final idx = cards.length;
    for (var i = idx; i < 6; i++) {
      cards.add(
        _CategoryCard(
          _placeholderTitles[i],
          _placeholderDescriptions[i],
          _placeholderIcons[i],
          colors[i],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 960
            ? 6
            : constraints.maxWidth >= 640
                ? 3
                : 2;
        final children = <Widget>[
          for (final card in cards.sublist(0, math.min(6, cards.length)))
            _CategoryCardView(card: card),
        ];
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          final slice = children.sublist(
            i,
            i + cols > children.length ? children.length : i + cols,
          );
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < slice.length; j++) ...[
                      if (j > 0) const SizedBox(width: 16),
                      Expanded(child: slice[j]),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}

const List<String> _placeholderTitles = [
  'اولویت‌های عاطفی',
  'نیازها و انتظارات عاطفی از رابطه',
  'معیارهای اصلی',
  'هماهنگی اعتقادی',
  'سبک زندگی',
  'مسیر معرفی',
];

const List<String> _placeholderDescriptions = [
  'با تکمیل فرم اولویت‌ها اطلاعات دقیق‌تر می‌شود',
  'پس از بررسی اولویت‌ها این بخش تکمیل می‌شود',
  'مهم‌ترین شاخص‌های انتخاب همسر ثبت خواهد شد',
  'با مشخص شدن اولویت‌های دینی قابل نمایش است',
  'پس از تکمیل اولویت‌ها نمایش داده می‌شود',
  'در مراحل بعدی مشخص می‌شود',
];

const List<IconData> _placeholderIcons = [
  IconsaxPlusLinear.heart,
  IconsaxPlusLinear.user_octagon,
  IconsaxPlusLinear.diamonds,
  IconsaxPlusLinear.moon,
  IconsaxPlusLinear.home,
  IconsaxPlusLinear.arrow_3,
];

class _CategoryCardView extends StatelessWidget {
  const _CategoryCardView({required this.card});
  final _CategoryCard card;

  Color _getColor(BuildContext context) {
    final p = context.palette;
    return switch (card.colorType) {
      _ColorType.cyan => p.cyan,
      _ColorType.blue => p.blue,
      _ColorType.purple => p.purple,
      _ColorType.orange => p.orange,
      _ColorType.red => p.red,
      _ColorType.green => p.green,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor(context);
    return CaseDetailMetricCard(
      title: card.title,
      description: card.description,
      icon: card.icon,
      color: color,
    );
  }
}

// ============================================================
// 5) ??? ????? (Tabs Section)
// ============================================================

enum _TabType {
  overview('نمای کلی', 'خلاصه وضعیت پرونده', IconsaxPlusLinear.category),
  personal('مشخصات فردی', 'اطلاعات فردی متقاضی', IconsaxPlusLinear.profile),
  priorities('اولویت‌ها', 'اولویت‌های انتخاب همسر', IconsaxPlusLinear.heart),
  comparison(
    'مقایسه اولویت‌ها و مشخصات',
    'مشخصات در برابر اولویت‌ها',
    IconsaxPlusLinear.arrow_swap_horizontal,
  ),
  smartChat('نتیجه مشاوره هوشمند', 'نتیجه گفتگوی هوشمند', IconsaxPlusLinear.message_programming),
  sessions('جلسات', 'جلسات واسط و مشاور', IconsaxPlusLinear.calendar_1),
  mediator('نظر واسط', 'فرم ارزیابی واسط', IconsaxPlusLinear.people),
  counselor('نظر مشاور', 'فرم ارزیابی مشاور', IconsaxPlusLinear.message_question),
  psychiatrist('نظر روان‌پزشک', 'ارجاعات روان‌پزشکی', IconsaxPlusLinear.health),
  clinical('نظر مشاور بالینی', 'تصمیم بالینی', IconsaxPlusLinear.hospital),
  courseExam('دوره و آزمون', 'دوره‌ها و آزمون‌های تخصیصی', IconsaxPlusLinear.teacher),
  searchHistory('سابقه جستجو', 'جستجوهای هوشمند انجام‌شده', IconsaxPlusLinear.search_normal_1);

  const _TabType(this.title, this.subtitle, this.icon);
  final String title;
  final String subtitle;
  final IconData icon;
}

class _TabsSection extends StatefulWidget {
  const _TabsSection({
    required this.data,
    this.caseId,
    this.isOwnCase = false,
    this.fullRefreshKey = 0,
    this.initialTab = _TabType.overview,
  });
  final _CaseData data;
  final int? caseId;
  final bool isOwnCase;
  final int fullRefreshKey;
  final _TabType initialTab;

  @override
  State<_TabsSection> createState() => _TabsSectionState();
}

class _TabsSectionState extends State<_TabsSection> {
  bool _initialized = false;
  _CaseData? _localData;

  /// تب فعال بر اساس نوع (نه ایندکس) نگهداری می‌شود تا بعد از ویرایش و
  /// ???????? ??????? - ???? ???? ????? ????? ?????? - ????? ?? ?? ?????
  /// پرت نشود.
  _TabType? _activeTab;
  final ScrollController _tabScrollController = ScrollController();
  bool _tabsOverflow = false;
  final Set<_TabType> _hiddenTabs = {
    _TabType.searchHistory,
  };

  _CaseData get _data => _localData ?? widget.data;

  @override
  void initState() {
    super.initState();
    _tabScrollController.addListener(_updateOverflow);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadEmptyTabs();
      _updateOverflow();
    });
  }

  @override
  void dispose() {
    _tabScrollController
      ..removeListener(_updateOverflow)
      ..dispose();
    super.dispose();
  }

  /// ??? ???? ????? ?? ????? ????? ?????? ???????? ?????? ????? ???? ???????.
  void _updateOverflow() {
    if (!_tabScrollController.hasClients) return;
    final hasOverflow =
        _tabScrollController.position.maxScrollExtent > 0;
    if (hasOverflow != _tabsOverflow && mounted) {
      setState(() => _tabsOverflow = hasOverflow);
    }
  }

  void _scrollTabs(double delta) {
    final target = _tabScrollController.offset + delta;
    _tabScrollController.animateTo(
      target.clamp(
        0.0,
        _tabScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /// ????? ?????? ???? ???? ?????? ????????? ?? ?? ???? ????? ???? ????.
  Future<void> _preloadEmptyTabs() async {
    final caseId = widget.caseId ?? _data.caseId;
    final service = AcquaintanceService();

    // پروندهٔ خودِ متقاضی: پایان‌نقطهٔ کارشناسی با توکن مشتری باز نمی‌شود؛
    // نسخهٔ محدود (my-case) صدا زده می‌شود.
    final history = widget.isOwnCase
        ? await service.mySearchHistory()
        : caseId == null
            ? null
            : await service.caseSearchHistory(caseId: caseId);
    if (mounted) {
      var hasData = false;
      if (history != null && history['success'] == true) {
        final raw = history['data'];
        final items = <dynamic>[];
        if (raw is List) {
          items.addAll(raw);
        } else if (raw is Map) {
          if (raw['history'] is List) items.addAll(raw['history'] as List);
          if (raw['cancelled'] is List) items.addAll(raw['cancelled'] as List);
        }
        hasData = items.isNotEmpty;
      }
      _setTabHidden(_TabType.searchHistory, !hasData);
    }
  }

  void _setTabHidden(_TabType tab, bool hidden) {
    final changed = hidden ? _hiddenTabs.add(tab) : _hiddenTabs.remove(tab);
    if (changed && mounted) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateOverflow());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _activeTab = widget.initialTab;
    }
  }

  @override
  void didUpdateWidget(_TabsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fullRefreshKey != oldWidget.fullRefreshKey) {
      _localData = null;
      _hiddenTabs.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => _preloadEmptyTabs());
    }
  }

  Future<void> _handleEditSaved() async {
    try {
      final _CaseData newData;
      if (widget.isOwnCase) {
        final resp = await ApiClient().dio.get('/matchmaking/my-case/detail/');
        if (resp.data is Map<String, dynamic>) {
          newData = _CaseData(Map<String, dynamic>.from(resp.data), isOwnCase: true);
        } else { return; }
      } else {
        final center = Provider.of<CenterProvider>(context, listen: false);
        final resp = await ApiClient().dio.get(
          '/matchmaking/cases/${widget.caseId}/',
          queryParameters: {
            'center_id': center.centerId,
            'region_id': center.regionId,
          },
        );
        if (resp.data is Map<String, dynamic>) {
          newData = _CaseData(Map<String, dynamic>.from(resp.data));
        } else { return; }
      }
      if (mounted) setState(() => _localData = newData);
    } catch (_) {
if (mounted) ToastService().showErrorGlobal('خطا در بازخوانی اطلاعات');
    }
  }

  List<_TabType> get _visibleTabs {
    final d = _data;

    // منشی فقط «نمای کلی» و «جلسات» را می‌بیند
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    if (roleCodes.contains('secretary')) {
      final list = <_TabType>[_TabType.overview];
      if (d.mediatorSession != null || d.counselorSession != null) {
        list.add(_TabType.sessions);
      }
      return list.where((t) => !_hiddenTabs.contains(t)).toList();
    }

    final list = <_TabType>[_TabType.overview];
    if (d.hasPersonal) list.add(_TabType.personal);
    if (d.hasPriorities) list.add(_TabType.priorities);
    if (d.hasComparison) list.add(_TabType.comparison);
    if (d.aiStepCount > 0) list.add(_TabType.smartChat);
    if (d.mediatorSession != null || d.counselorSession != null) {
      list.add(_TabType.sessions);
    }
    if (d.mediatorAssessment != null) list.add(_TabType.mediator);
    if (d.counselorAssessment != null) list.add(_TabType.counselor);
    if (d.psychiatricReferrals.isNotEmpty) list.add(_TabType.psychiatrist);
    if (d.clinicalDecision != null) list.add(_TabType.clinical);
    if (d.courseExamAssignments.isNotEmpty ||
        _isConditionalCourseExam(d)) {
      list.add(_TabType.courseExam);
    }
    list.add(_TabType.searchHistory);
    return list.where((t) => !_hiddenTabs.contains(t)).toList();
  }

  /// ?? ???? ?????: ??? ??? ????????? ?? ???? ????? ?? ????? ?? ?????.
  _TabType get _safeActiveTab {
    final tabs = _visibleTabs;
    final saved = _activeTab;
    if (saved != null && tabs.contains(saved)) return saved;
    return tabs.first;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _visibleTabs;
    // ??? ?????? ????????? ?? ?? ???? ???? ????? ??????? (????? ??? ??
    // ???????? ??????? ???? ????? ????)? ?????? ?? ????? ???????.
    final activeTab = _safeActiveTab;

    return CaseDetailPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailTabStrip(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 768;
                return Row(
                  children: [
                    if (isDesktop && _tabsOverflow)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: _TabScrollButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: () => _scrollTabs(-150),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _tabScrollController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            for (var i = 0; i < tabs.length; i++)
                              _TabItem(
                                title: tabs[i].title,
                                icon: tabs[i].icon,
                                color: _tabColor(context, tabs[i]),
                                active: tabs[i] == activeTab,
                                onTap: () =>
                                    setState(() => _activeTab = tabs[i]),
                              ),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ),
                    ),
                    if (isDesktop && _tabsOverflow)
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: _TabScrollButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () => _scrollTabs(150),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: _buildContent(activeTab),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(_TabType tab) {
    final d = _data;
    switch (tab) {
      case _TabType.overview:
        return _OverviewContent(data: d);
      case _TabType.personal:
        return _PersonalTab(data: d, onSaved: _handleEditSaved);
      case _TabType.priorities:
        return _PrioritiesTab(data: d, onSaved: _handleEditSaved);
      case _TabType.comparison:
        return _ComparisonTab(data: d, onSaved: _handleEditSaved);
      case _TabType.smartChat:
        return _SmartChatTab(data: d);
      case _TabType.sessions:
        return _SessionsTab(data: d);
      case _TabType.mediator:
        return _MediatorOpinionTab(data: d, onSaved: _handleEditSaved);
      case _TabType.counselor:
        return _CounselorOpinionTab(data: d, onSaved: _handleEditSaved);
      case _TabType.psychiatrist:
        return _PsychiatristOpinionTab(data: d, onSaved: _handleEditSaved);
      case _TabType.clinical:
        return _ClinicalOpinionTab(data: d, onSaved: _handleEditSaved);
      case _TabType.courseExam:
        return _CourseExamTab(data: d, onSaved: _handleEditSaved);
      case _TabType.searchHistory:
        return _SearchHistoryTab(data: d, onEmptyChanged: (empty) => _setTabHidden(_TabType.searchHistory, empty));
    }
  }
}

/// آیا تصمیم مشاور «مشروط به گذراندن دوره یا آزمون» است؟
bool _isConditionalCourseExam(_CaseData d) {
  final a = d.counselorAssessment;
  if (a == null) return false;
  return a['applicant_status'] == 'conditionalWithCourseExam';
}

// ============================================================
// ?? ??? ???? ?? ?? (???? ?????? ????? ?????)
// ============================================================

Color _tabColor(BuildContext context, _TabType tab) {
  final p = context.palette;
  switch (tab) {
    case _TabType.overview:
      return p.primary500;
    case _TabType.personal:
      return p.info;
    case _TabType.priorities:
      return p.warning;
    case _TabType.comparison:
      return p.primary500;
    case _TabType.smartChat:
      return p.feat;
    case _TabType.sessions:
      return p.primary500;
    case _TabType.mediator:
      return p.primary500;
    case _TabType.counselor:
      return p.feat;
    case _TabType.psychiatrist:
      return p.purple;
    case _TabType.clinical:
      return p.appsColor;
    case _TabType.courseExam:
      return p.success;
    case _TabType.searchHistory:
      return p.info;
  }
}

// ============================================================
// ?? ??? ????? ?????????? ?? (????? ?????? QuickActionsDialog)
// ============================================================

// ============================================================
// ?? ???? ?? ?? ????? ?????? (????? ?????? QuickActionsDialog)
// ============================================================

class _TabActionTile extends StatelessWidget {
  const _TabActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.35), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_rounded, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ?? ?????? ????? ?????? ?????? (?? ??????? ???? ?????????)
// ============================================================

/// باز کردن دیالوگ «تب‌ها» روی شل مشترک ادمین (KitModal / Mobile Sheet)
/// — هماهنگ با دیالوگ‌های تخفیف و عملیات سریع.
Future<void> showCaseDetailTabsDialog(BuildContext context, int caseId) {
  return showAdminDialog<void>(
    context,
    title: 'اطلاعات کاربر',
    subtitle: 'پرونده #$caseId',
    icon: Icons.person_outline_rounded,
    width: 460,
    height: 620,
    body: CaseDetailTabsDialog(caseId: caseId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class CaseDetailTabsDialog extends StatefulWidget {
  final int caseId;
  const CaseDetailTabsDialog({super.key, required this.caseId});

  @override
  State<CaseDetailTabsDialog> createState() => _CaseDetailTabsDialogState();
}

class _CaseDetailTabsDialogState extends State<CaseDetailTabsDialog> {
  _CaseData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = Provider.of<CenterProvider>(context, listen: false);
      final resp = await ApiClient().dio.get(
        '/matchmaking/cases/${widget.caseId}/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      if (!mounted) return;
      if (resp.data is! Map<String, dynamic>) {
        setState(() {
          _loading = false;
          _error = 'پاسخ سرور نامعتبر است.';
        });
        return;
      }
      setState(() {
        _data = _CaseData(Map<String, dynamic>.from(resp.data));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is DioException
            ? e.friendlyMessage
            : 'خطا در دریافت اطلاعات پرونده';
      });
    }
  }

  /// تب‌های قابل‌مشاهده بر اساس نقش کاربر و شرایط داده (مطابق case_detail_view)
  List<_TabType> get _visibleTabs {
    final d = _data;
    if (d == null) return const [];
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    if (roleCodes.contains('secretary')) {
      final list = <_TabType>[_TabType.overview];
      if (d.mediatorSession != null || d.counselorSession != null) {
        list.add(_TabType.sessions);
      }
      return list;
    }
    final list = <_TabType>[_TabType.overview];
    if (d.hasPersonal) list.add(_TabType.personal);
    if (d.hasPriorities) list.add(_TabType.priorities);
    if (d.hasComparison) list.add(_TabType.comparison);
    if (d.aiStepCount > 0) list.add(_TabType.smartChat);
    if (d.mediatorSession != null || d.counselorSession != null) {
      list.add(_TabType.sessions);
    }
    if (d.mediatorAssessment != null) list.add(_TabType.mediator);
    if (d.counselorAssessment != null) list.add(_TabType.counselor);
    if (d.psychiatricReferrals.isNotEmpty) list.add(_TabType.psychiatrist);
    if (d.clinicalDecision != null) list.add(_TabType.clinical);
    if (d.courseExamAssignments.isNotEmpty ||
        _isConditionalCourseExam(d)) {
      list.add(_TabType.courseExam);
    }
    list.add(_TabType.searchHistory);
    return list;
  }

  void _openTab(_TabType tab) {
    final d = _data;
    if (d == null) return;
    Navigator.pop(context);
    _showCaseDetailTabViewDialog(
      context,
      caseId: widget.caseId,
      data: d,
      initialTab: tab,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _buildError(context)
        else
          _buildTabList(context),
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Icon(
            IconsaxPlusLinear.danger,
            size: 48,
            color: context.error.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _loadData,
            icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
            label: const Text('تلاش مجدد'),
          ),
        ],
      ),
    );
  }

  Widget _buildTabList(BuildContext context) {
    final tabs = _visibleTabs;
    if (tabs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'برای نقش شما در این پرونده تبی فعال وجود ندارد.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            color: context.onSurfaceVariant,
          ),
        ),
      );
    }
    return Flexible(
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (final tab in tabs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TabActionTile(
                  icon: tab.icon,
                  title: tab.title,
                  subtitle: tab.subtitle,
                  color: _tabColor(context, tab),
                  onTap: () => _openTab(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ?? ?????? ????? ?????? ?? (????? ?????? case_detail_view)
// ============================================================

/// باز کردن نمای یک تب روی شل مشترک ادمین (KitModal / Mobile Sheet)
/// — هماهنگ با دیالوگ‌های تخفیف و عملیات سریع.
Future<void> _showCaseDetailTabViewDialog(
  BuildContext context, {
  required int caseId,
  required _CaseData data,
  _TabType initialTab = _TabType.overview,
}) {
  return showAdminDialog<void>(
    context,
    title: 'اطلاعات کاربر',
    subtitle: initialTab.title,
    icon: Icons.person_outline_rounded,
    width: 980,
    height: 720,
    body: _CaseDetailTabViewDialog(
      caseId: caseId,
      data: data,
      initialTab: initialTab,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _CaseDetailTabViewDialog extends StatefulWidget {
  final int caseId;
  final _CaseData data;
  final _TabType initialTab;
  const _CaseDetailTabViewDialog({
    required this.caseId,
    required this.data,
    this.initialTab = _TabType.overview,
  });

  @override
  State<_CaseDetailTabViewDialog> createState() =>
      _CaseDetailTabViewDialogState();
}

class _CaseDetailTabViewDialogState extends State<_CaseDetailTabViewDialog> {
  _CaseData? _data;

  @override
  void initState() {
    super.initState();
    _data = widget.data;
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return SingleChildScrollView(
      child: data == null
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          : _TabsSection(
              data: data,
              caseId: widget.caseId,
              initialTab: widget.initialTab,
            ),
    );
  }
}

// ============================================================
// 🎓 تب «دوره و آزمون» — دوره‌ها/آزمون‌های تخصیصی + وضعیت و پیشرفت
// ============================================================

class _CourseExamTab extends StatefulWidget {
  const _CourseExamTab({required this.data, this.onSaved});

  final _CaseData data;
  final VoidCallback? onSaved;

  @override
  State<_CourseExamTab> createState() => _CourseExamTabState();
}

class _CourseExamTabState extends State<_CourseExamTab> {
  final CaseProvider _caseProvider = CaseProvider();
  bool _isLoading = true;
  bool _isConditional = false;
  bool _allCompleted = false;
  List<Map<String, dynamic>> _assignments = const [];

  int? get _caseId => widget.data.caseId;

  CenterProvider? _centerProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _centerProvider = Provider.of<CenterProvider>(context, listen: false);
    if (_isLoading) _load();
  }

  Future<void> _load() async {
    final bool isOwn = widget.data.isOwnCase;
    late final Map<String, dynamic> result;

    if (isOwn) {
      // پروندهٔ خود متقاضی با توکن مشتری؛ پایانهٔ کارکنانی ۴۰۱ می‌دهد.
      result = await _caseProvider.listMyCourseExamAssignments();
    } else {
      final caseId = _caseId;
      final cp = _centerProvider;
      if (caseId == null || cp == null) {
        setState(() => _isLoading = false);
        return;
      }
      result = await _caseProvider.listCourseExamAssignments(
        caseId: caseId,
        centerId: cp.centerId,
        regionId: cp.regionId,
      );
    }
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      final data = result['data'];
      if (result['success'] == true && data is Map) {
        _assignments = [
          for (final item in (data['assignments'] is List
              ? data['assignments'] as List
              : const []))
            if (item is Map<String, dynamic>) item,
        ];
        _isConditional = data['is_conditional'] == true;
        _allCompleted = data['all_completed'] == true;
      } else {
        _error = result['error'] as String? ?? 'خطا در دریافت لیست دوره/آزمون';
      }
    });
  }

  String? _error;

  Future<void> _changeStatus(Map<String, dynamic> item, String status) async {
    final id = item['id'];
    final cp = _centerProvider;
    if (id == null || cp == null) return;
    final int assignmentId;
    if (id is int) {
      assignmentId = id;
    } else if (id is num) {
      assignmentId = id.toInt();
    } else {
      return;
    }

    final result = await _caseProvider.updateCourseExamStatus(
      assignmentId: assignmentId,
      status: status,
      centerId: cp.centerId,
      regionId: cp.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, 'وضعیت به‌روزرسانی شد');
      setState(() => _isLoading = true);
      _load();
      widget.onSaved?.call();
    } else {
      ToastService().showError(
        context,
        result['error'] as String? ?? 'خطا در به‌روزرسانی وضعیت',
      );
    }
  }

  /// افزودن دوره/آزمون تخصیصی به سبد خرید کاستومر.
  Future<void> _addAssignmentToCart(Map<String, dynamic> item) async {    final isCourse = item['item_type'] == 'course';
    final refId = item[isCourse ? 'course_id' : 'exam_id'];
    final int referenceId;
    if (refId is int) {
      referenceId = refId;
    } else if (refId is num) {
      referenceId = refId.toInt();
    } else {
      ToastService().showError(context, 'شناسه دوره/آزمون نامعتبر است');
      return;
    }
    final title = (item['title'] ?? '').toString();
    final cart = CartProvider.of(context, listen: false);
    final added = isCourse
        ? cart.addCourse(courseId: referenceId, title: title)
        : cart.addTest(examId: referenceId, title: title);
    if (!mounted) return;
    if (added) {
      ToastService().showSuccess(
        context,
        isCourse ? 'دوره به سبد خرید اضافه شد' : 'آزمون به سبد خرید اضافه شد',
      );
    } else {
      ToastService().showError(
        context,
        'این ${isCourse ? 'دوره' : 'آزمون'} قبلاً به سبد خرید اضافه شده است',
      );
    }
  }

  Future<void> _unassign(Map<String, dynamic> item) async {
    final id = item['id'];
    final cp = _centerProvider;
    if (id == null || cp == null) return;
    final int assignmentId;
    if (id is int) {
      assignmentId = id;
    } else if (id is num) {
      assignmentId = id.toInt();
    } else {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف تخصیص',
            style: TextStyle(fontFamily: 'Vazirmatn')),
        content: Text(
          'آیا از حذف «${item['title'] ?? ''}» مطمئن هستید؟',
          style: const TextStyle(fontFamily: 'Vazirmatn'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('خیر',
                style: TextStyle(fontFamily: 'Vazirmatn')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف',
                style: TextStyle(fontFamily: 'Vazirmatn')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final result = await _caseProvider.unassignCourseExam(
      assignmentId: assignmentId,
      centerId: cp.centerId,
      regionId: cp.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, 'تخصیص حذف شد');
      setState(() => _isLoading = true);
      _load();
      widget.onSaved?.call();
    } else {
      ToastService().showError(
        context,
        result['error'] as String? ?? 'خطا در حذف تخصیص',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return _ErrorBox(message: _error!, onRetry: () {
        setState(() {
          _error = null;
          _isLoading = true;
        });
        _load();
      });
    }

    final isOwn = widget.data.isOwnCase;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isConditional) _buildConditionalBanner(p),
        const SizedBox(height: 12),
        if (!isOwn) ...[
          _buildManageBar(p),
          const SizedBox(height: 12),
        ],
        if (_assignments.isEmpty)
          _CourseExamEmpty(
            isConditional: _isConditional,
          )
        else
          ..._assignments.map((item) => _buildAssignmentCard(p, item)),
      ],
    );
  }

  /// نوار مدیریت (فقط کارشناس/مدیر): افزودن دوره و آزمون همانند فرم ارزیابی مشاور.
  Widget _buildManageBar(dynamic p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.primary500.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.primary500.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.school_rounded, size: 17, color: p.primary500),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _assignments.isEmpty
                  ? 'دوره یا آزمونی تخصیص داده نشده است'
                  : '${_faNum(_assignments.length)} مورد تخصیص داده شده است',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.onSurface,
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _openManageDialog,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text(
              'افزودن دوره و آزمون',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: p.primary500,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openManageDialog() async {
    final customerName = _str(
      widget.data.raw['customer'] is Map
          ? (_mapOf(widget.data.raw['customer']))['full_name']
          : null,
      fallback: 'متقاضی',
    );
    final result = await showCourseExamAssignDialog(
      context,
      caseId: _caseId!,
      customerName: customerName,
    );
    if (result == true && mounted) {
      setState(() => _isLoading = true);
      _load();
      widget.onSaved?.call();
    }
  }

  Widget _buildConditionalBanner(dynamic p) {
    final completed = _allCompleted;
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: (completed ? p.success : p.warning).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: (completed ? p.success : p.warning).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle_rounded : Icons.pending_rounded,
            color: completed ? p.success : p.warning,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              completed
                  ? 'تمام دوره‌ها و آزمون‌های تخصیصی تکمیل شده‌اند — جستجوی هوشمند برای متقاضی باز است'
                  : 'جستجوی هوشمند متقاضی تا تکمیل همهٔ دوره‌ها و آزمون‌های تخصیصی مسدود است (کارشناسان می‌توانند جستجو کنند)',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: p.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(dynamic p, Map<String, dynamic> item) {
    final isCourse = item['item_type'] == 'course';
    final status = (item['status'] ?? 'pending').toString();
    final progress = (item['progress_percent'] is num)
        ? (item['progress_percent'] as num).toDouble()
        : 0.0;
    final statusDisplay = (item['status_display'] ?? status).toString();
    final isOwn = widget.data.isOwnCase;
    final completed = status == 'completed';

    Color statusColor;
    switch (status) {
      case 'completed':
        statusColor = p.success;
        break;
      case 'in_progress':
        statusColor = p.warning;
        break;
      default:
        statusColor = p.onSurfaceVariant;
    }

    final actionColor = isCourse ? p.success : p.info;

    final actions = <_SessionCardAction>[];
    if (isOwn) {
      // کاستومر: فقط افزودن به سبد خرید
      actions.add(
        _SessionCardAction(
          icon: Icons.shopping_cart_outlined,
          label: 'افزودن به سبد خرید',
          color: p.primary500,
          onTap: () => _addAssignmentToCart(item),
        ),
      );
    } else {
      // کارشناس/مدیر: مدیریت دوره و آزمون
      if (isCourse) {
        if (completed) {
          actions.add(
            _SessionCardAction(
              icon: Icons.check_circle_outline_rounded,
              label: 'تکمیل شده',
              color: p.success,
              onTap: () {},
            ),
          );
        } else if (status == 'in_progress') {
          actions.add(
            _SessionCardAction(
              icon: Icons.play_circle_outline_rounded,
              label: 'در حال برگزاری',
              color: p.warning,
              onTap: () {},
            ),
          );
        }
      } else {
        if (completed) {
          actions.add(
            _SessionCardAction(
              icon: Icons.assignment_turned_in_rounded,
              label: 'مشاهده نتیجه',
              color: p.success,
              onTap: () => _viewExamResult(item),
            ),
          );
        } else {
          actions.add(
            _SessionCardAction(
              icon: Icons.check_rounded,
              label: 'ثبت تکمیل',
              color: p.success,
              onTap: () => _changeStatus(item, 'completed'),
            ),
          );
        }
      }
      // پس از تکمیل دوره/آزمون امکان حذف نیست.
      if (!completed) {
        actions.add(
          _SessionCardAction(
            icon: Icons.delete_outline_rounded,
            label: 'حذف',
            color: p.error,
            onTap: () => _unassign(item),
          ),
        );
      }
    }

    final infoRows = <Widget>[
      if (isCourse) ...[
        Row(
          children: [
            Expanded(
              child: Text(
                '${_faNum(progress.toStringAsFixed(0))}٪ پیشرفت',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              statusDisplay,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (progress / 100).clamp(0, 1),
            minHeight: 8,
            backgroundColor: p.surfaceContainer,
            color: statusColor,
          ),
        ),
      ] else ...[
        Row(
          children: [
            Icon(
              completed
                  ? Icons.check_circle_rounded
                  : Icons.pending_rounded,
              size: 16,
              color: statusColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                completed ? 'آزمون تکمیل شده' : 'در انتظار تکمیل',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CaseDetailPanel(
      accent: actionColor,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(CaseDetailTokens.rLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      actionColor,
                      Color.lerp(actionColor, Colors.black, 0.16)!,
                    ],
                  ),
                  boxShadow: CaseDetailTokens.glowShadow(actionColor),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isCourse
                      ? Icons.menu_book_rounded
                      : Icons.assignment_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  (item['title'] ?? '—').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SessionStatusPill(
                label: statusDisplay,
                statusKey: status,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...infoRows,
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: Color(0x1F000000)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.start,
              children: [
                for (final a in actions) _SessionActionChip(action: a),
              ],
            ),
          ],
        ],
      ),
      ),
    );
  }

  /// نمایش نتیجه آزمون تکمیل‌شده برای کارشناس/مدیر.
  Future<void> _viewExamResult(Map<String, dynamic> item) async {
    final score = item['score'];
    final resultText = item['result_text'];
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: context.palette.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: context.palette.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.assignment_turned_in_rounded,
                          size: 20,
                          color: context.palette.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'نتیجه آزمون',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(dialogContext),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainerLow,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (score != null)
                    _SessionInfoRow(
                      icon: Icons.score_outlined,
                      label: 'نمره',
                      value: _faNum(score.toString()),
                    ),
                  if ((resultText as String?)?.isNotEmpty == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      resultText!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: context.palette.onSurface,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.error.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: p.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                  fontFamily: 'Vazirmatn', fontSize: 12.5, color: p.onSurface),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('تلاش مجدد',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _CourseExamEmpty extends StatelessWidget {
  const _CourseExamEmpty({required this.isConditional});
  final bool isConditional;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.outlineVariant.withValues(alpha: 0.2), width: 1),
      ),
      child: Column(
        children: [
          Icon(Icons.school_outlined, size: 34, color: p.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            'دوره یا آزمونی تخصیص داده نشده است',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: p.onSurface,
            ),
          ),
          if (isConditional) ...[
            const SizedBox(height: 4),
            Text(
              'با کلیک روی دکمهٔ «افزودن» در فرم ارزیابی مشاور، دوره یا آزمون تخصیص دهید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: p.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 🚫 تب «درخواست‌ها» — وضعیت آشنایی پرونده (حذف شد)
// ============================================================

class _SearchHistoryTab extends StatefulWidget {
  const _SearchHistoryTab({required this.data, this.onEmptyChanged});
  final _CaseData data;
  final ValueChanged<bool>? onEmptyChanged;

  @override
  State<_SearchHistoryTab> createState() => _SearchHistoryTabState();
}

class _SearchHistoryTabState extends State<_SearchHistoryTab> {
  final AcquaintanceService _service = AcquaintanceService();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _history = const [];
  List<Map<String, dynamic>> _cancelled = const [];

  int? get _caseId {
    final id = widget.data.raw['id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // پروندهٔ خودِ متقاضی: سابقه از پایان‌نقطهٔ محدود‌ترِ my-case خوانده
    // می‌شود (گزینه‌ها و درخواست‌های لغوشدهٔ کارکنانی در آن نیستند).
    final result = widget.data.isOwnCase
        ? await _service.mySearchHistory()
        : _caseId == null
            ? null
            : await _service.caseSearchHistory(caseId: _caseId!);
    if (!mounted) return;
    if (result == null) {
      setState(() {
        _isLoading = false;
        _error = 'شناسه پرونده یافت نشد';
      });
      return;
    }

    setState(() {
      _isLoading = false;
      final raw = result['data'];
      if (result['success'] == true && raw is List) {
        _history = [
          for (final item in raw) if (item is Map<String, dynamic>) item,
        ];
        _cancelled = const [];
      } else if (result['success'] == true && raw is Map) {
        final data = Map<String, dynamic>.from(raw);
        _history = [
          for (final item in (data['history'] is List ? data['history'] as List : const []))
            if (item is Map<String, dynamic>) item,
        ];
        _cancelled = [
          for (final item in (data['cancelled'] is List ? data['cancelled'] as List : const []))
            if (item is Map<String, dynamic>) item,
        ];
      } else {
        _error = result['error'] as String? ?? 'خطا در دریافت سابقه جستجو';
      }
    });
    widget.onEmptyChanged?.call(_history.isEmpty && _cancelled.isEmpty);
  }

  String _date(dynamic value) {
    if (value is String && value.isNotEmpty) {
      final dt = DateHelper.parseApi(value);
      if (dt != null) return DateHelper.toPersianDateTime(dt);
    }
    return '-';
  }

  Future<void> _restoreRequest(Map<String, dynamic> request) async {
    final id = request['id'];
    final int requestId;
    if (id is int) {
      requestId = id;
    } else if (id is num) {
      requestId = id.toInt();
    } else {
      return;
    }
    final result = await _service.staffRestore(requestId: requestId);
    if (!mounted) return;
    if (result['success'] == true) {
ToastService().showSuccess(context, 'درخواست با موفقیت بازگردانده شد');
      _load();
    } else {
      ToastService().showError(
        context,
        result['error'] as String? ?? 'خطا در بازگرداندن درخواست',
      );
    }
  }

  Widget _buildHistoryEntry(Map<String, dynamic> entry) {
    final p = context.palette;
    final candidatesRaw = entry['candidates'];
    final candidates = <SmartMatch>[
      for (final item in (candidatesRaw is List ? candidatesRaw : const []))
        if (item is Map<String, dynamic>) SmartMatch.fromJson(item),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rLg),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.history, size: 18, color: p.info),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _str(
                        entry['searched_by'],
                        fallback: widget.data.isOwnCase
                            ? 'جستجوی هوشمند شما'
                            : 'کارشناس',
                      ),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _date(entry['created_at']),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (candidates.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (candidates.length == 1)
              _SearchHistoryCard(match: candidates.first, rank: 1)
            else if (candidates.length <= 3)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < candidates.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: _SearchHistoryCard(
                          match: candidates[i],
                          rank: i + 1,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 3
                      : constraints.maxWidth >= 600
                          ? 2
                          : 1;
                  const spacing = 12.0;
                  final itemWidth =
                      (constraints.maxWidth - (cols - 1) * spacing) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: 12,
                    children: candidates.asMap().entries.map(
                      (e) => SizedBox(
                        width: itemWidth,
                        child: _SearchHistoryCard(
                          match: e.value,
                          rank: e.key + 1,
                        ),
                      ),
                    ).toList(),
                  );
                },
              ),
          ] else ...[
            const SizedBox(height: 16),
            if (widget.data.isOwnCase)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  _countChip(
                    context,
                    'تطابق یافت‌شده',
                    _faNum(_asInt(entry['matched_count'])),
                    p.primary500,
                  ),
                  _countChip(
                    context,
                    'گزینه‌های فیلترشده',
                    _faNum(_asInt(entry['filtered_count'])),
                    p.info,
                  ),
                ],
              )
            else
              Text(
                'گزینه‌ای ثبت نشده است',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: p.onSurfaceVariant,
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tt = Theme.of(context).textTheme;

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: context.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _error!,
                style: tt.bodyMedium?.copyWith(color: context.error),
              ),
            ),
          ],
        ),
      );
    }

    if (_history.isEmpty) {
      return CaseDetailPanel(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: p.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              'سابقه جستجویی ثبت نشده است',
              style: tt.titleSmall,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CaseDetailSectionHeader(
          icon: IconsaxPlusLinear.search_normal_1,
          title: 'سابقه جستجو (${_faNum(_history.length)})',
          color: p.info,
          subtitle: 'جستجوهای هوشمند انجام‌شده برای این پرونده',
        ),
        const SizedBox(height: 16),
        ..._history.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: _buildHistoryEntry(e),
          ),
        ),
        if (_cancelled.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'درخواست‌های لغو شده',
            style: tt.titleMedium,
          ),
          const SizedBox(height: 12),
          ..._cancelled.map(
            (req) => _CancelledHistoryCard(
              request: req,
              cancelledAt: _date(req['cancelled_at']),
              onRestore: () => _restoreRequest(req),
            ),
          ),
        ],
      ],
    );
  }
}

/// چیپ کوچکِ نمایشِ تعداد (برای نسخهٔ محدودِ سابقهٔ جستجوی متقاضی).
Widget _countChip(BuildContext context, String label, String value, Color color) {
  final p = context.palette;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: p.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );
}

// ============================================================
// ?? ???? ??????? ?? ????? ????? (????? ?????? smart_search_desktop_view)
// ============================================================

class _SearchHistoryCard extends StatelessWidget {
  const _SearchHistoryCard({
    required this.match,
    this.rank = 1,
  });
  final SmartMatch match;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = match.candidate;
    final scores = match.scores;
    final similarities = [
      for (final x in match.matchedPriorities) x.label,
    ].where((s) => s.isNotEmpty).toList();
    final strong = match.redlines.passed;
    final alertText = match.recommendation.isNotEmpty
        ? match.recommendation
        : (strong ? 'تطابق خوب در معیارهای اصلی — گزینه‌ای مناسب.' : 'برخی معیارها نیاز به بررسی دارند.');
    final alertTitle = strong ? 'نقاط قوت تطابق' : 'نقاط قابل توجه';
    final education = _trimmed(c.education.label);
    final city = _trimmed(c.city);
    final ageText = c.age != null ? '${_faNum(c.age!)} ساله' : '—';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SearchRankBadge(rank: rank),
              const SizedBox(width: 10),
              _SearchCardAvatar(gender: c.gender),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _str(c.fullName, fallback: 'گزینه'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _SearchCardMeta(
                          icon: Icons.school_outlined,
                          text: education.isEmpty ? 'نامشخص' : education,
                        ),
                        _SearchCardMeta(
                          icon: Icons.location_on_outlined,
                          text: city,
                        ),
                        _SearchCardMeta(
                          icon: Icons.cake_outlined,
                          text: ageText,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SearchMatchPercent(percent: scores.combined),
            ],
          ),
          const SizedBox(height: 12),
          if (similarities.isEmpty)
            Text(
              'شباهتی ثبت نشده است',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: p.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: similarities
                  .take(5)
                  .map((s) => _SearchSimilarityTag(label: s))
                  .toList(),
            ),
          const SizedBox(height: 12),
          _SearchPercentRow(
            label: 'تطابق گزینه با اولویت‌های شما',
            value: scores.aToB,
          ),
          const SizedBox(height: 8),
          _SearchPercentRow(
            label: 'تطابق شما با اولویت‌های گزینه',
            value: scores.bToA,
          ),
          const SizedBox(height: 8),
          _SearchPercentRow(label: 'سازگاری متقابل', value: scores.mutual),
          const SizedBox(height: 8),
          _SearchPercentRow(
            label: 'سازگاری سبک زندگی',
            value: scores.similarity,
          ),
          const SizedBox(height: 10),
          _SearchAlertBox(title: alertTitle, strong: strong, text: alertText),
        ],
      ),
    );
  }
}

class _SearchRankBadge extends StatelessWidget {
  final int rank;
  const _SearchRankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.primary500,
            Color.lerp(p.primary500, Colors.black, 0.16)!,
          ],
        ),
        boxShadow: CaseDetailTokens.glowShadow(p.primary500),
      ),
      child: Text(
        _faNum(rank),
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: p.onPrimary,
        ),
      ),
    );
  }
}

class _SearchCardAvatar extends StatelessWidget {
  final String? gender;
  const _SearchCardAvatar({this.gender});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final asset = gender == 'male'
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: p.divider, width: 1.5),
      ),
      padding: const EdgeInsets.all(2),
      child: ClipOval(
        child: SmartImage.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => Container(
            color: p.primaryContainer,
            child: Icon(Icons.person_rounded, size: 24, color: p.primary500),
          ),
        ),
      ),
    );
  }
}

class _SearchMatchPercent extends StatelessWidget {
  final double percent;
  const _SearchMatchPercent({required this.percent});

  static Color _colorFor(double p) {
    if (p >= 88) return const Color(0xFF079B63);
    if (p >= 75) return const Color(0xFFE8A52A);
    return const Color(0xFFE05252);
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(percent);
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 2),
      ),
      child: Text(
        '${_faNum(percent.round())}%',
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _SearchCardMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SearchCardMeta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: p.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: p.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SearchSimilarityTag extends StatelessWidget {
  final String label;
  const _SearchSimilarityTag({required this.label});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: p.successContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.success,
        ),
      ),
    );
  }
}

class _SearchPercentRow extends StatelessWidget {
  final String label;
  final double value;
  const _SearchPercentRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = value >= 75
        ? p.success
        : value >= 55
            ? p.warning
            : p.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_faNum(value.round())}%',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (value / 100).clamp(0.0, 1.0),
            minHeight: 8,
            color: color,
            backgroundColor: p.surfaceContainerLow,
          ),
        ),
      ],
    );
  }
}

class _SearchAlertBox extends StatelessWidget {
  final String title;
  final bool strong;
  final String text;
  const _SearchAlertBox({required this.title, required this.strong, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = strong ? p.success : p.warning;
    final bg = strong ? p.successContainer : const Color(0xFFFDF6EA);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(strong ? Icons.thumb_up_alt_outlined : Icons.info_outline, size: 15, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: p.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelledHistoryCard extends StatelessWidget {
  const _CancelledHistoryCard({
    required this.request,
    required this.cancelledAt,
    required this.onRestore,
  });

  final Map<String, dynamic> request;
  final String cancelledAt;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tt = Theme.of(context).textTheme;

final otherName = _str(request['other_name'], fallback: 'طرف مقابل');
    final otherCaseNumber = _trimmed(request['other_case_number']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.cardBackground,
          borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
          border: Border.all(color: p.error.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.error.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.cancel_outlined, size: 20, color: p.error),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otherName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (otherCaseNumber.isNotEmpty) otherCaseNumber,
                      cancelledAt,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: p.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: onRestore,
              style: TextButton.styleFrom(
                foregroundColor: p.primary500,
                backgroundColor: p.primary500.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('بازگرداندن'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
class _TabScrollButton extends StatelessWidget {
  const _TabScrollButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.cardBackground,
            shape: BoxShape.circle,
            border: Border.all(color: p.primary500.withValues(alpha: 0.22)),
            boxShadow: CaseDetailTokens.glowShadow(p.primary500),
          ),
          child: Icon(icon, size: 18, color: p.primary500),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.title,
    required this.active,
    required this.onTap,
    required this.icon,
    this.color,
  });
  final String title;
  final bool active;
  final VoidCallback onTap;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CaseDetailTabPill(
      label: title,
      icon: icon,
      active: active,
      onTap: onTap,
      color: color,
    );
  }
}

// ============================================================
// 6) محتوای تب «نمای کلی» (Overview Tab Content)
// ============================================================

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 960;
        final priorities = _PrioritiesCard(data: data);
        final profile = _ProfileCard(data: data);
        final activities = _ActivitiesCard(data: data);
        if (!horizontal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              priorities,
              const SizedBox(height: 20),
              profile,
              const SizedBox(height: 20),
              activities,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 120, child: priorities),
            const SizedBox(width: 20),
            Expanded(flex: 105, child: profile),
            const SizedBox(width: 20),
            Expanded(flex: 100, child: activities),
          ],
        );
      },
    );
  }
}

class _CardTitleBar extends StatelessWidget {
  const _CardTitleBar({required this.icon, required this.title, this.color});
  final IconData icon;
  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CaseDetailSectionHeader(
      icon: icon,
      title: title,
      color: color,
    );
  }
}

// 7) کارت «پروفایل متقاضی»

class _PrioritiesCard extends StatelessWidget {
  const _PrioritiesCard({required this.data});
  final _CaseData data;

  List<_PriorityRow> get _rows {
    final rows = <_PriorityRow>[];
    for (final g in data.filledPriorityGroups.take(6)) {
      final importance = data.importanceWeight(g);
      final label = data.groupImportance(g);
      _Level level;
      if (importance >= 100) {
        level = _Level.necessary;
      } else if (importance >= 65) {
        level = _Level.important;
      } else {
        level = _Level.preferred;
      }
      final stars = importance >= 100
          ? 3
          : importance >= 65
              ? 2
              : 1;
      rows.add(
        _PriorityRow(
          g.title,
          stars,
          data.groupValue(g) == '-' ? label : '${data.groupValue(g)} - $label',
          level,
        ),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = _rows;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitleBar(
            icon: IconsaxPlusLinear.profile_2user,
            title: 'اولویت‌های همسر مطلوب',
            color: p.primary500,
          ),
          const SizedBox(height: 18),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'اولویتی ثبت نشده است',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            _buildPrioritiesTable(context, rows),
        ],
      ),
    );
  }

  /// جدول اولویت‌ها با استایل unified (هدر + خطوط جداکننده افقی)
  Widget _buildPrioritiesTable(BuildContext context, List<_PriorityRow> rows) {
    final p = context.palette;
    return CaseDetailTable(
      columns: const [
        CaseDetailColumn(title: 'معیار', flex: 3),
        CaseDetailColumn(title: 'اهمیت', flex: 2, alignment: AlignmentDirectional.center),
        CaseDetailColumn(title: 'سطح', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final row in rows)
          [
            CaseDetailCell(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.criterion,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    row.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              flex: 3,
            ),
            CaseDetailCell(
              _Stars(count: row.stars),
              flex: 2,
              alignment: AlignmentDirectional.center,
            ),
            CaseDetailCell(
              _LevelBadge(level: row.level),
              flex: 2,
              alignment: AlignmentDirectional.center,
            ),
          ],
      ],
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final star = context.star;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: i < count
                ? Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: star.withValues(alpha: 0.35),
                          blurRadius: 6,
                          spreadRadius: -1,
                        ),
                      ],
                    ),
                    child: Icon(Icons.star_rounded, size: 16, color: star),
                  )
                : Icon(
                    Icons.star_outline_rounded,
                    size: 16,
                    color: p.divider,
                  ),
          ),
      ],
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final _Level level;

  @override
  Widget build(BuildContext context) {
    final fg = level.fg(context);
    final bg = level.bg(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            bg,
            Color.lerp(bg, fg, 0.12)!,
          ],
        ),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: fg.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        level.label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

// 8) کارت «فعالیت‌های پرونده» ( خط زمانی فعالیت‌ها )

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.data});
  final _CaseData data;

  List<_RadarItem> get _radarItems {
    final sections = data.strictnessSections;
    const defs = <(String, String, IconData, _ColorType)>[
      ('faith', 'دین', IconsaxPlusLinear.moon, _ColorType.green),
      ('job', 'شغل', IconsaxPlusLinear.briefcase, _ColorType.blue),
      ('education', 'تحصیلات', IconsaxPlusLinear.teacher, _ColorType.purple),
      ('income', 'درآمد', IconsaxPlusLinear.money_3, _ColorType.orange),
      ('appearance', 'ظاهر', IconsaxPlusLinear.color_swatch, _ColorType.red),
      ('family', 'خانواده', IconsaxPlusLinear.profile_2user, _ColorType.cyan),
    ];
    return [
      for (final (key, label, icon, color) in defs)
        _RadarItem(
          label,
          (sections[key]?.round()) ?? 0,
          icon,
          color,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radarItems = _radarItems;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.chart_2,
            title: 'پروفایل چندبعدی',
            color: p.appsColor,
            subtitle:
                'شاخص سخت‌گیری: ${_faPercent(data.strictness.round().clamp(0, 100))}',
          ),
          const SizedBox(height: 20),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = math.min(constraints.maxWidth, 320.0);
                return SizedBox(
                  width: size,
                  height: size,
                  child: _RadarChart(items: radarItems),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarChart extends StatelessWidget {
  const _RadarChart({required this.items});
  final List<_RadarItem> items;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final values = items.map((e) => e.percent.toDouble()).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth;
        final center = size / 2;
        final chartRadius = (size / 2) * 0.65;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: CustomPaint(
                size: Size(size, size),
                painter: _RadarPainter(
                  values: values,
                  axes: values.length,
                  fillColor: p.primary500,
                  gridColor: p.divider,
                  radius: chartRadius,
                ),
              ),
            ),
            for (var i = 0; i < items.length; i++)
              _buildVertexLabel(context, i, center, chartRadius, items[i]),
          ],
        );
      },
    );
  }

  Widget _buildVertexLabel(
    BuildContext context,
    int index,
    double center,
    double radius,
    _RadarItem item,
  ) {
    final angle = -math.pi / 2 + (2 * math.pi * index) / items.length;
    final labelRadius = radius + 45;

    final x = center + labelRadius * math.cos(angle);
    final y = center + labelRadius * math.sin(angle);

    final p = context.palette;
    final color = switch (item.colorType) {
      _ColorType.cyan => p.cyan,
      _ColorType.blue => p.blue,
      _ColorType.purple => p.purple,
      _ColorType.orange => p.orange,
      _ColorType.red => p.red,
      _ColorType.green => p.green,
    };

    return Positioned(
      left: x - 40,
      top: y - 40,
      child: SizedBox(
        width: 80,
        height: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.onSurface,
              ),
            ),
            Text(
              _faPercent(item.percent),
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.values,
    required this.axes,
    required this.fillColor,
    required this.gridColor,
    required this.radius,
  });
  final List<double> values;
  final int axes;
  final Color fillColor;
  final Color gridColor;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = gridColor;

    for (var ring = 1; ring <= 4; ring++) {
      final r = radius * ring / 4;
      final path = Path();
      for (var i = 0; i <= axes; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i) / axes;
        final x = center.dx + r * math.cos(angle);
        final y = center.dy + r * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < axes; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / axes;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      canvas.drawLine(center, Offset(x, y), gridPaint);
    }

    final fillPath = Path();
    for (var i = 0; i < axes; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / axes;
      final value = values[i].clamp(0, 100) / 100;
      final x = center.dx + radius * value * math.cos(angle);
      final y = center.dy + radius * value * math.sin(angle);
      if (i == 0) {
        fillPath.moveTo(x, y);
      } else {
        fillPath.lineTo(x, y);
      }
    }
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()..color = fillColor.withValues(alpha: 0.14),
    );
    canvas.drawPath(
      fillPath,
      Paint()..color = fillColor.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      fillPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..color = fillColor,
    );

    // نقاط رأس با هالهٔ نرم
    for (var i = 0; i < axes; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / axes;
      final value = values[i].clamp(0, 100) / 100;
      final point = Offset(
        center.dx + radius * value * math.cos(angle),
        center.dy + radius * value * math.sin(angle),
      );
      canvas.drawCircle(
        point,
        5.5,
        Paint()..color = fillColor.withValues(alpha: 0.18),
      );
      canvas.drawCircle(
        point,
        3.2,
        Paint()..color = fillColor,
      );
      canvas.drawCircle(
        point,
        1.4,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}

// 9) کارت «یادداشت‌ها»

class _ActivitiesCard extends StatelessWidget {
  const _ActivitiesCard({required this.data});
  final _CaseData data;

  List<_TimelineItem> get _timeline {
    final items = <_TimelineItem>[];
    final events = <({DateTime time, String label})>[];
    for (final h in data.workflowHistory) {
      final m = _mapOf(h);
      final t = _parseDate(m['changed_at']);
      final label = _str(m['to_step_label']);
      if (t != null && label.isNotEmpty) {
        events.add((time: t, label: 'مرحله: $label'));
      }
    }
    for (final h in data.statusHistory) {
      final m = _mapOf(h);
      final t = _parseDate(m['created_at']);
      final label = _str(m['new_status']).statusLabel;
      if (t != null && label.isNotEmpty) {
        events.add((time: t, label: 'وضعیت: $label'));
      }
    }
    events.sort((a, b) => b.time.compareTo(a.time));
    const colorsAndIcons = [
      (_ColorType.green, IconsaxPlusLinear.clipboard_tick),
      (_ColorType.purple, IconsaxPlusLinear.calendar_1),
      (_ColorType.blue, IconsaxPlusLinear.task),
      (_ColorType.orange, IconsaxPlusLinear.document_upload),
      (_ColorType.cyan, IconsaxPlusLinear.user_add),
      (_ColorType.red, IconsaxPlusLinear.warning_2),
    ];
    for (var i = 0; i < events.length && i < 5; i++) {
      items.add(
        _TimelineItem(
          events[i].label,
          '${DateHelper.toPersianDateShort(events[i].time)} - '
              '${DateHelper.toPersianTime(events[i].time)}',
          colorsAndIcons[i % colorsAndIcons.length].$2,
          colorsAndIcons[i % colorsAndIcons.length].$1,
        ),
      );
    }
    if (items.isEmpty) {
      items.add(
        _TimelineItem(
          'ثبت پرونده',
          data.caseNumber,
          IconsaxPlusLinear.user_add,
          _ColorType.cyan,
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final timeline = _timeline;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitleBar(
            icon: IconsaxPlusLinear.clock_1,
            title: 'آخرین فعالیت‌ها',
            color: p.info,
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < timeline.length; i++)
            _TimelineRow(
              item: timeline[i],
              isLast: i == timeline.length - 1,
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item, required this.isLast});
  final _TimelineItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (item.colorType) {
      _ColorType.cyan => p.cyan,
      _ColorType.blue => p.blue,
      _ColorType.purple => p.purple,
      _ColorType.orange => p.orange,
      _ColorType.red => p.red,
      _ColorType.green => p.green,
    };
    return CaseDetailTimelineTile(
      title: item.title,
      subtitle: item.date,
      icon: item.icon,
      color: color,
      isLast: isLast,
    );
  }
}

// ============================================================
// ?? ????? ????? ?????? ?????? ????????
// ============================================================

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({
    required this.icon,
    required this.title,
    this.color,
    required this.children,
  });
  final IconData icon;
  final String title;
  final Color? color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primary500;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(CaseDetailTokens.rLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseDetailSectionHeader(
            icon: icon,
            title: title,
            color: c,
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRowTile extends StatelessWidget {
  const _InfoRowTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                height: 1.5,
                color: p.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ?? ????? ?????? ?????? (??????/?????????)
// ============================================================

/// ??????? ???? ??????
const List<String> _profileNumberKeys = [
  'height',
  'weight',
  'brother_count',
  'sister_count',
  'mahr_min_sekkeh',
  'mahr_max_sekkeh',
];

/// ??????? ??????? ?????? ??????
const List<String> _profileTextareaKeys = [
  'exemption_description',
  'beauty_description',
  'specific_disease_description',
  'disability_description',
  'thalassemia_type',
  'surgery_description',
  'substance_recovery_description',
  'family_substance_recovery_description',
  'ceremony_notes',
  'hobby_other',
];

/// گزینه‌های فارسی برای فیلدهای چندانتخابی مشخصات
const Map<String, List<(String, String)>> _profileMultiOptions = {
  'substance_use': [
    ('none', 'هیچکدام'), ('cigarette', 'سیگار'), ('hookah', 'قلیان'),
    ('vape', 'ویپ'), ('alcohol', 'الکل'), ('drugs', 'مواد مخدر و روان‌گردان'),
    ('recovered', 'ترک کرده'),
  ],
  'family_substance_use': [
    ('none', 'هیچکدام'), ('cigarette', 'سیگار'), ('hookah', 'قلیان'),
    ('vape', 'ویپ'), ('alcohol', 'الکل'), ('drugs', 'مواد مخدر و روان‌گردان'),
    ('recovered', 'ترک کرده'),
  ],
  'hobbies': [
    ('reading', 'کتابخوانی'), ('cinema', 'سینما و سریال'), ('documentaries', 'تماشای مستند'),
    ('music', 'موسیقی'), ('playingInstrument', 'نواختن ساز'), ('sports', 'ورزش'),
    ('watchingSports', 'تماشای مسابقات'), ('nature', 'طبیعت‌گردی'), ('travel', 'سفر'),
    ('cooking', 'آشپزی'), ('handicrafts', 'صنایع دستی'), ('photography', 'عکاسی'),
    ('gaming', 'بازی‌های رایانه‌ای'), ('boardGames', 'بازی‌های فکری'), ('pets', 'حیوانات خانگی'),
    ('plants', 'پرورش گیاهان'), ('charity', 'کارهای خیریه'), ('religiousCeremonies', 'مراسم مذهبی'),
    ('culturalSocial', 'فعالیت فرهنگی'), ('socialMedia', 'فضای مجازی'), ('learning', 'یادگیری مهارت'),
    ('entrepreneurship', 'کارآفرینی'), ('other', 'سایر'),
  ],
  'social_media_platforms': [
    ('instagram', 'اینستاگرام'), ('telegram', 'تلگرام'), ('whatsapp', 'واتساپ'),
    ('ita', 'ایتا/سروش/بله/روبیکا'), ('twitter', 'توییتر'), ('linkedin', 'لینکدین'),
    ('other', 'سایر'),
  ],
};

/// ????? ?? ???? ???? ?????? (????? ?? ??????? ??????)
class _FieldSpec {
  final String key;
  final String label;
  final String type; // select | multi | importance | range | number | text | textarea
  final String endpoint; // profile | priority
  final List<(String, String)> options;
  final String? minKey;
  final String? maxKey;
  final String? numberKey;
  final String? importanceKey;

  const _FieldSpec({
    required this.key,
    required this.label,
    required this.type,
    required this.endpoint,
    this.options = const [],
    this.minKey,
    this.maxKey,
    this.numberKey,
    this.importanceKey,
  });
}

/// ساخت spec برای فیلدهای مشخصات فردی (با رعایت جنسیت)
List<_FieldSpec> _profileEditSpecs(_CaseData data) {
  final specs = <_FieldSpec>[];
  for (final f in data.profileFields) {
    final labels = _profileValueLabels[f.key];
    final String type;
    if (_profileNumberKeys.contains(f.key)) {
      type = 'number';
    } else if (_profileTextareaKeys.contains(f.key)) {
      type = 'textarea';
    } else if (_profileMultiOptions.containsKey(f.key)) {
      type = 'multi';
    } else if (labels != null) {
      type = 'select';
    } else {
      type = 'text';
    }
    specs.add(
      _FieldSpec(
        key: f.key,
        label: f.label,
        type: type,
        endpoint: 'profile',
        options: _profileMultiOptions[f.key] ??
            (labels?.entries.map((e) => (e.key, e.value)).toList() ??
                const []),
      ),
    );
  }
  return specs;
}

/// ساخت spec برای اولویت‌های همسر (با رعایت جنسیت)
List<_FieldSpec> _priorityEditSpecs(_CaseData data) {
  return data.priorityGroups.map((g) {
    final type = switch (g.type) {
      'range' => 'range',
      'number' => 'number',
      'multi' => 'multi',
      _ => 'select',
    };
    return _FieldSpec(
      key: g.field,
      label: g.title,
      type: type,
      endpoint: 'priority',
      options: g.options.map((o) => (o.id, o.title)).toList(),
      minKey: '${g.field}_min',
      maxKey: '${g.field}_max',
      numberKey: '${g.field}_min',
      importanceKey: _importanceFieldMap[g.field] ?? '${g.field}_importance',
    );
  }).toList();
}

/// مقدار خام فعلی یک فیلد (برای نمایش در دیالوگ)
String _currentValueOf(_CaseData data, _FieldSpec s) {
  if (s.endpoint == 'mediator' ||
      s.endpoint == 'counselor' ||
      s.endpoint == 'clinical') {
    final src = _assessmentSource(data, s.endpoint);
    final v = src[s.key];
    if (v is List) return v.map((e) => e.toString()).join(',');
    return v?.toString() ?? '';
  }
  final extra = data.extra;
  if (s.endpoint == 'priority' && (s.type == 'range' || s.type == 'number')) {
    final a = extra[s.minKey];
    final b = extra[s.maxKey];
    return '${a is num ? a : ''}|${b is num ? b : ''}';
  }
  final v = s.type == 'importance' ? extra[s.importanceKey] : extra[s.key];
  if (v is List) return v.map((e) => e.toString()).join(',');
  return v?.toString() ?? '';
}

/// ???? ?????? ?? ??????? (????/?????/??????)
Map<String, dynamic> _assessmentSource(_CaseData data, String endpoint) {
  switch (endpoint) {
    case 'mediator':
      return data.mediatorAssessment ?? const {};
    case 'counselor':
      return data.counselorAssessment ?? const {};
    case 'clinical':
      return data.clinicalDecision ?? const {};
    default:
      return const {};
  }
}

// ============================================================
// ?? ?????? ?????? ?? ??? ?????? (???? ????)
// ============================================================

/// ????? ????? ???? ?? spec (?? ???? ???? ?????? / ???? ??????)
IconData _specDialogIcon(_CaseData data, _FieldSpec s) {
  if (s.endpoint == 'priority') {
    for (final g in data.priorityGroups) {
      if (g.field == s.key) return g.icon;
    }
    return Icons.rule_rounded;
  }
  return _profileIconOf(s.key);
}

/// ?????? ????? ?????????? ?????? (????? ????? + ????? + ????? + ???????)
class _PreviewEditDialog extends StatelessWidget {
  const _PreviewEditDialog({
    required this.icon,
    required this.title,
    required this.child,
    this.actions,
  });
  final IconData icon;
  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: p.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 600),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.primary500.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 20, color: p.primary500),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.onSurface,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: p.surfaceContainerLow,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: p.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(child: child),
                ),
                if (actions != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// دکمه‌های انصراف/ذخیره مشترک
class _PreviewDialogActions extends StatelessWidget {
  const _PreviewDialogActions({
    required this.onCancel,
    required this.onSave,
  });
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: onCancel,
          child: Text(
            'انصراف',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: onSave,
          style: FilledButton.styleFrom(
            backgroundColor: p.primary500,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'ثبت',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// ???? ?????? ?????????? (???????? ?????? ????? ??????)
class _PreviewOptionRow extends StatelessWidget {
  const _PreviewOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? p.primary500.withValues(alpha: 0.1)
              : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.primary500 : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: p.primary500),
          ],
        ),
      ),
    );
  }
}

/// ???? ?????? ??????????? (??????? ??? ??)
class _PreviewMultiRow extends StatelessWidget {
  const _PreviewMultiRow({
    required this.label,
    required this.selected,
    required this.onChanged,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => onChanged(!selected),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: selected
              ? p.primary500.withValues(alpha: 0.1)
              : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.primary500 : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            Checkbox(
              value: selected,
              activeColor: p.primary500,
              visualDensity: VisualDensity.compact,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ],
        ),
      ),
    );
  }
}

/// ???? ?????? ??? ?????
class _PreviewImportanceRow extends StatelessWidget {
  const _PreviewImportanceRow({
    required this.level,
    required this.selected,
    required this.onTap,
  });
  final String level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = _priorityLevelColor(context, level);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : p.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : p.outlineVariant,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                PriorityImportance.label(level),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}

/// ???? ???? ????? ???? ?????????? ??????
class _PreviewTextField extends StatelessWidget {
  const _PreviewTextField({
    required this.controller,
    this.label,
    this.number = false,
    this.multiline = false,
  });
  final TextEditingController controller;
  final String? label;
  final bool number;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: multiline ? 5 : 1,
      autofocus: multiline,
      textAlign: multiline ? TextAlign.right : TextAlign.center,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        color: p.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          color: p.onSurfaceVariant,
        ),
        filled: true,
        fillColor: p.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primary500, width: 1.4),
        ),
      ),
    );
  }
}

/// نمایش دیالوگ ویرایش بر اساس نوع فیلد
Future<void> _editSpec(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  VoidCallback onSaved,
) async {
  final current = _currentValueOf(data, s);
  // شهر و استان (و شهر محل تولد) با انتخابگر استان/شهر همان فرم مسیر باز می‌شوند.
  if (s.endpoint == 'profile' &&
      (s.key == 'city' || s.key == 'province' || s.key == 'birth_place')) {
    await _pickProvinceCity(context, data, s, onSaved);
    return;
  }
  switch (s.type) {
    case 'select':
      await _pickOption(context, data, s, current, onSaved);
    case 'multi':
      await _pickMulti(context, data, s, current, onSaved);
    case 'importance':
      await _pickImportance(context, data, s, onSaved);
    case 'range':
      await _editRange(context, data, s, current, onSaved);
    case 'number':
      await _editNumber(context, data, s, current, onSaved);
    case 'textarea':
      await _editText(context, data, s, current, onSaved, multiline: true);
    default:
      await _editText(context, data, s, current, onSaved);
  }
}

/// انتخاب استان/شهر با همان دیالوگ فرم مسیر (ProvinceCityPicker).
/// برای «شهر محل تولد» فقط شهر، برای «استان و شهر محل سکونت» هر دو.
Future<void> _pickProvinceCity(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  VoidCallback onSaved,
) async {
  final isBirthPlace = s.key == 'birth_place';
  final currentProvince = _currentValueOf(data, _FieldSpec(
    key: 'province',
    label: 'استان',
    type: 'text',
    endpoint: 'profile',
  ));
  final currentCity = _currentValueOf(data, _FieldSpec(
    key: 'city',
    label: 'شهر',
    type: 'text',
    endpoint: 'profile',
  ));
  String? province = currentProvince.trim().isEmpty ? null : currentProvince;
  String? city;
  if (isBirthPlace) {
    city = _currentValueOf(data, s).trim().isEmpty ? null : _currentValueOf(data, s);
  } else {
    city = currentCity.trim().isEmpty ? null : currentCity;
  }

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: context.palette.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: StatefulBuilder(
              builder: (dialogContext, setDialogState) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: context.palette.primary500.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isBirthPlace
                              ? Icons.place_outlined
                              : Icons.map_outlined,
                          size: 20,
                          color: context.palette.primary500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isBirthPlace ? s.label : 'استان و شهر محل سکونت',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(dialogContext),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainerLow,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ProvinceCityPicker(
                    label: isBirthPlace ? 'شهر محل تولد' : 'استان و شهر محل سکونت',
                    icon: isBirthPlace
                        ? Icons.place_outlined
                        : Icons.map_outlined,
                    showProvince: !isBirthPlace,
                    province: province,
                    city: city,
                    onProvinceChanged: (v) => setDialogState(() => province = v),
                    onCityChanged: (v) => setDialogState(() => city = v),
                    fontSize: 14,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text(
                          'انصراف',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: context.palette.primary500,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'ثبت',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (saved != true || !context.mounted) return;

  final payload = <String, dynamic>{};
  if (isBirthPlace) {
    payload['birth_place'] = (city == null || city!.trim().isEmpty)
        ? 'None'
        : city;
  } else {
    payload['province'] =
        (province == null || province!.trim().isEmpty) ? 'None' : province;
    payload['city'] = (city == null || city!.trim().isEmpty) ? 'None' : city;
  }
  await _patchEdit(context, data, s, payload, onSaved);
}

Future<void> _pickOption(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => _PreviewEditDialog(
      icon: _specDialogIcon(data, s),
      title: s.label,
      child: Column(
        children: [
          for (final (id, label) in s.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PreviewOptionRow(
                label: label,
                selected: id == current,
                onTap: () => Navigator.pop(context, id),
              ),
            ),
        ],
      ),
    ),
  );
  if (chosen != null) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {s.key: chosen}, onSaved);
  }
}

Future<void> _pickMulti(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final selected = <String>{...current.split(',').where((e) => e.isNotEmpty)};
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => _PreviewEditDialog(
        icon: _specDialogIcon(data, s),
        title: s.label,
        actions: [
          _PreviewDialogActions(
            onCancel: () => Navigator.pop(context, false),
            onSave: () => Navigator.pop(context, true),
          ),
        ],
        child: Column(
          children: [
            for (final (id, label) in s.options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _PreviewMultiRow(
                  label: label,
                  selected: selected.contains(id),
                  onChanged: (v) => setState(() {
                    if (v) {
                      selected.add(id);
                    } else {
                      selected.remove(id);
                    }
                  }),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {s.key: selected.toList()}, onSaved);
  }
}

Future<void> _pickImportance(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  VoidCallback onSaved,
) async {
  final v = data.extra[s.importanceKey];
  final currentKey = (v == null ||
          v.toString().trim().isEmpty ||
          v.toString() == 'None')
      ? PriorityImportance.noMatter
      : v.toString();
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => _PreviewEditDialog(
      icon: Icons.flag_rounded,
      title: s.label,
      child: Column(
        children: [
          for (final level in _priorityLevelOrder
              .where((l) => l != PriorityImportance.noMatter))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PreviewImportanceRow(
                level: level,
                selected: level == currentKey,
                onTap: () => Navigator.pop(context, level),
              ),
            ),
        ],
      ),
    ),
  );
  if (chosen != null) {
    if (!context.mounted) return;
    await _patchEdit(
      context,
      data,
      s,
      {s.importanceKey!: chosen},
      onSaved,
    );
  }
}

Future<void> _editRange(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final parts = current.split('|');
  final minC = TextEditingController(text: parts.isNotEmpty ? parts[0] : '');
  final maxC = TextEditingController(text: parts.length > 1 ? parts[1] : '');
  String? errorText;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => _PreviewEditDialog(
        icon: _specDialogIcon(data, s),
        title: s.label,
        actions: [
          _PreviewDialogActions(
            onCancel: () => Navigator.pop(dialogContext, false),
            onSave: () {
              final min = int.tryParse(minC.text.trim());
              final max = int.tryParse(maxC.text.trim());
              if (minC.text.trim().isEmpty || maxC.text.trim().isEmpty) {
                setDialogState(
                    () => errorText = 'حداقل و حداکثر را وارد کنید');
                return;
              }
              if (min == null || max == null) {
                setDialogState(
                    () => errorText = 'مقدار واردشده باید عددی باشد');
                return;
              }
              if (min < 0 || max < 0) {
                setDialogState(
                    () => errorText = 'مقدار نمی‌تواند منفی باشد');
                return;
              }
              if (max < min) {
                setDialogState(
                    () => errorText = 'حداکثر باید بزرگ‌تر یا مساوی حداقل باشد');
                return;
              }
              Navigator.pop(dialogContext, true);
            },
          ),
        ],
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _PreviewTextField(
                    controller: minC,
                    label: 'حداقل',
                    number: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PreviewTextField(
                    controller: maxC,
                    label: 'حداکثر',
                    number: true,
                  ),
                ),
              ],
            ),
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 14, color: context.palette.error),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: context.palette.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {
      s.minKey!: minC.text.trim(),
      s.maxKey!: maxC.text.trim(),
    }, onSaved);
  }
}

Future<void> _editNumber(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  String current,
  VoidCallback onSaved,
) async {
  final c = TextEditingController(text: current);
  String? errorText;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => _PreviewEditDialog(
        icon: _specDialogIcon(data, s),
        title: s.label,
        actions: [
          _PreviewDialogActions(
            onCancel: () => Navigator.pop(dialogContext, false),
            onSave: () {
              final err = _validateNumberField(s, c.text.trim());
              if (err != null) {
                setDialogState(() => errorText = err);
                return;
              }
              Navigator.pop(dialogContext, true);
            },
          ),
        ],
        child: Column(
          children: [
            _PreviewTextField(controller: c, number: true),
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 14, color: context.palette.error),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: context.palette.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {
      s.key: int.tryParse(c.text.trim()) ?? -1,
    }, onSaved);
  }
}

/// اعتبارسنجی فیلدهای عددی مشخصات مطابق قوانین فرم مسیر.
String? _validateNumberField(_FieldSpec s, String value) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null) {
    return 'لطفاً یک مقدار عددی وارد کنید';
  }
  switch (s.key) {
    case 'height':
      if (parsed < 100 || parsed > 250) {
        return 'قد باید بین ۱۰۰ تا ۲۵۰ سانتی‌متر باشد';
      }
    case 'weight':
      if (parsed < 30 || parsed > 250) {
        return 'وزن باید بین ۳۰ تا ۲۵۰ کیلوگرم باشد';
      }
    case 'brother_count':
    case 'sister_count':
      if (parsed < 0) return 'تعداد نمی‌تواند منفی باشد';
    case 'mahr_min_sekkeh':
    case 'mahr_max_sekkeh':
      if (parsed < 0) return 'مهریه نمی‌تواند منفی باشد';
  }
  return null;
}

Future<void> _editText(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  String current,
  VoidCallback onSaved, {
  bool multiline = false,
}) async {
  final c = TextEditingController(text: current == '|' ? '' : current);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => _PreviewEditDialog(
      icon: _specDialogIcon(data, s),
      title: s.label,
      actions: [
        _PreviewDialogActions(
          onCancel: () => Navigator.pop(context, false),
          onSave: () => Navigator.pop(context, true),
        ),
      ],
      child: _PreviewTextField(controller: c, multiline: multiline),
    ),
  );
  if (ok == true) {
    final v = c.text.trim();
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {s.key: v.isEmpty ? 'None' : v}, onSaved);
  }
}

/// ????? ?? ?????? (???????/??????/???????) ? ??? ???????? ????????
Future<void> _patchEdit(
  BuildContext context,
  _CaseData data,
  _FieldSpec s,
  Map<String, dynamic> payload,
  VoidCallback onSaved,
) async {
  try {
    final api = ApiClient();
    // ویرایش مشخصات/اولویت توسط خود متقاضی مستقیم ذخیره نمی‌شود؛
    // برای واسط درخواست ارسال می‌شود.
    if (data.isOwnCase &&
        (s.endpoint == 'profile' || s.endpoint == 'priority')) {
      if (data.hasPendingEdit(s.endpoint)) {
        if (context.mounted) {
          ToastService().showErrorGlobal(
            'درخواست ویرایش قبلی هنوز در انتظار تایید واسط است.',
          );
        }
        return;
      }
      await api.dio.post(
        'matchmaking/my-case/edit-requests/',
        data: {'scope': s.endpoint, ...payload},
      );
      if (context.mounted) {
        ToastService().showSuccessGlobal('درخواست ویرایش ارسال شد');
      }
      onSaved();
      return;
    }

    final String path;
    final Map<String, dynamic> body;
    final String method;
    switch (s.endpoint) {
      case 'mediator':
        path = 'matchmaking/cases/${data.caseId}/mediator-assessment/';
        body = payload;
        method = 'put';
        break;
      case 'counselor':
        path = 'matchmaking/cases/${data.caseId}/counselor-assessment/';
        body = payload;
        method = 'put';
        break;
      case 'clinical':
        path = 'matchmaking/cases/${data.caseId}/clinical-decision/';
        body = payload;
        method = 'post';
        break;
      case 'psychiatrist':
        path = 'matchmaking/cases/${data.caseId}/psychiatric-referrals/';
        body = payload;
        method = 'post';
        break;
      case 'profile':
        path = 'customers/admin-profile/';
        body = {...payload, 'customer_id': data.customer['id']};
        method = 'patch';
        break;
      default: // priority
        path = 'customers/admin-priority/';
        body = {...payload, 'customer_id': data.customer['id']};
        method = 'patch';
        break;
    }
    switch (method) {
      case 'put':
        await api.dio.put(path, data: body);
        break;
      case 'post':
        if (s.endpoint == 'clinical') {
          final center =
              Provider.of<CenterProvider>(context, listen: false);
          await api.dio.post(
            path,
            data: body,
            queryParameters: {
              'center_id': center.centerId,
              'region_id': center.regionId,
            },
          );
        } else {
          await api.dio.post(path, data: body);
        }
        break;
      default:
        await api.dio.patch(path, data: body);
        break;
    }
    if (context.mounted) ToastService().showSuccessGlobal('ذخیره شد');
    onSaved();
  } catch (e) {
    if (context.mounted) ToastService().showErrorGlobal('خطا در ذخیره‌سازی');
  }
}

/// ترتیب نمایش سطوح اهمیت (برای انتخابگر اهمیت)
const List<String> _priorityLevelOrder = [
  PriorityImportance.redline,
  PriorityImportance.important,
  PriorityImportance.moderate,
  PriorityImportance.low,
  PriorityImportance.noMatter,
];

/// کلید خام اهمیت یک گروه اولویت
String _importanceKeyOf(_CaseData data, PriorityGroup g) {
  final v = data.extra[data.importanceFieldOf(g.field)];
  if (v == null || v.toString().trim().isEmpty || v.toString() == 'None') {
    return PriorityImportance.noMatter;
  }
  return v.toString();
}

// ============================================================
// ?? ????????? ??????? ?????? ????
// ============================================================

class _PersonalCategory {
  const _PersonalCategory(this.id, this.title, this.icon);
  final String id;
  final String title;
  final IconData icon;
}

const String _catPerson = 'person';
const String _catAppearance = 'appearance';
const String _catJob = 'job';
const String _catEducation = 'education';
const String _catBeliefs = 'beliefs';
const String _catHealth = 'health';
const String _catFamily = 'family';
const String _catAttitude = 'attitude';
const String _catHobbies = 'hobbies';
const String _catOther = 'other';

const List<_PersonalCategory> _personalCategories = [
_PersonalCategory(_catPerson, 'مشخصات فردی', Icons.person_outline_rounded),
_PersonalCategory(_catAppearance, 'ویژگی‌های ظاهری', Icons.face_rounded),
  _PersonalCategory(_catJob, 'وضعیت شغلی و مالی', Icons.work_outline_rounded),
_PersonalCategory(_catEducation, 'تحصیلات', Icons.school_outlined),
_PersonalCategory(_catBeliefs, 'باورها و سبک دینداری', Icons.mosque_outlined),
_PersonalCategory(_catHealth, 'سلامت جسمی و روحی', Icons.health_and_safety_outlined),
_PersonalCategory(_catFamily, 'اطلاعات خانوادگی', Icons.family_restroom_rounded),
_PersonalCategory(_catAttitude, 'نگرش به زندگی مشترک', Icons.favorite_outline_rounded),
_PersonalCategory(_catHobbies, 'سرگرمی‌ها و علایق', Icons.interests_outlined),
_PersonalCategory(_catOther, 'سایر', Icons.more_horiz_rounded),
];

/// نگاشت کلید فیلد مشخصات به دسته‌بندی
const Map<String, String> _profileFieldCategory = {
  // مشخصات فردی
  'birth_place': _catPerson,
  'father_name': _catPerson,
  'province': _catPerson,
  'city': _catPerson,
  'neighborhood': _catPerson,
  'address': _catPerson,
  'military_status': _catPerson,
  'exemption_description': _catPerson,
  'marital_status': _catPerson,
  'children_count': _catPerson,
  'national_id': _catPerson,
  'phone': _catPerson,
  'phone_secondary': _catPerson,
  'home_phone': _catPerson,
  // تحصیلات
  'education_level': _catEducation,
  'education_field': _catEducation,
  'education_group': _catEducation,
  'education_status': _catEducation,
  'university_name': _catEducation,
  'university_type': _catEducation,
  'further_study': _catEducation,
  // شغل و مالی
  'employment_status': _catJob,
  'job_title': _catJob,
  'job_category': _catJob,
  'employment_sector': _catJob,
  'employment_type': _catJob,
  'work_location': _catJob,
  'work_shift': _catJob,
  'work_hours': _catJob,
  'workplace_gender': _catJob,
  'income_range': _catJob,
  'car_ownership': _catJob,
  'house_ownership': _catJob,
  // ظاهری
  'height': _catAppearance,
  'weight': _catAppearance,
  'skin_tone': _catAppearance,
  'hair_color': _catAppearance,
  'eye_color': _catAppearance,
  'beauty_procedure': _catAppearance,
  'beauty_description': _catAppearance,
  // باورها و سبک دینداری
  'religion': _catBeliefs,
  'religiosity_level': _catBeliefs,
  'prayer_status': _catBeliefs,
  'fasting_status': _catBeliefs,
  'khoms_practice': _catBeliefs,
  'religious_events': _catBeliefs,
  'hijab_style': _catBeliefs,
  'makeup': _catBeliefs,
  'sex_relationships': _catBeliefs,
  'sex_family_relationships': _catBeliefs,
  'music_attitude': _catBeliefs,
  'velayat_faqih': _catBeliefs,
  'political_orientation': _catBeliefs,
  'political_events': _catBeliefs,
  // سلامت جسمی و روحی
  'health_status': _catHealth,
  'specific_disease_description': _catHealth,
  'disability_description': _catHealth,
  'thalassemia_type': _catHealth,
  'fertility_status': _catHealth,
  'major_surgery': _catHealth,
  'surgery_description': _catHealth,
  'substance_use': _catHealth,
  'sport_activity': _catHealth,
  'social_media_usage': _catHealth,
  'travel_frequency': _catHealth,
  // اطلاعات خانوادگی
  'ethnicity': _catFamily,
  'father_origin': _catFamily,
  'mother_origin': _catFamily,
  'father_education': _catFamily,
  'mother_education': _catFamily,
  'father_job': _catFamily,
  'mother_job': _catFamily,
  'parent_status': _catFamily,
  'brother_count': _catFamily,
  'sister_count': _catFamily,
  'birth_order': _catFamily,
  'family_province': _catFamily,
  'family_city': _catFamily,
  'family_wealth': _catFamily,
  'religious_family': _catFamily,
  'divorce_in_family': _catFamily,
  'family_substance_use': _catFamily,
  // نگرش به زندگی مشترک
  'gender_roles': _catAttitude,
  'housework_division': _catAttitude,
  'decision_making': _catAttitude,
  'inlaw_relation': _catAttitude,
  'residence_preference': _catAttitude,
  'living_with_inlaws': _catAttitude,
  'ideal_children': _catAttitude,
  // سرگرمی‌ها و علایق
  'hobbies': _catHobbies,
  // سایر
  'people_say': _catOther,
  'migration_plan': _catOther,
  'emergency_relocation': _catOther,
  'wedding_dowry': _catOther,
  'mahr_min_sekkeh': _catOther,
  'mahr_max_sekkeh': _catOther,
  'ceremony_notes': _catOther,
  'men_dress': _catOther,
};

String _profileCategoryOf(String key) =>
    _profileFieldCategory[key] ?? _catOther;

/// آیکون مناسب برای هر فیلد مشخصات
IconData _profileIconOf(String key) {
  switch (key) {
    case 'birth_place':
      return Icons.place;
    case 'father_name':
      return Icons.person;
    case 'province':
      return Icons.map_outlined;
    case 'city':
      return Icons.location_city;
    case 'neighborhood':
      return Icons.home_outlined;
    case 'address':
      return Icons.home;
    case 'military_status':
      return Icons.shield_outlined;
    case 'exemption_description':
      return Icons.description_outlined;
    case 'marital_status':
      return Icons.favorite_border;
    case 'children_count':
      return Icons.child_care;
    case 'national_id':
      return Icons.badge_outlined;
    case 'phone':
      return Icons.phone_outlined;
    case 'phone_secondary':
      return Icons.phone_iphone;
    case 'home_phone':
      return Icons.phone_in_talk_outlined;
    case 'education_level':
      return Icons.school;
    case 'education_field':
      return Icons.menu_book_outlined;
    case 'education_group':
      return Icons.category_outlined;
    case 'education_status':
      return Icons.task_alt;
    case 'university_name':
      return Icons.account_balance;
    case 'university_type':
      return Icons.domain;
    case 'further_study':
      return Icons.trending_up;
    case 'employment_status':
      return Icons.work_outline;
    case 'job_title':
      return Icons.work;
    case 'job_category':
      return Icons.category_outlined;
    case 'employment_sector':
      return Icons.business;
    case 'employment_type':
      return Icons.description_outlined;
    case 'work_location':
      return Icons.location_on_outlined;
    case 'work_shift':
      return Icons.schedule;
    case 'work_hours':
      return Icons.access_time;
    case 'workplace_gender':
      return Icons.group_outlined;
    case 'income_range':
      return Icons.payments;
    case 'car_ownership':
      return Icons.directions_car;
    case 'house_ownership':
      return Icons.home;
    case 'height':
      return Icons.height;
    case 'weight':
      return Icons.monitor_weight;
    case 'skin_tone':
      return Icons.palette_outlined;
    case 'hair_color':
      return Icons.brush_outlined;
    case 'eye_color':
      return Icons.visibility_outlined;
    case 'beauty_procedure':
      return Icons.spa_outlined;
    case 'beauty_description':
      return Icons.notes_rounded;
    case 'religion':
      return Icons.mosque;
    case 'religiosity_level':
      return Icons.self_improvement;
    case 'prayer_status':
      return Icons.access_time;
    case 'fasting_status':
      return Icons.restaurant;
    case 'khoms_practice':
      return Icons.savings_outlined;
    case 'religious_events':
      return Icons.event_available;
    case 'hijab_style':
      return Icons.checkroom;
    case 'makeup':
      return Icons.face_retouching_natural;
    case 'sex_relationships':
      return Icons.people_outline;
    case 'sex_family_relationships':
      return Icons.family_restroom;
    case 'music_attitude':
      return Icons.music_note;
    case 'velayat_faqih':
      return Icons.gavel;
    case 'political_orientation':
      return Icons.how_to_vote;
    case 'political_events':
      return Icons.campaign;
    case 'health_status':
      return Icons.health_and_safety;
    case 'specific_disease_description':
      return Icons.medical_information_outlined;
    case 'disability_description':
      return Icons.accessible;
    case 'thalassemia_type':
      return Icons.bloodtype;
    case 'fertility_status':
      return Icons.pregnant_woman;
    case 'major_surgery':
      return Icons.local_hospital;
    case 'surgery_description':
      return Icons.notes_rounded;
    case 'substance_use':
      return Icons.smoking_rooms;
    case 'sport_activity':
      return Icons.sports_soccer;
    case 'social_media_usage':
      return Icons.camera_alt_outlined;
    case 'travel_frequency':
      return Icons.flight_takeoff;
    case 'ethnicity':
      return Icons.emoji_people;
    case 'father_origin':
      return Icons.people_outline;
    case 'mother_origin':
      return Icons.people_outline;
    case 'father_education':
      return Icons.school_outlined;
    case 'mother_education':
      return Icons.school_outlined;
    case 'father_job':
      return Icons.work_outline;
    case 'mother_job':
      return Icons.work_outline;
    case 'parent_status':
      return Icons.family_restroom;
    case 'brother_count':
      return Icons.man;
    case 'sister_count':
      return Icons.woman;
    case 'birth_order':
      return Icons.format_list_numbered;
    case 'family_province':
      return Icons.map_outlined;
    case 'family_city':
      return Icons.location_city;
    case 'family_wealth':
      return Icons.account_balance_wallet;
    case 'religious_family':
      return Icons.mosque_outlined;
    case 'divorce_in_family':
      return Icons.heart_broken;
    case 'family_substance_use':
      return Icons.smoke_free;
    case 'gender_roles':
      return Icons.people_outline;
    case 'housework_division':
      return Icons.cleaning_services;
    case 'decision_making':
      return Icons.handshake_outlined;
    case 'inlaw_relation':
      return Icons.family_restroom_rounded;
    case 'residence_preference':
      return Icons.home_work;
    case 'living_with_inlaws':
      return Icons.groups;
    case 'ideal_children':
      return Icons.child_friendly;
    case 'hobbies':
      return Icons.interests;
    case 'people_say':
      return Icons.chat_bubble_outline;
    case 'migration_plan':
      return Icons.flight;
    case 'emergency_relocation':
      return Icons.warning_amber;
    case 'wedding_dowry':
      return Icons.card_giftcard;
    case 'mahr_min_sekkeh':
      return Icons.monetization_on;
    case 'mahr_max_sekkeh':
      return Icons.monetization_on;
    case 'ceremony_notes':
      return Icons.event_note;
    case 'men_dress':
      return Icons.checkroom;
    default:
      return Icons.badge_outlined;
  }
}

/// بخش بازشونده یک دسته‌بندی از فیلدهای مشخصات
class _PersonalCategorySection extends StatelessWidget {
  const _PersonalCategorySection({
    required this.icon,
    required this.title,
    required this.initiallyExpanded,
    required this.children,
  });
  final IconData icon;
  final String title;
  final bool initiallyExpanded;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          shape: const Border(),
          collapsedShape: const Border(),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          iconColor: p.onSurfaceVariant,
          collapsedIconColor: p.onSurfaceVariant,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.primary500.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: p.primary500),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: p.onSurface,
            ),
          ),
          children: children,
        ),
      ),
    );
  }
}

/// ترکیب دوتایی دسته‌بندی‌های مشخصات فردی در یک ردیف
const List<({String title, IconData icon, List<String> ids})>
    _mergedPersonalCategories = [
  (
    title: 'مشخصات فردی و ظاهری',
    icon: Icons.person_outline_rounded,
    ids: [_catPerson, _catAppearance],
  ),
  (
    title: 'تحصیلات و وضعیت شغلی و مالی',
    icon: Icons.school_outlined,
    ids: [_catEducation, _catJob],
  ),
  (
    title: 'باورها و سلامت',
    icon: Icons.mosque_outlined,
    ids: [_catBeliefs, _catHealth],
  ),
  (
    title: 'اطلاعات خانوادگی و نگرش زندگی مشترک',
    icon: Icons.family_restroom_rounded,
    ids: [_catFamily, _catAttitude],
  ),
  (
    title: 'سرگرمی‌ها و سایر',
    icon: Icons.interests_outlined,
    ids: [_catHobbies, _catOther],
  ),
];

List<Map<String, dynamic>> _caseDocuments(_CaseData data) {
  final raw = data.raw['documents'];
  return [
    for (final e in (raw is List ? raw : const []))
      if (e is Map<String, dynamic>) e,
  ];
}

String? _documentFileUrl(Map<String, dynamic> doc) {
  final value = (doc['file_url'] ?? doc['fileUrl'] ?? doc['file'])?.toString() ?? '';
  return MediaUrl.resolve(value);
}

Map<String, dynamic>? _uploadedDocument(dynamic raw) {
  dynamic body = raw;
  if (body is Map && body['data'] is Map) body = body['data'];
  if (body is! Map) return null;
  final map = Map<String, dynamic>.from(body);
  if (map.containsKey('id') || map.containsKey('file_url') || map.containsKey('file')) {
    return map;
  }
  return null;
}

String? _casePhotoUrl(_CaseData data) {
  final photo = data.extra['photo'];
  if (photo is String && photo.trim().isNotEmpty) {
    return MediaUrl.resolve(photo);
  }
  return null;
}

bool _documentIsImage(Map<String, dynamic> doc) {
  final filePart = (doc['file'] ?? doc['file_url'] ?? '').toString();
  final ext = filePart.split('.').last.toLowerCase();
  return const ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
}

/// ردیف «مدارک و تصاویر» — اولین ردیف تب مشخصات فردی
class _DocumentsCategorySection extends StatefulWidget {
  const _DocumentsCategorySection({required this.data});
  final _CaseData data;

  @override
  State<_DocumentsCategorySection> createState() =>
      _DocumentsCategorySectionState();
}

class _DocumentsCategorySectionState extends State<_DocumentsCategorySection> {
  static const List<({String key, String title, String docType})> _allPhotoSlots = [
    (key: 'profile', title: 'عکس پروفایل', docType: 'photo'),
    (key: 'national_id', title: 'کارت ملی', docType: 'national_id'),
    (key: 'birth_certificate_1', title: 'شناسنامه صفحه ۱', docType: 'birth_certificate'),
    (key: 'birth_certificate_2', title: 'شناسنامه صفحه ۲', docType: 'birth_certificate'),
  ];

  List<({String key, String title, String docType})> get _photoSlots {
    if (widget.data.profilePhotoAllowed) return _allPhotoSlots;
    return _allPhotoSlots.where((s) => s.key != 'profile').toList();
  }

  List<Map<String, dynamic>> get _docs => _caseDocuments(widget.data);
  bool get _isOwn => widget.data.isOwnCase;

  /// نگاشت هر خانهٔ عکس به مدرک مربوطه (بر اساس نوع سند).
  Map<String, Map<String, dynamic>> _slotDocs() {
    final map = <String, Map<String, dynamic>>{};
    final birthCerts =
        _docs.where((d) => (d['document_type'] ?? '').toString() == 'birth_certificate').toList();
    final profile = widget.data.profilePhotoAllowed
        ? _docs
            .where((d) => (d['document_type'] ?? '').toString() == 'photo')
            .toList()
        : const <Map<String, dynamic>>[];
    final national = _docs
        .where((d) => (d['document_type'] ?? '').toString() == 'national_id')
        .toList();
    if (profile.isNotEmpty) map['profile'] = profile.first;
    if (national.isNotEmpty) map['national_id'] = national.first;
    if (birthCerts.isNotEmpty) {
      map['birth_certificate_1'] = birthCerts.first;
      if (birthCerts.length > 1) map['birth_certificate_2'] = birthCerts[1];
    }
    return map;
  }

  List<Map<String, dynamic>> _otherDocs() {
    return _docs
        .where((d) => !const ['photo', 'national_id', 'birth_certificate']
            .contains((d['document_type'] ?? '').toString()))
        .toList();
  }

  Future<void> _pickAndUpload(String slotKey) async {
    final slot = _photoSlots.firstWhere((s) => s.key == slotKey);
    final picker = ImagePicker();
    final result = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (result == null || !mounted) return;
    final bytes = await result.readAsBytes();
    if (!mounted) return;

    // نمایش پیش‌نمایش موقت تا آپلود.
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final api = ApiClient();
      final caseId = widget.data.caseId;
      final String path;
      if (_isOwn) {
        path = 'matchmaking/my-case/documents/upload/';
      } else if (caseId != null) {
        path = 'matchmaking/cases/$caseId/documents/create/';
      } else {
        if (mounted) {
          Navigator.of(context).pop();
          ToastService().showError(context, 'شناسه پرونده یافت نشد');
        }
        return;
      }
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: '$slotKey.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
        'document_type': slot.docType,
        'title': slot.title,
      });
      final uploadResp = await api.dio.post(path, data: formData);
      if (mounted) {
        Navigator.of(context).pop();
        final newDoc = _uploadedDocument(uploadResp.data);
        if (newDoc != null) {
          final docs = widget.data.raw['documents'];
          if (docs is List) {
            docs.add(newDoc);
          } else {
            widget.data.raw['documents'] = [newDoc];
          }
        }
        ToastService().showSuccess(context, '${slot.title} آپلود شد');
        setState(() {});
      }
    } catch (_) {
      if (mounted) {
        Navigator.of(context).pop();
        ToastService().showError(context, 'خطا در آپلود تصویر');
      }
    }
  }

  Future<void> _deleteDocument(Map<String, dynamic> doc) async {
    final id = doc['id'];
    final int docId;
    if (id is int) {
      docId = id;
    } else if (id is num) {
      docId = id.toInt();
    } else {
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف تصویر', style: TextStyle(fontFamily: 'Vazirmatn')),
        content: Text(
          'آیا از حذف «${_str(doc['title'])}» مطمئن هستید؟',
          style: const TextStyle(fontFamily: 'Vazirmatn'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('خیر', style: TextStyle(fontFamily: 'Vazirmatn')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف', style: TextStyle(fontFamily: 'Vazirmatn')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final api = ApiClient();
      await api.dio.delete('matchmaking/documents/$docId/delete/');
      if (mounted) {
        ToastService().showSuccess(context, 'تصویر حذف شد');
        setState(() {});
      }
    } catch (_) {
      if (mounted) ToastService().showError(context, 'خطا در حذف تصویر');
    }
  }

  @override
  Widget build(BuildContext context) {
    final slotDocs = _slotDocs();
    final otherDocs = _otherDocs();
    return _PersonalCategorySection(
      icon: Icons.folder_copy_outlined,
      title: 'مدارک و تصاویر',
      initiallyExpanded: true,
      children: [
        // شبکهٔ ۴ عکس (همیشه نمایش داده می‌شود حتی اگر خالی باشد)
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 700
                ? 4
                : constraints.maxWidth >= 500
                    ? 2
                    : 1;
            final spacing = 10.0;
            final itemWidth =
                (constraints.maxWidth - (cols - 1) * spacing) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final slot in _photoSlots)
                  SizedBox(
                    width: itemWidth,
                    child: _PhotoSlot(
                      title: slot.title,
                      url: slotDocs[slot.key] == null
                          ? null
                          : _documentFileUrl(slotDocs[slot.key]!),
                      hasDoc: slotDocs.containsKey(slot.key),
                      onTap: () => _pickAndUpload(slot.key),
                      onDelete: slotDocs[slot.key] == null
                          ? null
                          : () => _deleteDocument(slotDocs[slot.key]!),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        const Text(
          'روی هر خانه کلیک کنید تا تصویر را بارگذاری یا تغییر دهید',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11.5,
            color: Color(0xFF68738A),
          ),
        ),
        if (otherDocs.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 8),
          for (var i = 0; i < otherDocs.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _DocumentRow(doc: otherDocs[i]),
          ],
        ],
      ],
    );
  }
}

/// خانهٔ تصویر (پروفایل/کارت ملی/شناسنامه) — پیش‌نمایش یا جای خالی قابل ویرایش.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.title,
    required this.url,
    required this.hasDoc,
    required this.onTap,
    this.onDelete,
  });
  final String title;
  final String? url;
  final bool hasDoc;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Stack(
          children: [
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: double.infinity,
                height: 130,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: hasDoc
                      ? p.surfaceContainerLow
                      : p.accentContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasDoc ? p.outlineVariant : p.primary500.withValues(alpha: 0.3),
                    width: hasDoc ? 1 : 1.4,
                  ),
                ),
                child: hasDoc && url != null
                    ? CachedNetImage(
                        url!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _emptyPlaceholder(p),
                      )
                    : _emptyPlaceholder(p),
              ),
            ),
            if (hasDoc && onDelete != null)
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black54,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: p.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _emptyPlaceholder(dynamic p) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_a_photo_outlined, size: 34, color: p.primary500),
          const SizedBox(height: 6),
          Text(
            'برای آپلود کلیک کنید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              color: p.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.doc});
  final Map<String, dynamic> doc;

  Future<void> _open(BuildContext context) async {
    final url = _documentFileUrl(doc);
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null) {
      if (context.mounted) {
        ToastService().showError(context, 'فایلی برای این مدرک ثبت نشده است');
      }
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ToastService().showError(context, 'امکان باز کردن فایل وجود ندارد');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final url = _documentFileUrl(doc);
    final isImage = _documentIsImage(doc);
    final rawTitle = _str(doc['title']);
    final title = rawTitle.isNotEmpty
        ? rawTitle
        : (_str(doc['file'], fallback: 'مدرک پرونده').split('/').last);
    final type = _str(doc['document_type_display']);
    final source = _str(doc['source_display']);
    final parsed = DateHelper.parseApi(_str(doc['created_at']));
    final parts = <String>[
      if (type.isNotEmpty) type,
      if (source.isNotEmpty) source,
      if (parsed != null) DateHelper.toPersianDateTime(parsed),
    ];
    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: isImage && url != null
                  ? CachedNetImage(
                      url,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _iconBox(p.primary500),
                    )
                  : _iconBox(p.primary500),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.onSurface,
                    ),
                  ),
                  if (parts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      parts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.open_in_new_rounded, size: 15, color: p.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _iconBox(Color color) {
    final ext = (doc['file'] ?? '').toString().split('.').last.toLowerCase();
    final icon = ext == 'pdf'
        ? Icons.picture_as_pdf_outlined
        : iconForDocumentExtension(ext);
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  static IconData iconForDocumentExtension(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return Icons.image_outlined;
      case 'mp4':
      case 'mov':
      case 'avi':
        return Icons.movie_outlined;
      case 'doc':
      case 'docx':
        return Icons.article_outlined;
      default:
        return Icons.description_outlined;
    }
  }
}

class _PersonalTab extends StatelessWidget {
  const _PersonalTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final specs = _profileEditSpecs(data);
    final byCategory = <String, List<Widget>>{};
    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      final f = data.profileFields[i];
      final value = data.profileValue(f.key);
      if (value == '-') continue;
      final cat = _profileCategoryOf(f.key);
      final rows = byCategory.putIfAbsent(cat, () => []);
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 6));
      }
      rows.add(
        CaseDetailFieldTable(
          rows: [
            CaseDetailFieldRow(
              icon: _profileIconOf(f.key),
              label: f.label,
              value: value,
              onEdit: () => _editSpec(context, data, s, onSaved),
            ),
          ],
        ),
      );
    }
    final catTitles = <String, String>{
      for (final c in _personalCategories) c.id: c.title,
    };
    final sections = <Widget>[_DocumentsCategorySection(data: data)];
    for (final merged in _mergedPersonalCategories) {
      final rows = <Widget>[];
      for (final id in merged.ids) {
        final catRows = byCategory[id];
        if (catRows == null || catRows.isEmpty) continue;
        if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
            child: Text(
              catTitles[id] ?? '',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.onSurfaceVariant,
              ),
            ),
          ),
        );
        rows.addAll(catRows);
      }
      if (rows.isEmpty) continue;
      sections.add(
        _PersonalCategorySection(
          icon: merged.icon,
          title: merged.title,
          initiallyExpanded: false,
          children: rows,
        ),
      );
    }
    return SingleChildScrollView(
      child: _InfoSectionCard(
        icon: IconsaxPlusLinear.profile,
        title: 'مشخصات فردی متقاضی',
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            sections[i],
          ],
        ],
      ),
    );
  }
}

// ============================================================
// ?? ?? ????????? (????? ?????? profile_review_dynamic)
// ============================================================

/// رنگ سطح اهمیت (مطابق استایل پریویو)
Color _priorityLevelColor(BuildContext context, String level) {
  final p = context.palette;
  switch (level) {
    case PriorityImportance.redline:
      return p.error;
    case PriorityImportance.important:
      return const Color(0xFFF0A232);
    case PriorityImportance.moderate:
      return const Color(0xFF3B82F6);
    case PriorityImportance.noMatter:
      return p.onSurfaceVariant;
    default:
      return p.primary500;
  }
}

/// آیکون سطح اهمیت (مطابق استایل پریویو)
IconData _priorityLevelIcon(String level) {
  switch (level) {
    case PriorityImportance.redline:
      return Icons.block_rounded;
    case PriorityImportance.important:
      return Icons.star_half_rounded;
    case PriorityImportance.moderate:
      return Icons.tune_rounded;
    case PriorityImportance.noMatter:
      return Icons.remove_circle_outline_rounded;
    default:
      return Icons.verified_outlined;
  }
}

class _PrioritiesTab extends StatefulWidget {
  const _PrioritiesTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;
  @override
  State<_PrioritiesTab> createState() => _PrioritiesTabState();
}

class _PrioritiesTabState extends State<_PrioritiesTab> {
  static const _levels = [
    PriorityImportance.redline,
    PriorityImportance.important,
    PriorityImportance.moderate,
    PriorityImportance.low,
    PriorityImportance.noMatter,
  ];
  String _selected = PriorityImportance.redline;

  _CaseData get data => widget.data;

  List<PriorityGroup> _groupsForLevel(String level) {
    return data.filledPriorityGroups
        .where((g) => _importanceKeyOf(data, g) == level)
        .toList();
  }

  int _countFor(String level) => _groupsForLevel(level).length;

  @override
  void didUpdateWidget(_PrioritiesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ??? ?? ?????? ? ???????? ???????: ??? ??? ??????? ???? ??? ????
    // (????? ????? ???? ???? ?? ????? ????)? ?? ????? ??? ????? ???? ???????
    // ?? ?????? ?????? ???????? ???? ???.
    if (!identical(widget.data, oldWidget.data) &&
        _groupsForLevel(_selected).isEmpty) {
      for (final level in _levels) {
        if (_groupsForLevel(level).isNotEmpty) {
          _selected = level;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final groups = _groupsForLevel(_selected);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(4),
      child: CaseDetailPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CaseDetailSectionHeader(
              icon: Icons.format_list_bulleted_rounded,
              title: 'دسته‌بندی اولویت‌ها',
              color: p.warning,
            ),
            const SizedBox(height: 14),
            // نوار فیلتر سطحی — چیپ‌های کوتاه به‌جای کارت‌های بلند
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: p.surfaceContainerLow.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
                border: Border.all(color: p.divider),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    for (var i = 0; i < _levels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _buildLevelTab(context, _levels[i]),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (groups.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                decoration: BoxDecoration(
                  color: p.surfaceContainerLow.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
                  border: Border.all(color: p.divider),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 36,
                      color: p.onSurfaceVariant.withValues(alpha: 0.55),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'موردی در این دسته وجود ندارد',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._priorityRows(context, groups),
          ],
        ),
      ),
    );
  }

  /// لیست کارت‌های اولویت — یک ردیف در هر مورد
  List<Widget> _priorityRows(BuildContext context, List<PriorityGroup> groups) {
    final children = <Widget>[];
    for (var i = 0; i < groups.length; i++) {
      children.add(
        _PriorityItem(
          data: data,
          group: groups[i],
          onSaved: widget.onSaved,
        ),
      );
      if (i + 1 < groups.length) children.add(const SizedBox(height: 10));
    }
    return children;
  }

  Widget _buildLevelTab(BuildContext context, String level) {
    final isActive = _selected == level;
    final count = _countFor(level);
    final color = _priorityLevelColor(context, level);
    final icon = _priorityLevelIcon(level);
    final label = PriorityImportance.label(level);
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _selected = level),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? color.withValues(alpha: 0.12) : p.cardBackground,
            borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
            border: Border.all(
              color: isActive ? color.withValues(alpha: 0.45) : p.divider,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: isActive ? color : p.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isActive ? color : p.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive
                      ? color.withValues(alpha: 0.18)
                      : p.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                ),
                child: Text(
                  _faNum(count),
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isActive ? color : p.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityItem extends StatelessWidget {
  const _PriorityItem({
    required this.data,
    required this.group,
    required this.onSaved,
  });
  final _CaseData data;
  final PriorityGroup group;
  final VoidCallback onSaved;

  _FieldSpec? _impSpec(PriorityGroup g) {
    for (final s in _priorityEditSpecs(data)) {
      if (s.key == g.field) {
        return _FieldSpec(
          key: s.key,
          label: 'اهمیت ${s.label}',
          type: 'importance',
          endpoint: 'priority',
          importanceKey: s.importanceKey,
        );
      }
    }
    return null;
  }

  _FieldSpec? _valSpec(PriorityGroup g) {
    for (final s in _priorityEditSpecs(data)) {
      if (s.key == g.field) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final level = _importanceKeyOf(data, group);
    final color = _priorityLevelColor(context, level);
    final icon = _priorityLevelIcon(level);
    final label = PriorityImportance.label(level);
    final values = data.groupValue(group);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(group.icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.onSurface,
                  ),
                ),
                if (values != '-' && values.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: values.split('، ').map((v) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                        border: Border.all(color: p.divider),
                      ),
                      child: Text(
                        v,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.onSurface,
                        ),
                      ),
                    )).toList(),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InkWell(
                      onTap: () {
                        final spec = _impSpec(group);
                        if (spec != null) _editSpec(context, data, spec, onSaved);
                      },
                      borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                          border: Border.all(color: color.withValues(alpha: 0.32)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 14, color: color),
                            const SizedBox(width: 5),
                            Text(
                              label,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        final spec = _valSpec(group);
                        if (spec != null) _editSpec(context, data, spec, onSaved);
                      },
                      borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.cardBackground,
                          borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                          border: Border.all(color: p.primary500.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_outlined, size: 14, color: p.primary500),
                            const SizedBox(width: 4),
                            Text(
                              'ویرایش',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.primary500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ?? ?? ?????? ????????? ? ??????
// ============================================================

// ============================================================
// ?? ???? ?????? (????? ?????? couple_intro_view / _SpecCard)
// ============================================================

IconData _comparisonIconFor(String label) {
  if (label.contains('سن')) return Icons.cake_rounded;
  if (label.contains('تحصیل') || label.contains('درس')) {
    return Icons.school_rounded;
  }
  if (label.contains('شهر') || label.contains('سکونت') || label.contains('محله') || label.contains('استان')) {
    return Icons.location_on_rounded;
  }
  if (label.contains('شغل') || label.contains('کار') || label.contains('درآمد')) {
    return Icons.work_rounded;
  }
  if (label.contains('دین') || label.contains('مذهب') || label.contains('اعتقاد') || label.contains('نماز') || label.contains('حجاب')) {
    return Icons.mosque_rounded;
  }
  if (label.contains('هزینه') || label.contains('مهریه') || label.contains('صدا')) {
    return Icons.attach_money_rounded;
  }
  if (label.contains('مسکن') || label.contains('خانه')) return Icons.home_rounded;
  if (label.contains('خودرو') || label.contains('ماشین')) {
    return Icons.directions_car_rounded;
  }
  if (label.contains('قد')) return Icons.height_rounded;
  if (label.contains('وزن')) return Icons.monitor_weight_rounded;
  if (label.contains('سلامت') || label.contains('بیماری') || label.contains('جراحی') || label.contains('فرزندی')) {
    return Icons.medical_information_outlined;
  }
  if (label.contains('سیگار') || label.contains('مواد') || label.contains('قلیان') || label.contains('تدخین')) {
    return Icons.smoke_free_rounded;
  }
  if (label.contains('خانواده') || label.contains('پدر') || label.contains('مادر') || label.contains('نسب')) {
    return Icons.family_restroom_rounded;
  }
  if (label.contains('فرزند') || label.contains('بچه') || label.contains('کودک')) {
    return Icons.child_friendly_rounded;
  }
  if (label.contains('ظاهر') || label.contains('زیبا') || label.contains('چهره') || label.contains('پوست') || label.contains('مو ')) {
    return Icons.face_retouching_natural_rounded;
  }
  if (label.contains('ورزش') || label.contains('سفر') || label.contains('گردش') || label.contains('تفریح')) {
    return Icons.sports_soccer_rounded;
  }
  if (label.contains('اخلاق') || label.contains('شخصیت') || label.contains('روان')) {
    return Icons.psychology_alt_outlined;
  }
  if (label.contains('موسیقی')) return Icons.music_note_rounded;
  if (label.contains('شبکه') || label.contains('اینترنت') || label.contains('فضای مجازی')) {
    return Icons.smartphone_rounded;
  }
  if (label.contains('تطابق') || label.contains('هماهنگ')) {
    return Icons.handshake_rounded;
  }
  if (label.contains('استقلال') || label.contains('تصمیم')) {
    return Icons.balance_rounded;
  }
  return Icons.rule_rounded;
}


class _ComparisonTab extends StatelessWidget {
  const _ComparisonTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  _FieldSpec? _profileSpecFor(String pkey) {
    for (final s in _profileEditSpecs(data)) {
      if (s.key == pkey) return s;
    }
    return null;
  }

  _FieldSpec? _prioritySpecFor(String fkey) {
    for (final s in _priorityEditSpecs(data)) {
      if (s.key == fkey) return s;
    }
    return null;
  }

  _FieldSpec? _importanceSpecFor(String fkey) {
    final base = _prioritySpecFor(fkey);
    if (base == null) return null;
    return _FieldSpec(
      key: base.key,
      label: 'اهمیت ${base.label}',
      type: 'importance',
      endpoint: 'priority',
      importanceKey: _importanceFieldMap[base.key] ?? '${base.key}_importance',
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = data.compareRows;
    if (rows.isEmpty) {
      return _InfoSectionCard(
        icon: IconsaxPlusLinear.arrow_swap_horizontal,
        title: 'مقایسه اولویت‌ها و مشخصات',
        children: const [_EmptyHint('مورد قابل مقایسه‌ای ثبت نشده است.')],
      );
    }
    return SingleChildScrollView(
      child: _InfoSectionCard(
        icon: IconsaxPlusLinear.arrow_swap_horizontal,
        title: 'مقایسه اولویت‌ها و مشخصات',
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'در این بخش اولویت‌های خودِ متقاضی با مشخصات خودش مقایسه می‌شود؛ همهٔ موارد مربوط به خودِ متقاضی است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: context.palette.onSurfaceVariant,
              ),
            ),
          ),
          for (final r in rows) ...[
            _ComparisonPriorityRow(
              row: r,
              number: rows.indexOf(r) + 1,
              importance: _importanceFor(r),
              icon:
                  data.groupByField(r.fkey)?.icon ?? _comparisonIconFor(r.label),
              onEditApplicant: () {
                final spec = _profileSpecFor(r.pkey);
                if (spec != null) _editSpec(context, data, spec, onSaved);
              },
              onEditPriority: () {
                final spec = _prioritySpecFor(r.fkey);
                if (spec != null) _editSpec(context, data, spec, onSaved);
              },
              onEditImportance: () {
                final spec = _importanceSpecFor(r.fkey);
                if (spec != null) _editSpec(context, data, spec, onSaved);
              },
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  String _importanceFor(_CompareRow r) {
    final group = data.groupByField(r.fkey);
    if (group != null) {
      final imp = data.groupImportance(group);
      if (imp.isNotEmpty) return imp;
    }
    return r.importance.isNotEmpty ? r.importance : '-';
  }
}

/// کارت مقایسهٔ یک معیار — هدر + دو سلول برابر
class _ComparisonPriorityRow extends StatelessWidget {
  final _CompareRow row;
  final int number;
  final String importance;
  final IconData icon;
  final VoidCallback onEditApplicant;
  final VoidCallback onEditPriority;
  final VoidCallback onEditImportance;

  const _ComparisonPriorityRow({
    required this.row,
    required this.number,
    required this.importance,
    required this.icon,
    required this.onEditApplicant,
    required this.onEditPriority,
    required this.onEditImportance,
  });

  Color _impColor(BuildContext context) {
    final p = context.palette;
    if (importance.contains('خط قرمز')) return p.error;
    if (importance.contains('خیلی') || importance.contains('بسیار')) return p.warning;
    if (importance.contains('زیاد') || importance.contains('مهم')) return p.primary500;
    if (importance.contains('متوسط') || importance.contains('نسبتاً')) return p.success;
    if (importance.contains('کم')) return p.info;
    return p.onSurfaceVariant;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final impColor = _impColor(context);
    final priorityText = row.prioritySentence.isNotEmpty
        ? row.prioritySentence
        : row.priority;
    final specText = row.specSentence.isNotEmpty
        ? row.specSentence
        : (row.applicant == '-' ? 'شرط خاصی ثبت نشده است.' : row.applicant);

    return Container(
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Text(
                  '${_faNum(number)}.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: impColor,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: impColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: impColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    row.label,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: onEditImportance,
                  borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: impColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                      border: Border.all(color: impColor.withValues(alpha: 0.28)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_rounded, size: 11, color: impColor),
                        const SizedBox(width: 4),
                        Text(
                          importance,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: impColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: p.divider),
          Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stack = constraints.maxWidth < 700;
                final cells = [
                  _ComparisonCell(
                    icon: Icons.favorite_outline_rounded,
                    label: 'اولویت متقاضی',
                    value: priorityText,
                    onEdit: onEditPriority,
                  ),
                  _ComparisonCell(
                    icon: Icons.assignment_turned_in_outlined,
                    label: 'مشخصات خودش',
                    value: specText,
                    onEdit: onEditApplicant,
                  ),
                ];
                if (stack) {
                  return Column(
                    children: [
                      cells[0],
                      const SizedBox(height: 10),
                      cells[1],
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cells[0]),
                      const SizedBox(width: 10),
                      Expanded(child: cells[1]),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonCell extends StatelessWidget {
  const _ComparisonCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.onEdit,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rSm),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surfaceContainerLow.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(CaseDetailTokens.rSm),
            border: Border.all(color: p.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: p.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: p.primary500.withValues(alpha: 0.7),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.55,
                  color: p.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ?? ?? ????? ?????? ??????
// ============================================================

class _SmartChatTab extends StatelessWidget {
  const _SmartChatTab({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final sessions = data.aiChatSummary;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in sessions) ...[
            _buildSession(context, _mapOf(s)),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildSession(BuildContext context, Map<String, dynamic> session) {
    final p = context.palette;
    final steps = _listOf(session['steps']);
    return _InfoSectionCard(
      icon: IconsaxPlusLinear.message_programming,
      title: _str(session['title'], fallback: 'گفتگوی هوشمند'),
      color: p.info,
      children: [
        _InfoRowTile(
          label: 'آخرین گفتگو',
          value: session['updated_at'] != null
              ? DateHelper.toPersianDateTime(
                  _parseDate(session['updated_at']) ?? DateTime.now(),
                )
              : '-',
        ),
        const SizedBox(height: 8),
        for (final st in steps) ...[
          _buildStep(context, _mapOf(st)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildStep(BuildContext context, Map<String, dynamic> step) {
    final p = context.palette;
    final isValue = _str(step['step_type']) == 'value';
    final color = isValue ? p.info : p.warning;
    final label = _str(step['field_label']);
    final question = _str(step['question']);
    final selected = _str(step['selected_label']);
    final options = _listOf(step['options']);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            color.withValues(alpha: 0.10),
            p.surfaceContainerLow.withValues(alpha: 0.65),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                  border: Border.all(color: color.withValues(alpha: 0.28)),
                ),
                child: Text(
                  isValue ? 'تغییر مقدار اولویت' : 'تعیین اهمیت',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: p.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (question.isNotEmpty)
            Text(
              question,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                height: 1.7,
                color: p.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 10),
          if (options.isNotEmpty) ...[
            Text(
              'گزینه‌های نمایش داده شده:',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in options)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.cardBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.outlineVariant, width: 1),
                    ),
                    child: Text(
                      _str(_mapOf(o)['title']),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: p.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (selected.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(IconsaxPlusLinear.verify, size: 16, color: p.success),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'گزینه انتخاب شده: $selected',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// ?? ?? ?????
// ============================================================

class _SessionsTab extends StatefulWidget {
  const _SessionsTab({required this.data});
  final _CaseData data;

  @override
  State<_SessionsTab> createState() => _SessionsTabState();
}

class _SessionsTabState extends State<_SessionsTab> {
  final SessionService _sessionService = SessionService();

  bool get _isStaff {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isStaff || auth.user?.isSuperuser == true) return true;
    return auth.roles.any((r) => ['mediator','counselor','manager','secretary','clinical'].contains(r.code));
  }

  void _showCreateSessionDialog() {
    final caseId = widget.data.raw['id'];
    final int? cid = caseId is int ? caseId : (caseId is num ? caseId.toInt() : null);
    if (cid == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateSessionDialog(
        caseId: cid,
        caseNumber: widget.data.caseNumber,
        onSuccess: () {
if (mounted) ToastService().showSuccessGlobal('جلسه با موفقیت ایجاد شد');
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final cardList = <Widget>[];
    if (data.mediatorSession != null) {
      cardList.add(_buildSessionCard(
        context,
        title: 'جلسه واسط',
        icon: IconsaxPlusLinear.people,
        color: context.palette.primary500,
        session: data.mediatorSession!,
        kind: 'mediator',
      ));
    }
    if (data.counselorSession != null) {
      cardList.add(_buildSessionCard(
        context,
        title: 'جلسه مشاور',
        icon: IconsaxPlusLinear.message_question,
        color: context.palette.feat,
        session: data.counselorSession!,
        kind: 'counselor',
      ));
    }
    for (final s in data.caseSessions) {
      if (s is! Map) continue;
      final m = _mapOf(s);
      final type = _str(m['session_type_display']);
      final typeKey = _str(m['session_type']);
      final icon = switch (typeKey) {
        'mediator' => IconsaxPlusLinear.people,
        'counselor' => IconsaxPlusLinear.message_question,
        'clinical' => IconsaxPlusLinear.health,
        _ => IconsaxPlusLinear.calendar_1,
      };
      cardList.add(_buildSessionCard(
        context,
        title: 'جلسه $type',
        icon: icon,
        color: typeKey == 'clinical'
            ? context.palette.purple
            : typeKey == 'counselor'
                ? context.palette.feat
                : context.palette.primary500,
        session: m,
        kind: 'case',
      ));
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isStaff) ...[
            Align(
              alignment: Alignment.centerRight,
              child: CaseDetailActionButton(
                label: 'زمان‌بندی جلسه جدید',
                icon: Icons.add_rounded,
                color: context.palette.primary500,
                textColor: Colors.white,
                onTap: _isStaff ? _showCreateSessionDialog : null,
                compact: true,
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (cardList.isEmpty)
            _EmptyHint('جلسه‌ای برای این پرونده ثبت نشده است.')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900 ? 2 : 1;
                final rows = <List<Widget>>[];
                for (var i = 0; i < cardList.length; i += cols) {
                  rows.add(cardList.sublist(i, (i + cols > cardList.length) ? cardList.length : i + cols));
                }
                return Column(
                  children: [
                    for (var r = 0; r < rows.length; r++) ...[
                      if (r > 0) const SizedBox(height: 16),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var c = 0; c < rows[r].length; c++) ...[
                              if (c > 0) const SizedBox(width: 16),
                              Expanded(child: rows[r][c]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required Map<String, dynamic> session,
    required String kind,
  }) {
    final p = context.palette;
    final status = _str(session['status_display']);
    final statusKey = _str(session['status']);
    final heldBy = _subMap(session, 'held_by');
    final scheduled = _parseDate(session['scheduled_at']);
    final held = _parseDate(session['held_at']);
    final location = _str(session['location']);
    final note = _str(session['note']);
    final sessionId = (session['id'] is num) ? (session['id'] as num).toInt() : null;
    final isScheduled = statusKey == 'scheduled';
final roleLabel = _str(session['session_type_display'], fallback: title.replaceFirst('جلسه ', ''));

    final infoRows = <Widget>[
      if (scheduled != null || held != null)
        _SessionDateBanner(
          color: color,
          icon: isScheduled ? IconsaxPlusLinear.calendar_1 : IconsaxPlusLinear.tick_circle,
          label: isScheduled ? 'زمان جلسه' : 'برگزار شده در',
          value: DateHelper.toPersianDateTime(isScheduled ? scheduled! : held!),
        ),
      if (location.isNotEmpty)
        _SessionInfoRow(
          icon: IconsaxPlusLinear.location,
          label: 'محل جلسه',
          value: location,
        ),
      _SessionInfoRow(
        icon: IconsaxPlusLinear.profile,
        label: '$roleLabel برگزارکننده',
value: _str(heldBy['full_name'], fallback: 'نامشخص'),
      ),
      if (note.isNotEmpty)
        _SessionInfoRow(
          icon: IconsaxPlusLinear.note,
          label: 'یادداشت',
          value: note,
        ),
    ];

    final actions = (isScheduled && _isStaff && sessionId != null)
        ? [
            _SessionCardAction(
              icon: IconsaxPlusLinear.edit_2,
              label: 'ویرایش جلسه',
              color: p.primary500,
              onTap: () => _editSession(sessionId, kind, session, title),
            ),
            _SessionCardAction(
              icon: IconsaxPlusLinear.tick_circle,
              label: 'تکمیل جلسه',
              color: p.success,
              onTap: () => _completeSession(sessionId, kind),
            ),
            _SessionCardAction(
              icon: IconsaxPlusLinear.close_circle,
              label: 'لغو جلسه',
              color: p.error,
              onTap: () => _cancelSession(sessionId, kind),
            ),
          ]
        : const <_SessionCardAction>[];

    return _SessionCard(
      title: title,
      icon: icon,
      color: color,
      status: status,
      statusKey: statusKey,
      actions: actions,
      children: infoRows,
    );
  }

  /// ویرایش جلسه — همان فیلدهای دیالوگ ایجاد (زمان/محل/یادداشت)
  /// برای جلسات قدیمی (واسط/مشاور) فقط زمان قابل ویرایش است
  Future<void> _editSession(
    int sessionId,
    String kind,
    Map<String, dynamic> session,
    String title,
  ) async {
    final scheduled = _parseDate(session['scheduled_at']);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _EditSessionDialog(
        sessionId: sessionId,
        kind: kind,
        title: title,
        initialDateTime: scheduled,
        initialLocation: _str(session['location']),
        initialNote: _str(session['note']),
      ),
    );
    if (ok == true && mounted) setState(() {});
  }

  Future<void> _completeSession(int sessionId, String kind) async {
    final center = Provider.of<CenterProvider>(context, listen: false);
    String? note;
    if (kind == 'case') {
      // تکمیل جلسه متعدد پرونده نیاز به نوت/گزارش دارد
      final noteCtl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تکمیل جلسه', style: TextStyle(fontFamily: 'Vazirmatn')),
            content: TextField(
              controller: noteCtl,
              decoration: const InputDecoration(
                labelText: 'یادداشت (اجباری)',
                labelStyle: TextStyle(fontFamily: 'Vazirmatn'),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn'))),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, noteCtl.text.trim().isNotEmpty), child: const Text('تأیید', style: TextStyle(fontFamily: 'Vazirmatn'))),
            ],
          ),
        ),
      );
      if (ok != true || !mounted) return;
      note = noteCtl.text.trim();
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تکمیل جلسه', style: TextStyle(fontFamily: 'Vazirmatn')),
            content: const Text('آیا این جلسه برگزار شده و تکمیل می‌شود؟', style: TextStyle(fontFamily: 'Vazirmatn')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn'))),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأیید', style: TextStyle(fontFamily: 'Vazirmatn'))),
            ],
          ),
        ),
      );
      if (ok != true || !mounted) return;
    }
    final result = switch (kind) {
      'mediator' => await _sessionService.completeMediatorSession(
          sessionId: sessionId,
          centerId: center.centerId,
          regionId: center.regionId,
        ),
      'counselor' => await _sessionService.completeCounselorSession(
          sessionId: sessionId,
          centerId: center.centerId,
          regionId: center.regionId,
        ),
      _ => await _sessionService.completeCaseSession(
          sessionId: sessionId,
          note: note ?? '',
          centerId: center.centerId,
          regionId: center.regionId,
        ),
    };
    if (mounted) {
      if (result['success'] == true) {
        ToastService().showSuccessGlobal('جلسه با موفقیت تکمیل شد');
        setState(() {});
      } else {
        ToastService().showErrorGlobal(result['error'] as String? ?? 'خطا در تکمیل جلسه');
      }
    }
  }

  Future<void> _cancelSession(int sessionId, String kind) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لغو جلسه', style: TextStyle(fontFamily: 'Vazirmatn')),
          content: const Text('آیا از لغو این جلسه اطمینان دارید؟', style: TextStyle(fontFamily: 'Vazirmatn')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn'))),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأیید', style: TextStyle(fontFamily: 'Vazirmatn'))),
          ],
        ),
      ),
    );
    if (confirm != true || !mounted) return;
    final center = Provider.of<CenterProvider>(context, listen: false);
    final result = switch (kind) {
      'mediator' => await _sessionService.cancelMediatorSession(
          sessionId: sessionId,
          centerId: center.centerId,
          regionId: center.regionId,
        ),
      'counselor' => await _sessionService.cancelCounselorSession(
          sessionId: sessionId,
          centerId: center.centerId,
          regionId: center.regionId,
        ),
      _ => await _sessionService.cancelCaseSession(
          sessionId: sessionId,
          centerId: center.centerId,
          regionId: center.regionId,
        ),
    };
    if (mounted) {
      if (result['success'] == true) {
        ToastService().showSuccessGlobal('جلسه لغو شد');
        setState(() {});
      } else {
        ToastService().showErrorGlobal(result['error'] as String? ?? 'خطا در لغو جلسه');
      }
    }
  }
}

// ============================================================
// ?? ???? ???? (???????? - ?????????? ?? ???????? ?? ??????????)
// ============================================================

class _SessionCardAction {
  const _SessionCardAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.status,
    required this.statusKey,
    required this.children,
    this.actions = const [],
  });

  final String title;
  final IconData icon;
  final Color color;
  final String status;
  final String statusKey;
  final List<Widget> children;
  final List<_SessionCardAction> actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasActions = actions.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rLg),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, color: color),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.onSurface,
                        ),
                      ),
                    ),
                    _SessionStatusPill(label: status, statusKey: statusKey),
                  ],
                ),
                if (children.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: children,
                  ),
                ],
                if (hasActions) ...[
                  const SizedBox(height: 14),
                  Divider(height: 1, thickness: 1, color: p.divider),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in actions) _SessionActionChip(action: a),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionActionChip extends StatelessWidget {
  const _SessionActionChip({required this.action});
  final _SessionCardAction action;

  @override
  Widget build(BuildContext context) {
    final filled = action.label.contains('تکمیل');
    return InkWell(
      onTap: action.onTap,
      borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: filled ? action.color : action.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
          border: Border.all(
            color: action.color.withValues(alpha: filled ? 0.0 : 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              action.icon,
              size: 15,
              color: filled ? Colors.white : action.color,
            ),
            const SizedBox(width: 6),
            Text(
              action.label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: filled ? Colors.white : action.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionStatusPill extends StatelessWidget {
  const _SessionStatusPill({required this.label, required this.statusKey});
  final String label;
  final String statusKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final Color color;
    final IconData icon;
    switch (statusKey) {
      case 'completed':
      case 'held':
        color = p.success;
        icon = IconsaxPlusLinear.tick_circle;
      case 'cancelled':
        color = p.error;
        icon = IconsaxPlusLinear.close_circle;
      default:
        color = p.warning;
        icon = IconsaxPlusLinear.timer_1;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionDateBanner extends StatelessWidget {
  const _SessionDateBanner({
    required this.color,
    required this.icon,
    required this.label,
    required this.value,
  });
  final Color color;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rSm),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionInfoRow extends StatelessWidget {
  const _SessionInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rSm),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateSessionDialog extends StatefulWidget {
  final int caseId;
  final String caseNumber;
  final VoidCallback onSuccess;
  const _CreateSessionDialog({
    required this.caseId,
    required this.onSuccess,
    this.caseNumber = '',
  });
  @override
  State<_CreateSessionDialog> createState() => _CreateSessionDialogState();
}

class _CreateSessionDialogState extends State<_CreateSessionDialog> {
  final SessionService _sessionService = SessionService();
  DateTime? _selectedDateTime;
  final _locationCtl = TextEditingController();
  final _noteCtl = TextEditingController();
  bool _submitting = false;

  static const _sessionTypes = {
    'counselor': 'مشاور',
    'mediator': 'واسط',
    'clinical': 'بالینی',
  };
  String _selectedType = 'counselor';

  @override
  void dispose() {
    _locationCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  bool get _canSubmit => _selectedDateTime != null && !_submitting;

  Future<void> _submit() async {
    if (_selectedDateTime == null) {
ToastService().showErrorGlobal('لطفاً زمان جلسه را انتخاب کنید');
      return;
    }
    setState(() => _submitting = true);
    final center = Provider.of<CenterProvider>(context, listen: false);
    final result = await _sessionService.createCaseSession(
      caseId: widget.caseId,
      sessionType: _selectedType,
      scheduledAt: _selectedDateTime?.toIso8601String(),
      location: _locationCtl.text.trim(),
      note: _noteCtl.text.trim(),
      centerId: center.centerId,
      regionId: center.regionId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result['success'] == true) {
      widget.onSuccess();
      Navigator.pop(context);
    } else {
      ToastService().showErrorGlobal(result['error'] as String? ?? 'خطا در ایجاد جلسه');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.grey[900] : Colors.white;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: bg,
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== ??? (????? ?????? ???? ?????) =====
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primary.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'زمان‌بندی جلسه جدید',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          if (widget.caseNumber.isNotEmpty)
                            Text(
                              'پرونده ${widget.caseNumber}',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('نوع جلسه', Icons.category_rounded),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedType,
                        isExpanded: true,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          color: p.onSurface,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: p.inputBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.outline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.outline),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.primary500, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                        items: _sessionTypes.entries.map((e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value, style: const TextStyle(fontFamily: 'Vazirmatn')),
                        )).toList(),
                        onChanged: (v) { if (v != null) setState(() => _selectedType = v); },
                      ),
                      const SizedBox(height: 14),
                      MatchmakingDateField(
                        label: 'زمان جلسه',
                        icon: Icons.schedule_rounded,
                        value: _selectedDateTime,
                        onChanged: (dt) => setState(() => _selectedDateTime = dt),
                      ),
                      const SizedBox(height: 14),
                      MatchmakingFormField(
                        label: 'محل جلسه (اختیاری)',
                        icon: Icons.location_on_rounded,
                        controller: _locationCtl,
                        hint: 'مثال: دفتر مرکزی...',
                        maxLines: 1,
                      ),
                      const SizedBox(height: 14),
                      MatchmakingFormField(
                        label: 'توضیحات (اختیاری)',
                        icon: Icons.notes_rounded,
                        controller: _noteCtl,
                        hint: 'مثال: هماهنگی انجام شد...',
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // ===== ???? ??? =====
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _canSubmit ? _submit : null,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.event_available_rounded, size: 19),
                  label: const Text(
                    'ثبت جلسه',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text, IconData icon) {
    final palette = context.palette;
    return Row(
      children: [
        Icon(icon, size: 16, color: palette.primary500),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: palette.primary500,
          ),
        ),
      ],
    );
  }
}

/// دیالوگ ویرایش جلسه — دقیقاً همان فیلدهای دیالوگ ایجاد
/// (زمان جلسه / محل جلسه / توضیحات). برای جلسات قدیمی واسط و مشاور
/// که در مدلشان محل و یادداشت وجود ندارد، فقط زمان نمایش داده می‌شود.
class _EditSessionDialog extends StatefulWidget {
  final int sessionId;
  final String kind; // 'case' | 'mediator' | 'counselor'
  final String title;
  final DateTime? initialDateTime;
  final String initialLocation;
  final String initialNote;
  const _EditSessionDialog({
    required this.sessionId,
    required this.kind,
    required this.title,
    this.initialDateTime,
    this.initialLocation = '',
    this.initialNote = '',
  });
  @override
  State<_EditSessionDialog> createState() => _EditSessionDialogState();
}

class _EditSessionDialogState extends State<_EditSessionDialog> {
  final SessionService _sessionService = SessionService();
  late DateTime? _selectedDateTime = widget.initialDateTime;
  late final TextEditingController _locationCtl =
      TextEditingController(text: widget.initialLocation);
  late final TextEditingController _noteCtl =
      TextEditingController(text: widget.initialNote);
  bool _submitting = false;

  bool get _supportsLocation => true;
  bool get _canSubmit => _selectedDateTime != null && !_submitting;

  @override
  void dispose() {
    _locationCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedDateTime == null) {
      ToastService().showErrorGlobal('لطفاً زمان جلسه را انتخاب کنید');
      return;
    }
    setState(() => _submitting = true);
    final center = Provider.of<CenterProvider>(context, listen: false);
    final Map<String, dynamic> result;
    if (widget.kind == 'mediator') {
      result = await _sessionService.updateMediatorSession(
        sessionId: widget.sessionId,
        scheduledAt: _selectedDateTime!.toIso8601String(),
        location: _locationCtl.text.trim(),
        note: _noteCtl.text.trim(),
        centerId: center.centerId,
        regionId: center.regionId,
      );
    } else if (widget.kind == 'counselor') {
      result = await _sessionService.updateCounselorSession(
        sessionId: widget.sessionId,
        scheduledAt: _selectedDateTime!.toIso8601String(),
        location: _locationCtl.text.trim(),
        note: _noteCtl.text.trim(),
        centerId: center.centerId,
        regionId: center.regionId,
      );
    } else {
      result = await _sessionService.updateCaseSession(
        sessionId: widget.sessionId,
        scheduledAt: _selectedDateTime!.toIso8601String(),
        location: _locationCtl.text.trim(),
        note: _noteCtl.text.trim(),
        centerId: center.centerId,
        regionId: center.regionId,
      );
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('جلسه ویرایش شد');
      Navigator.pop(context, true);
    } else {
      ToastService().showErrorGlobal(result['error'] as String? ?? 'خطا در ویرایش جلسه');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.grey[900] : Colors.white;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: bg,
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primary.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.edit_calendar_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ویرایش جلسه',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          if (widget.title.isNotEmpty)
                            Text(
                              widget.title,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MatchmakingDateField(
                        label: 'زمان جلسه',
                        icon: Icons.schedule_rounded,
                        value: _selectedDateTime,
                        onChanged: (dt) => setState(() => _selectedDateTime = dt),
                      ),
                      if (_supportsLocation) ...[
                        const SizedBox(height: 14),
                        MatchmakingFormField(
                          label: 'محل جلسه (اختیاری)',
                          icon: Icons.location_on_rounded,
                          controller: _locationCtl,
                          hint: 'مثال: دفتر مرکزی...',
                          maxLines: 1,
                        ),
                        const SizedBox(height: 14),
                        MatchmakingFormField(
                          label: 'توضیحات (اختیاری)',
                          icon: Icons.notes_rounded,
                          controller: _noteCtl,
                          hint: 'مثال: هماهنگی انجام شد...',
                          maxLines: 3,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _canSubmit ? _submit : null,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 19),
                  label: const Text(
                    'ذخیره تغییرات',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ?? ?? ??? ????
// ============================================================

/// آیکون مناسب برای هر فیلد ارزیابی (واسط/مشاور/بالینی)
IconData _assessmentIcon(String key) {
  const map = <String, IconData>{
    'id_verification': Icons.verified_user_outlined,
    'personal_info_check': Icons.fact_check_outlined,
    'premarriage_maturities': Icons.psychology_outlined,
    'need_more_checks': Icons.warning_amber_rounded,
    'overall_report': Icons.summarize_outlined,
    'specialist_history': Icons.history_edu_outlined,
    'personality_disorders': Icons.person_outline_rounded,
    'anxiety_disorders': Icons.psychology_outlined,
    'mood_disorders': Icons.mood_outlined,
    'psychosis_disorders': Icons.psychology_outlined,
    'perfectionism': Icons.workspace_premium_outlined,
    'identity_formation': Icons.account_tree_outlined,
    'intellectual_maturity': Icons.school_outlined,
    'social_maturity': Icons.people_alt_outlined,
    'independent_personality': Icons.emoji_people_outlined,
    'anger_intensity': Icons.local_fire_department_outlined,
    'responsibility': Icons.handshake_outlined,
    'attachment_style': Icons.link_outlined,
    'communication_skill': Icons.forum_outlined,
    'conflict_resolution': Icons.balance_outlined,
    'flexibility': Icons.autorenew_rounded,
    'emotion_management': Icons.mood_outlined,
    'decision_making_level': Icons.rule_outlined,
    'behavioral_risks': Icons.warning_outlined,
    'future_challenges': Icons.track_changes_rounded,
    'applicant_status': Icons.flag_outlined,
    'required_workshops': Icons.workspaces_outlined,
    'counselor_notes': Icons.notes_rounded,
    'decision': Icons.gavel_rounded,
    'note': Icons.notes_rounded,
  };
  return map[key] ?? Icons.edit_note_rounded;
}

/// spec فیلدهای ارزیابی واسط
List<_FieldSpec> _mediatorEditSpecs() {
  return const [
    _FieldSpec(
      key: 'id_verification',
      label: 'تأیید هویت',
      type: 'select',
      endpoint: 'mediator',
      options: [('yes', 'بله'), ('no', 'خیر')],
    ),
    _FieldSpec(
      key: 'personal_info_check',
      label: 'بررسی اطلاعات',
      type: 'select',
      endpoint: 'mediator',
      options: [
        ('confirmed', 'اطلاعات تأیید شد و تناقضی وجود ندارد'),
        ('conflict', 'اطلاعات دارای تناقض است'),
      ],
    ),
    _FieldSpec(
      key: 'premarriage_maturities',
      label: 'بلوغ‌های پیش از ازدواج',
      type: 'multi',
      endpoint: 'mediator',
      options: [
        ('physical_sexual', 'بلوغ جسمی و جنسی'),
        ('intellectual_cognitive', 'بلوغ عقلی و شناختی'),
        ('emotional', 'بلوغ عاطفی و هیجانی'),
        ('economic', 'بلوغ اقتصادی'),
        ('social', 'بلوغ اجتماعی'),
        ('behavioral', 'بلوغ رفتاری'),
      ],
    ),
    _FieldSpec(
      key: 'need_more_checks',
      label: 'نیاز به بررسی بیشتر',
      type: 'multi',
      endpoint: 'mediator',
      options: [
        ('communication_problems', 'مشکلات ارتباطی و ظاهری'),
        ('anxiety_problems', 'مشکلات اضطرابی'),
        ('lack_of_motivation', 'بی‌انگیزگی و بی‌هدفی'),
        ('depression_symptoms', 'علائم افسردگی'),
        ('anger_issues', 'مشکلات خشم و پرخاشگری'),
        ('low_self_esteem', 'اعتمادبه‌نفس پایین'),
        ('dependency_issues', 'وابستگی شدید به خانواده'),
        ('isolation', 'انزوای اجتماعی و گوشه‌گیری'),
        ('obsessive_thoughts', 'افکار وسواسی یا کمال‌گرایی افراطی'),
        ('emotional_instability', 'بی‌ثباتی عاطفی و نوسانات خلقی'),
        ('trust_issues', 'مشکلات اعتماد به دیگران'),
        ('sexual_issues', 'مشکلات جنسی یا نگرش‌های نامناسب'),
        ('addiction_risks', 'ریسک اعتیاد یا مصرف مواد'),
        ('family_conflict', 'تعارضات شدید خانوادگی'),
        ('financial_stress', 'فشار مالی شدید یا بدهی‌های سنگین'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'overall_report',
      label: 'ارزیابی کلی',
      type: 'textarea',
      endpoint: 'mediator',
    ),
  ];
}

/// spec فیلدهای ارزیابی مشاور
List<_FieldSpec> _counselorEditSpecs() {
  const yesNo = [('yes', 'بله'), ('no', 'خیر')];
  const maturity = [
    ('mature', 'بلوغ کامل'),
    ('semiMature', 'نسبتاً بالغ'),
    ('immature', 'نابالغ'),
  ];
  return const [
    _FieldSpec(
      key: 'specialist_history',
      label: 'سابقه مراجعه',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('never', 'هیچ‌وقت'),
        ('individualFamilyCounseling', 'مشاوره فردی و خانوادگی'),
        ('clinicalCounseling', 'مشاوره بالینی و تحت درمان غیر دارویی'),
        ('psychiatrist', 'روانپزشک و تحت درمان دارویی'),
      ],
    ),
    _FieldSpec(
      key: 'personality_disorders',
      label: 'اختلالات شخصیت',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('paranoid', 'پارانویید'),
        ('narcissistic', 'خودشیفته (نارسیست)'),
        ('borderline', 'مرزی'),
        ('histrionic', 'هیستریونیک'),
        ('antisocial', 'ضداجتماعی'),
        ('obsessive', 'وسواسی-اجباری'),
        ('avoidant', 'اجتنابی'),
        ('dependent', 'وابسته'),
        ('schizoid', 'اسکیزویید'),
        ('schizotypal', 'اسکیزوتایپال'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'anxiety_disorders',
      label: 'اختلالات اضطرابی',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('generalized', 'اضطراب فراگیر (GAD)'),
        ('panic', 'پانیک'),
        ('social', 'اضطراب اجتماعی'),
        ('ocd', 'وسواس (OCD)'),
        ('ptsd', 'اختلال استرس پس از سانحه (PTSD)'),
        ('phobia', 'فوبیا'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'mood_disorders',
      label: 'اختلالات خلقی',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('majorDepression', 'افسردگی اساسی'),
        ('dysthymia', 'دیس تایمی (افسردگی خفیف مزمن)'),
        ('bipolar1', 'دوقطبی نوع ۱'),
        ('bipolar2', 'دوقطبی نوع ۲'),
        ('cyclothymia', 'سیکلوتایمیا'),
        ('seasonal', 'افسردگی فصلی'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'psychosis_disorders',
      label: 'اختلالات روان‌پریشی',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('schizophrenia', 'اسکیزوفرنی'),
        ('schizoaffective', 'اسکیزوافکتیو'),
        ('delusional', 'اختلال هذیانی'),
        ('briefPsychotic', 'اختلال روان‌پریشی کوتاه‌مدت'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'perfectionism',
      label: 'کمال‌گرایی',
      type: 'select',
      endpoint: 'counselor',
      options: yesNo,
    ),
    _FieldSpec(
      key: 'identity_formation',
      label: 'شکل‌گیری هویت',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('formed', 'هویت شکل‌گرفته و پایدار'),
        ('forming', 'در حال شکل‌گیری'),
        ('confused', 'آشفتگی هویتی'),
      ],
    ),
    _FieldSpec(
      key: 'intellectual_maturity',
      label: 'بلوغ فکری',
      type: 'select',
      endpoint: 'counselor',
      options: maturity,
    ),
    _FieldSpec(
      key: 'social_maturity',
      label: 'بلوغ اجتماعی',
      type: 'select',
      endpoint: 'counselor',
      options: maturity,
    ),
    _FieldSpec(
      key: 'independent_personality',
      label: 'شخصیت مستقل',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('independent', 'کاملاً مستقل'),
        ('semiIndependent', 'نسبتاً مستقل'),
        ('dependent', 'وابسته'),
      ],
    ),
    _FieldSpec(
      key: 'anger_intensity',
      label: 'شدت خشم',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('calm', 'آرام و خونسرد'),
        ('low', 'خشم کم و کنترل‌شده'),
        ('moderate', 'خشم متوسط'),
        ('high', 'خشم شدید و سریع'),
      ],
    ),
    _FieldSpec(
      key: 'responsibility',
      label: 'مسئولیت‌پذیری',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('high', 'مسئولیت‌پذیر'),
        ('moderate', 'نسبتاً مسئولیت‌پذیر'),
        ('low', 'کم‌مسئولیت'),
      ],
    ),
    _FieldSpec(
      key: 'attachment_style',
      label: 'سبک دلبستگی',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('secure', 'ایمن'),
        ('avoidant', 'اجتنابی'),
        ('anxious', 'دوسوگرا'),
        ('disorganized', 'آشفته'),
      ],
    ),
    _FieldSpec(
      key: 'communication_skill',
      label: 'مهارت ارتباطی',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('poor', 'ضعیف'),
        ('average', 'متوسط'),
        ('good', 'خوب'),
        ('excellent', 'عالی'),
      ],
    ),
    _FieldSpec(
      key: 'conflict_resolution',
      label: 'حل تعارض',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('poor', 'ضعیف'),
        ('average', 'متوسط'),
        ('good', 'خوب'),
        ('excellent', 'عالی'),
      ],
    ),
    _FieldSpec(
      key: 'flexibility',
      label: 'انعطاف‌پذیری',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('low', 'کم'),
        ('moderate', 'متوسط'),
        ('high', 'زیاد'),
      ],
    ),
    _FieldSpec(
      key: 'emotion_management',
      label: 'مدیریت هیجان',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('poor', 'ضعیف'),
        ('average', 'متوسط'),
        ('good', 'خوب'),
        ('excellent', 'عالی'),
      ],
    ),
    _FieldSpec(
      key: 'decision_making_level',
      label: 'تصمیم‌گیری',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('poor', 'ضعیف'),
        ('average', 'متوسط'),
        ('good', 'خوب'),
        ('excellent', 'عالی'),
      ],
    ),
    _FieldSpec(
      key: 'behavioral_risks',
      label: 'ریسک‌های رفتاری',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('impulsiveBehavior', 'رفتارهای تکانشی'),
        ('controlling', 'کنترل‌گری'),
        ('emotionalDependency', 'وابستگی شدید عاطفی'),
        ('jobInstability', 'بی‌ثباتی شغلی یا مالی'),
        ('violenceHistory', 'سابقه خشونت یا پرخاشگری'),
        ('suddenBreakup', 'قطع ارتباط ناگهانی'),
        ('selfHarm', 'خودآزاری یا افکار خودکشی'),
        ('gambling', 'قمار یا شرط‌بندی'),
        ('substanceAbuse', 'مصرف مواد یا الکل'),
        ('riskySexualBehavior', 'رفتارهای جنسی پرخطر'),
        ('lying', 'دروغ‌گویی یا پنهان‌کاری مزمن'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'future_challenges',
      label: 'چالش‌های آینده',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('financialProblems', 'مشکلات مالی'),
        ('familyInterference', 'دخالت خانواده‌ها'),
        ('communicationProblems', 'مشکلات ارتباطی'),
        ('emotionalInstability', 'بی‌ثباتی عاطفی'),
        ('differentLifestyles', 'تفاوت در سبک زندگی'),
        ('childRearing', 'مشکلات فرزندپروری'),
        ('sexualProblems', 'مشکلات جنسی'),
        ('trustIssues', 'مشکلات اعتماد'),
        ('careerConflicts', 'تعارضات شغلی'),
        ('migrationStress', 'استرس مهاجرت'),
        ('differentExpectations', 'تفاوت در انتظارات'),
        ('lackOfIndependence', 'عدم استقلال از خانواده'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'required_workshops',
      label: 'کارگاه‌های موردنیاز',
      type: 'multi',
      endpoint: 'counselor',
      options: [
        ('communicationSkills', 'مهارت ارتباط با جنس مقابل'),
        ('problemSolving', 'مهارت حل مسئله'),
        ('angerManagement', 'کنترل خشم'),
        ('preMarriage', 'آمادگی قبل از ازدواج'),
        ('emotionalIntelligence', 'هوش هیجانی'),
        ('conflictResolution', 'مدیریت تعارض'),
        ('stressManagement', 'مدیریت استرس'),
        ('financialManagement', 'مدیریت مالی خانواده'),
        ('other', 'سایر'),
      ],
    ),
    _FieldSpec(
      key: 'applicant_status',
      label: 'وضعیت متقاضی',
      type: 'select',
      endpoint: 'counselor',
      options: [
        ('clearForSearch', 'سرچ و معرفی بلا مانع است'),
        ('conditionalSearch', 'سرچ مشروط به نظارت گام‌به‌گام'),
        ('needMoreCounseling', 'نیاز به ادامه روند مشاوره دارد'),
        ('referToClinical', 'نیازمند ارجاع به مشاور بالینی است'),
        ('conditionalWithLetter', 'سرچ مشروط به نامه تأیید روانشناس'),
        ('conditionalWithWorkshop', 'سرچ مشروط به گذراندن کارگاه'),
        ('notPossible', 'امکان معرفی وجود ندارد'),
        ('specialConditions', 'دارای شرایط ویژه است'),
      ],
    ),
    _FieldSpec(
      key: 'counselor_notes',
      label: 'یادداشت‌های مشاور',
      type: 'textarea',
      endpoint: 'counselor',
    ),
  ];
}

/// spec فیلدهای تصمیم بالینی
List<_FieldSpec> _clinicalEditSpecs() {
  return const [
    _FieldSpec(
      key: 'decision',
      label: 'تصمیم',
      type: 'select',
      endpoint: 'clinical',
      options: [
        ('approved', 'تأیید'),
        ('rejected', 'رد'),
      ],
    ),
    _FieldSpec(
      key: 'note',
      label: 'توضیحات',
      type: 'textarea',
      endpoint: 'clinical',
    ),
  ];
}

/// مقدار نمایشی یک فیلد ارزیابی از روی spec (برای ردیف‌ها)
String _assessmentValueLabel(_CaseData data, _FieldSpec s) {
  final src = _assessmentSource(data, s.endpoint);
  final raw = src[s.key];
  if (raw == null) return '';
  String labelOf(String v) {
    for (final (id, label) in s.options) {
      if (id == v) return label;
    }
    return v;
  }
  if (raw is List) {
    final parts = raw
        .map((e) => labelOf(e.toString()))
        .where((e) => e.isNotEmpty && e != 'None' && e != '-1')
        .toList();
    return parts.isEmpty ? '' : parts.join('، ');
  }
  final v = raw.toString();
  if (v.isEmpty || v == 'None' || v == '-1') return '';
  return labelOf(v);
}

class _MediatorOpinionTab extends StatelessWidget {
  const _MediatorOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final a = data.mediatorAssessment;
    if (a == null) return const SizedBox.shrink();
    final rows = <CaseDetailFieldRow>[
      ..._mediatorRows(context, a),
    ];
    return SingleChildScrollView(
      child: _InfoSectionCard(
        icon: IconsaxPlusLinear.people,
        title: 'فرم ارزیابی واسط',
        color: context.palette.primary500,
        children: [
          CaseDetailFieldTable(rows: rows, showHeader: true),
        ],
      ),
    );
  }

  List<CaseDetailFieldRow> _mediatorRows(
    BuildContext context,
    Map<String, dynamic> a,
  ) {
    final specRows = <CaseDetailFieldRow>[];
    for (final s in _mediatorEditSpecs()) {
      final value = _assessmentValueLabel(data, s);
      specRows.add(
        CaseDetailFieldRow(
          icon: _assessmentIcon(s.key),
          label: s.label,
          value: value.isEmpty ? '—' : value,
          onEdit: () => _editSpec(context, data, s, onSaved),
        ),
      );
    }
    specRows.add(
      CaseDetailFieldRow(
        icon: Icons.person_pin_circle_outlined,
        label: 'زمان‌بندی',
        value: _str(a['completed_by_full_name'], fallback: '-'),
        onEdit: () {},
        showAction: false,
      ),
    );
    if (a['created_at'] != null) {
      specRows.add(
        CaseDetailFieldRow(
          icon: Icons.event_outlined,
          label: 'تاریخ ثبت',
          value: DateHelper.toPersianDateTime(
            _parseDate(a['created_at']) ?? DateTime.now(),
          ),
          onEdit: () {},
          showAction: false,
        ),
      );
    }
    return specRows;
  }
}

// ============================================================
// ?? ?? ??? ?????
// ============================================================

class _CounselorOpinionTab extends StatelessWidget {
  const _CounselorOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final a = data.counselorAssessment;
    if (a == null) return const SizedBox.shrink();
    final applicantStatus = _str(a['applicant_status']);
    final needsMoreSessions = applicantStatus == 'needMoreCounseling';
    final caseId = data.caseId;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (needsMoreSessions && caseId != null) ...[
            CaseDetailInsightBox(
              accent: context.palette.warning,
              title: 'نیاز به جلسه بیشتر',
              icon: Icons.event_repeat_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'مشاور نیاز به جلسات مشاوره بیشتری را تشخیص داده است؛ '
                    'برای این پرونده جلسهٔ مشاورهٔ جدید تعریف کنید.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: context.palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: () => _showCreateSession(context, caseId),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'زمان‌بندی جلسه مشاوره',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _InfoSectionCard(
            icon: IconsaxPlusLinear.message_question,
            title: 'فرم ارزیابی مشاور',
            color: context.palette.feat,
            children: [
              CaseDetailFieldTable(rows: _counselorRows(context, a), showHeader: true),
            ],
          ),
        ],
      ),
    );
  }

  List<CaseDetailFieldRow> _counselorRows(
    BuildContext context,
    Map<String, dynamic> a,
  ) {
    final specRows = <CaseDetailFieldRow>[];
    for (final s in _counselorEditSpecs()) {
      final value = _assessmentValueLabel(data, s);
      specRows.add(
        CaseDetailFieldRow(
          icon: _assessmentIcon(s.key),
          label: s.label,
          value: value.isEmpty ? '—' : value,
          onEdit: () => _editSpec(context, data, s, onSaved),
        ),
      );
    }
    specRows.add(
      CaseDetailFieldRow(
        icon: Icons.person_pin_circle_outlined,
        label: 'ثبت‌کننده',
        value: _str(a['completed_by_full_name'], fallback: '-'),
        onEdit: () {},
        showAction: false,
      ),
    );
    if (a['created_at'] != null) {
      specRows.add(
        CaseDetailFieldRow(
          icon: Icons.event_outlined,
          label: 'تاریخ ثبت',
          value: DateHelper.toPersianDateTime(
            _parseDate(a['created_at']) ?? DateTime.now(),
          ),
          onEdit: () {},
          showAction: false,
        ),
      );
    }
    return specRows;
  }

  void _showCreateSession(BuildContext context, int caseId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateSessionDialog(
        caseId: caseId,
        caseNumber: data.caseNumber,
        onSuccess: () {
ToastService().showSuccessGlobal('جلسه مشاوره با موفقیت ایجاد شد');
          onSaved();
        },
      ),
    );
  }
}

// ============================================================
// ?? ?? ??? ?????????
// ============================================================

class _PsychiatristOpinionTab extends StatelessWidget {
  const _PsychiatristOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  int? _referralId(Map<String, dynamic> r) {
    final id = r['id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }

  Future<void> _setResult(
    BuildContext context,
    Map<String, dynamic> r,
    bool approve,
  ) async {
    final id = _referralId(r);
    if (id == null) return;
    final controller = TextEditingController(
      text: _str(r['external_result_note'], fallback: ''),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => _PreviewEditDialog(
        icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: approve ? 'تأیید نتیجه روان‌پزشکی' : 'رد نتیجه روان‌پزشکی',
        actions: [
          _PreviewDialogActions(
            onCancel: () => Navigator.pop(context, false),
            onSave: () => Navigator.pop(context, true),
          ),
        ],
        child: _PreviewTextField(
          controller: controller,
          label: 'نتیجه / یادداشت',
          multiline: true,
        ),
      ),
    );
    if (ok != true) return;
    try {
      final api = ApiClient();
      final path = approve
          ? 'matchmaking/psychiatric-referrals/$id/approve/'
          : 'matchmaking/psychiatric-referrals/$id/reject/';
      await api.dio.post(path, data: {'note': controller.text.trim()});
if (context.mounted) ToastService().showSuccessGlobal('ذخیره شد');
      onSaved();
    } catch (e) {
if (context.mounted) ToastService().showErrorGlobal('خطا در ذخیره‌سازی');
    }
  }

  @override
  Widget build(BuildContext context) {
    final referrals = data.psychiatricReferrals;
    if (referrals.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in referrals) ...[
            _buildReferral(context, _mapOf(r)),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildReferral(BuildContext context, Map<String, dynamic> r) {
    final p = context.palette;
    final resultNote = _str(r['external_result_note']);
    final rows = <CaseDetailFieldRow>[
      CaseDetailFieldRow(
        icon: Icons.medical_services_outlined,
        label: 'روان‌پزشک',
        value: _str(r['psychiatrist_name'], fallback: '-'),
        onEdit: () {},
        showAction: false,
      ),
      if (_str(r['psychiatrist_center']).isNotEmpty)
        CaseDetailFieldRow(
          icon: Icons.apartment_outlined,
          label: 'مرکز',
          value: _str(r['psychiatrist_center']),
          onEdit: () {},
          showAction: false,
        ),
      CaseDetailFieldRow(
        icon: Icons.event_outlined,
        label: 'تاریخ ارجاع',
        value: DateHelper.toPersianDateTime(
          _parseDate(r['created_at']) ?? DateTime.now(),
        ),
        onEdit: () {},
        showAction: false,
      ),
      CaseDetailFieldRow(
        icon: Icons.notes_rounded,
        label: 'نتیجه',
        value: resultNote.isEmpty ? '-' : resultNote,
        onEdit: () {},
        onApprove: () => _setResult(context, r, true),
        onReject: () => _setResult(context, r, false),
      ),
    ];
    return _InfoSectionCard(
      icon: IconsaxPlusLinear.health,
      title: 'ارجاع روان‌پزشکی',
      color: p.purple,
      children: [
        CaseDetailFieldTable(rows: rows, showHeader: true),
      ],
    );
  }
}

// ============================================================
// ?? ?? ??? ????? ??????
// ============================================================

class _ClinicalOpinionTab extends StatelessWidget {
  const _ClinicalOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final d = data.clinicalDecision;
    if (d == null) return const SizedBox.shrink();
    final p = context.palette;
    final decidedBy = _subMap(d, 'decided_by');

    return SingleChildScrollView(
      child: _InfoSectionCard(
        icon: IconsaxPlusLinear.hospital,
        title: 'تصمیم بالینی',
        color: p.appsColor,
        children: [
          CaseDetailFieldTable(rows: _clinicalRows(context, d, decidedBy), showHeader: true),
        ],
      ),
    );
  }

  List<CaseDetailFieldRow> _clinicalRows(
    BuildContext context,
    Map<String, dynamic> d,
    Map<String, dynamic> decidedBy,
  ) {
    final rows = <CaseDetailFieldRow>[];
    for (final s in _clinicalEditSpecs()) {
      final value = _assessmentValueLabel(data, s);
      final isApproval = s.key == 'decision';
      final approveVal = ['yes', 'approved'];
      final rejectVal = ['no', 'rejected'];
      String? foundApprove, foundReject;
      for (final (id, _) in s.options) {
        if (approveVal.contains(id)) foundApprove = id;
        if (rejectVal.contains(id)) foundReject = id;
      }
      final hasApproval = isApproval && foundApprove != null && foundReject != null;
      rows.add(
        CaseDetailFieldRow(
          icon: _assessmentIcon(s.key),
          label: s.label,
          value: value.isEmpty ? '—' : value,
          onEdit: () => _editSpec(context, data, s, onSaved),
          onApprove: hasApproval
              ? () => _patchEdit(context, data, s, {s.key: foundApprove}, onSaved)
              : null,
          onReject: hasApproval
              ? () => _patchEdit(context, data, s, {s.key: foundReject}, onSaved)
              : null,
        ),
      );
    }
    rows.add(
      CaseDetailFieldRow(
        icon: Icons.person_pin_circle_outlined,
        label: 'تصمیم‌گیرنده',
        value: _str(decidedBy['full_name'], fallback: 'نامشخص'),
        onEdit: () {},
        showAction: false,
      ),
    );
    rows.add(
      CaseDetailFieldRow(
        icon: Icons.event_outlined,
        label: 'تاریخ',
        value: DateHelper.toPersianDateTime(
          _parseDate(d['decided_at']) ?? DateTime.now(),
        ),
        onEdit: () {},
        showAction: false,
      ),
    );
    return rows;
  }
}

// ============================================================
// ?? ???? ????
// ============================================================

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: p.outlineVariant.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            IconsaxPlusLinear.info_circle,
            size: 18,
            color: p.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                height: 1.6,
                color: p.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ?? ????: ????? ? ????? ??????
// ============================================================

String? _comparePkeyOf(String fkey) {
  for (final f in _compareFields) {
    if (f.fkey == fkey) return f.pkey;
  }
  return null;
}

/// ????? ??????? ?????? ?? ?? ?? ?????? ?????? (??? ????? ???????
/// ????? ?????? ????? ?.) ?? ?????? ????? ???? ?????? - ???? ???????.
const Map<String, String> _prioritySpecPkey = {
  'age_diff': 'birth_date',
  'spouse_history': 'marital_status',
  'spouse_location': 'city',
  'education_hawza_accept': 'education_level',
  'job_not_acceptable': 'job_title',
  'income': 'income_range',
  'housing_owner': 'house_ownership',
  'car_owner': 'car_ownership',
  'beauty_not_done': 'beauty_procedure',
  'ethnicity_not_acceptable': 'ethnicity',
};

String? _specPkeyOf(String field) =>
    _comparePkeyOf(field) ?? _prioritySpecPkey[field];

IconData _profileIcon(String pkey) {
  const map = <String, IconData>{
    'height': IconsaxPlusLinear.rulerpen,
    'weight': IconsaxPlusLinear.weight,
    'city': IconsaxPlusLinear.location,
    'education_level': IconsaxPlusLinear.teacher,
    'employment_status': IconsaxPlusLinear.briefcase,
    'religion': IconsaxPlusLinear.moon,
    'religiosity_level': IconsaxPlusLinear.star,
    'skin_tone': IconsaxPlusLinear.color_swatch,
    'hair_color': IconsaxPlusLinear.user_octagon,
    'birth_date': IconsaxPlusLinear.calendar_1,
    'marital_status': IconsaxPlusLinear.profile_2user,
    'job_title': IconsaxPlusLinear.briefcase,
    'income_range': IconsaxPlusLinear.money_3,
    'house_ownership': IconsaxPlusLinear.home,
    'car_ownership': IconsaxPlusLinear.car,
    'beauty_procedure': IconsaxPlusLinear.verify,
    'ethnicity': IconsaxPlusLinear.people,
    'health_status': IconsaxPlusLinear.health,
    'fertility_status': IconsaxPlusLinear.health,
  };
  return map[pkey] ?? IconsaxPlusLinear.profile;
}

// ============================================================
// ?? ????? ???? ????? (??????) ???? ?? ???? ??????
// ============================================================

const Map<String, String> _importanceFieldMap = {
  'age_diff': 'age_diff_importance',
  'spouse_history': 'spouse_history_importance',
  'spouse_location': 'spouse_location_importance',
  'education_min': 'education_min_importance',
  'education_hawza_accept': 'education_hawza_importance',
  'spouse_employment': 'spouse_employment_importance',
  'job_not_acceptable': 'job_not_acceptable_importance',
  'job_location_acceptable': 'job_location_importance',
  'job_shift_acceptable': 'job_shift_importance',
  'job_hours_acceptable': 'job_hours_importance',
  'job_gender_acceptable': 'job_gender_importance',
  'income': 'income_importance',
  'housing_owner': 'housing_importance',
  'car_owner': 'car_importance',
  'height': 'height_importance',
  'weight': 'weight_importance',
  'skin_acceptable': 'skin_importance',
  'hair_acceptable': 'hair_importance',
  'eye_acceptable': 'eye_importance',
  'beauty_not_done': 'beauty_importance',
  'religion_acceptable': 'religion_importance',
  'religiosity_preferred': 'religiosity_importance',
  'prayer_preferred': 'prayer_importance',
  'fasting_preferred': 'fasting_importance',
  'khoms_preferred': 'khoms_importance',
  'ceremonies_preferred': 'ceremonies_importance',
  'hijab_acceptable': 'hijab_importance',
  'makeup_acceptable': 'makeup_importance',
  'sex_attitude_preferred': 'sex_attitude_importance',
  'sex_family_preferred': 'sex_family_importance',
  'music_acceptable': 'music_importance',
  'velayat_preferred': 'velayat_importance',
  'political_acceptable': 'political_importance',
  'political_events_acceptable': 'political_events_importance',
  'disability_preferred': 'disability_importance',
  'fertility_preferred': 'fertility_importance',
  'substance_acceptable': 'substance_importance',
  'social_media_acceptable': 'social_media_importance',
  'travel_preferred': 'travel_importance',
  'ethnicity_not_acceptable': 'ethnicity_importance',
  'family_religious_preferred': 'family_religious_importance',
  'family_divorce_acceptable': 'family_divorce_importance',
  'family_substance_acceptable': 'family_substance_importance',
  'family_wealth_preferred': 'family_wealth_importance',
  'family_size_preferred': 'family_size_importance',
};

// ============================================================
// ?? ??????? ??????: ?????? ??????  ?????? ????
// ============================================================

const List<({String label, String pkey, String fkey})> _compareFields = [
  (label: 'دین و مذهب', pkey: 'religion', fkey: 'religion_acceptable'),
  (label: 'پایبندی مذهبی', pkey: 'religiosity_level', fkey: 'religiosity_preferred'),
  (label: 'نماز', pkey: 'prayer_status', fkey: 'prayer_preferred'),
  (label: 'روزه', pkey: 'fasting_status', fkey: 'fasting_preferred'),
  (label: 'خمس و زکات', pkey: 'khoms_practice', fkey: 'khoms_preferred'),
  (label: 'مراسم مذهبی', pkey: 'religious_events', fkey: 'ceremonies_preferred'),
  (label: 'نوع پوشش', pkey: 'hijab_style', fkey: 'hijab_acceptable'),
  (label: 'آرایش', pkey: 'makeup', fkey: 'makeup_acceptable'),
  (label: 'ارتباط با جنس مخالف', pkey: 'sex_relationships', fkey: 'sex_attitude_preferred'),
  (label: 'ارتباط با جنس مخالف در فامیل', pkey: 'sex_family_relationships', fkey: 'sex_family_preferred'),
  (label: 'نگرش به موسیقی', pkey: 'music_attitude', fkey: 'music_acceptable'),
  (label: 'نگرش به ولایت فقیه', pkey: 'velayat_faqih', fkey: 'velayat_preferred'),
  (label: 'جهت‌گیری سیاسی', pkey: 'political_orientation', fkey: 'political_acceptable'),
  (label: 'مناسبت‌های سیاسی', pkey: 'political_events', fkey: 'political_events_acceptable'),
  (label: 'مصرف دخانیات', pkey: 'substance_use', fkey: 'substance_acceptable'),
  (label: 'فضای مجازی', pkey: 'social_media_usage', fkey: 'social_media_acceptable'),
  (label: 'میزان سفر', pkey: 'travel_frequency', fkey: 'travel_preferred'),
  (label: 'قد (سانتی‌متر)', pkey: 'height', fkey: 'height'),
  (label: 'وزن (کیلوگرم)', pkey: 'weight', fkey: 'weight'),
  (label: 'رنگ پوست', pkey: 'skin_tone', fkey: 'skin_acceptable'),
  (label: 'رنگ مو', pkey: 'hair_color', fkey: 'hair_acceptable'),
  (label: 'رنگ چشم', pkey: 'eye_color', fkey: 'eye_acceptable'),
  (label: 'حداقل تحصیلات', pkey: 'education_level', fkey: 'education_min'),
  (label: 'اشتغال همسر', pkey: 'employment_status', fkey: 'spouse_employment'),
  (label: 'شیفت کاری', pkey: 'work_shift', fkey: 'job_shift_acceptable'),
  (label: 'ساعت کاری', pkey: 'work_hours', fkey: 'job_hours_acceptable'),
  (label: 'محل کار', pkey: 'work_location', fkey: 'job_location_acceptable'),
  (label: 'جنسیت همکاران', pkey: 'workplace_gender', fkey: 'job_gender_acceptable'),
  (label: 'سلامت عمومی', pkey: 'health_status', fkey: 'disability_preferred'),
  (label: 'باروری', pkey: 'fertility_status', fkey: 'fertility_preferred'),
  (label: 'تمکن مالی خانواده', pkey: 'family_wealth', fkey: 'family_wealth_preferred'),
  (label: 'اعتقادات خانواده', pkey: 'religious_family', fkey: 'family_religious_preferred'),
  (label: 'سابقه طلاق در خانواده', pkey: 'divorce_in_family', fkey: 'family_divorce_acceptable'),
  (label: 'دخانیات در خانواده', pkey: 'family_substance_use', fkey: 'family_substance_acceptable'),
];

// ============================================================
// ?? ??????? ????? ??????? ?? ?????
// ???? ???? customers/priority_sentences.py (PRIORITY_TEXT) - ???? ???????
// که خروجی pair-analysis از آن استفاده می‌کند. صاحب اولویت = خودِ متقاضی
// و طرف مقابل = «خودش» (مقایسه مشخصات خودِ فرد با اولویت‌هایش).
// ============================================================

class _PriorityTextEntry {
  const _PriorityTextEntry({
    required this.label,
    required this.type,
    required this.priority,
    this.answer,
    this.answerSame,
    this.answerDiff,
    this.answerTrue,
    this.answerFalse,
    this.answerDone,
    this.answerNotDone,
    this.answerYes,
    this.answerNo,
    this.answerOther,
  });
  final String label;
  final String type;
  final Map<String, String> priority;
  final String? answer;
  final String? answerSame;
  final String? answerDiff;
  final String? answerTrue;
  final String? answerFalse;
  final String? answerDone;
  final String? answerNotDone;
  final String? answerYes;
  final String? answerNo;
  final String? answerOther;
}

const Map<String, _PriorityTextEntry> _priorityText = {
// ============================ ۱. مشخصات پایه‌ای ============================
  'age_diff': _PriorityTextEntry(
    label: 'اختلاف سنی',
    type: 'range_directional',
    priority: {
      'redline': '{owner_name} برای اختلاف سنی خط قرمز دارد: همسرش باید {owner_val} (پسر بزرگ‌تر) باشد.',
      'important': '{owner_name} می‌خواهد همسرش {owner_val} (پسر بزرگ‌تر) باشد.',
      'moderate': '{owner_name} اختلاف سنی {owner_val} را می‌پسندد.',
      'low': '{owner_name} اختلاف سنی {owner_val} را ترجیح می‌دهد، نه اجباری.',
      'no_matter': '{owner_name} درباره اختلاف سنی شرطی ندارد.',
    },
    answer: 'تاریخ تولد {target_name} {target_val} است.',
  ),
  'spouse_history': _PriorityTextEntry(
    label: 'سابقه ازدواج',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای سابقه ازدواج خط قرمز دارد: فقط همسر {owner_val} می‌پذیرد.',
      'important': '{owner_name} دوست دارد همسرش {owner_val} باشد.',
      'moderate': '{owner_name} چندان سختگیر نیست؛ {owner_val} برایش مناسب است.',
      'low': 'سابقه ازدواج برای {owner_name} اولویت نیست.',
      'no_matter': 'سابقه ازدواج برای {owner_name} فرقی ندارد.',
    },
    answer: 'وضعیت تأهل {target_name}: {target_val}.',
  ),
  'spouse_location': _PriorityTextEntry(
    label: 'محل سکونت',
    type: 'relative_location',
    priority: {
      'redline': '{owner_name} برای محل سکونت خط قرمز دارد و فقط هم‌شهری را می‌پذیرد.',
      'important': '{owner_name} می‌خواهد همسرش هم‌شهری باشد.',
      'moderate': '{owner_name} هم‌شهری را ترجیح می‌دهد.',
      'low': 'محل سکونت برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره محل سکونت همسرش شرطی ندارد.',
    },
    answerSame: '{target_name} اهل {target_city} است.',
    answerDiff: '{owner_name} اهل {owner_city} است اما {target_name} اهل {target_city}.',
  ),
  'education_min': _PriorityTextEntry(
    label: 'تحصیلات',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای تحصیلات همسرش خط قرمز دارد: مدرک {owner_val}.',
      'important': '{owner_name} می‌خواهد همسرش مدرک {owner_val} داشته باشد.',
      'moderate': '{owner_name} مدرک {owner_val} را برای همسرش مناسب می‌داند.',
      'low': 'تحصیلات برای {owner_name} شرط سخت‌گیرانه‌ای نیست.',
      'no_matter': '{owner_name} درباره تحصیلات همسرش شرطی ندارد.',
    },
    answer: 'مدرک {target_name} {target_val} است.',
  ),
  'education_hawza': _PriorityTextEntry(
    label: 'تحصیلات حوزوی',
    type: 'single_choice_bool',
    priority: {
      'redline': '{owner_name} درباره تحصیلات حوزوی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} درباره تحصیلات حوزوی نظر دارد: {owner_val}.',
      'moderate': '{owner_name} تحصیلات حوزوی را {owner_val} می‌داند.',
      'low': 'تحصیلات حوزوی برای {owner_name} مهم نیست.',
      'no_matter': '{owner_name} درباره تحصیلات حوزوی شرطی ندارد.',
    },
    answerTrue: '{target_name} تحصیلات حوزوی دارد.',
    answerFalse: '{target_name} تحصیلات حوزوی ندارد.',
  ),

// ============================ ۳. شغل و درآمد ============================
  'spouse_employment': _PriorityTextEntry(
    label: 'وضعیت اشتغال',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای اشتغال همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد {owner_val}.',
      'low': 'اشتغال همسر برای {owner_name} الزامی نیست.',
      'no_matter': '{owner_name} درباره اشتغال همسرش شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'job_not_acceptable': _PriorityTextEntry(
    label: 'مشاغل غیرقابل قبول',
    type: 'negative_list',
    priority: {
      'redline': '{owner_name} برای شغل همسرش خط قرمز دارد و شغل‌های {owner_val} را نمی‌پذیرد.',
      'important': '{owner_name} شغل‌های {owner_val} را نمی‌پسندد.',
      'moderate': '{owner_name} اگر همسرش شغل‌های {owner_val} را نداشته باشد بهتر است.',
      'low': 'دسته‌ی شغلی برای {owner_name} چندان مهم نیست.',
      'no_matter': 'همه شغل‌ها برای {owner_name} قابل قبول است.',
    },
    answer: 'شغل {target_name} {target_val} است.',
  ),
  'job_shift': _PriorityTextEntry(
    label: 'شیفت کاری',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای شیفت کاری خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} می‌خواهد شیفت کاری همسرش {owner_val} باشد.',
      'moderate': '{owner_name} شیفت کاری {owner_val} را ترجیح می‌دهد.',
      'low': 'شیفت کاری برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره شیفت کاری همسرش شرطی ندارد.',
    },
    answer: 'شیفت کاری {target_name} {target_val} است.',
  ),
  'job_hours': _PriorityTextEntry(
    label: 'ساعت کاری',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای ساعت کاری همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد ساعت کاری همسرش {owner_val} باشد.',
      'moderate': '{owner_name} ساعت کاری {owner_val} را ترجیح می‌دهد.',
      'low': 'ساعت کاری برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره شیفت کاری همسرش شرطی ندارد.',
    },
    answer: 'ساعت کاری {target_name} {target_val} است.',
  ),
  'job_gender': _PriorityTextEntry(
    label: 'محیط کار و همکاران',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای محیط کار همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد محیط کار همسرش {owner_val} باشد.',
      'moderate': '{owner_name} محیط کار {owner_val} را ترجیح می‌دهد.',
      'low': 'محیط کار همسر برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره محیط کار همسرش شرطی ندارد.',
    },
    answer: 'محیط کار {target_name} {target_val} است.',
  ),
  'income': _PriorityTextEntry(
    label: 'خودرو',
    type: 'range',
    priority: {
      'redline': '{owner_name} برای درآمد همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد درآمد همسرش {owner_val} باشد.',
      'moderate': '{owner_name} درآمد {owner_val} را ترجیح می‌دهد.',
      'low': 'درآمد همسر برای {owner_name} الزامی نیست.',
      'no_matter': '{owner_name} درباره درآمد همسرش شرطی ندارد.',
    },
    answer: 'درآمد {target_name} {target_val} است.',
  ),
  'housing': _PriorityTextEntry(
    label: 'مسکن',
    type: 'possession',
    priority: {
      'redline': '{owner_name} برای مسکن خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد {owner_val}.',
      'moderate': '{owner_name} دوست دارد {owner_val}.',
      'low': 'مسکن برای {owner_name} الزامی نیست.',
      'no_matter': '{owner_name} درباره مسکن شرطی ندارد.',
    },
    answerYes: '{target_name} مسکن شخصی دارد.',
    answerNo: '{target_name} مسکن شخصی ندارد.',
    answerOther: '{target_name} {target_val}.',
  ),
  'car': _PriorityTextEntry(
    label: 'خودرو',
    type: 'possession',
    priority: {
      'redline': '{owner_name} برای خودرو خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد {owner_val}.',
      'moderate': '{owner_name} دوست دارد {owner_val}.',
      'low': 'داشتن خودرو برای {owner_name} الزامی نیست.',
      'no_matter': '{owner_name} درباره داشتن خودرو شرطی ندارد.',
    },
    answerYes: '{target_name} خودرو دارد.',
    answerNo: '{target_name} خودرو ندارد.',
  ),

// ============================ ۴. ویژگی‌های ظاهری ============================
  'height': _PriorityTextEntry(
    label: 'قد',
    type: 'range',
    priority: {
      'redline': '{owner_name} برای قد همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد قد همسرش {owner_val} باشد.',
      'moderate': '{owner_name} قد {owner_val} را ترجیح می‌دهد.',
      'low': 'قد برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره قد همسرش شرطی ندارد.',
    },
    answer: 'قد {target_name} {target_val} است.',
  ),
  'weight': _PriorityTextEntry(
    label: 'وزن',
    type: 'range',
    priority: {
      'redline': '{owner_name} برای وزن همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد وزن همسرش {owner_val} باشد.',
      'moderate': '{owner_name} وزن {owner_val} را ترجیح می‌دهد.',
      'low': 'وزن برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره وزن همسرش شرطی ندارد.',
    },
    answer: 'وزن {target_name} {target_val} است.',
  ),
  'skin': _PriorityTextEntry(
    label: 'رنگ پوست',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای رنگ پوست خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} رنگ پوست {owner_val} را می‌پسندد.',
      'moderate': '{owner_name} رنگ پوست {owner_val} را ترجیح می‌دهد.',
      'low': 'رنگ پوست برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره رنگ پوست شرطی ندارد.',
    },
    answer: 'رنگ پوست {target_name} {target_val} است.',
  ),
  'eye': _PriorityTextEntry(
    label: 'رنگ چشم',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای رنگ چشم خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} رنگ چشم {owner_val} را می‌پسندد.',
      'moderate': '{owner_name} رنگ چشم {owner_val} را ترجیح می‌دهد.',
      'low': 'رنگ چشم برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره رنگ چشم شرطی ندارد.',
    },
    answer: 'رنگ چشم {target_name} {target_val} است.',
  ),
  'beauty': _PriorityTextEntry(
    label: 'عمل زیبایی',
    type: 'negative_single',
    priority: {
      'redline': '{owner_name} برای عمل زیبایی خط قرمز دارد: همسرش عمل نکرده باشد.',
      'important': '{owner_name} ترجیح می‌دهد همسرش عمل زیبایی نکرده باشد.',
      'moderate': '{owner_name} اگر همسرش عمل زیبایی داشته باشد ایرادی نمی‌بیند.',
      'low': 'عمل زیبایی برای {owner_name} مهم نیست.',
      'no_matter': '{owner_name} درباره عمل زیبایی شرطی ندارد.',
    },
    answerDone: '{target_name} عمل زیبایی انجام داده است.',
answerNotDone: '{target_name} عمل زیبایی انجام نداده است.',
  ),

// ============================ ۵. باورها و سبک دینداری ============================
  'religion': _PriorityTextEntry(
    label: 'دین و مذهب',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای دین و مذهب خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} می‌خواهد همسرش {owner_val} باشد.',
'moderate': '{owner_name} {owner_val} را ترجیح می‌دهد.',
      'low': 'دین و مذهب برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره دین و مذهب شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'religiosity': _PriorityTextEntry(
    label: 'پایبندی مذهبی',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای پایبندی مذهبی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد همسرش {owner_val} باشد.',
      'moderate': '{owner_name} همسری با پایبندی {owner_val} را ترجیح می‌دهد.',
      'low': 'پایبندی مذهبی برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره پایبندی مذهبی شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'prayer': _PriorityTextEntry(
    label: 'نماز',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای نماز خواندن همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'وضعیت نماز همسر برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره نماز خواندن همسرش شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),
  'fasting': _PriorityTextEntry(
    label: 'روزه',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای روزه گرفتن همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'وضعیت روزه همسر برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره روزه گرفتن همسرش شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),
  'khoms': _PriorityTextEntry(
    label: 'خمس و زکات',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای پرداخت خمس و زکات خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'پرداخت خمس و زکات برای {owner_name} مهم نیست.',
      'no_matter': '{owner_name} درباره خمس و زکات شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),
  'ceremonies': _PriorityTextEntry(
    label: 'مراسم مذهبی',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای شرکت در مراسم مذهبی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'مراسم مذهبی برای {owner_name} مهم نیست.',
      'no_matter': '{owner_name} درباره مراسم مذهبی شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),
  'hijab': _PriorityTextEntry(
    label: 'نوع پوشش',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای پوشش خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} می‌خواهد پوشش همسرش {owner_val} باشد.',
      'moderate': '{owner_name} پوشش {owner_val} را ترجیح می‌دهد.',
      'low': 'نوع پوشش برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره پوشش همسرش شرطی ندارد.',
    },
    answer: 'پوشش {target_name} {target_val} است.',
  ),
  'makeup': _PriorityTextEntry(
    label: 'آرایش',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای آرایش خط قرمز دارد و فقط {owner_val} را می‌پذیرد.',
      'important': '{owner_name} می‌خواهد آرایش همسرش {owner_val} باشد.',
      'moderate': '{owner_name} آرایش {owner_val} را ترجیح می‌دهد.',
      'low': 'آرایش برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره آرایش همسرش شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'sex_attitude': _PriorityTextEntry(
    label: 'ارتباط با جنس مخالف',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای نحوه ارتباط با جنس مخالف خط قرمز دارد: رفتار همسرش {owner_val} باشد.',
      'important': '{owner_name} دوست دارد رفتار همسرش {owner_val} باشد.',
      'moderate': '{owner_name} رفتار {owner_val} را ترجیح می‌دهد.',
      'low': 'این موضوع برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره این موضوع شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'sex_family': _PriorityTextEntry(
    label: 'ارتباط در فامیل',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای نحوه ارتباط در فامیل خط قرمز دارد: رفتار همسرش {owner_val} باشد.',
      'important': '{owner_name} دوست دارد رفتار همسرش در فامیل {owner_val} باشد.',
      'moderate': '{owner_name} رفتار {owner_val} را در فامیل ترجیح می‌دهد.',
      'low': 'این موضوع برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره این موضوع شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'music': _PriorityTextEntry(
    label: 'موسیقی',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای نگرش به موسیقی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد نگرش همسرش به موسیقی {owner_val} باشد.',
      'moderate': '{owner_name} نگرش {owner_val} را ترجیح می‌دهد.',
      'low': 'نگرش به موسیقی برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره موسیقی شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'velayat': _PriorityTextEntry(
    label: 'ولایت فقیه',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای نگرش به ولایت فقیه خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val} باشد.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val} باشد.',
      'low': 'نگرش به ولایت فقیه برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره ولایت فقیه شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'political': _PriorityTextEntry(
    label: 'گرایش سیاسی',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای گرایش سیاسی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد گرایش همسرش {owner_val} باشد.',
      'moderate': '{owner_name} گرایش {owner_val} را ترجیح می‌دهد.',
      'low': 'گرایش سیاسی برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره گرایش سیاسی شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'political_events': _PriorityTextEntry(
    label: 'مناسبت‌های سیاسی',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای شرکت در مناسبت‌های سیاسی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'مناسبت‌های سیاسی برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره مناسبت‌های سیاسی شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),

// ============================ ۶. سلامت ============================
  'disability': _PriorityTextEntry(
    label: 'معلولیت',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای معلولیت خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد {owner_val}.',
'moderate': '{owner_name} {owner_val} را می‌پذیرد.',
      'low': 'معلولیت برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره معلولیت شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'fertility': _PriorityTextEntry(
    label: 'باروری',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای باروری خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد {owner_val}.',
'moderate': '{owner_name} {owner_val} را می‌پذیرد.',
      'low': 'باروری برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره باروری شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'substance': _PriorityTextEntry(
    label: 'مصرف دخانیات و مشروبات',
    type: 'negative_list',
    priority: {
      'redline': '{owner_name} برای مصرف دخانیات و مشروبات خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} فقط {owner_val} را می‌پذیرد.',
      'moderate': '{owner_name} مصرف {owner_val} را قابل قبول می‌داند.',
      'low': 'مصرف دخانیات برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره مصرف دخانیات شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),
  'social_media': _PriorityTextEntry(
    label: 'فضای مجازی',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای استفاده از فضای مجازی خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} می‌خواهد استفاده‌ی همسرش از فضای مجازی {owner_val} باشد.',
      'moderate': '{owner_name} استفاده‌ی {owner_val} را ترجیح می‌دهد.',
      'low': 'فضای مجازی برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره فضای مجازی شرطی ندارد.',
    },
    answer: '{target_name} {target_val}.',
  ),
  'travel': _PriorityTextEntry(
    label: 'میزان سفر',
    type: 'single_choice_verb',
    priority: {
      'redline': '{owner_name} برای میزان سفر خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد همسرش {owner_val}.',
      'moderate': '{owner_name} ترجیح می‌دهد همسرش {owner_val}.',
      'low': 'میزان سفر برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره میزان سفر شرطی ندارد.',
    },
answer: '{target_name} {target_val} است.',
  ),

// ============================ ۷. اطلاعات خانوادگی ============================
  'ethnicity': _PriorityTextEntry(
    label: 'قومیت',
    type: 'negative_list',
    priority: {
      'redline': '{owner_name} برای قومیت خط قرمز دارد و قومیت‌های {owner_val} را نمی‌پذیرد.',
      'important': '{owner_name} قومیت‌های {owner_val} را نمی‌پسندد.',
      'moderate': '{owner_name} اگر همسرش از قومیت‌های {owner_val} نباشد بهتر است.',
      'low': 'قومیت برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره قومیت شرطی ندارد.',
    },
    answer: 'قومیت {target_name} {target_val} است.',
  ),
  'family_religious': _PriorityTextEntry(
    label: 'اعتقادات خانواده همسر',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای اعتقادات خانواده همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد خانواده‌ی همسرش {owner_val} باشند.',
      'moderate': '{owner_name} ترجیح می‌دهد خانواده‌ی همسرش {owner_val} باشند.',
      'low': 'اعتقادات خانواده همسر برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره اعتقادات خانواده همسرش شرطی ندارد.',
    },
    answer: 'خانواده {target_name} {target_val} است.',
  ),
  'family_divorce': _PriorityTextEntry(
    label: 'طلاق در خانواده همسر',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای سابقه طلاق در خانواده همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} سابقه‌ی {owner_val} را در خانواده‌ی همسرش می‌پذیرد.',
      'moderate': '{owner_name} اگر سابقه‌ی طلاق {owner_val} باشد ایرادی نمی‌بیند.',
      'low': 'سابقه طلاق در خانواده برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره سابقه طلاق در خانواده شرطی ندارد.',
    },
    answer: 'خانواده {target_name} {target_val} است.',
  ),
  'family_substance': _PriorityTextEntry(
    label: 'مصرف در خانواده همسر',
    type: 'negative_list',
    priority: {
      'redline': '{owner_name} برای مصرف دخانیات در خانواده همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} فقط {owner_val} را در خانواده‌ی همسرش می‌پذیرد.',
      'moderate': '{owner_name} مصرف {owner_val} را در خانواده قابل قبول می‌داند.',
      'low': 'مصرف در خانواده برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره مصرف در خانواده همسرش شرطی ندارد.',
    },
    answer: 'خانواده {target_name} {target_val} است.',
  ),
  'family_wealth': _PriorityTextEntry(
    label: 'تمکن مالی خانواده',
    type: 'multi_choice',
    priority: {
      'redline': '{owner_name} برای تمکن مالی خانواده همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد تمکن مالی خانواده‌ی همسرش {owner_val} باشد.',
      'moderate': '{owner_name} تمکن مالی {owner_val} را ترجیح می‌دهد.',
      'low': 'تمکن مالی خانواده برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره تمکن مالی خانواده همسرش شرطی ندارد.',
    },
    answer: 'خانواده {target_name} {target_val} است.',
  ),
  'family_size': _PriorityTextEntry(
    label: 'جمعیت خانواده',
    type: 'single_choice',
    priority: {
      'redline': '{owner_name} برای جمعیت خانواده همسرش خط قرمز دارد: {owner_val}.',
      'important': '{owner_name} دوست دارد خانواده‌ی همسرش {owner_val} باشد.',
      'moderate': '{owner_name} ترجیح می‌دهد خانواده‌ی همسرش {owner_val} باشد.',
      'low': 'جمعیت خانواده برای {owner_name} چندان مهم نیست.',
      'no_matter': '{owner_name} درباره جمعیت خانواده همسرش شرطی ندارد.',
    },
    answer: 'خانواده {target_name} {target_val} است.',
  ),
};

// ????? ??????? ?? ?????? ?? ??????? ???????
// (کپی دقیق فایل بک‌اند «customers/priority_sentences.py» تا منطق یکسان بماند
// ? ?? ???? ????? fallback ???????.)
const Map<String, String> _compareDictKey = {
  'religion_acceptable': 'religion',
  'religiosity_preferred': 'religiosity',
  'prayer_preferred': 'prayer',
  'fasting_preferred': 'fasting',
  'khoms_preferred': 'khoms',
  'ceremonies_preferred': 'ceremonies',
  'hijab_acceptable': 'hijab',
  'makeup_acceptable': 'makeup',
  'sex_attitude_preferred': 'sex_attitude',
  'sex_family_preferred': 'sex_family',
  'music_acceptable': 'music',
  'velayat_preferred': 'velayat',
  'political_acceptable': 'political',
  'political_events_acceptable': 'political_events',
  'substance_acceptable': 'substance',
  'social_media_acceptable': 'social_media',
  'travel_preferred': 'travel',
  'height': 'height',
  'weight': 'weight',
  'skin_acceptable': 'skin',
  'eye_acceptable': 'eye',
  'education_min': 'education_min',
  'spouse_employment': 'spouse_employment',
  'job_shift_acceptable': 'job_shift',
  'job_hours_acceptable': 'job_hours',
  'job_gender_acceptable': 'job_gender',
  'disability_preferred': 'disability',
  'fertility_preferred': 'fertility',
  'family_wealth_preferred': 'family_wealth',
  'family_religious_preferred': 'family_religious',
  'family_divorce_acceptable': 'family_divorce',
  'family_substance_acceptable': 'family_substance',
};

/// ?????? ???? ??????? ????? ???? ?? ???? ?????? - ???????? ?? ??
/// ?? ?????? ?????? (??? ????/?????/?? ???? ??) ?? ???? ???? ???????.
String _dictKeyForField(String field) {
  final mapped = _compareDictKey[field];
  if (mapped != null) return mapped;
  if (_priorityText.containsKey(field)) return field;
  const extra = <String, String>{
    'housing_owner': 'housing',
    'car_owner': 'car',
    'education_hawza_accept': 'education_hawza',
    'beauty_not_done': 'beauty',
    'ethnicity_not_acceptable': 'ethnicity',
    'family_size_preferred': 'family_size',
  };
  return extra[field] ?? '';
}

/// ????? ????? ??? ?? ???? ??????? (??? _imp_key ????).
String _impKey(String? importance) {
  if (importance == null || importance.trim().isEmpty) return 'no_matter';
  const map = {
    'very_high': 'important',
    'high': 'important',
    'important': 'important',
    'moderate': 'moderate',
    'low': 'low',
    'no_matter': 'no_matter',
    'redline': 'redline',
  };
  return map[importance.trim().toLowerCase()] ?? 'moderate';
}

/// تعداد جملات دیکشنری برای «معیار مهم» و «معیار کم‌اهمیت» (مثل _clean_dup بکند).
String _cleanDup(String value) {
  var out = value;
  for (final word in const ['حداقل ', 'حداکثر ', 'بیش از ', 'کمتر از ']) {
    while (word.allMatches(out).length >= 2) {
      out = out.replaceFirst(word, '');
    }
  }
  return out.replaceAll('  ', ' ').trim();
}

/// جملات نگه‌داشته‌شده در سمت فلاتر برای متن‌های «معیار مشخص ...»
/// (??? _to_subjunctive ????).
String _toSubjunctive(String text) {
  if (text.isEmpty) return text;
  const replacements = [
    ('می\u200cدهد', 'بدهد'),
    ('می\u200cخواند', 'بخواند'),
    ('می\u200cگیرد', 'بگیرد'),
    ('می\u200cکند', 'کند'),
    ('می\u200cرود', 'برود'),
    ('می\u200cآید', 'بیاید'),
    ('می\u200cشود', 'شود'),
    ('می\u200cباشد', 'باشد'),
    ('می\u200cسازد', 'بسازد'),
  ];
  var out = text;
  for (final (src, dst) in replacements) {
    out = out.replaceAll(src, dst);
  }
  // ???? ????????? ?? ?????? ??
  for (final (src, dst) in replacements) {
    out = out.replaceAll(src.replaceAll('\u200c', ''), dst.replaceAll('\u200c', ''));
  }
  return out;
}

bool _containsAny(String text, List<String> needles) {
  for (final n in needles) {
    if (text.contains(n)) return true;
  }
  return false;
}

/// ?? ???? ????????????? ???? ??? {owner_name} / {owner_val}.
String _fillTemplate(String tmpl, Map<String, String> ctx) {
  var out = tmpl;
  ctx.forEach((key, value) {
    out = out.replaceAll('{$key}', value);
  });
  return out;
}

/// ???? ????? ???? ?????? ? ???? ?????? ???? ?? ????? - ???? ????
/// build_priority_text فقط در حالت مقایسه با «خودش» صدا زده می‌شود و خروجی دو بخش دارد.
({String priority, String answer}) _buildPriorityText({
  required String key,
  String ownerName = 'متقاضی',
  String targetName = 'خودش',
  String ownerVal = '',
  String targetVal = '',
  String importance = 'moderate',
  String ownerCity = '',
  String targetCity = '',
  String relation = '',
}) {
  final entry = _priorityText[key];
  if (entry == null) return (priority: '', answer: '');

  // نگاشت متن نهایی «جمله مشخصات» با جایگزینی جایگاه‌های نام و مقادیر.
  final imp = ownerVal.contains('فرقی') ? 'no_matter' : _impKey(importance);

  final ownerValClean = _cleanDup(ownerVal);
  final targetValClean = _cleanDup(targetVal);

  var ownerValSubj = ownerValClean;
  if ((entry.type == 'single_choice_verb' || entry.type == 'single_choice_bool') &&
      !ownerValClean.contains('فرقی')) {
    ownerValSubj = _toSubjunctive(ownerValClean);
  }

  final ctx = <String, String>{
    'owner_name': ownerName,
    'target_name': targetName,
    'owner_val': ownerValSubj,
    'target_val': targetValClean,
    'owner_city': ownerCity,
    'target_city': targetCity,
    'relation': relation,
    'label': entry.label,
  };

  // 🎯 جمله مشخصات 🎯
  var priorityText = '';
  final tmpl = entry.priority[imp] ?? '';
  if (tmpl.isNotEmpty) {
    // ??? ???? ?? ????? ?????? ???? ???? ??? ????? ???? ???? fallback ????? ???????.
    if (!tmpl.contains('{owner_val}') || ownerValClean.isNotEmpty) {
      priorityText = _cleanDup(_fillTemplate(tmpl, ctx));
    }
  }

  // 🎯 جمله مشخصات (شهر) 🎯
  var answerText = '';
  final type = entry.type;
  final hasTarget = targetVal.isNotEmpty && targetVal != '-';
  if (type == 'relative_location') {
    // ??????? ???? ?????? ?? ???????: ????? ?? ?????? ???? ??? ????? ???
    // مقایسه «شهر خودش» با شهر او و «شهر .» برای متن‌ها.
    final sameCity = targetCity.isNotEmpty &&
        targetCity != '-' &&
        (ownerCity == targetCity ||
            relation == 'هم‌شهری' ||
            relation == 'همسایه' ||
            relation == 'هم‌استانی' ||
            relation == 'هم‌کشوری');
    final t = sameCity
        ? (entry.answerSame ?? '')
        : (entry.answerDiff ?? '');
    if (t.isNotEmpty && targetCity.isNotEmpty && targetCity != '-') {
      answerText = _fillTemplate(t, ctx);
    }
  } else if (type == 'single_choice_bool') {
    if (hasTarget) {
final neg = _containsAny(targetVal, const ['غیر', 'نکرده', 'ندارد', 'خیر']) ||
(key == 'education_hawza' && !targetVal.contains('حوزوی'));
      final t = neg ? (entry.answerFalse ?? '') : (entry.answerTrue ?? '');
      if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
    }
  } else if (type == 'negative_single') {
    if (hasTarget) {
final notDone = _containsAny(targetVal, const ['نداده', 'نکرده', 'خیر']);
      final t = notDone ? (entry.answerNotDone ?? '') : (entry.answerDone ?? '');
      if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
    }
  } else if (type == 'possession') {
    if (hasTarget) {
if (_containsAny(targetVal, const ['ندارم', 'ندارد', 'نه', 'خیر'])) {
        final t = entry.answerNo ?? '';
        if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
} else if (_containsAny(targetVal, const ['دارم', 'دارد', 'بله', 'آره'])) {
        final t = entry.answerYes ?? '';
        if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
      } else if ((entry.answerOther ?? '').isNotEmpty) {
        ctx['target_val'] = _faThirdPerson(targetVal);
        answerText = _fillTemplate(entry.answerOther!, ctx);
      } else if ((entry.answer ?? '').isNotEmpty) {
        answerText = _fillTemplate(entry.answer!, ctx);
      }
    }
  } else if (key == 'family_divorce') {
    if (hasTarget) {
      if (_containsAny(targetVal, const ['هیچ', 'نمی', 'ندارد'])) {
        answerText = _fillTemplate('{target_name} طلاق را بدان معنا نمی‌داند.', ctx);
      } else {
        answerText = _fillTemplate('{target_name} سابقه طلاق در خانواده دارد.', ctx);
      }
    }
  } else if (hasTarget) {
    final t = entry.answer ?? '';
    if (t.isNotEmpty) {
      final tvThird = _faThirdPerson(targetValClean);
      ctx['target_val'] = tvThird;
      // فقط وقتی رشته تاریخ معتبر باشد تبدیل انجام می‌شود تا خطا ندهد.
      final adjusted = _endsWithFaVerb(tvThird) ? t.replaceAll(' است.', '.') : t;
      answerText = _fillTemplate(adjusted, ctx);
    }
  }

  return (priority: priorityText, answer: _cleanDup(answerText));
}

// ============================================================
// ?? ??????? ?????? ???? (??????? extraData)
// ============================================================

const List<(String, String)> _profileFields = [
  ('شهر محل تولد', 'birth_place'),
  ('نام پدر', 'father_name'),
  ('استان محل سکونت', 'province'),
  ('شهر محل سکونت', 'city'),
  ('محله', 'neighborhood'),
  ('وضعیت تأهل', 'marital_status'),
  ('تعداد فرزندان', 'children_count'),
  ('وضعیت سربازی', 'military_status'),
  ('آخرین مدرک تحصیلی', 'education_level'),
  ('رشته تحصیلی', 'education_field'),
  ('وضعیت تحصیل', 'education_status'),
  ('دانشگاه', 'university_name'),
  ('نوع دانشگاه', 'university_type'),
  ('تمایل به ادامه تحصیل', 'further_study'),
  ('وضعیت اشتغال', 'employment_status'),
  ('عنوان شغل', 'job_title'),
  ('دسته‌بندی شغل', 'job_category'),
  ('بخش شغلی', 'employment_sector'),
  ('نوع استخدام', 'employment_type'),
  ('محل کار', 'work_location'),
  ('شیفت کاری', 'work_shift'),
  ('ساعت کاری روزانه', 'work_hours'),
  ('جنسیت همکاران', 'workplace_gender'),
  ('درآمد ماهانه', 'income_range'),
  ('خودرو', 'car_ownership'),
  ('منزل شخصی', 'house_ownership'),
  ('قد (سانتی‌متر)', 'height'),
  ('وزن (کیلوگرم)', 'weight'),
  ('رنگ پوست', 'skin_tone'),
  ('رنگ مو', 'hair_color'),
  ('رنگ چشم', 'eye_color'),
  ('عمل زیبایی', 'beauty_procedure'),
  ('دین و مذهب', 'religion'),
  ('پایبندی مذهبی', 'religiosity_level'),
  ('وضعیت نماز', 'prayer_status'),
  ('وضعیت روزه', 'fasting_status'),
  ('خمس و زکات', 'khoms_practice'),
  ('مراسم مذهبی', 'religious_events'),
  ('نوع پوشش', 'hijab_style'),
  ('آرایش', 'makeup'),
  ('ارتباط با جنس مخالف', 'sex_relationships'),
  ('ارتباط در فامیل', 'sex_family_relationships'),
  ('نگرش به موسیقی', 'music_attitude'),
  ('نگرش به ولایت فقیه', 'velayat_faqih'),
  ('جهت‌گیری سیاسی', 'political_orientation'),
  ('مناسبت‌های سیاسی', 'political_events'),
  ('وضعیت سلامت', 'health_status'),
  ('باروری', 'fertility_status'),
  ('جراحی بزرگ', 'major_surgery'),
  ('مصرف دخانیات', 'substance_use'),
  ('فعالیت ورزشی', 'sport_activity'),
  ('فضای مجازی', 'social_media_usage'),
  ('میزان سفر', 'travel_frequency'),
  ('قومیت', 'ethnicity'),
('اصالت پدر', 'father_origin'),
   ('اصالت مادر', 'mother_origin'),
   ('تحصیلات پدر', 'father_education'),
   ('تحصیلات مادر', 'mother_education'),
   ('شغل پدر', 'father_job'),
   ('شغل مادر', 'mother_job'),
   ('وضعیت والدین', 'parent_status'),
   ('ترتیب تولد', 'birth_order'),
   ('تمکن مالی خانواده', 'family_wealth'),
   ('اعتقادات خانواده', 'religious_family'),
   ('طلاق در خانواده', 'divorce_in_family'),
   ('دخانیات در خانواده', 'family_substance_use'),
   ('نقش جنسیتی', 'gender_roles'),
   ('تقسیم کار خانگی', 'housework_division'),
   ('تصمیم‌گیری', 'decision_making'),
   ('رابطه با خانواده همسر', 'inlaw_relation'),
   ('محل سکونت ترجیحی', 'residence_preference'),
   ('زندگی با خانواده همسر', 'living_with_inlaws'),
   ('تعداد فرزندان ایده‌آل', 'ideal_children'),
   ('علایق و سرگرمی‌ها', 'hobbies'),
   ('تمایل به مهاجرت', 'migration_plan'),
   ('نقل مکان اضطراری', 'emergency_relocation'),
   ('تأمین جهیزیه', 'wedding_dowry'),
   ('مهریه (حداقل)', 'mahr_min_sekkeh'),
   ('مهریه (حداکثر)', 'mahr_max_sekkeh'),
];

// ============================================================
// ?? ????? ?????? ?????? (extraData)
// ============================================================

const Map<String, Map<String, String>> _profileValueLabels = {
  'gender': {'male': 'مرد', 'female': 'زن'},
  'marital_status': {
    'neverMarried': 'مجرد (هرگز ازدواج نکرده)',
    'never_married': 'مجرد (هرگز ازدواج نکرده)',
    'engagedBefore': 'مجرد (سابقه نامزدی)',
    'engaged_before': 'مجرد (سابقه نامزدی)',
    'marriedBefore': 'متأهل / سابقه عقد',
    'married_before': 'متأهل / سابقه عقد',
    'divorcedNoChild': 'مطلقه (بدون فرزند)',
    'divorced_no_child': 'مطلقه (بدون فرزند)',
    'divorcedWithChildCustody': 'مطلقه (با فرزند)',
    'divorcedWithChildOther': 'مطلقه (حضانت با همسر سابق)',
    'widowedNoChild': 'همسر فوت شده (بدون فرزند)',
    'widowedWithChild': 'همسر فوت شده (با فرزند)',
  },
  'children_count': {
    'none': 'بدون فرزند',
    'one': '۱ فرزند',
    'two': '۲ فرزند',
    'three': '۳ فرزند',
    'fourOrMore': '۴ فرزند و بیشتر',
  },
  'military_status': {
    'finished': 'پایان خدمت',
    'permanentExemption': 'معافیت دائم',
    'serving': 'مشمول',
  },
  'education_level': {
    'underDiploma': 'زیر دیپلم',
    'diploma': 'دیپلم',
    'associate': 'فوق دیپلم',
    'bachelor': 'کارشناسی',
    'master': 'کارشناسی ارشد',
    'professionalDoctorate': 'دکتری حرفه‌ای',
    'phd': 'دکتری تخصصی',
    'specialty': 'تخصص پزشکی',
    'subspecialty': 'فوق تخصص',
    'hawza': 'تحصیلات حوزوی',
  },
  'education_status': {'graduated': 'فارغ‌التحصیل', 'student': 'دانشجو'},
  'further_study': {'currently': 'بله', 'no': 'خیر', 'maybe': 'شاید در آینده'},
  'employment_status': {
    'fullTime': 'شاغل تمام‌وقت',
    'partTime': 'شاغل پاره‌وقت',
    'unemployed': 'بیکار',
    'unemployedSeeking': 'بیکار (در جستجوی کار)',
    'retired': 'بازنشسته',
  },
  'employment_sector': {
    'governmental': 'دولتی',
    'private': 'خصوصی',
    'selfEmployed': 'خوداشتغال',
  },
  'employment_type': {
    'official': 'رسمی',
    'contractual': 'قراردادی',
    'temporary': 'پیمانی',
    'hourly': 'ساعتی',
    'projectBased': 'پروژه‌ای',
  },
  'work_location': {
    'same_city': 'شهر محل سکونت',
    'same_province': 'استان محل سکونت',
    'outside_province': 'خارج از استان',
  },
  'work_shift': {
    'fixed': 'ثابت',
    'shiftWithoutNight': 'شیفتی (بدون شب)',
    'shiftWithNight': 'شیفتی (شامل شب)',
    'rotational': 'اقماری',
    'flexible': 'ساعات شناور',
  },
  'work_hours': {
    'under4': 'کمتر از ۴ ساعت',
    '_4_6': '۴ تا ۶ ساعت',
    '_6_8': '۶ تا ۸ ساعت',
    '_8_10': '۸ تا ۱۰ ساعت',
    'over10': 'بیش از ۱۰ ساعت',
  },
  'workplace_gender': {
    'sameGender': 'اغلب هم‌جنس',
    'mixed': 'ترکیبی',
    'oppositeGender': 'اغلب جنس مخالف',
  },
  'car_ownership': {'yes': 'دارد', 'no': 'ندارد'},
  'income_range': {
    'noIncome': 'درآمد ندارم',
    'under20': 'کمتر از ۲۰ میلیون تومان',
    '_20_30': 'بین ۲۰ تا ۳۰ میلیون تومان',
    '_30_40': 'بین ۳۰ تا ۴۰ میلیون تومان',
    '_40_50': 'بین ۴۰ تا ۵۰ میلیون تومان',
    '_50_80': 'بین ۵۰ تا ۸۰ میلیون تومان',
    'over80': 'بیش از ۸۰ میلیون تومان',
  },
  'house_ownership': {
    'yes': 'دارد',
    'no': 'ندارد',
    'installment': 'پیش خرید کرده‌ام',
    'able_to_buy': 'توانایی خرید دارد',
  },
  'skin_tone': {
    'fair': 'سفید',
    'mediumBrown': 'گندمی',
    'tan': 'سبزه',
    'dark': 'سیاه',
  },
  'hair_color': {
    'black': 'مشکی',
    'darkBrown': 'قهوه‌ای تیره',
    'light_brown': 'قهوه‌ای روشن',
    'blond': 'بلوند',
    'white': 'سفید',
  },
  'eye_color': {
    'black': 'مشکی',
    'darkBrown': 'قهوه‌ای',
    'honey': 'عسلی',
    'green': 'سبز',
    'blue': 'آبی',
    'gray': 'خاکستری',
  },
  'beauty_procedure': {'notDone': 'انجام نداده', 'done': 'انجام داده'},
  'religion': {
    'shia': 'اسلام (شیعه)',
    'sunni': 'اسلام (سنی)',
    'christian': 'مسیحیت',
    'jewish': 'یهودیت',
    'zoroastrian': 'زرتشتی',
    'noReligion': 'بی‌دین',
    'otherReligion': 'سایر ادیان',
  },
  'religiosity_level': {
    'veryReligious': 'بسیار مذهبی',
    'religious': 'مذهبی',
    'somewhatReligious': 'تا حدی مذهبی',
    'nonReligious': 'بی‌اعتقاد',
    'antiReligious': 'مخالف دین',
  },
  'prayer_status': {
    'alwaysOnTime': 'همیشه، اول وقت',
    'always': 'همیشه',
    'sometimes': 'گاهی',
    'never': 'هرگز',
  },
  'fasting_status': {
    'allRamadan': 'همه ماه رمضان',
    'sometimes': 'گاهی',
    'never': 'هیچ‌وقت',
  },
  'khoms_practice': {'yes': 'بله', 'no': 'خیر'},
'religious_events': {'always': 'همیشه', 'sometimes': 'گاهی', 'never': 'هرگز'},
  'hijab_style': {
    'alwaysChador': 'همیشه چادر',
    'sometimesChador': 'گاهی چادر/مانتو',
    'fullManteau': 'مانتوی پوشیده',
    'openManteau': 'مانتو و شال باز',
    'freeStyle': 'پوشش آزاد',
  },
  'makeup': {'never': 'هرگز', 'occasionally': 'گاهی ملایم', 'always': 'همیشه کامل'},
  'sex_relationships': {'official': 'رسمی و خشک', 'normal': 'معمولی', 'open': 'باز و راحت'},
  'sex_family_relationships': {
    'official': 'رسمی و خشک',
    'normal': 'معمولی',
    'open': 'باز و راحت',
  },
  'music_attitude': {
    'anyMusic': 'هر نوع موسیقی',
    'halalOnly': 'فقط مجاز',
    'never': 'اصلاً گوش نمی‌دهد',
  },
  'velayat_faqih': {'agree': 'موافق', 'disagree': 'مخالف'},
  'political_orientation': {
    'principlist': 'اصولگرا',
    'reformist': 'اصلاح‌طلب',
    'revolutionary': 'انقلابی',
    'subversive': 'مخالف نظام',
    'none': 'اهل سیاست نیست',
    'other': 'سایر',
  },
  'political_events': {'always': 'همیشه', 'sometimes': 'گاهی', 'never': 'هرگز'},
  'health_status': {
    'healthy': 'کاملاً سالم',
    'specificDisease': 'بیماری خاص',
    'thalassemia': 'تالاسمی',
    'disability': 'نقص عضو و معلولیت',
  },
  'fertility_status': {
    'healthy': 'بدون مشکل',
    'needsTreatment': 'نیاز به درمان',
    'diagnosedInfertility': 'ناباروری تشخیص داده شده',
  },
  'major_surgery': {'yes': 'داشته', 'no': 'نداشته'},
  'sport_activity': {
    'never': 'هرگز',
    'sometimes': 'گاهی',
    'regular': 'منظم',
    'professional': 'حرفه‌ای',
  },
  'social_media_usage': {
    'low': 'کم (کمتر از ۱ ساعت)',
    'moderate': 'متوسط (۱ تا ۳ ساعت)',
    'high': 'زیاد (بیش از ۳ ساعت)',
    'blogger': 'تولید محتوا',
  },
  'travel_frequency': {
    'never': 'هیچ‌وقت',
    'onceOrTwiceYear': '۱-۲ بار در سال',
    'threeOrFourYear': '۳-۴ بار در سال',
    'monthly': 'ماهانه',
    'weekly': 'هر هفته',
  },
  'ethnicity': {
    'fars': 'فارس',
    'turk': 'ترک',
    'kurd': 'کرد',
    'lor': 'لر',
    'baloch': 'بلوچ',
    'arab': 'عرب',
    'turkmen': 'ترکمن',
    'gilakMazani': 'گیلک/مازندرانی',
    'other': 'سایر',
  },
  'substance_use': {
    'none': 'هیچکدام',
    'cigarette': 'سیگار',
    'hookah': 'قلیان',
    'vape': 'ویپ',
    'alcohol': 'الکل',
    'drugs': 'مواد مخدر و روان‌گردان',
    'recovered': 'ترک کرده',
  },
  'family_substance_use': {
    'none': 'هیچکدام',
    'cigarette': 'سیگار',
    'hookah': 'قلیان',
    'vape': 'ویپ',
    'alcohol': 'الکل',
    'drugs': 'مواد مخدر و روان‌گردان',
    'recovered': 'ترک کرده',
  },
  'hobbies': {
    'reading': 'کتابخوانی',
    'cinema': 'سینما و سریال',
    'documentaries': 'تماشای مستند',
    'music': 'موسیقی',
    'playingInstrument': 'نواختن ساز',
    'sports': 'ورزش',
    'watchingSports': 'تماشای مسابقات',
    'nature': 'طبیعت‌گردی',
    'travel': 'سفر',
    'cooking': 'آشپزی',
    'handicrafts': 'صنایع دستی',
    'photography': 'عکاسی',
    'gaming': 'بازی‌های رایانه‌ای',
    'boardGames': 'بازی‌های فکری',
    'pets': 'حیوانات خانگی',
    'plants': 'پرورش گیاهان',
    'charity': 'کارهای خیریه',
    'religiousCeremonies': 'مراسم مذهبی',
    'culturalSocial': 'فعالیت فرهنگی',
    'socialMedia': 'فضای مجازی',
    'learning': 'یادگیری مهارت',
    'entrepreneurship': 'کارآفرینی',
    'other': 'سایر',
  },
  'social_media_platforms': {
    'instagram': 'اینستاگرام',
    'telegram': 'تلگرام',
    'whatsapp': 'واتساپ',
    'ita': 'ایتا/سروش/بله/روبیکا',
    'twitter': 'توییتر',
    'linkedin': 'لینکدین',
    'other': 'سایر',
  },
  'parent_status': {
    'bothAlive': 'هر دو در قید حیات',
    'fatherDeceased': 'پدر فوت شده',
    'motherDeceased': 'مادر فوت شده',
    'bothDeceased': 'هر دو فوت شده',
  },
  'birth_order': {
    'first': 'فرزند اول',
    'middle': 'فرزند وسط',
    'last': 'فرزند آخر',
    'onlyChild': 'تک فرزند',
  },
  'family_wealth': {'poor': 'ضعیف', 'average': 'متوسط', 'good': 'خوب', 'excellent': 'عالی'},
  'religious_family': {
    'veryReligious': 'بسیار مذهبی',
    'religious': 'مذهبی',
    'somewhatReligious': 'تا حدی مذهبی',
    'nonReligious': 'بی‌اعتقاد',
    'antiReligious': 'مخالف دین',
  },
  'divorce_in_family': {'none': 'هیچ‌کدام', 'parents': 'والدین', 'siblings': 'خواهر/برادر'},
  'gender_roles': {'traditional': 'سنتی', 'semiModern': 'نیمه‌مدرن', 'modern': 'مدرن'},
  'housework_division': {
    'allWoman': 'همه با زن',
    'mostlyWoman': 'عمدتاً زن',
    'equalSplit': 'تقسیم مساوی',
    'mostlyMan': 'عمدتاً مرد',
  },
  'decision_making': {
    'manAlone': 'مرد به تنهایی',
    'manConsultsWoman': 'مرد با مشورت زن',
    'bothTogether': 'هر دو با هم',
    'womanAlone': 'زن به تنهایی',
  },
  'inlaw_relation': {
    'minimalContact': 'حداقل ارتباط',
    'respectfulWithBoundaries': 'محترمانه با حریم',
    'closeAndIntimate': 'صمیمی و نزدیک',
  },
  'residence_preference': {
    'independent': 'مستقل',
    'withMyFamily': 'زندگی با خانواده خودم',
  },
  'living_with_inlaws': {'no': 'خیر', 'yes': 'در صورت ضرورت بله'},
  'ideal_children': {
    'noChildren': 'بدون فرزند',
    'one': '۱ فرزند',
    'two': '۲ فرزند',
    'three': '۳ فرزند',
    'fourOrMore': '۴ فرزند و بیشتر',
  },
  'migration_plan': {'no': 'ندارد', 'insideCountry': 'داخل کشور', 'outsideCountry': 'خارج کشور'},
  'emergency_relocation': {
    'no': 'خیر',
    'yesInside': 'بله، داخل کشور',
    'yesOutside': 'بله، خارج کشور',
    'yesBoth': 'بله، هر دو',
  },
  'wedding_dowry': {
    'sharedCosts': 'مشترک',
    'groomResponsibility': 'بر عهده داماد',
    'brideResponsibility': 'بر عهده عروس',
    'no_specific': 'مشخص نشده',
    'other': 'سایر',
  },
  'father_education': {
    'illiterate': 'بی‌سواد',
    'underDiploma': 'زیر دیپلم',
    'diploma': 'دیپلم',
    'associate': 'فوق دیپلم',
    'bachelor': 'کارشناسی',
    'master': 'کارشناسی ارشد',
    'phd': 'دکتری',
    'hawza': 'حوزوی',
    'other': 'سایر',
  },
  'mother_education': {
    'illiterate': 'بی‌سواد',
    'underDiploma': 'زیر دیپلم',
    'diploma': 'دیپلم',
    'associate': 'فوق دیپلم',
    'bachelor': 'کارشناسی',
    'master': 'کارشناسی ارشد',
    'phd': 'دکتری',
    'hawza': 'حوزوی',
    'other': 'سایر',
  },
};

// ============================================================
// ?? ??????? ?????? ????????? ?? ??????/???????
// ============================================================

const List<String> _maleOnlyProfileKeys = [
  'military_status',
  'exemption_description',
  'residence_preference',
];
const List<String> _femaleOnlyProfileKeys = [
  'hijab_style',
  'makeup',
  'living_with_inlaws',
];
