// lib/app/pages/matchmaking/views/case_detail_mobile_view.dart
//
// نسخه موبایل صفحه «جزئیات پرونده» — متصل به بک‌اند مانند دسکتاپ
// فقط محتوای اصلی (هدر، استاتوس بار، فوتر حذف شده)

import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/session_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_footer_nav.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_table.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/secretary_setup_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/role_action_hub_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_picker_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_section.dart'
    show StrictnessResultArgs;
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ============================================================
// 🎨 رنگ‌های ثابت
// ============================================================

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(num value) {
  var result = '';
  for (final ch in value.toString().split('')) {
    final parsed = int.tryParse(ch);
    result += parsed != null ? _faDigits[parsed] : ch;
  }
  return result;
}

String _faPercent(int value) => '${_faNum(value)}٪';

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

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
  if (RegExp(r'[a-zA-Z]').hasMatch(s)) return '—';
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

List<dynamic> _listOf(dynamic v) => v is List ? v : const [];

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  return DateHelper.parseApi(v.toString());
}

// ============================================================
// 📦 مدل دادهٔ پرونده
// ============================================================

enum _ColorType { cyan, blue, purple, orange, red, green }

class _CategoryCard {
  const _CategoryCard(this.title, this.description, this.icon, this.colorType);
  final String title;
  final String description;
  final IconData icon;
  final _ColorType colorType;
}

enum _Level { necessary, important, preferred;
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

  bool get isEmpty => applicant == '—' && priority == '—';
}

class _CaseData {
  const _CaseData(this.raw, {this.isOwnCase = false});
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
  String get currentStepLabel => _str(raw['current_step_label'], fallback: currentStep);
  String get statusDisplay => _str(raw['status_display']);
  bool get isClosed => currentStep == 'CLOSED' || currentStep == 'CANCELLED';

  /// پرونده فعال است؟ (پرونده‌های رد/بسته/لغو شده is_active=false دارند)
  bool get isActive {
    final v = raw['is_active'];
    if (v is bool) return v;
    return !isClosed;
  }

  /// سوییچ اشتراک موسسه/مرکز برای نمایش عکس پروفایل.
  bool get profilePhotoAllowed {
    final v = raw['profile_photo_allowed'];
    if (v is bool) return v;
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
  String get genderLabel => gender == 'male' ? 'مرد' : gender == 'female' ? 'زن' : 'نامشخص';
  DateTime? get customerBirthDate => _parseDate(customer['birth_date']);
  int? get age => customerBirthDate?.year == null ? null
      : DateTime.now().year - customerBirthDate!.year -
          ((DateTime.now().month < customerBirthDate!.month ||
              (DateTime.now().month == customerBirthDate!.month &&
                  DateTime.now().day < customerBirthDate!.day)) ? 1 : 0);

  String get customerCity => profileValue('city') == '—' ? '—' : profileValue('city');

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

  double get strictness => raw['strictness'] is num ? (raw['strictness'] as num).toDouble() : 0;
  Map<String, double> get strictnessSections {
    final v = raw['strictness_sections'];
    if (v is! Map) return const {};
    return v.map((k, val) => MapEntry(k.toString(), val is num ? val.toDouble() : 0));
  }

  List<dynamic> get aiChatSummary => _listOf(raw['ai_chat_summary']);
  int get aiStepCount => aiChatSummary.fold<int>(0, (sum, s) => sum + _listOf(_mapOf(s)['steps']).length);

  Map<String, dynamic>? get mediatorSession =>
      raw['mediator_session'] is Map ? _mapOf(raw['mediator_session']) : null;
  Map<String, dynamic>? get mediatorAssessment =>
      _subMap(mediatorSession, 'assessment').isEmpty ? null : _subMap(mediatorSession, 'assessment');
  Map<String, dynamic>? get counselorSession =>
      raw['counselor_session'] is Map ? _mapOf(raw['counselor_session']) : null;
  Map<String, dynamic>? get counselorAssessment =>
      _subMap(counselorSession, 'assessment').isEmpty ? null : _subMap(counselorSession, 'assessment');
  Map<String, dynamic>? get clinicalDecision =>
      raw['clinical_decision'] is Map ? _mapOf(raw['clinical_decision']) : null;
  List<dynamic> get psychiatricReferrals => _listOf(raw['psychiatric_referrals']);
  List<dynamic> get workflowHistory => _listOf(raw['workflow_history']);
  List<dynamic> get statusHistory => _listOf(raw['status_history']);
  List<dynamic> get caseSessions => _listOf(raw['sessions']);

  String profileRaw(String key) {
    if (key == 'birth_date') return customerBirthDate == null ? '' : DateHelper.toPersianDateShort(customerBirthDate!);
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
          final parts = v.map((e) => _faSafe(labeled[e.toString()] ?? e.toString())).where((s) => s.isNotEmpty && s != 'None' && s != '-1').toList();
          return parts.isEmpty ? '—' : parts.join('، ');
        }
        return labeled[raw] ?? _faSafe(raw);
      }
      return _faSafe(raw);
    }
    switch (key) {
      case 'birth_date': return customerBirthDate == null ? '—' : DateHelper.toPersianDateShort(customerBirthDate!);
      case 'gender': return genderLabel;
      default: return '—';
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

  List<PriorityGroup> get priorityGroups =>
      PriorityData.allGroups.where((g) => g.gender == 'all' || g.gender == gender).toList();

  PriorityGroup? groupByField(String field) {
    for (final g in PriorityData.allGroups) {
      if (g.field == field) return g;
    }
    return null;
  }

  String importanceFieldOf(String field) => _importanceFieldMap[field] ?? '${field}_importance';

  String groupImportance(PriorityGroup g) {
    final v = extra[importanceFieldOf(g.field)];
    if (v == null || v.toString().trim().isEmpty || v.toString() == 'None') return 'فرقی نمی‌کند';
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
        return '—';
      }
      final a = mn is num ? mn.toInt() : -1;
      final b = mx is num ? mx.toInt() : -1;
      if (a >= 0 && b >= 0) return 'بین $a تا $b';
      if (a >= 0) return 'حداقل $a';
      if (b >= 0) return 'حداکثر $b';
      return '—';
    }
    final v = data[g.field];
    if (v == null) return '—';
    if (v is List) {
      if (v.isEmpty) return '—';
      return v.map((e) => _faSafe(_optionTitle(opts, e.toString()))).join('، ');
    }
    final id = v.toString().trim();
    if (id.isEmpty || id == 'None' || id == '-1') return '—';
    if (opts.isNotEmpty) return _faSafe(_optionTitle(opts, id));
    return _faSafe(id);
  }

  String _optionTitle(List<PriorityOption> opts, String id) {
    for (final o in opts) {
      if (o.id == id) return o.title;
    }
    final clean = id.replaceFirst(RegExp(r'^.*_no_matter$'), 'no_matter');
    for (final o in opts) { if (o.id == clean) return o.title; }
    for (final o in opts) { if (o.id == 'no_matter' && (id == 'no_matter' || id.endsWith('_no_matter'))) return o.title; }
    for (final o in opts) { if (id.endsWith('_${o.id}') || o.id.endsWith('_$id')) return o.title; }
    return id;
  }

  List<PriorityGroup> get filledPriorityGroups => priorityGroups.where((g) => groupValue(g) != '—').toList();
  bool get hasPriorities => filledPriorityGroups.isNotEmpty;

  List<_CompareRow> get compareRows {
    final rows = <_CompareRow>[];
    final ownerName = fullName == 'بدون نام' ? 'متقاضی' : fullName;
    final city = profileValue('city');
    for (final f in _compareFields) {
      final group = groupByField(f.fkey);
      if (group == null) continue;
      final applicant = profileValue(f.pkey);
      final priority = groupValue(group);
      if (applicant == '—' && priority == '—') continue;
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

  /// جملهٔ اولویت عمومی — fallback وقتی معیار در دیکشنری نیست.
  String _comparePrioritySentence(String title, String value, String importance) {
    final cleanValue = (value == '—') ? '' : value.trim();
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

  /// جملهٔ مشخصات عمومی — fallback وقتی معیار در دیکشنری نیست.
  String _compareSpecSentence(String title, String value) {
    final cleanValue = (value == '—') ? '' : value.trim();
    if (cleanValue.isEmpty) return '';
    if (_endsWithFaVerb(cleanValue)) return 'خودش $cleanValue';
    return 'خودش ${_faThirdPerson(cleanValue)} است.';
  }
  bool get hasComparison => compareRows.isNotEmpty;

  List<dynamic> get courseExamAssignments => _listOf(raw['course_exam_assignments']);

  bool get isConditionalCourseExam {
    final a = counselorAssessment;
    return a != null && a['applicant_status'] == 'conditionalWithCourseExam';
  }

  List<PriorityGroup> get topPriorityGroups {
    final filled = filledPriorityGroups.where((g) => importanceWeight(g) >= 65).toList()..sort((a, b) => importanceWeight(b).compareTo(importanceWeight(a)));
    if (filled.isEmpty) {
      final any = filledPriorityGroups.toList()..sort((a, b) => importanceWeight(b).compareTo(importanceWeight(a)));
      return any.take(3).toList();
    }
    return filled.take(3).toList();
  }
}

const Map<String, int> _importanceWeightMap = {
  'no_matter': 0, 'low': 5, 'moderate': 20, 'important': 65, 'redline': 100,
};

// ============================================================
// 📄 جمع‌بندی هوشمند (AI Summary)
// ============================================================

class _AiSummary {
  const _AiSummary({this.analysis = '', this.strengths = const [], this.sensitivities = const [], this.review = const [], this.counselorAnalysis = ''});
  final String analysis;
  final List<String> strengths;
  final List<String> sensitivities;
  final List<String> review;
  final String counselorAnalysis;
  bool get isEmpty => analysis.isEmpty && strengths.isEmpty && sensitivities.isEmpty && review.isEmpty && counselorAnalysis.isEmpty;

  factory _AiSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const _AiSummary();
    List<String> toStringList(dynamic v) => v is List ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : const [];
    return _AiSummary(
      analysis: (json['analysis']?.toString() ?? '').trim(),
      strengths: toStringList(json['strengths']),
      sensitivities: toStringList(json['sensitivities']),
      review: toStringList(json['review']),
      counselorAnalysis: (json['counselor_analysis']?.toString() ?? '').trim(),
    );
  }
}

// ============================================================
// 📄 صفحه اصلی موبایل
// ============================================================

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

class CaseDetailMobileView extends StatefulWidget {
  const CaseDetailMobileView({super.key, this.caseId});
  final int? caseId;

  @override
  State<CaseDetailMobileView> createState() => _CaseDetailMobileViewState();
}

class _CaseDetailMobileViewState extends State<CaseDetailMobileView> {
  _CaseData? _data;
  _AiSummary? _aiSummary;
  bool _loading = true;
  bool _smartSearchLocked = false;
  String? _smartSearchLockMessage;
  String? _smartSearchLockCode;
  bool _summaryLoading = false;
  String? _error;
  int _activeTabIndex = 0;
  final Set<_TabType> _hiddenTabs = {_TabType.searchHistory};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void didUpdateWidget(CaseDetailMobileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    }
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() { _loading = true; _error = null; });
    }
    try {
      int? caseId = widget.caseId;
      if (caseId == null) {
        final resp = await ApiClient().dio.get('/matchmaking/my-case/detail/');
        if (resp.data is! Map<String, dynamic>) {
          if (!mounted) return;
          setState(() { _loading = false; _error = 'پرونده‌ای برای این متقاضی یافت نشد.'; });
          return;
        }
        if (!mounted) return;
        setState(() { _data = _CaseData(Map<String, dynamic>.from(resp.data), isOwnCase: true); _loading = false; });
        _probeSmartSearch();
        _loadSummaryIfReady();
        if (mounted) _preloadEmptyTabs();
        return;
      }
      final scopeReady = await waitForConcreteCenterScope(context);
      if (!mounted) return;
      if (!scopeReady) {
        setState(() {
          _loading = false;
          _error =
              'دامنهٔ مرکز هنوز آماده نیست. تلاش مجدد بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
        });
        return;
      }
      final center = Provider.of<CenterProvider>(context, listen: false);
      final resp = await ApiClient().dio.get(
        '/matchmaking/cases/$caseId/',
        queryParameters: {'center_id': center.centerId, 'region_id': center.regionId},
      );
      if (resp.data is! Map<String, dynamic>) {
        setState(() { _loading = false; _error = 'پاسخ سرور نامعتبر است.'; });
        return;
      }
      if (!mounted) return;
      final payload = _casePayload(Map<String, dynamic>.from(resp.data as Map));
      final returnedId = _payloadCaseId(payload);
      if (returnedId != null && returnedId != caseId) {
        setState(() {
          _loading = false;
          _error = 'پاسخ سرور با این پرونده هم‌خوان نیست.';
        });
        return;
      }
      setState(() { _data = _CaseData(payload); _loading = false; });
      _loadSummaryIfReady();
      if (mounted) _preloadEmptyTabs();
      _loadWorkflowRuntime();
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = e is DioException ? e.friendlyMessage : 'خطا در دریافت اطلاعات'; });
    }
  }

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

  /// اگر مشخصات/اولویت خالی باشد LLM صدا زده نمی‌شود و تب تحلیل مخفی می‌ماند.
  void _loadSummaryIfReady() {
    final data = _data;
    if (data == null || (!data.hasPersonal && !data.hasPriorities)) {
      if (!mounted) return;
      setState(() {
        _aiSummary = const _AiSummary();
        _summaryLoading = false;
      });
      _setTabHidden(_TabType.smartAnalysis, true);
      return;
    }
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    if (!mounted) return;
    setState(() { _summaryLoading = true; _aiSummary = null; });
    _setTabHidden(_TabType.smartAnalysis, false);
    try {
      final path = widget.caseId == null
          ? '/matchmaking/my-case/summary/'
          : '/matchmaking/cases/${widget.caseId}/smart-summary/';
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
      final summary = _AiSummary.fromJson(resp.data is Map<String, dynamic> ? resp.data : null);
      setState(() { _aiSummary = summary; _summaryLoading = false; });
      // جمع‌بندی خالی/خطا → تب «تحلیل هوشمند» نمایش داده نمی‌شود.
      _setTabHidden(_TabType.smartAnalysis, summary.isEmpty);
    } catch (_) {
      if (mounted) setState(() { _aiSummary = const _AiSummary(); _summaryLoading = false; });
      _setTabHidden(_TabType.smartAnalysis, true);
    }
  }

  /// بارگذاری مسیر و مرحلهٔ جاری از گردش‌کار همین پرونده.
  /// فقط پرونده‌های کارکنانی؛ پروندهٔ خودِ مشتری به این پایان‌نقطهٔ
  /// کارکنانی دسترسی ندارد و استپرِ داینامیک برای او نمی‌آید.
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

  Future<void> _preloadEmptyTabs() async {
    final caseId = widget.caseId ?? _data?.caseId;
    final service = AcquaintanceService();

    // پروندهٔ خودِ متقاضی: پایان‌نقطهٔ کارشناسی با توکن مشتری باز نمی‌شود؛
    // نسخهٔ محدود (my-case) صدا زده می‌شود.
    final history = (_data?.isOwnCase ?? false)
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
    if (changed && mounted) setState(() {});
  }

  List<_TabType> get _visibleTabs {
    final d = _data;
    if (d == null) return [_TabType.overview];
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    if (roleCodes.contains('secretary')) {
      final list = <_TabType>[_TabType.overview];
      if (d.mediatorSession != null || d.counselorSession != null) list.add(_TabType.sessions);
      return list.where((t) => !_hiddenTabs.contains(t)).toList();
    }
    final list = <_TabType>[_TabType.overview];
    list.add(_TabType.smartAnalysis);
    if (d.hasPersonal) list.add(_TabType.personal);
    if (d.hasPriorities) list.add(_TabType.priorities);
    if (d.hasComparison) list.add(_TabType.comparison);
    if (d.aiStepCount > 0) list.add(_TabType.smartChat);
    if (d.mediatorSession != null || d.counselorSession != null) list.add(_TabType.sessions);
    if (d.mediatorAssessment != null) list.add(_TabType.mediator);
    if (d.counselorAssessment != null) list.add(_TabType.counselor);
    if (d.isConditionalCourseExam || d.courseExamAssignments.isNotEmpty) {
      list.add(_TabType.courseExam);
    }
    if (d.psychiatricReferrals.isNotEmpty) list.add(_TabType.psychiatrist);
    if (d.clinicalDecision != null) list.add(_TabType.clinical);
    list.add(_TabType.searchHistory);
    return list.where((t) => !_hiddenTabs.contains(t)).toList();
  }

  /// پیشنهاد گزینه: اگر درخواست معرفی فعالی وجود دارد پیام می‌دهد؛
  /// وگرنه صفحهٔ جستجوی هوشمند برای همین متقاضی باز می‌شود.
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

    final caseId = widget.caseId ?? data.caseId;
    if (caseId != null) {
      _checkIntroductionBeforeSuggest(caseId: caseId, resolvedCustomerId: resolvedCustomerId);
      return;
    }
    _staffPrecheckThenOpen(resolvedCustomerId);
  }

  /// پیش‌بررسی «پیشنهاد گزینه» برای خود متقاضی (توکن مشتری):
  /// در صورت عدم مجوز، پیام بک‌اند همان‌جا نمایش داده می‌شود.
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
  /// باشد، پیام همان‌جا در همین صفحه نمایش داده می‌شود و کاربر به صفحهٔ
  /// دیگری نمی‌رود.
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
    final data = _data;
    if (data != null && !data.isActive) {
      ToastService().showErrorGlobal(
        'این پرونده رد/بسته شده است و امکان استفاده از جستجوی هوشمند وجود ندارد',
      );
      return;
    }
    context.go(
      // خود متقاضی بدون customerId می‌رود تا مسیر «جستجوی خودش» (یک گزینه)
      // و پایان‌نقطهٔ درست (my) طی شود.
      (_data?.isOwnCase ?? false)
          ? '/matchmaking/smart-search?caseId=${widget.caseId}'
          : '/matchmaking/smart-search?customerId=$resolvedCustomerId'
                '&caseId=${widget.caseId}',
    );
  }

  /// تحلیل دو نفره: نفر اول = مشتری همین پرونده؛ نفر دوم از لیست
  /// مشتریان جنس مخالف انتخاب می‌شود.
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

  Future<AdminCandidateOption?> _pickSecondCustomer(String gender) {
    return showPairAnalysisPickerDialog(context, gender: gender);
  }

  /// تشخیص سخت‌گیری: باز کردن صفحه «نتیجه جلسه خواستگاری» (UI موبایل)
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

    // همان مسیر دسکتاپ تا API/آرگومان یکی باشد؛ UI با عرض صفحه عوض می‌شود
    await context.push(
      '/customer-dashboard/strictness-result',
      extra: StrictnessResultArgs(
        customerId: cid,
        customerName: data.fullName,
      ),
    );
    if (mounted) _silentRefresh();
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
        ToastService().showInfoGlobal('معرفی یا بلاکی برای نمایش وجود ندارد.');
        return;
      }
    } catch (_) {
      ToastService().showInfoGlobal('معرفی یا بلاکی برای نمایش وجود ندارد.');
      return;
    }
    context.push('/matchmaking/cases/$caseId/intro-report');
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

  int get _safeIndex => _activeTabIndex.clamp(0, _visibleTabs.length - 1);

  /// پروندهٔ خودِ متقاضی (`/customer-dashboard/my-case`) — فوتر گردش‌کار + بک هدر.
  bool get _asCustomerMyCase => widget.caseId == null;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      if (_asCustomerMyCase) {
        return MobilePageScaffold(
          title: 'پرونده من',
          bodyScrollable: false,
          fullBleedHorizontal: true,
          bodyPadding: EdgeInsets.zero,
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(backgroundColor: context.palette.scaffoldBackground, body: const Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _data == null) {
      final errBody = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(IconsaxPlusLinear.danger, size: 56, color: context.palette.error.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_error ?? 'پرونده یافت نشد.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w600, color: context.palette.onSurfaceVariant)),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: _loadData, icon: const Icon(IconsaxPlusLinear.refresh, size: 18), label: const Text('تلاش مجدد')),
          ],
        ),
      );
      if (_asCustomerMyCase) {
        return MobilePageScaffold(
          title: 'پرونده من',
          bodyScrollable: false,
          fullBleedHorizontal: true,
          bodyPadding: EdgeInsets.zero,
          body: errBody,
        );
      }
      return Scaffold(
        backgroundColor: context.palette.scaffoldBackground,
        body: errBody,
      );
    }
    final data = _data!;
    final tabs = _visibleTabs;

    final pad = CaseDetailTokens.pagePadMobile;
    // فوتر curved روی Stack است؛ فاصله را داخل اسکرول می‌گذاریم
    // (ادمین: hatefAdminFooterScrollPad مثل داشبورد/لیست پرونده).
    final double footerPad = _asCustomerMyCase
        ? CustomerFooterNav.bodyClearance +
            MediaQuery.viewPaddingOf(context).bottom +
            16
        : hatefAdminFooterScrollPad(context);
    final scrollBody = CaseDetailPageBackdrop(
      child: SingleChildScrollView(
        // فیزیک از ScrollBehavior سراسری (main.dart) می‌آید: در
        // اندروید/وب Clamping — خواست کاربر: صفحهٔ «پرونده من»
        // پایین‌تر از آخرین کارت فضای بی‌نهایت اسکرول نداشته باشد؛
        // لرزانه فقط مختص iOS است.
        padding: EdgeInsets.fromLTRB(
          pad.left,
          MediaQuery.sizeOf(context).width >= 576 ? 0 : pad.top,
          pad.right,
          pad.bottom + footerPad,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SmartSearchLock(
              locked: _smartSearchLocked,
              message: _smartSearchLockMessage,
              code: _smartSearchLockCode,
              child: _HeroCard(
                data: data,
                onRefresh: _loadData,
                onSuggest: _suggestOptions,
                onPairAnalysis: _openPairAnalysis,
                onRedlineDiagnosis: _openRedlineDiagnosis,
                onIntroReport: _openIntroReport,
              ),
            ),
            if (data.pendingEditRequests.isNotEmpty) ...[
              const SizedBox(height: 12),
              _PendingEditRequestsCard(
                data: data,
                onDecide: _decideEditRequest,
              ),
            ],
            const SizedBox(height: 16),
            _CategoryCardsRow(data: data),
            const SizedBox(height: 16),
            _MobileTabBar(
              tabs: tabs,
              activeIndex: _safeIndex,
              onTap: (i) => setState(() => _activeTabIndex = i),
            ),
            const SizedBox(height: 16),
            // Offstage به‌جای IndexedStack: تب غیرفعال فضا نمی‌گیرد
            // (IndexedStack ارتفاع را به بلندترین تب می‌کشید → اسکرول خالی).
            // وضعیت فرم تب‌ها با ماندن در درخت حفظ می‌شود.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Offstage(
                    offstage: i != _safeIndex,
                    child: TickerMode(
                      enabled: i == _safeIndex,
                      child: _buildTabContent(tabs[i], data),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    if (_asCustomerMyCase) {
      return MobilePageScaffold(
        title: 'پرونده من',
        bodyScrollable: false,
        fullBleedHorizontal: true,
        bodyPadding: EdgeInsets.zero,
        body: scrollBody,
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.palette.scaffoldBackground,
        body: SafeArea(
          top: false,
          bottom: false,
          child: scrollBody,
        ),
      ),
    );
  }

  void _silentRefresh() {
    _loadData(silent: true);
  }

  Widget _buildTabContent(_TabType tab, _CaseData data) {
    switch (tab) {
      case _TabType.overview:
        return _OverviewContent(data: data);
      case _TabType.smartAnalysis:
        return _SmartAnalysisTab(aiSummary: _aiSummary, loading: _summaryLoading);
      case _TabType.personal:
        return _PersonalTab(data: data, onSaved: _silentRefresh);
      case _TabType.priorities:
        return _PrioritiesTab(data: data, onSaved: _silentRefresh);
      case _TabType.comparison:
        return _ComparisonTab(data: data, onSaved: _silentRefresh);
      case _TabType.smartChat:
        return _SmartChatTab(data: data);
      case _TabType.sessions:
        return _SessionsTab(
          data: data,
          caseId: widget.caseId,
          onChanged: _silentRefresh,
        );
      case _TabType.mediator:
        return _MediatorOpinionTab(data: data, onSaved: _silentRefresh);
      case _TabType.counselor:
        return _CounselorOpinionTab(data: data, onSaved: _silentRefresh);
      case _TabType.courseExam:
        return _CourseExamTab(data: data, onRefresh: _silentRefresh);
      case _TabType.psychiatrist:
        return _PsychiatristOpinionTab(data: data, onSaved: _silentRefresh);
      case _TabType.clinical:
        return _ClinicalOpinionTab(data: data, onSaved: _silentRefresh);
      case _TabType.searchHistory:
        return _SearchHistoryTab(data: data);
    }
  }
}

// ============================================================
// 🏷 تایپ تب‌ها
// ============================================================

enum _TabType {
  overview('نمای کلی', IconsaxPlusLinear.category),
  smartAnalysis('تحلیل هوشمند', IconsaxPlusLinear.magic_star),
  personal('مشخصات فردی', IconsaxPlusLinear.profile),
  priorities('اولویت‌ها', IconsaxPlusLinear.heart),
  comparison('مقایسه', IconsaxPlusLinear.arrow_swap_horizontal),
  smartChat('نتیجه مشاوره هوشمند', IconsaxPlusLinear.message_programming),
  sessions('جلسات', IconsaxPlusLinear.calendar_1),
  mediator('نظر واسط', IconsaxPlusLinear.people),
  counselor('نظر مشاور', IconsaxPlusLinear.message_question),
  courseExam('دوره و آزمون', IconsaxPlusLinear.teacher),
  psychiatrist('روان‌پزشک', IconsaxPlusLinear.health),
  clinical('بالینی', IconsaxPlusLinear.hospital),
  searchHistory('سابقه جستجو', IconsaxPlusLinear.search_normal_1);

  const _TabType(this.title, this.icon);
  final String title;
  final IconData icon;
}

// ============================================================
// 📌 نوار تب‌های موبایل
// ============================================================

class _MobileTabBar extends StatelessWidget {
  const _MobileTabBar({required this.tabs, required this.activeIndex, required this.onTap});
  final List<_TabType> tabs;
  final int activeIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return CaseDetailPanel(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: SizedBox(
        height: 56,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          physics: const BouncingScrollPhysics(),
          itemCount: tabs.length,
          itemBuilder: (context, index) {
            return CaseDetailTabPill(
              label: tabs[index].title,
              icon: tabs[index].icon,
              active: index == activeIndex,
              onTap: () => onTap(index),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// ۱. کارت اصلی اطلاعات پرونده (Hero Card)
// ============================================================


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
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 430;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isNarrow) ...[
                Center(child: _ProfileColumn(data: data)),
                const SizedBox(height: 16),
                _InfoColumn(data: data),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ProfileColumn(data: data),
                    const SizedBox(width: 20),
                    Expanded(child: _InfoColumn(data: data)),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              _HeroButtons(
                data: data,
                onRefresh: onRefresh,
                onSuggest: onSuggest,
                onPairAnalysis: onPairAnalysis,
                onRedlineDiagnosis: onRedlineDiagnosis,
                onIntroReport: onIntroReport,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileColumn extends StatelessWidget {
  const _ProfileColumn({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initial = data.fullName.isEmpty ? '؟' : data.fullName.trim().characters.first;
    final asset = data.gender == 'male'
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CaseDetailHeroAvatar(
          initial: initial,
          size: 130,
          image: _casePhotoUrl(data) != null
              ? CachedNetImage(
                  _casePhotoUrl(data)!,
                  fit: BoxFit.cover,
                  width: 130,
                  height: 130,
                )
              : SmartImage.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => Container(
              color: p.primaryContainer.withValues(alpha: 0.4),
              alignment: Alignment.center,
              child: Text(initial, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 48, fontWeight: FontWeight.w800, color: p.primary500)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('وضعیت پرونده', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w600, color: context.palette.onSurface.withValues(alpha: 0.7))),
        const SizedBox(height: 8),
        _StatusBadge(data: data),
      ],
    );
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
      case 'MEDIATOR_PENDING': case 'COUNSELOR_PENDING': case 'CLINICAL_PENDING': case 'PSYCHIATRIC_PENDING': return p.warning;
      case 'MARRIED': return p.success;
      default: return p.info;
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
      label: locked && suffix.isNotEmpty ? '$base · $suffix' : base,
      color: locked ? context.palette.warning : _color(context),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  const _InfoColumn({required this.data});
  final _CaseData data;

  String _fmtDate(dynamic raw) {
    final d = _parseDate(raw);
    return d == null ? '—' : DateHelper.toPersianDateShort(d);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // باگ ۳۲ — بعد ازدواج لیبل پروفایل «مجرد» گمراه‌کننده است.
    final marital = data.currentStep == 'MARRIED'
        ? 'متأهل (ازدواج موفق)'
        : data.profileValue('marital_status');
    final items = [
      (IconsaxPlusLinear.calendar_1, data.age != null ? '${_faNum(data.age!)} ساله' : 'سن نامشخص', p.primary500),
      (IconsaxPlusLinear.heart, marital == '—' ? 'نامشخص' : marital, p.appsColor),
      (IconsaxPlusLinear.profile, data.genderLabel, p.info),
      (IconsaxPlusLinear.location, data.customerCity == '—' ? 'شهر نامشخص' : data.customerCity, p.feat),
    ];
    final createdLabel = _fmtDate(data.raw['created_at']);
    final updatedLabel = _fmtDate(data.raw['updated_at']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(IconsaxPlusLinear.verify, size: 22, color: p.primary500),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                data.fullName,
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 26, fontWeight: FontWeight.w800, color: p.onSurface, height: 1.25),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'کد پرونده: ${data.caseNumber.isNotEmpty ? data.caseNumber : (data.customerCode.isNotEmpty ? data.customerCode : '---')}',
          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w600, color: p.onSurface.withValues(alpha: 0.65)),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              CaseDetailInfoChip(icon: item.$1, label: item.$2, color: item.$3),
          ],
        ),
        const SizedBox(height: 12),
        Container(height: 1, color: p.divider.withValues(alpha: 0.9)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.calendar_1,
              label: 'تاریخ ثبت: $createdLabel',
              color: p.onSurfaceVariant,
            ),
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.calendar_edit,
              label: 'آخرین بروزرسانی: $updatedLabel',
              color: p.onSurfaceVariant,
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// دکمه‌های عملیاتی — دقیقاً همان دکمه‌ها و رنگ‌های نسخهٔ دسکتاپ
// ============================================================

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
    final buttons = <Widget>[
      ?roleButton,
      if (!hideExpertCtas)
        CaseDetailActionButton(
          label: suggestLocked ? 'پیشنهاد گزینه (قفل)' : 'پیشنهاد گزینه',
          color: suggestLocked ? p.onSurfaceVariant : p.appsColor,
          textColor: suggestLocked ? p.surface : p.onAppsColor,
          icon: suggestLocked ? Icons.lock_rounded : IconsaxPlusLinear.magic_star,
          width: double.infinity,
          compact: true,
          onTap: suggestLocked
              ? () => ToastService().showErrorGlobal(lockMessage)
              : onSuggest,
        ),
      if (!data.isOwnCase && !hideExpertCtas)
        CaseDetailActionButton(
          label: 'تحلیل دو نفره',
          color: p.pairActionColor,
          textColor: p.onPairActionColor,
          icon: Icons.compare_arrows_rounded,
          width: double.infinity,
          compact: true,
          onTap: onPairAnalysis,
        ),
      if (!hideExpertCtas)
        CaseDetailActionButton(
          label: 'تشخیص سخت‌گیری',
          color: p.redlineColor,
          textColor: p.onRedlineColor,
          icon: Icons.tune_rounded,
          width: double.infinity,
          compact: true,
          onTap: onRedlineDiagnosis,
        ),
      CaseDetailActionButton(
        label: 'گزارش معرفی‌ها',
        color: p.primary500,
        textColor: Colors.white,
        icon: IconsaxPlusLinear.send_2,
        width: double.infinity,
        compact: true,
        onTap: onIntroReport,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          buttons[i],
        ],
      ],
    );
  }

  Widget _secretaryButton(BuildContext context) {
    final p = context.palette;
    return CaseDetailActionButton(
      label: 'تنظیم جلسه اول (منشی)',
      color: p.primary500,
      textColor: p.onPrimary,
      icon: IconsaxPlusLinear.calendar_edit,
      width: double.infinity,
      compact: true,
      onTap: () {
        final runtime =
            Provider.of<CaseProvider>(context, listen: false).caseWorkflow;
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

    // منشی: فقط اگر ویژگی SECRETARY در گردش‌کار این پرونده باشد و
    // سرور کاربر را نقشِ همان مرحله بداند (is_actor).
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
    final resolvedRole = role;

    return CaseDetailActionButton(
      label: label,
      color: p.primary500,
      textColor: Colors.white,
      icon: icon,
      width: double.infinity,
      compact: true,
      onTap: () => showRoleActionHubDialog(
        context,
        caseId: data.caseId ?? 0,
        role: resolvedRole,
        roleTitle: roleTitle,
      ),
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
// ۲. ردیف کارت‌های دسته‌بندی از اولویت‌های بالا
// ============================================================

class _CategoryCardsRow extends StatelessWidget {
  const _CategoryCardsRow({required this.data});
  final _CaseData data;

  Color _paletteColor(BuildContext context, _ColorType type) {
    final p = context.palette;
    return switch (type) {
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
    final top = data.topPriorityGroups;
    final cards = <_CategoryCard>[];
    final colors = [_ColorType.red, _ColorType.orange, _ColorType.purple, _ColorType.cyan, _ColorType.blue, _ColorType.green];
    // ۳ اولویت مهم
    for (var i = 0; i < top.length && i < 3; i++) {
      final g = top[i];
      final value = data.groupValue(g);
      final imp = data.groupImportance(g);
      cards.add(_CategoryCard(g.title, value == '—' ? imp : '$value — $imp', g.icon, colors[i]));
    }
    // ۳ مشخصات هماهنگ با ۳ اولویت بالا (عین دسکتاپ: compare + prioritySpec)
    for (var i = 0; i < top.length && i < 3; i++) {
      final pkey = _specPkeyOf(top[i].field);
      final value = pkey == null ? '—' : data.profileValue(pkey);
      final title =
          pkey == null ? 'مشخصات مرتبط' : 'مشخصات ${top[i].title}';
      final String desc;
      if (value != '—') {
        desc = '$value (هماهنگ با اولویت)';
      } else if (pkey == null) {
        // اولویت بدون نگاشت مشخصات — مقدار خودِ اولویت را نشان بده
        final pv = data.groupValue(top[i]);
        desc = pv == '—'
            ? 'برای این اولویت مشخصات متناظر تعریف نشده'
            : 'اولویت شما: $pv';
      } else {
        desc = 'این مشخصات هنوز در پرونده ثبت نشده است';
      }
      cards.add(_CategoryCard(
        title,
        desc,
        IconsaxPlusLinear.profile,
        colors[i + 3],
      ));
    }
    // اگر کمتر از ۶ مورد شد، با کارت‌های اختیاری پر کن
    const placeholders = ['اولویت‌های عاطفی', 'نیازها و انتظارات', 'معیارهای اصلی', 'هماهنگی اعتقادی', 'سبک زندگی', 'مسیر معرفی'];
    const placeholderDesc = ['با تکمیل فرم اولویت‌ها اطلاعات دقیق‌تر می‌شود', 'پس از بررسی اولویت‌ها این بخش تکمیل می‌شود', 'مهم‌ترین شاخص‌های انتخاب همسر ثبت خواهد شد', 'با مشخص شدن اولویت‌های دینی قابل نمایش است', 'پس از تکمیل اولویت‌ها نمایش داده می‌شود', 'در مراحل بعدی مشخص می‌شود'];
    for (var i = cards.length; i < 6; i++) {
      cards.add(_CategoryCard(placeholders[i], placeholderDesc[i], icons[i], colors[i]));
    }

    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cards.length,
        padding: const EdgeInsets.symmetric(vertical: 2),
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final card = cards[index];
          return SizedBox(
            width: 156,
            child: CaseDetailMetricCard(
              title: card.title,
              description: card.description,
              icon: card.icon,
              color: _paletteColor(context, card.colorType),
              compact: true,
            ),
          );
        },
      ),
    );
  }

  static const icons = [
    IconsaxPlusLinear.heart,
    IconsaxPlusLinear.briefcase,
    IconsaxPlusLinear.magic_star,
    IconsaxPlusLinear.diamonds,
    IconsaxPlusLinear.flag,
    IconsaxPlusLinear.arrow_3,
  ];
}

// ============================================================
// ۳. محتوای تب نمای کلی
// ============================================================

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PrioritiesCard(data: data),
        const SizedBox(height: 14),
        _ProfileCard(data: data),
        const SizedBox(height: 14),
        _ActivitiesCard(data: data),
      ],
    );
  }
}

// ============================================================
// ۴. کارت اولویت‌های همسر مطلوب
// ============================================================

class _PrioritiesCard extends StatelessWidget {
  const _PrioritiesCard({required this.data});
  final _CaseData data;

  List<_PriorityRow> get _rows {
    return data.filledPriorityGroups.take(6).map((g) {
      final importance = data.importanceWeight(g);
      final label = data.groupImportance(g);
      final level = importance >= 100 ? _Level.necessary : importance >= 65 ? _Level.important : _Level.preferred;
      final stars = importance >= 100 ? 3 : importance >= 65 ? 2 : 1;
      return _PriorityRow(g.title, stars, data.groupValue(g) == '—' ? label : '${data.groupValue(g)} — $label', level);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final p = context.palette;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.people,
            title: 'اولویت‌های همسر مطلوب',
            color: p.info,
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('اولویتی ثبت نشده است', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: p.onSurfaceVariant))),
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
                  Text(row.criterion, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w600, color: context.palette.onSurface)),
                  Text(row.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w600, color: p.onSurfaceVariant)),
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

// ============================================================
// ۵. کارت پروفایل چندبعدی (Radar / Strictness)
// ============================================================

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
    return [for (final (key, label, icon, color) in defs) _RadarItem(label, (sections[key]?.round()) ?? 0, icon, color)];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = _radarItems;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.chart_2,
            title: 'پروفایل چندبعدی',
            subtitle: 'شاخص سخت‌گیری: ${_faPercent(data.strictness.round().clamp(0, 100))}',
            color: p.primary500,
          ),
          const SizedBox(height: 14),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = math.min(constraints.maxWidth, 300.0);
                return SizedBox(
                  width: size, height: size,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(child: CustomPaint(size: Size(size, size), painter: _RadarPainter(
                        values: items.map((e) => e.percent.toDouble()).toList(),
                        fillColor: context.palette.primary500, gridColor: context.palette.outlineVariant, radius: size * 0.35,
                      ))),
                      for (var i = 0; i < items.length; i++)
                        _buildVertexLabel(context, items[i], i, size / 2, size * 0.35, items.length),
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

  Widget _buildVertexLabel(BuildContext context, _RadarItem item, int index, double center, double radius, int count) {
    final angle = -math.pi / 2 + (2 * math.pi * index) / count;
    final lr = radius + 40;
    final x = center + lr * math.cos(angle);
    final y = center + lr * math.sin(angle);
    return Positioned(
      left: x - 36, top: y - 36,
      child: SizedBox(
        width: 72, height: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 18, color: context.palette.primary500),
            Text(item.label, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, fontWeight: FontWeight.w700, color: context.palette.onSurface)),
            Text(_faPercent(item.percent), style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, fontWeight: FontWeight.w800, color: context.palette.primary500)),
          ],
        ),
      ),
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

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.values, required this.fillColor, required this.gridColor, required this.radius});
  final List<double> values; final Color fillColor; final Color gridColor; final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final axes = values.length;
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
      canvas.drawLine(center, Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle)), gridPaint);
    }
    final fillPath = Path();
    for (var i = 0; i < axes; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / axes;
      final v = values[i].clamp(0, 100) / 100;
      final x = center.dx + radius * v * math.cos(angle);
      final y = center.dy + radius * v * math.sin(angle);
      if (i == 0) {
        fillPath.moveTo(x, y);
      } else {
        fillPath.lineTo(x, y);
      }
    }
    fillPath.close();
    canvas.drawPath(fillPath, Paint()..color = fillColor.withValues(alpha: 0.14));
    canvas.drawPath(fillPath, Paint()..color = fillColor.withValues(alpha: 0.28));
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
      canvas.drawCircle(point, 5.5, Paint()..color = fillColor.withValues(alpha: 0.18));
      canvas.drawCircle(point, 3.2, Paint()..color = fillColor);
      canvas.drawCircle(point, 1.4, Paint()..color = Colors.white.withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}

// ============================================================
// ۶. کارت آخرین فعالیت‌ها
// ============================================================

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
      if (t != null && label.isNotEmpty) events.add((time: t, label: 'مرحله: $label'));
    }
    for (final h in data.statusHistory) {
      final m = _mapOf(h);
      final t = _parseDate(m['created_at']);
      final label = _str(m['new_status']).statusLabel;
      if (t != null && label.isNotEmpty) events.add((time: t, label: 'وضعیت: $label'));
    }
    events.sort((a, b) => b.time.compareTo(a.time));
    const colorsAndIcons = [
      (_ColorType.green, IconsaxPlusLinear.clipboard_tick),
      (_ColorType.purple, IconsaxPlusLinear.calendar_1),
      (_ColorType.blue, IconsaxPlusLinear.task),
      (_ColorType.orange, IconsaxPlusLinear.document_upload),
      (_ColorType.cyan, IconsaxPlusLinear.user_add),
    ];
    for (var i = 0; i < events.length && i < 5; i++) {
      items.add(_TimelineItem(events[i].label, '${DateHelper.toPersianDateShort(events[i].time)} — ${DateHelper.toPersianTime(events[i].time)}', colorsAndIcons[i % colorsAndIcons.length].$2, colorsAndIcons[i % colorsAndIcons.length].$1));
    }
    if (items.isEmpty) {
      items.add(_TimelineItem('ثبت پرونده', data.caseNumber, IconsaxPlusLinear.user_add, _ColorType.cyan));
    }
    return items;
  }

  Color _paletteColor(BuildContext context, _ColorType type) {
    final p = context.palette;
    return switch (type) {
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
    final timeline = _timeline;
    final p = context.palette;
    return CaseDetailPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.clock,
            title: 'آخرین فعالیت‌ها',
            color: p.feat,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < timeline.length; i++)
            CaseDetailTimelineTile(
              title: timeline[i].title,
              subtitle: timeline[i].date,
              icon: timeline[i].icon,
              color: _paletteColor(context, timeline[i].colorType),
              isLast: i == timeline.length - 1,
            ),
        ],
      ),
    );
  }
}

// ============================================================
// ۷. پنل جمع‌بندی هوشمند
// ============================================================
// ۷-ب. تب «تحلیل هوشمند» (نمایش کامل جمع‌بندی هوشمند)
// ============================================================

class _SmartAnalysisTab extends StatelessWidget {
  const _SmartAnalysisTab({this.aiSummary, this.loading = false});
  final _AiSummary? aiSummary;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final summary = aiSummary;
    if (loading) {
      return CaseDetailPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CaseDetailSectionHeader(
              icon: IconsaxPlusLinear.magic_star,
              title: 'جمع‌بندی هوشمند پرونده',
              color: p.info,
            ),
            const SizedBox(height: 14),
            const CaseDetailSummaryLoading(),
          ],
        ),
      );
    }
    if (summary == null || summary.isEmpty) {
      return CaseDetailPanel(
        padding: const EdgeInsets.all(20),
        child: Center(child: Text('تحلیل هوشمندی برای این پرونده ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: p.onSurfaceVariant))),
      );
    }
    final sections = <Widget>[];
    if (summary.analysis.isNotEmpty) {
      sections.add(CaseDetailInsightBox(
        title: 'تحلیل هوشمند',
        icon: IconsaxPlusLinear.magic_star,
        accent: p.info,
        child: _AiMarkdown(text: summary.analysis, accent: p.info),
      ));
    }
    if (summary.strengths.isNotEmpty) {
      sections.add(CaseDetailInsightBox(
        title: 'ظرفیت‌های همسری',
        icon: IconsaxPlusLinear.tick_circle,
        accent: p.success,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final s in summary.strengths) _BulletLine(text: s, color: p.success)]),
      ));
    }
    if (summary.sensitivities.isNotEmpty) {
      sections.add(CaseDetailInsightBox(
        title: 'حساسیت‌ها',
        icon: IconsaxPlusLinear.warning_2,
        accent: p.error,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final s in summary.sensitivities) _BulletLine(text: s, color: p.error)]),
      ));
    }
    if (summary.review.isNotEmpty) {
      sections.add(CaseDetailInsightBox(
        title: 'موارد نیازمند بررسی',
        icon: IconsaxPlusLinear.search_normal_1,
        accent: p.info,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final s in summary.review) _BulletLine(text: s, color: p.info)]),
      ));
    }
    if (summary.counselorAnalysis.isNotEmpty) {
      sections.add(CaseDetailInsightBox(
        title: 'تحلیل فرم مشاور',
        icon: IconsaxPlusLinear.note_1,
        accent: p.feat,
        child: _AiMarkdown(text: summary.counselorAnalysis, accent: p.feat),
      ));
    }
    if (sections.isEmpty) {
      return CaseDetailPanel(
        padding: const EdgeInsets.all(20),
        child: Center(child: Text('تحلیل هوشمندی برای این پرونده ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: p.onSurfaceVariant))),
      );
    }
    return CaseDetailPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.magic_star,
            title: 'جمع‌بندی هوشمند پرونده',
            color: p.info,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            sections[i],
          ],
        ],
      ),
    );
  }
}

/// رندر مارک‌داون ساده (پشتیبانی از **بولد**) — کپی از دسکتاپ
class _AiMarkdown extends StatelessWidget {
  const _AiMarkdown({required this.text, required this.accent});
  final String text;
  final Color accent;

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
      fontSize: 12.5,
      height: 1.9,
      color: p.onSurfaceVariant,
    );
    final strong = TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: 12.5,
      height: 1.9,
      fontWeight: FontWeight.w800,
      color: accent,
    );
    return SelectableText.rich(
      TextSpan(children: _spans(text.trim(), base, strong)),
      style: base,
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, height: 1.8, color: context.palette.onSurface.withValues(alpha: 0.75)))),
        ],
      ),
    );
  }
}

// ============================================================
// ۸. تب مشخصات فردی (Personal Tab)
// ============================================================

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
      if (value == '—') continue;
      final cat = _profileFieldCategory[f.key] ?? _catOther;
      final rows = byCategory.putIfAbsent(cat, () => []);
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 6));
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
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.onSurfaceVariant,
              ),
            ),
          ),
        );
        rows.addAll(catRows);
      }
      if (rows.isEmpty) continue;
      sections.add(_PersonalCategorySection(
        icon: merged.icon,
        title: merged.title,
        children: rows,
      ));
    }
    return Column(
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          sections[i],
        ],
      ],
    );
  }
}

/// بخش بازشونده یک دسته‌بندی از فیلدهای مشخصات (کپی از دسکتاپ)
class _PersonalCategorySection extends StatelessWidget {
  const _PersonalCategorySection({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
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
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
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
      if (e is Map)
        if (data.profilePhotoAllowed ||
            (e['document_type'] ?? '').toString() != 'photo')
          Map<String, dynamic>.from(e),
  ];
}

String? _documentFileUrl(Map<String, dynamic> doc) {
  final value =
      (doc['file_url'] ?? doc['fileUrl'] ?? doc['url'] ?? doc['file'])
          ?.toString() ??
      '';
  return MediaUrl.resolve(value);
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
class _DocumentsCategorySection extends StatelessWidget {
  const _DocumentsCategorySection({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final docs = _caseDocuments(data);
    return _PersonalCategorySection(
      icon: Icons.folder_copy_outlined,
      title: 'مدارک و تصاویر',
      children: docs.isEmpty
          ? [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: Text(
                    'مدارک یا تصاویری برای این پرونده ثبت نشده است.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ]
          : [
              for (var i = 0; i < docs.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _DocumentRow(doc: docs[i]),
              ],
            ],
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
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: isImage && url != null
                  ? CachedNetImage(
                      url,
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _iconBox(p.primary500),
                    )
                  : _iconBox(p.primary500),
            ),
            const SizedBox(width: 10),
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
                      fontSize: 13,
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
                        fontSize: 11,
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
        : (ext == 'doc' || ext == 'docx'
              ? Icons.article_outlined
              : (['mp4', 'mov', 'avi'].contains(ext)
                    ? Icons.movie_outlined
                    : Icons.description_outlined));
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}

// ============================================================
// ۹. تب اولویت‌ها (Priorities Tab)
// ============================================================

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CaseDetailSectionHeader(
          icon: Icons.format_list_bulleted_rounded,
          title: 'دسته‌بندی اولویت‌ها',
          color: p.warning,
        ),
        const SizedBox(height: 14),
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
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            decoration: BoxDecoration(
              color: p.surfaceContainerLow.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
              border: Border.all(color: p.divider),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 34,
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
    );
  }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                child: Text(
                  group.title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.onSurface,
                  ),
                ),
              ),
            ],
          ),
          if (values != '—' && values.isNotEmpty) ...[
            const SizedBox(height: 10),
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
    );
  }
}

// ============================================================
// ۱۰. تب مقایسه (Comparison Tab)
// ============================================================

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
      return _MobileCard(child: Center(child: Text('مورد قابل مقایسه‌ای ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.arrow_swap_horizontal,
            title: 'مقایسه اولویت و مشخصات',
            subtitle: 'برای ویرایش هر ستون روی آن ضربه بزنید',
            color: context.palette.primary500,
          ),
        ),
        for (final r in rows) ...[
          _ComparisonCard(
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
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  String _importanceFor(_CompareRow r) {
    final group = data.groupByField(r.fkey);
    if (group != null) {
      final imp = data.groupImportance(group);
      if (imp.isNotEmpty) return imp;
    }
    return r.importance.isNotEmpty ? r.importance : '—';
  }
}

IconData _comparisonIconFor(String label) {
  if (label.contains('سن')) return Icons.cake_rounded;
  if (label.contains('تحصیل') || label.contains('درس')) return Icons.school_rounded;
  if (label.contains('شهر') || label.contains('سکونت') || label.contains('محله') || label.contains('استان')) return Icons.location_on_rounded;
  if (label.contains('شغل') || label.contains('کار') || label.contains('درآمد')) return Icons.work_rounded;
  if (label.contains('دین') || label.contains('مذهب') || label.contains('اعتقاد') || label.contains('نماز') || label.contains('حجاب')) return Icons.mosque_rounded;
  if (label.contains('هزینه') || label.contains('مهریه') || label.contains('صدا')) return Icons.attach_money_rounded;
  if (label.contains('مسکن') || label.contains('خانه')) return Icons.home_rounded;
  if (label.contains('خودرو') || label.contains('ماشین')) return Icons.directions_car_rounded;
  if (label.contains('قد')) return Icons.height_rounded;
  if (label.contains('وزن')) return Icons.monitor_weight_rounded;
  if (label.contains('سلامت') || label.contains('بیماری') || label.contains('جراحی') || label.contains('فرزندی')) return Icons.medical_information_outlined;
  if (label.contains('سیگار') || label.contains('مواد') || label.contains('قلیان') || label.contains('تدخین')) return Icons.smoke_free_rounded;
  if (label.contains('خانواده') || label.contains('پدر') || label.contains('مادر') || label.contains('نسب')) return Icons.family_restroom_rounded;
  if (label.contains('فرزند') || label.contains('بچه') || label.contains('کودک')) return Icons.child_friendly_rounded;
  if (label.contains('ظاهر') || label.contains('زیبا') || label.contains('چهره') || label.contains('پوست') || label.contains('مو ')) return Icons.face_retouching_natural_rounded;
  if (label.contains('ورزش') || label.contains('سفر') || label.contains('گردش') || label.contains('تفریح')) return Icons.sports_soccer_rounded;
  if (label.contains('اخلاق') || label.contains('شخصیت') || label.contains('روان')) return Icons.psychology_alt_outlined;
  if (label.contains('موسیقی')) return Icons.music_note_rounded;
  if (label.contains('شبکه') || label.contains('اینترنت') || label.contains('فضای مجازی')) return Icons.smartphone_rounded;
  if (label.contains('تطابق') || label.contains('هماهنگ')) return Icons.handshake_rounded;
  if (label.contains('استقلال') || label.contains('تصمیم')) return Icons.balance_rounded;
  return Icons.rule_rounded;
}

/// کارت مقایسه در موبایل — همان محتوا و بک‌اند نسخهٔ دسکتاپ
/// (سه ستون دسکتاپ به‌صورت عمودی: عنوان/اهمیت + اولویت‌ها + پاسخ‌ها)
class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    required this.row,
    required this.number,
    required this.importance,
    required this.icon,
    required this.onEditApplicant,
    required this.onEditPriority,
    required this.onEditImportance,
  });
  final _CompareRow row;
  final int number;
  final String importance;
  final IconData icon;
  final VoidCallback onEditApplicant;
  final VoidCallback onEditPriority;
  final VoidCallback onEditImportance;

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
        : (row.applicant == '—' ? 'مشخصاتی ثبت نشده است.' : row.applicant);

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
            child: Column(
              children: [
                _MobileComparisonCell(
                  icon: Icons.favorite_outline_rounded,
                  label: 'اولویت متقاضی',
                  value: priorityText,
                  onEdit: onEditPriority,
                ),
                const SizedBox(height: 10),
                _MobileComparisonCell(
                  icon: Icons.assignment_turned_in_outlined,
                  label: 'مشخصات خودش',
                  value: specText,
                  onEdit: onEditApplicant,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileComparisonCell extends StatelessWidget {
  const _MobileComparisonCell({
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

class _SmartChatTab extends StatelessWidget {
  const _SmartChatTab({required this.data});
  final _CaseData data;

  @override
  Widget build(BuildContext context) {
    final sessions = data.aiChatSummary;
    if (sessions.isEmpty) {
      return _MobileCard(child: Center(child: Text('مشاوره هوشمندی انجام نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    }
    return Column(
      children: [
        for (final s in sessions) ...[
          _SmartChatSessionCard(session: _mapOf(s)),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _SmartChatSessionCard extends StatelessWidget {
  const _SmartChatSessionCard({required this.session});
  final Map<String, dynamic> session;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final steps = _listOf(session['steps']);
    return _MobileCard(
      accent: p.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.message_programming,
            title: _str(session['title'], fallback: 'گفتگوی هوشمند'),
            subtitle: session['updated_at'] != null
                ? 'آخرین گفتگو: ${DateHelper.toPersianDateTime(_parseDate(session['updated_at']) ?? DateTime.now())}'
                : null,
            color: p.info,
          ),
          const SizedBox(height: 12),
          for (final st in steps) ...[
            _SmartChatStepCard(step: _mapOf(st)),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _SmartChatStepCard extends StatelessWidget {
  const _SmartChatStepCard({required this.step});
  final Map<String, dynamic> step;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isValue = _str(step['step_type']) == 'value';
    final color = isValue ? p.info : p.warning;
    final label = _str(step['field_label']);
    final question = _str(step['question']);
    final selected = _str(step['selected_label']);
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                  border: Border.all(color: color.withValues(alpha: 0.28)),
                ),
                child: Text(isValue ? 'تغییر مقدار اولویت' : 'تعیین اهمیت', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, fontWeight: FontWeight.w700, color: color)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, fontWeight: FontWeight.w700, color: p.onSurface))),
            ],
          ),
          if (question.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(question, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, height: 1.7, color: p.onSurfaceVariant))),
          if (selected.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [Icon(IconsaxPlusLinear.verify, size: 16, color: p.success), const SizedBox(width: 6), Expanded(child: Text('گزینه انتخاب شده: $selected', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w600, color: p.success)))]),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۱۲. تب جلسات (Sessions Tab)
// ============================================================

class _SessionsTab extends StatefulWidget {
  const _SessionsTab({required this.data, this.caseId, this.onChanged});
  final _CaseData data;
  final int? caseId;
  final VoidCallback? onChanged;

  @override
  State<_SessionsTab> createState() => _SessionsTabState();
}

class _SessionsTabState extends State<_SessionsTab> {
  final SessionService _sessionService = SessionService();
  bool _busy = false;

  int? _sessionId(Map<String, dynamic> session) {
    final id = session['id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return int.tryParse(id?.toString() ?? '');
  }

  Future<void> _complete(int sessionId, String kind) async {
    if (_busy) return;
    final center = Provider.of<CenterProvider>(context, listen: false);
    String? note;
    if (kind == 'case') {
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
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, noteCtl.text.trim().isNotEmpty),
                child: const Text('تأیید', style: TextStyle(fontFamily: 'Vazirmatn')),
              ),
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
            content: const Text(
              'آیا این جلسه برگزار شده و تکمیل می‌شود؟',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تأیید', style: TextStyle(fontFamily: 'Vazirmatn')),
              ),
            ],
          ),
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = true);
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
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('جلسه با موفقیت تکمیل شد');
      widget.onChanged?.call();
    } else {
      ToastService().showErrorGlobal(result['error'] as String? ?? 'خطا در تکمیل جلسه');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final staff = context.read<AuthProvider>().isStaff;
    final sessions = <Widget>[];

    void addCard(String title, IconData icon, Color color, Map<String, dynamic> session, String kind) {
      final id = _sessionId(session);
      final scheduled = _str(session['status']) == 'scheduled';
      sessions.add(_SessionCard(
        title: title,
        icon: icon,
        color: color,
        session: session,
        busy: _busy,
        onComplete: staff && scheduled && id != null ? () => _complete(id, kind) : null,
      ));
      sessions.add(const SizedBox(height: 14));
    }

    if (data.mediatorSession != null) {
      addCard('جلسه واسط', IconsaxPlusLinear.people, context.palette.primary500, data.mediatorSession!, 'mediator');
    }
    if (data.counselorSession != null) {
      addCard('جلسه مشاور', IconsaxPlusLinear.message_question, context.palette.feat, data.counselorSession!, 'counselor');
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
      final color = typeKey == 'clinical'
          ? context.palette.purple
          : typeKey == 'counselor'
              ? context.palette.feat
              : context.palette.primary500;
      addCard('جلسه $type', icon, color, m, 'case');
    }
    if (sessions.isEmpty) {
      return _MobileCard(child: Center(child: Text('جلسه‌ای ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    }
    return Column(children: sessions);
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.session,
    this.onComplete,
    this.busy = false,
  });
  final String title;
  final IconData icon;
  final Color color;
  final Map<String, dynamic> session;
  final VoidCallback? onComplete;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final status = _str(session['status_display']);
    final statusKey = _str(session['status']);
    final heldBy = _subMap(session, 'held_by');
    final scheduled = _parseDate(session['scheduled_at']);
    final held = _parseDate(session['held_at']);
    final note = _str(session['note']);
    final location = _str(session['location']);

    Color statusColor;
    switch (statusKey) {
      case 'completed':
      case 'held':
        statusColor = p.success;
      case 'cancelled':
        statusColor = p.error;
      default:
        statusColor = p.warning;
    }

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
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: p.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (scheduled != null)
                      _SessionInfoChip(
                        icon: IconsaxPlusLinear.calendar_1,
                        label: 'زمان‌بندی',
                        value: DateHelper.toPersianDateTime(scheduled),
                        color: color,
                      ),
                    if (held != null)
                      _SessionInfoChip(
                        icon: IconsaxPlusLinear.tick_circle,
                        label: 'برگزار شده',
                        value: DateHelper.toPersianDateTime(held),
                        color: p.success,
                      ),
                    _SessionInfoChip(
                      icon: IconsaxPlusLinear.profile,
                      label: 'برگزارکننده',
                      value: _str(heldBy['full_name'], fallback: 'نامشخص'),
                    ),
                    if (location.isNotEmpty)
                      _SessionInfoChip(
                        icon: IconsaxPlusLinear.location,
                        label: 'محل',
                        value: location,
                      ),
                    if (note.isNotEmpty)
                      _SessionInfoChip(
                        icon: IconsaxPlusLinear.note,
                        label: 'یادداشت',
                        value: note,
                      ),
                  ],
                ),
                if (onComplete != null) ...[
                  const SizedBox(height: 12),
                  CaseDetailActionButton(
                    label: busy ? 'در حال تکمیل…' : 'تکمیل جلسه',
                    icon: IconsaxPlusLinear.tick_circle,
                    color: p.success,
                    textColor: Colors.white,
                    width: double.infinity,
                    compact: true,
                    onTap: busy ? null : onComplete,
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

class _SessionInfoChip extends StatelessWidget {
  const _SessionInfoChip({
    required this.icon,
    required this.label,
    required this.value,
    this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.onSurfaceVariant;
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
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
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

// ============================================================
// ۱۳-۱۵. تب‌های نظر واسط / مشاور / روان‌پزشک / بالینی
// ============================================================

// 🧩 تعریف فیلدهای قابل نمایش/ویرایش در ارزیابی‌ها (کپی از دسکتاپ)
class _FieldSpec {
  final String key;
  final String label;
  final String type; // select | multi | textarea | importance | range | number | text
  final String endpoint; // mediator | counselor | clinical | psychiatrist | profile | priority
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

List<_FieldSpec> _mediatorEditSpecs() {
  return const [
    _FieldSpec(key: 'id_verification', label: 'تأیید هویت', type: 'select', endpoint: 'mediator', options: [('yes', 'بله'), ('no', 'خیر')]),
    _FieldSpec(key: 'personal_info_check', label: 'بررسی اطلاعات', type: 'select', endpoint: 'mediator', options: [('confirmed', 'اطلاعات تأیید شد و تناقضی وجود ندارد'), ('conflict', 'اطلاعات دارای تناقض است')]),
    _FieldSpec(key: 'premarriage_maturities', label: 'بلوغ‌های پیش از ازدواج', type: 'multi', endpoint: 'mediator', options: [
      ('physical_sexual', 'بلوغ جسمی و جنسی'), ('intellectual_cognitive', 'بلوغ عقلی و شناختی'),
      ('emotional', 'بلوغ عاطفی و هیجانی'), ('economic', 'بلوغ اقتصادی'),
      ('social', 'بلوغ اجتماعی'), ('behavioral', 'بلوغ رفتاری'),
    ]),
    _FieldSpec(key: 'need_more_checks', label: 'نیاز به بررسی بیشتر', type: 'multi', endpoint: 'mediator', options: [
      ('communication_problems', 'مشکلات ارتباطی و ظاهری'), ('anxiety_problems', 'مشکلات اضطرابی'),
      ('lack_of_motivation', 'بی‌انگیزگی و بی‌هدفی'), ('depression_symptoms', 'علائم افسردگی'),
      ('anger_issues', 'مشکلات خشم و پرخاشگری'), ('low_self_esteem', 'اعتمادبه‌نفس پایین'),
      ('dependency_issues', 'وابستگی شدید به خانواده'), ('isolation', 'انزوای اجتماعی و گوشه‌گیری'),
      ('obsessive_thoughts', 'افکار وسواسی یا کمال‌گرایی افراطی'), ('emotional_instability', 'بی‌ثباتی عاطفی و نوسانات خلقی'),
      ('trust_issues', 'مشکلات اعتماد به دیگران'), ('sexual_issues', 'مشکلات جنسی یا نگرش‌های نامناسب'),
      ('addiction_risks', 'ریسک اعتیاد یا مصرف مواد'), ('family_conflict', 'تعارضات شدید خانوادگی'),
      ('financial_stress', 'فشار مالی شدید یا بدهی‌های سنگین'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'overall_report', label: 'ارزیابی کلی', type: 'textarea', endpoint: 'mediator'),
  ];
}

List<_FieldSpec> _counselorEditSpecs() {
  const yesNo = [('yes', 'بله'), ('no', 'خیر')];
  const maturity = [('mature', 'بلوغ کامل'), ('semiMature', 'نسبتاً بالغ'), ('immature', 'نابالغ')];
  return const [
    _FieldSpec(key: 'specialist_history', label: 'سابقه مراجعه', type: 'select', endpoint: 'counselor', options: [
      ('never', 'هیچ‌وقت'), ('individualFamilyCounseling', 'مشاوره فردی و خانوادگی'),
      ('clinicalCounseling', 'مشاوره بالینی و تحت درمان غیر دارویی'), ('psychiatrist', 'روانپزشک و تحت درمان دارویی'),
    ]),
    _FieldSpec(key: 'personality_disorders', label: 'اختلالات شخصیت', type: 'multi', endpoint: 'counselor', options: [
      ('paranoid', 'پارانویید'), ('narcissistic', 'خودشیفته (نارسیست)'), ('borderline', 'مرزی'),
      ('histrionic', 'هیستریونیک'), ('antisocial', 'ضداجتماعی'), ('obsessive', 'وسواسی-اجباری'),
      ('avoidant', 'اجتنابی'), ('dependent', 'وابسته'), ('schizoid', 'اسکیزویید'),
      ('schizotypal', 'اسکیزوتایپال'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'anxiety_disorders', label: 'اختلالات اضطرابی', type: 'multi', endpoint: 'counselor', options: [
      ('generalized', 'اضطراب فراگیر (GAD)'), ('panic', 'پانیک'), ('social', 'اضطراب اجتماعی'),
      ('ocd', 'وسواس (OCD)'), ('ptsd', 'اختلال استرس پس از سانحه (PTSD)'), ('phobia', 'فوبیا'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'mood_disorders', label: 'اختلالات خلقی', type: 'multi', endpoint: 'counselor', options: [
      ('majorDepression', 'افسردگی اساسی'), ('dysthymia', 'دیس تایمی (افسردگی خفیف مزمن)'),
      ('bipolar1', 'دوقطبی نوع ۱'), ('bipolar2', 'دوقطبی نوع ۲'), ('cyclothymia', 'سیکلوتایمیا'),
      ('seasonal', 'افسردگی فصلی'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'psychosis_disorders', label: 'اختلالات روان‌پریشی', type: 'multi', endpoint: 'counselor', options: [
      ('schizophrenia', 'اسکیزوفرنی'), ('schizoaffective', 'اسکیزوافکتیو'), ('delusional', 'اختلال هذیانی'),
      ('briefPsychotic', 'اختلال روان‌پریشی کوتاه‌مدت'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'perfectionism', label: 'کمال‌گرایی', type: 'select', endpoint: 'counselor', options: yesNo),
    _FieldSpec(key: 'identity_formation', label: 'شکل‌گیری هویت', type: 'select', endpoint: 'counselor', options: [
      ('formed', 'هویت شکل‌گرفته و پایدار'), ('forming', 'در حال شکل‌گیری'), ('confused', 'آشفتگی هویتی'),
    ]),
    _FieldSpec(key: 'intellectual_maturity', label: 'بلوغ فکری', type: 'select', endpoint: 'counselor', options: maturity),
    _FieldSpec(key: 'social_maturity', label: 'بلوغ اجتماعی', type: 'select', endpoint: 'counselor', options: maturity),
    _FieldSpec(key: 'independent_personality', label: 'شخصیت مستقل', type: 'select', endpoint: 'counselor', options: [
      ('independent', 'کاملاً مستقل'), ('semiIndependent', 'نسبتاً مستقل'), ('dependent', 'وابسته'),
    ]),
    _FieldSpec(key: 'anger_intensity', label: 'شدت خشم', type: 'select', endpoint: 'counselor', options: [
      ('calm', 'آرام و خونسرد'), ('low', 'خشم کم و کنترل‌شده'), ('moderate', 'خشم متوسط'), ('high', 'خشم شدید و سریع'),
    ]),
    _FieldSpec(key: 'responsibility', label: 'مسئولیت‌پذیری', type: 'select', endpoint: 'counselor', options: [
      ('high', 'مسئولیت‌پذیر'), ('moderate', 'نسبتاً مسئولیت‌پذیر'), ('low', 'کم‌مسئولیت'),
    ]),
    _FieldSpec(key: 'attachment_style', label: 'سبک دلبستگی', type: 'select', endpoint: 'counselor', options: [
      ('secure', 'ایمن'), ('avoidant', 'اجتنابی'), ('anxious', 'دوسوگرا'), ('disorganized', 'آشفته'),
    ]),
    _FieldSpec(key: 'communication_skill', label: 'مهارت ارتباطی', type: 'select', endpoint: 'counselor', options: [
      ('poor', 'ضعیف'), ('average', 'متوسط'), ('good', 'خوب'), ('excellent', 'عالی'),
    ]),
    _FieldSpec(key: 'conflict_resolution', label: 'حل تعارض', type: 'select', endpoint: 'counselor', options: [
      ('poor', 'ضعیف'), ('average', 'متوسط'), ('good', 'خوب'), ('excellent', 'عالی'),
    ]),
    _FieldSpec(key: 'flexibility', label: 'انعطاف‌پذیری', type: 'select', endpoint: 'counselor', options: [
      ('low', 'کم'), ('moderate', 'متوسط'), ('high', 'زیاد'),
    ]),
    _FieldSpec(key: 'emotion_management', label: 'مدیریت هیجان', type: 'select', endpoint: 'counselor', options: [
      ('poor', 'ضعیف'), ('average', 'متوسط'), ('good', 'خوب'), ('excellent', 'عالی'),
    ]),
    _FieldSpec(key: 'decision_making_level', label: 'تصمیم‌گیری', type: 'select', endpoint: 'counselor', options: [
      ('poor', 'ضعیف'), ('average', 'متوسط'), ('good', 'خوب'), ('excellent', 'عالی'),
    ]),
    _FieldSpec(key: 'behavioral_risks', label: 'ریسک‌های رفتاری', type: 'multi', endpoint: 'counselor', options: [
      ('impulsiveBehavior', 'رفتارهای تکانشی'), ('controlling', 'کنترل‌گری'), ('emotionalDependency', 'وابستگی شدید عاطفی'),
      ('jobInstability', 'بی‌ثباتی شغلی یا مالی'), ('violenceHistory', 'سابقه خشونت یا پرخاشگری'),
      ('suddenBreakup', 'قطع ارتباط ناگهانی'), ('selfHarm', 'خودآزاری یا افکار خودکشی'),
      ('gambling', 'قمار یا شرط‌بندی'), ('substanceAbuse', 'مصرف مواد یا الکل'),
      ('riskySexualBehavior', 'رفتارهای جنسی پرخطر'), ('lying', 'دروغ‌گویی یا پنهان‌کاری مزمن'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'future_challenges', label: 'چالش‌های آینده', type: 'multi', endpoint: 'counselor', options: [
      ('financialProblems', 'مشکلات مالی'), ('familyInterference', 'دخالت خانواده‌ها'), ('communicationProblems', 'مشکلات ارتباطی'),
      ('emotionalInstability', 'بی‌ثباتی عاطفی'), ('differentLifestyles', 'تفاوت در سبک زندگی'), ('childRearing', 'مشکلات فرزندپروری'),
      ('sexualProblems', 'مشکلات جنسی'), ('trustIssues', 'مشکلات اعتماد'), ('careerConflicts', 'تعارضات شغلی'),
      ('migrationStress', 'استرس مهاجرت'), ('differentExpectations', 'تفاوت در انتظارات'), ('lackOfIndependence', 'عدم استقلال از خانواده'),
      ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'required_workshops', label: 'کارگاه‌های موردنیاز', type: 'multi', endpoint: 'counselor', options: [
      ('communicationSkills', 'مهارت ارتباط با جنس مقابل'), ('problemSolving', 'مهارت حل مسئله'), ('angerManagement', 'کنترل خشم'),
      ('preMarriage', 'آمادگی قبل از ازدواج'), ('emotionalIntelligence', 'هوش هیجانی'), ('conflictResolution', 'مدیریت تعارض'),
      ('stressManagement', 'مدیریت استرس'), ('financialManagement', 'مدیریت مالی خانواده'), ('other', 'سایر'),
    ]),
    _FieldSpec(key: 'applicant_status', label: 'وضعیت متقاضی', type: 'select', endpoint: 'counselor', options: [
      ('clearForSearch', 'سرچ و معرفی بلا مانع است'), ('conditionalSearch', 'سرچ مشروط به نظارت گام‌به‌گام'),
      ('needMoreCounseling', 'نیاز به ادامه روند مشاوره دارد'), ('referToClinical', 'نیازمند ارجاع به مشاور بالینی است'),
      ('conditionalWithLetter', 'سرچ مشروط به نامه تأیید روانشناس'), ('conditionalWithWorkshop', 'سرچ مشروط به گذراندن کارگاه'),
      ('notPossible', 'امکان معرفی وجود ندارد'), ('specialConditions', 'دارای شرایط ویژه است'),
    ]),
    _FieldSpec(key: 'counselor_notes', label: 'یادداشت‌های مشاور', type: 'textarea', endpoint: 'counselor'),
  ];
}

List<_FieldSpec> _clinicalEditSpecs() {
  return const [
    _FieldSpec(key: 'decision', label: 'تصمیم', type: 'select', endpoint: 'clinical', options: [('approved', 'تأیید'), ('rejected', 'رد')]),
    _FieldSpec(key: 'note', label: 'توضیحات', type: 'textarea', endpoint: 'clinical'),
  ];
}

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
    final parts = raw.map((e) => labelOf(e.toString())).where((e) => e.isNotEmpty && e != 'None' && e != '-1').toList();
    return parts.isEmpty ? '' : parts.join('، ');
  }
  final v = raw.toString();
  if (v.isEmpty || v == 'None' || v == '-1') return '';
  return labelOf(v);
}

/// ویجت نمایش/ویرایش ردیف‌های یک ارزیابی در موبایل
class _AssessmentRows extends StatelessWidget {
  const _AssessmentRows({
    required this.data,
    required this.specs,
    required this.onSaved,
    this.approvableKeys = const {},
  });
  final _CaseData data;
  final List<_FieldSpec> specs;
  final VoidCallback onSaved;
  final Set<String> approvableKeys;

  @override
  Widget build(BuildContext context) {
    final rows = <CaseDetailFieldRow>[];
    for (final s in specs) {
      final value = _assessmentValueLabel(data, s);
      if (value.isEmpty) continue;
      final isApproval = approvableKeys.contains(s.key);
      final approveVal = ['yes', 'approved'];
      final rejectVal = ['no', 'rejected'];
      String? foundApprove, foundReject;
      for (final (id, _) in s.options) {
        if (approveVal.contains(id)) foundApprove = id;
        if (rejectVal.contains(id)) foundReject = id;
      }
      final hasApproval = isApproval && foundApprove != null && foundReject != null;
      rows.add(CaseDetailFieldRow(
        icon: _assessmentIcon(s.key),
        label: s.label,
        value: value,
        onEdit: () => _editSpec(context, data, s, onSaved),
        onApprove: hasApproval
            ? () => _patchEdit(context, data, s, {s.key: foundApprove}, onSaved)
            : null,
        onReject: hasApproval
            ? () => _patchEdit(context, data, s, {s.key: foundReject}, onSaved)
            : null,
      ));
    }
    return CaseDetailFieldTable(rows: rows, showHeader: true);
  }
}

class _MediatorOpinionTab extends StatelessWidget {
  const _MediatorOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final a = data.mediatorAssessment;
    if (a == null) return _MobileCard(child: Center(child: Text('ارزیابی واسط ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    return _MobileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.people,
            title: 'فرم ارزیابی واسط',
            color: context.palette.primary500,
          ),
          const SizedBox(height: 12),
          _AssessmentRows(data: data, specs: _mediatorEditSpecs(), onSaved: onSaved),
        ],
      ),
    );
  }
}

class _CounselorOpinionTab extends StatelessWidget {
  const _CounselorOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final a = data.counselorAssessment;
    if (a == null) return _MobileCard(child: Center(child: Text('ارزیابی مشاور ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    return _MobileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.message_question,
            title: 'فرم ارزیابی مشاور',
            color: context.palette.feat,
          ),
          const SizedBox(height: 12),
          _AssessmentRows(data: data, specs: _counselorEditSpecs(), onSaved: onSaved),
        ],
      ),
    );
  }
}

class _PsychiatristOpinionTab extends StatelessWidget {
  const _PsychiatristOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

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

  int? _referralId(Map<String, dynamic> r) {
    final id = r['id'];
    if (id is int) return id;
    if (id is num) return id.toInt();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final referrals = data.psychiatricReferrals;
    if (referrals.isEmpty) return _MobileCard(child: Center(child: Text('ارجاع روان‌پزشکی ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    return Column(
      children: [
        for (final r in referrals) ...[
          _PsychiatricReferralCard(
            referral: _mapOf(r),
            onSaved: onSaved,
            setResult: _setResult,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _PsychiatricReferralCard extends StatelessWidget {
  const _PsychiatricReferralCard({
    required this.referral,
    required this.onSaved,
    required this.setResult,
  });
  final Map<String, dynamic> referral;
  final VoidCallback onSaved;
  final Future<void> Function(BuildContext, Map<String, dynamic>, bool) setResult;

  @override
  Widget build(BuildContext context) {
    final m = referral;
    final createdAt = _parseDate(m['created_at']);
    final decidedAt = _parseDate(m['decided_at']);
    final resultNote = _str(m['external_result_note']);
    final hasResult = resultNote.isNotEmpty;
    return _MobileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.health,
            title: 'ارجاع روان‌پزشکی',
            color: context.palette.purple,
          ),
          const SizedBox(height: 12),
          CaseDetailFieldTable(
            showHeader: true,
            rows: [
              CaseDetailFieldRow(
                icon: Icons.medical_services_outlined,
                label: 'روان‌پزشک',
                value: _str(m['psychiatrist_name'], fallback: '—'),
                onEdit: () {},
                showAction: false,
              ),
              CaseDetailFieldRow(
                icon: Icons.event_outlined,
                label: 'تاریخ ارجاع',
                value: DateHelper.toPersianDateTime(createdAt ?? DateTime.now()),
                onEdit: () {},
                showAction: false,
              ),
              CaseDetailFieldRow(
                icon: Icons.notes_rounded,
                label: 'نتیجه',
                value: hasResult ? resultNote : '—',
                onEdit: () {},
                onApprove: () => setResult(context, m, true),
                onReject: () => setResult(context, m, false),
              ),
              if (_str(m['status_display']).isNotEmpty)
                CaseDetailFieldRow(
                  icon: IconsaxPlusLinear.tick_circle,
                  label: 'وضعیت',
                  value: _str(m['status_display']),
                  onEdit: () {},
                  showAction: false,
                ),
              if (_str(m['reason']).isNotEmpty)
                CaseDetailFieldRow(
                  icon: IconsaxPlusLinear.note_2,
                  label: 'دلیل ارجاع',
                  value: _str(m['reason']),
                  onEdit: () {},
                  showAction: false,
                ),
              if (_str(m['recommendation']).isNotEmpty)
                CaseDetailFieldRow(
                  icon: IconsaxPlusLinear.message_text,
                  label: 'توصیه',
                  value: _str(m['recommendation']),
                  onEdit: () {},
                  showAction: false,
                ),
              if (decidedAt != null)
                CaseDetailFieldRow(
                  icon: Icons.event_outlined,
                  label: 'تاریخ تصمیم',
                  value: DateHelper.toPersianDateTime(decidedAt),
                  onEdit: () {},
                  showAction: false,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClinicalOpinionTab extends StatelessWidget {
  const _ClinicalOpinionTab({required this.data, required this.onSaved});
  final _CaseData data;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final d = data.clinicalDecision;
    if (d == null) return _MobileCard(child: Center(child: Text('تصمیم بالینی ثبت نشده است.', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: context.palette.onSurfaceVariant))));
    return _MobileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: IconsaxPlusLinear.hospital,
            title: 'تصمیم بالینی',
            color: context.palette.appsColor,
          ),
          const SizedBox(height: 12),
          _AssessmentRows(
            data: data,
            specs: _clinicalEditSpecs(),
            onSaved: onSaved,
            approvableKeys: const {'decision'},
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🛠 موتور ویرایش فیلدها (کپی از دسکتاپ — مشخصات/اولویت/ارزیابی)
// ============================================================

/// فیلدهای عددی مشخصات
const List<String> _profileNumberKeys = [
  'height', 'weight', 'brother_count', 'sister_count',
  'mahr_min_sekkeh', 'mahr_max_sekkeh',
];

/// فیلدهای توضیحات چندخطی مشخصات
const List<String> _profileTextareaKeys = [
  'exemption_description', 'beauty_description', 'specific_disease_description',
  'disability_description', 'thalassemia_type', 'surgery_description',
  'substance_recovery_description', 'family_substance_recovery_description',
  'ceremony_notes', 'hobby_other',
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

/// رنگ سطح اهمیت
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

/// آیکون سطح اهمیت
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

/// آیکون مناسب برای هر spec (بر اساس گروه اولویت / فیلد مشخصات)
IconData _specDialogIcon(_CaseData data, _FieldSpec s) {
  if (s.endpoint == 'priority') {
    for (final g in data.priorityGroups) {
      if (g.field == s.key) return g.icon;
    }
    return Icons.rule_rounded;
  }
  return _profileIconOf(s.key);
}

/// آیکون مناسب برای هر فیلد مشخصات (کپی از دسکتاپ)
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
    case 'marital_status':
      return Icons.favorite_border;
    case 'children_count':
      return Icons.child_care;
    case 'military_status':
      return Icons.shield_outlined;
    case 'exemption_description':
      return Icons.description_outlined;
    case 'education_level':
      return Icons.school;
    case 'education_field':
      return Icons.menu_book_outlined;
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
    case 'birth_order':
      return Icons.format_list_numbered;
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
    default:
      return Icons.badge_outlined;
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
      child: Row(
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
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {
      s.minKey!: int.tryParse(minC.text.trim()) ?? -1,
      s.maxKey!: int.tryParse(maxC.text.trim()) ?? -1,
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
      child: _PreviewTextField(controller: c, number: true),
    ),
  );
  if (ok == true) {
    if (!context.mounted) return;
    await _patchEdit(context, data, s, {
      s.key: int.tryParse(c.text.trim()) ?? -1,
    }, onSaved);
  }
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

/// ذخیره در بک‌اند (پروفایل/اولویت/ارزیابی) و سپس فراخوانی بازخوانی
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
        if (s.endpoint == 'clinical' || s.endpoint == 'psychiatrist') {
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

// ============================================================
// 🪟 دیالوگ ویرایش به سبک پریویو (کپی از دسکتاپ)
// ============================================================

/// چیدمان مشترک دیالوگ‌های ویرایش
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
            'ذخیره',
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

/// ردیف انتخاب تک‌انتخابی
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

/// ردیف انتخاب چندگزینه‌ای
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

/// ردیف انتخاب سطح اهمیت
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

/// فیلد متنی مشترک برای دیالوگ‌های ویرایش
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
// ============================================================
// ۱۷. تب سابقه جستجو (Search History Tab)
// ============================================================

class _SearchHistoryTab extends StatefulWidget {
  const _SearchHistoryTab({required this.data});
  final _CaseData data;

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
    setState(() { _isLoading = true; _error = null; });

    // پروندهٔ خودِ متقاضی: سابقه از پایان‌نقطهٔ محدود‌ترِ my-case خوانده
    // می‌شود (گزینه‌ها و درخواست‌های لغوشدهٔ کارکنانی در آن نیستند).
    final result = widget.data.isOwnCase
        ? await _service.mySearchHistory()
        : _caseId == null
            ? null
            : await _service.caseSearchHistory(caseId: _caseId!);
    if (!mounted) return;
    if (result == null) {
      setState(() { _isLoading = false; _error = 'شناسه پرونده یافت نشد'; });
      return;
    }
    setState(() {
      _isLoading = false;
      final raw = result['data'];
      if (result['success'] == true && raw is List) {
        _history = [for (final item in raw) if (item is Map<String, dynamic>) item];
        _cancelled = const [];
      } else if (result['success'] == true && raw is Map) {
        final data = Map<String, dynamic>.from(raw);
        _history = [for (final item in (data['history'] is List ? data['history'] as List : const [])) if (item is Map<String, dynamic>) item];
        _cancelled = [for (final item in (data['cancelled'] is List ? data['cancelled'] as List : const [])) if (item is Map<String, dynamic>) item];
      } else {
        _error = result['error'] as String? ?? 'خطا در دریافت سابقه جستجو';
      }
    });
  }

  String _date(dynamic value) {
    if (value is String && value.isNotEmpty) {
      final dt = DateHelper.parseApi(value);
      if (dt != null) return DateHelper.toPersianDateTime(dt);
    }
    return '—';
  }

  Future<void> _restoreRequest(Map<String, dynamic> request) async {
    final id = request['id'];
    final int requestId;
    if (id is int) { requestId = id; } else if (id is num) { requestId = id.toInt(); } else { return; }
    final result = await _service.staffRestore(requestId: requestId);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, 'درخواست با موفقیت بازگردانده شد');
      _load();
    } else {
      ToastService().showError(context, result['error'] as String? ?? 'خطا در بازگرداندن درخواست');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (_isLoading) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return _MobileCard(child: Center(child: Text(_error!, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: p.error))));
    }
    if (_history.isEmpty) {
      return _MobileCard(
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: p.onSurfaceVariant),
            const SizedBox(height: 12),
            Text('سابقه جستجویی ثبت نشده است', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w600, color: p.onSurfaceVariant)),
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
          subtitle: 'جستجوهای هوشمند انجام‌شده برای این پرونده',
          color: p.primary500,
        ),
        const SizedBox(height: 16),
        ..._history.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: _SearchHistoryEntry(
              entry: e,
              date: _date(e['created_at']),
              isOwnCase: widget.data.isOwnCase,
            ),
          ),
        ),
        if (_cancelled.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('درخواست‌های لغو شده', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w700, color: p.onSurface)),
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

class _SearchHistoryEntry extends StatelessWidget {
  const _SearchHistoryEntry({required this.entry, required this.date, this.isOwnCase = false});
  final Map<String, dynamic> entry;
  final String date;
  final bool isOwnCase;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final candidatesRaw = entry['candidates'];
    final candidates = <SmartMatch>[
      for (final item in (candidatesRaw is List ? candidatesRaw : const []))
        if (item is Map<String, dynamic>) SmartMatch.fromJson(item),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.history, size: 18, color: p.info),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _str(entry['searched_by'], fallback: isOwnCase ? 'جستجوی هوشمند شما' : 'کارشناس'),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date,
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
            const SizedBox(height: 14),
            for (var i = 0; i < candidates.length; i++) ...[
              _SearchHistoryCandidateCard(match: candidates[i], rank: i + 1),
              const SizedBox(height: 10),
            ],
          ] else if (isOwnCase) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _historyCountChip(context, 'تطابق یافت‌شده', _faNum(_asInt(entry['matched_count'])), p.primary500),
                _historyCountChip(context, 'گزینه‌های فیلترشده', _faNum(_asInt(entry['filtered_count'])), p.info),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),
            Text('گزینه‌ای ثبت نشده است', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: p.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// چیپ کوچکِ نمایشِ تعداد (برای نسخهٔ محدودِ سابقهٔ جستجوی متقاضی).
Widget _historyCountChip(BuildContext context, String label, String value, Color color) {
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
        Text('$label: ', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: p.onSurfaceVariant)),
        Text(value, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w800, color: color)),
      ],
    ),
  );
}

class _SearchHistoryCandidateCard extends StatelessWidget {
  const _SearchHistoryCandidateCard({required this.match, required this.rank});
  final SmartMatch match;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = match.candidate;
    final scores = match.scores;
    final similarities = [for (final x in match.matchedPriorities) x.label].where((s) => s.isNotEmpty).toList();
    final education = _trimmed(c.education.label);
    final city = _trimmed(c.city);
    final ageText = c.age != null ? '${_faNum(c.age!)} ساله' : '—';
    final strong = match.redlines.passed;
    final alertText = strong
        ? (match.recommendation.isNotEmpty ? match.recommendation : 'تطابق خوب در معیارهای اصلی — گزینه‌ای مناسب.')
        : (match.redlines.reasons.isNotEmpty ? match.redlines.reasons.first : 'برخی معیارها نیاز به بررسی دارند.');
    return Container(
      padding: const EdgeInsets.all(12),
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
              _HistoryRankBadge(rank: rank),
              const SizedBox(width: 8),
              _HistoryAvatar(gender: c.gender),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.fullName.isEmpty ? 'گزینه' : c.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _MetaChip(icon: Icons.school_outlined, text: education.isEmpty ? 'نامشخص' : education),
                        _MetaChip(icon: Icons.location_on_outlined, text: city.isEmpty ? '—' : city),
                        _MetaChip(icon: Icons.cake_outlined, text: ageText),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _HistoryMatchPercent(percent: scores.combined),
            ],
          ),
          const SizedBox(height: 10),
          if (similarities.isEmpty)
            Text('شباهتی ثبت نشده است', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: p.onSurfaceVariant))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: similarities.take(5).map((s) => _HistorySimilarityTag(label: s)).toList(),
            ),
          const SizedBox(height: 10),
          _HistoryPercentRow(label: 'تطابق گزینه با اولویت‌های شما', value: scores.aToB),
          const SizedBox(height: 8),
          _HistoryPercentRow(label: 'تطابق شما با اولویت‌های گزینه', value: scores.bToA),
          const SizedBox(height: 8),
          _HistoryPercentRow(label: 'سازگاری متقابل', value: scores.mutual),
          const SizedBox(height: 8),
          _HistoryPercentRow(label: 'سازگاری سبک زندگی', value: scores.similarity),
          const SizedBox(height: 10),
          _HistoryAlertBox(strong: strong, text: alertText),
        ],
      ),
    );
  }
}

// آواتار کارت گزینه — دقیقاً شبیه کارت دسکتاپ جستجوی هوشمند
class _HistoryAvatar extends StatelessWidget {
  const _HistoryAvatar({required this.gender});
  final String? gender;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final asset = gender == 'male'
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';
    return Container(
      width: 48,
      height: 48,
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
            color: p.primaryContainer.withValues(alpha: 0.4),
            child: Icon(Icons.person_rounded, size: 22, color: p.primary500),
          ),
        ),
      ),
    );
  }
}

class _HistoryRankBadge extends StatelessWidget {
  const _HistoryRankBadge({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.primary500.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _faNum(rank),
        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w800, color: p.primary500),
      ),
    );
  }
}

class _HistoryMatchPercent extends StatelessWidget {
  const _HistoryMatchPercent({required this.percent});
  final double percent;

  static Color _colorFor(double p) {
    if (p >= 88) return const Color(0xFF079B63);
    if (p >= 75) return const Color(0xFFE8A52A);
    return const Color(0xFFE05252);
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(percent);
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 2),
      ),
      child: Text(
        _faPercent(percent.round()),
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _HistorySimilarityTag extends StatelessWidget {
  const _HistorySimilarityTag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            p.successContainer,
            Color.lerp(p.successContainer, p.success, 0.08)!,
          ],
        ),
        border: Border.all(color: p.success.withValues(alpha: 0.22)),
      ),
      child: Text(label, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, fontWeight: FontWeight.w600, color: p.success)),
    );
  }
}

class _HistoryPercentRow extends StatelessWidget {
  const _HistoryPercentRow({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = value >= 75 ? p.success : value >= 55 ? p.warning : p.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w600, color: p.onSurfaceVariant, height: 1.4),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _faPercent(value.round()),
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (value / 100).clamp(0.0, 1.0),
            minHeight: 6,
            color: color,
            backgroundColor: p.surfaceContainerLow,
          ),
        ),
      ],
    );
  }
}

class _HistoryAlertBox extends StatelessWidget {
  const _HistoryAlertBox({required this.strong, required this.text});
  final bool strong;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = strong ? p.success : p.warning;
    final bg = strong ? p.successContainer : const Color(0xFFFDF6EA);
    final title = strong ? 'نقاط قوت تطابق' : 'نقاط قابل توجه';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            bg,
            Color.lerp(bg, color, 0.06)!,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(strong ? Icons.thumb_up_alt_outlined : Icons.info_outline, size: 13, color: color),
              const SizedBox(width: 5),
              Text(title, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 9.5, fontWeight: FontWeight.w400, color: p.onSurfaceVariant, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: p.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(text.isEmpty ? '—' : text, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, fontWeight: FontWeight.w400, color: p.onSurfaceVariant)),
      ],
    );
  }
}

class _CancelledHistoryCard extends StatelessWidget {
  const _CancelledHistoryCard({required this.request, required this.cancelledAt, required this.onRestore});
  final Map<String, dynamic> request;
  final String cancelledAt;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
                  Text(otherName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w700, color: p.onSurface)),
                  const SizedBox(height: 2),
                  Text([if (otherCaseNumber.isNotEmpty) otherCaseNumber, cancelledAt].where((s) => s.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: p.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: onRestore,
              style: TextButton.styleFrom(
                foregroundColor: p.primary500,
                backgroundColor: p.primary500.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
// 📦 ویجت کارت مشترک
// ============================================================

class _MobileCard extends StatelessWidget {
  const _MobileCard({required this.child, this.accent});
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return CaseDetailPanel(
      padding: const EdgeInsets.all(16),
      accent: accent,
      child: child,
    );
  }
}

// ============================================================
// 📋 فیلدها و نگاشت‌های مشخصات فردی (کپی از دسکتاپ)
// ============================================================

const List<(String, String)> _profileFields = [
  ('شهر محل تولد', 'birth_place'), ('نام پدر', 'father_name'), ('استان محل سکونت', 'province'),
  ('شهر محل سکونت', 'city'), ('محله', 'neighborhood'), ('وضعیت تأهل', 'marital_status'),
  ('تعداد فرزندان', 'children_count'), ('وضعیت سربازی', 'military_status'),
  ('آخرین مدرک تحصیلی', 'education_level'), ('رشته تحصیلی', 'education_field'),
  ('وضعیت تحصیل', 'education_status'), ('دانشگاه', 'university_name'),
  ('نوع دانشگاه', 'university_type'), ('تمایل به ادامه تحصیل', 'further_study'),
  ('وضعیت اشتغال', 'employment_status'), ('عنوان شغل', 'job_title'),
  ('دسته‌بندی شغل', 'job_category'), ('بخش شغلی', 'employment_sector'),
  ('نوع استخدام', 'employment_type'), ('محل کار', 'work_location'),
  ('شیفت کاری', 'work_shift'), ('ساعت کاری روزانه', 'work_hours'),
  ('جنسیت همکاران', 'workplace_gender'), ('درآمد ماهانه', 'income_range'),
  ('خودرو', 'car_ownership'), ('منزل شخصی', 'house_ownership'),
  ('قد (سانتی‌متر)', 'height'), ('وزن (کیلوگرم)', 'weight'),
  ('رنگ پوست', 'skin_tone'), ('رنگ مو', 'hair_color'), ('رنگ چشم', 'eye_color'),
  ('عمل زیبایی', 'beauty_procedure'), ('دین و مذهب', 'religion'),
  ('پایبندی مذهبی', 'religiosity_level'), ('وضعیت نماز', 'prayer_status'),
  ('وضعیت روزه', 'fasting_status'), ('خمس و زکات', 'khoms_practice'),
  ('مراسم مذهبی', 'religious_events'), ('نوع پوشش', 'hijab_style'),
  ('آرایش', 'makeup'), ('ارتباط با جنس مخالف', 'sex_relationships'),
  ('ارتباط در فامیل', 'sex_family_relationships'), ('نگرش به موسیقی', 'music_attitude'),
  ('نگرش به ولایت فقیه', 'velayat_faqih'), ('جهت‌گیری سیاسی', 'political_orientation'),
  ('مناسبت‌های سیاسی', 'political_events'), ('وضعیت سلامت', 'health_status'),
  ('باروری', 'fertility_status'), ('جراحی بزرگ', 'major_surgery'),
  ('مصرف دخانیات', 'substance_use'), ('فعالیت ورزشی', 'sport_activity'),
  ('فضای مجازی', 'social_media_usage'), ('میزان سفر', 'travel_frequency'),
  ('قومیت', 'ethnicity'), ('اصالت پدر', 'father_origin'), ('اصالت مادر', 'mother_origin'),
  ('تحصیلات پدر', 'father_education'), ('تحصیلات مادر', 'mother_education'),
  ('شغل پدر', 'father_job'), ('شغل مادر', 'mother_job'),
  ('وضعیت والدین', 'parent_status'), ('ترتیب تولد', 'birth_order'),
  ('تمکن مالی خانواده', 'family_wealth'), ('اعتقادات خانواده', 'religious_family'),
  ('طلاق در خانواده', 'divorce_in_family'), ('دخانیات در خانواده', 'family_substance_use'),
  ('نقش جنسیتی', 'gender_roles'), ('تقسیم کار خانگی', 'housework_division'),
  ('تصمیم‌گیری', 'decision_making'), ('رابطه با خانواده همسر', 'inlaw_relation'),
  ('محل سکونت ترجیحی', 'residence_preference'), ('زندگی با خانواده همسر', 'living_with_inlaws'),
  ('تعداد فرزندان ایده‌آل', 'ideal_children'), ('علایق و سرگرمی‌ها', 'hobbies'),
  ('تمایل به مهاجرت', 'migration_plan'), ('نقل مکان اضطراری', 'emergency_relocation'),
  ('تأمین جهیزیه', 'wedding_dowry'), ('مهریه (حداقل)', 'mahr_min_sekkeh'),
  ('مهریه (حداکثر)', 'mahr_max_sekkeh'),
];

const List<String> _maleOnlyProfileKeys = ['military_status', 'exemption_description', 'residence_preference'];
const List<String> _femaleOnlyProfileKeys = ['hijab_style', 'makeup', 'living_with_inlaws'];

const Map<String, String> _importanceFieldMap = {
  'age_diff': 'age_diff_importance', 'spouse_history': 'spouse_history_importance',
  'spouse_location': 'spouse_location_importance', 'education_min': 'education_min_importance',
  'education_hawza_accept': 'education_hawza_importance', 'spouse_employment': 'spouse_employment_importance',
  'job_not_acceptable': 'job_not_acceptable_importance', 'job_location_acceptable': 'job_location_importance',
  'job_shift_acceptable': 'job_shift_importance', 'job_hours_acceptable': 'job_hours_importance',
  'job_gender_acceptable': 'job_gender_importance', 'income': 'income_importance',
  'housing_owner': 'housing_importance', 'car_owner': 'car_importance',
  'height': 'height_importance', 'weight': 'weight_importance',
  'skin_acceptable': 'skin_importance', 'hair_acceptable': 'hair_importance',
  'eye_acceptable': 'eye_importance', 'religion_acceptable': 'religion_importance',
  'religiosity_preferred': 'religiosity_importance', 'prayer_preferred': 'prayer_importance',
  'fasting_preferred': 'fasting_importance', 'khoms_preferred': 'khoms_importance',
  'ceremonies_preferred': 'ceremonies_importance', 'hijab_acceptable': 'hijab_importance',
  'makeup_acceptable': 'makeup_importance', 'sex_attitude_preferred': 'sex_attitude_importance',
  'sex_family_preferred': 'sex_family_importance', 'music_acceptable': 'music_importance',
  'velayat_preferred': 'velayat_importance', 'political_acceptable': 'political_importance',
  'political_events_acceptable': 'political_events_importance', 'disability_preferred': 'disability_importance',
  'fertility_preferred': 'fertility_importance', 'substance_acceptable': 'substance_importance',
  'social_media_acceptable': 'social_media_importance', 'travel_preferred': 'travel_importance',
  'family_religious_preferred': 'family_religious_importance', 'family_divorce_acceptable': 'family_divorce_importance',
  'family_substance_acceptable': 'family_substance_importance', 'family_wealth_preferred': 'family_wealth_importance',
};

/// اولویت‌هایی که در _compareFields نیستند ولی مشخصات متناظر دارند
/// (عین دسکتاپ — بدون این، کارت‌های «مشخصات مرتبط» خالی می‌ماند).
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

String? _comparePkeyOf(String fkey) {
  for (final f in _compareFields) {
    if (f.fkey == fkey) return f.pkey;
  }
  return null;
}

String? _specPkeyOf(String field) =>
    _comparePkeyOf(field) ?? _prioritySpecPkey[field];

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

const Map<String, Map<String, String>> _profileValueLabels = {
  'gender': {'male': 'مرد', 'female': 'زن'},
  'marital_status': {
    'neverMarried': 'مجرد (هرگز ازدواج نکرده)',
    'never_married': 'مجرد (هرگز ازدواج نکرده)',
    'engagedBefore': 'نامزد داشته',
    'marriedBefore': 'متأهل / سابقه عقد',
    'married_before': 'متأهل / سابقه عقد',
    'divorcedNoChild': 'مطلقه (بدون فرزند)',
    'divorcedWithChildCustody': 'مطلقه (با فرزند - حضانت با خودش)',
    'divorcedWithChildOther': 'مطلقه (با فرزند - حضانت با همسر سابق)',
    'widowedNoChild': 'همسر فوت شده (بدون فرزند)',
    'widowedWithChild': 'همسر فوت شده (با فرزند)',
  },
  'children_count': {'none': 'بدون فرزند', 'one': '۱ فرزند', 'two': '۲ فرزند', 'three': '۳ فرزند', 'fourOrMore': '۴ فرزند و بیشتر'},
  'military_status': {'finished': 'پایان خدمت', 'permanentExemption': 'معافیت دائم', 'serving': 'مشمول'},
  'education_level': {'underDiploma': 'زیر دیپلم', 'diploma': 'دیپلم', 'associate': 'فوق دیپلم', 'bachelor': 'کارشناسی', 'master': 'کارشناسی ارشد', 'professionalDoctorate': 'دکتری حرفه‌ای', 'phd': 'دکتری تخصصی', 'specialty': 'تخصص پزشکی', 'subspecialty': 'فوق تخصص', 'hawza': 'تحصیلات حوزوی'},
  'education_status': {'graduated': 'فارغ‌التحصیل', 'student': 'دانشجو'},
  'further_study': {'currently': 'بله', 'no': 'خیر', 'maybe': 'شاید در آینده'},
  'employment_status': {'fullTime': 'شاغل تمام‌وقت', 'partTime': 'شاغل پاره‌وقت', 'unemployed': 'بیکار', 'unemployedSeeking': 'بیکار (در جستجوی کار)', 'retired': 'بازنشسته'},
  'employment_sector': {'governmental': 'دولتی', 'private': 'خصوصی', 'selfEmployed': 'خوداشتغال'},
  'employment_type': {'official': 'رسمی', 'contractual': 'قراردادی', 'temporary': 'پیمانی', 'hourly': 'ساعتی', 'projectBased': 'پروژه‌ای'},
  'work_location': {'same_city': 'شهر محل سکونت', 'same_province': 'استان محل سکونت', 'outside_province': 'خارج از استان'},
  'work_shift': {'fixed': 'ثابت', 'shiftWithoutNight': 'شیفتی (بدون شب)', 'shiftWithNight': 'شیفتی (شامل شب)', 'rotational': 'اقماری', 'flexible': 'ساعات شناور'},
  'work_hours': {'under4': 'کمتر از ۴ ساعت', '_4_6': '۴ تا ۶ ساعت', '_6_8': '۶ تا ۸ ساعت', '_8_10': '۸ تا ۱۰ ساعت', 'over10': 'بیش از ۱۰ ساعت'},
  'workplace_gender': {'sameGender': 'اغلب هم‌جنس', 'mixed': 'ترکیبی', 'oppositeGender': 'اغلب جنس مخالف'},
  'car_ownership': {'yes': 'دارد', 'no': 'ندارد'},
  'house_ownership': {'yes': 'دارد', 'no': 'ندارد', 'installment': 'پیش خرید کرده‌ام', 'able_to_buy': 'توانایی خرید دارد'},
  'skin_tone': {'fair': 'سفید', 'mediumBrown': 'گندمی', 'tan': 'سبزه', 'dark': 'سیاه'},
  'hair_color': {'black': 'مشکی', 'darkBrown': 'قهوه‌ای تیره', 'light_brown': 'قهوه‌ای روشن', 'blond': 'بلوند', 'white': 'سفید'},
  'eye_color': {'black': 'مشکی', 'darkBrown': 'قهوه‌ای', 'honey': 'عسلی', 'green': 'سبز', 'blue': 'آبی', 'gray': 'خاکستری'},
  'beauty_procedure': {'notDone': 'انجام نداده', 'done': 'انجام داده'},
  'religion': {'shia': 'اسلام (شیعه)', 'sunni': 'اسلام (سنی)', 'christian': 'مسیحیت', 'jewish': 'یهودیت', 'zoroastrian': 'زرتشتی', 'noReligion': 'بی‌دین', 'otherReligion': 'سایر'},
  'religiosity_level': {'veryReligious': 'بسیار مذهبی', 'religious': 'مذهبی', 'somewhatReligious': 'تا حدی مذهبی', 'nonReligious': 'بی‌اعتقاد', 'antiReligious': 'مخالف دین'},
  'prayer_status': {'alwaysOnTime': 'همیشه، اول وقت', 'always': 'همیشه', 'sometimes': 'گاهی', 'never': 'هرگز'},
  'fasting_status': {'allRamadan': 'همه ماه رمضان', 'sometimes': 'گاهی', 'never': 'هیچ‌وقت'},
  'khoms_practice': {'yes': 'بله', 'no': 'خیر'},
  'religious_events': {'always': 'همیشه', 'sometimes': 'گاهی', 'never': 'هرگز'},
  'hijab_style': {'alwaysChador': 'همیشه چادر', 'sometimesChador': 'گاهی چادر/مانتو', 'fullManteau': 'مانتوی پوشیده', 'openManteau': 'مانتو و شال باز', 'freeStyle': 'پوشش آزاد'},
  'makeup': {'never': 'هرگز', 'occasionally': 'گاهی ملایم', 'always': 'همیشه کامل'},
  'sex_relationships': {'official': 'رسمی و خشک', 'normal': 'معمولی', 'open': 'باز و راحت'},
  'sex_family_relationships': {'official': 'رسمی و خشک', 'normal': 'معمولی', 'open': 'باز و راحت'},
  'music_attitude': {'anyMusic': 'هر نوع موسیقی', 'halalOnly': 'فقط مجاز', 'never': 'اصلاً گوش نمی‌دهد'},
  'velayat_faqih': {'agree': 'موافق', 'disagree': 'مخالف'},
  'political_orientation': {'principlist': 'اصولگرا', 'reformist': 'اصلاح‌طلب', 'revolutionary': 'انقلابی', 'subversive': 'مخالف نظام', 'none': 'اهل سیاست نیست', 'other': 'سایر'},
  'political_events': {'always': 'همیشه', 'sometimes': 'گاهی', 'never': 'هرگز'},
  'health_status': {'healthy': 'کاملاً سالم', 'specificDisease': 'بیماری خاص', 'thalassemia': 'تالاسمی', 'disability': 'نقص عضو و معلولیت'},
  'fertility_status': {'healthy': 'بدون مشکل', 'needsTreatment': 'نیاز به درمان', 'diagnosedInfertility': 'ناباروری تشخیص داده شده'},
  'major_surgery': {'yes': 'داشته', 'no': 'نداشته'},
  'sport_activity': {'never': 'هرگز', 'sometimes': 'گاهی', 'regular': 'منظم', 'professional': 'حرفه‌ای'},
  'social_media_usage': {'low': 'کم (کمتر از ۱ ساعت)', 'moderate': 'متوسط (۱ تا ۳ ساعت)', 'high': 'زیاد (بیش از ۳ ساعت)', 'blogger': 'تولید محتوا'},
  'travel_frequency': {'never': 'هیچ‌وقت', 'onceOrTwiceYear': '۱-۲ بار در سال', 'threeOrFourYear': '۳-۴ بار در سال', 'monthly': 'ماهانه', 'weekly': 'هر هفته'},
  'ethnicity': {'fars': 'فارس', 'turk': 'ترک', 'kurd': 'کرد', 'lor': 'لر', 'baloch': 'بلوچ', 'arab': 'عرب', 'turkmen': 'ترکمن', 'gilakMazani': 'گیلک/مازندرانی', 'other': 'سایر'},
  'substance_use': {'none': 'هیچکدام', 'cigarette': 'سیگار', 'hookah': 'قلیان', 'vape': 'ویپ', 'alcohol': 'الکل', 'drugs': 'مواد مخدر و روان‌گردان', 'recovered': 'ترک کرده'},
  'family_substance_use': {'none': 'هیچکدام', 'cigarette': 'سیگار', 'hookah': 'قلیان', 'vape': 'ویپ', 'alcohol': 'الکل', 'drugs': 'مواد مخدر و روان‌گردان', 'recovered': 'ترک کرده'},
  'parent_status': {'bothAlive': 'هر دو در قید حیات', 'fatherDeceased': 'پدر فوت شده', 'motherDeceased': 'مادر فوت شده', 'bothDeceased': 'هر دو فوت شده'},
  'birth_order': {'first': 'فرزند اول', 'middle': 'فرزند وسط', 'last': 'فرزند آخر', 'onlyChild': 'تک فرزند'},
  'family_wealth': {'poor': 'ضعیف', 'average': 'متوسط', 'good': 'خوب', 'excellent': 'عالی'},
  'religious_family': {'veryReligious': 'بسیار مذهبی', 'religious': 'مذهبی', 'somewhatReligious': 'تا حدی مذهبی', 'nonReligious': 'بی‌اعتقاد', 'antiReligious': 'مخالف دین'},
  'divorce_in_family': {'none': 'هیچ‌کدام', 'parents': 'والدین', 'siblings': 'خواهر/برادر'},
  'gender_roles': {'traditional': 'سنتی', 'semiModern': 'نیمه‌مدرن', 'modern': 'مدرن'},
  'housework_division': {'allWoman': 'همه با زن', 'mostlyWoman': 'عمدتاً زن', 'equalSplit': 'تقسیم مساوی', 'mostlyMan': 'عمدتاً مرد'},
  'decision_making': {'manAlone': 'مرد به تنهایی', 'manConsultsWoman': 'مرد با مشورت زن', 'bothTogether': 'هر دو با هم', 'womanAlone': 'زن به تنهایی'},
  'inlaw_relation': {'minimalContact': 'حداقل ارتباط', 'respectfulWithBoundaries': 'محترمانه با حریم', 'closeAndIntimate': 'صمیمی و نزدیک'},
  'residence_preference': {'independent': 'مستقل', 'withMyFamily': 'زندگی با خانواده خودم'},
  'living_with_inlaws': {'no': 'خیر', 'yes': 'در صورت ضرورت بله'},
  'ideal_children': {'noChildren': 'بدون فرزند', 'one': '۱ فرزند', 'two': '۲ فرزند', 'three': '۳ فرزند', 'fourOrMore': '۴ فرزند و بیشتر'},
  'migration_plan': {'no': 'ندارد', 'insideCountry': 'داخل کشور', 'outsideCountry': 'خارج کشور'},
  'emergency_relocation': {'no': 'خیر', 'yesInside': 'بله، داخل کشور', 'yesOutside': 'بله، خارج کشور', 'yesBoth': 'بله، هر دو'},
  'wedding_dowry': {'sharedCosts': 'مشترک', 'groomResponsibility': 'بر عهده داماد', 'brideResponsibility': 'بر عهده عروس', 'no_specific': 'مشخص نشده', 'other': 'سایر'},
  'father_education': {'illiterate': 'بی‌سواد', 'underDiploma': 'زیر دیپلم', 'diploma': 'دیپلم', 'associate': 'فوق دیپلم', 'bachelor': 'کارشناسی', 'master': 'کارشناسی ارشد', 'phd': 'دکتری', 'hawza': 'حوزوی', 'other': 'سایر'},
  'mother_education': {'illiterate': 'بی‌سواد', 'underDiploma': 'زیر دیپلم', 'diploma': 'دیپلم', 'associate': 'فوق دیپلم', 'bachelor': 'کارشناسی', 'master': 'کارشناسی ارشد', 'phd': 'دکتری', 'hawza': 'حوزوی', 'other': 'سایر'},
};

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

class _PersonalCategory {
  const _PersonalCategory(this.id, this.title, this.icon);
  final String id;
  final String title;
  final IconData icon;
}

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

const Map<String, String> _profileFieldCategory = {
  'birth_place': _catPerson, 'father_name': _catPerson, 'province': _catPerson, 'city': _catPerson,
  'neighborhood': _catPerson, 'military_status': _catPerson, 'marital_status': _catPerson,
  'children_count': _catPerson, 'education_level': _catEducation, 'education_field': _catEducation,
  'education_status': _catEducation, 'university_name': _catEducation, 'university_type': _catEducation,
  'further_study': _catEducation, 'employment_status': _catJob, 'job_title': _catJob,
  'job_category': _catJob, 'employment_sector': _catJob, 'employment_type': _catJob,
  'work_location': _catJob, 'work_shift': _catJob, 'work_hours': _catJob, 'workplace_gender': _catJob,
  'income_range': _catJob, 'car_ownership': _catJob, 'house_ownership': _catJob,
  'height': _catAppearance, 'weight': _catAppearance, 'skin_tone': _catAppearance,
  'hair_color': _catAppearance, 'eye_color': _catAppearance, 'beauty_procedure': _catAppearance,
  'religion': _catBeliefs, 'religiosity_level': _catBeliefs, 'prayer_status': _catBeliefs,
  'fasting_status': _catBeliefs, 'khoms_practice': _catBeliefs, 'religious_events': _catBeliefs,
  'hijab_style': _catBeliefs, 'makeup': _catBeliefs, 'sex_relationships': _catBeliefs,
  'sex_family_relationships': _catBeliefs, 'music_attitude': _catBeliefs, 'velayat_faqih': _catBeliefs,
  'political_orientation': _catBeliefs, 'political_events': _catBeliefs,
  'health_status': _catHealth, 'fertility_status': _catHealth, 'major_surgery': _catHealth,
  'substance_use': _catHealth, 'sport_activity': _catHealth, 'social_media_usage': _catHealth,
  'travel_frequency': _catHealth, 'ethnicity': _catFamily, 'father_origin': _catFamily,
  'mother_origin': _catFamily, 'father_education': _catFamily, 'mother_education': _catFamily,
  'father_job': _catFamily, 'mother_job': _catFamily, 'parent_status': _catFamily,
  'birth_order': _catFamily, 'family_wealth': _catFamily, 'religious_family': _catFamily,
  'divorce_in_family': _catFamily, 'family_substance_use': _catFamily,
  'gender_roles': _catAttitude, 'housework_division': _catAttitude, 'decision_making': _catAttitude,
  'inlaw_relation': _catAttitude, 'residence_preference': _catAttitude,
  'living_with_inlaws': _catAttitude, 'ideal_children': _catAttitude,
  'hobbies': _catHobbies, 'migration_plan': _catOther, 'emergency_relocation': _catOther,
  'wedding_dowry': _catOther, 'mahr_min_sekkeh': _catOther, 'mahr_max_sekkeh': _catOther,
};
// ============================================================
// 📚 دیکشنری جملات اختصاصی هر معیار (کپی از دسکتاپ — priority_sentences)
// ============================================================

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
    answer: '{target_name} {target_val} است.',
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
    answer: '{target_name} {target_val} است.',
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
    answerSame: '{owner_name} و {target_name} هر دو اهل {target_city} هستند.',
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
      'no_matter': '{owner_name} درباره ساعت کاری همسرش شرطی ندارد.',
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
    label: 'درآمد',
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

// نگاشت فیلدهای تب مقایسه به کلیدهای دیکشنری
// (فیلدهای بدون کلید مثل «رنگ مو» و «محل کار» در دیکشنری بکند وجود ندارند
// و به قالب عمومی fallback می‌کنند.)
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

/// نگاشت اهمیت خام به کلید دیکشنری (مثل _imp_key بکند).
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

/// حذف تکرارهای پیشوندی مثل «حداقل حداقل» یا «حداکثر حداکثر» (مثل _clean_dup بکند).
String _cleanDup(String value) {
  var out = value;
  for (final word in const ['حداقل ', 'حداکثر ', 'بیش از ', 'کمتر از ']) {
    while (word.allMatches(out).length >= 2) {
      out = out.replaceFirst(word, '');
    }
  }
  return out.replaceAll('  ', ' ').trim();
}

/// تبدیل فعل‌های حال اخباری به التزامی برای جمله‌های «دوست دارد همسرش ...»
/// (مثل _to_subjunctive بکند).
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
  // بدون نیم‌فاصله هم امتحان کن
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

/// پر کردن جای‌نگهدارهای قالب مثل {owner_name} / {owner_val}.
String _fillTemplate(String tmpl, Map<String, String> ctx) {
  var out = tmpl;
  ctx.forEach((key, value) {
    out = out.replaceAll('{$key}', value);
  });
  return out;
}

/// ساخت جملهٔ ستون اولویت و ستون مشخصات برای یک معیار — همان منطق
/// build_priority_text بکند؛ با این تفاوت که «طرف مقابل» همان خودِ متقاضی است.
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

  // اگر مقدار اولویت «فرقی نمی‌کند» باشد، اهمیت نادیده گرفته می‌شود.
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

  // ── جملهٔ اولویت ──
  var priorityText = '';
  final tmpl = entry.priority[imp] ?? '';
  if (tmpl.isNotEmpty) {
    // اگر قالب به مقدار اولویت نیاز دارد ولی مقدار خالی است، fallback عمومی می‌سازد.
    if (!tmpl.contains('{owner_val}') || ownerValClean.isNotEmpty) {
      priorityText = _cleanDup(_fillTemplate(tmpl, ctx));
    }
  }

  // ── جملهٔ مشخصات (پاسخ) ──
  var answerText = '';
  final type = entry.type;
  if (type == 'relative_location') {
    final same = relation == 'هم\u200cشهری' ||
        relation == 'همشهری' ||
        relation == 'هم\u200cاستان' ||
        relation == 'هم\u200cاستانی';
    final t = same ? (entry.answerSame ?? '') : (entry.answerDiff ?? '');
    if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
  } else if (type == 'single_choice_bool') {
    final neg = _containsAny(targetVal, const ['غیر', 'نکرده', 'ندارد', 'خیر']);
    final t = neg ? (entry.answerFalse ?? '') : (entry.answerTrue ?? '');
    if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
  } else if (type == 'negative_single') {
    final notDone = _containsAny(targetVal, const ['نداده', 'نکرده', 'خیر']);
    final t = notDone ? (entry.answerNotDone ?? '') : (entry.answerDone ?? '');
    if (t.isNotEmpty) answerText = _fillTemplate(t, ctx);
  } else if (type == 'possession') {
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
  } else if (key == 'family_divorce') {
    if (_containsAny(targetVal, const ['هیچ', 'نمی', 'ندارد'])) {
      answerText = _fillTemplate('در خانوادهٔ {target_name} سابقه طلاق نیست.', ctx);
    } else {
      answerText = _fillTemplate('در خانوادهٔ {target_name} {target_val} وجود دارد.', ctx);
    }
  } else if (targetVal.isNotEmpty && targetVal != '—') {
    final t = entry.answer ?? '';
    if (t.isNotEmpty) {
      final tvThird = _faThirdPerson(targetValClean);
      ctx['target_val'] = tvThird;
      // اگر مقدار خودش فعل دارد، «است» پایانی قالب حذف می‌شود.
      final adjusted = _endsWithFaVerb(tvThird) ? t.replaceAll(' است.', '.') : t;
      answerText = _fillTemplate(adjusted, ctx);
    }
  }

  return (priority: priorityText, answer: _cleanDup(answerText));
}

// ============================================================
// 🎓 تب «دوره و آزمون» (نسخه موبایل)
// ============================================================

class _CourseExamTab extends StatefulWidget {
  const _CourseExamTab({required this.data, required this.onRefresh});
  final _CaseData data;
  final VoidCallback onRefresh;

  @override
  State<_CourseExamTab> createState() => _CourseExamTabState();
}

class _CourseExamTabState extends State<_CourseExamTab> {
  final CaseProvider _provider = CaseProvider();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _assignments = const [];
  bool? _conditionalFromApi;

  bool get _isOwn => widget.data.isOwnCase;

  bool get _isConditional =>
      _conditionalFromApi ?? widget.data.isConditionalCourseExam;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });

    final Map<String, dynamic> result;
    if (_isOwn) {
      // پروندهٔ خود متقاضی با توکن مشتری؛ پایانهٔ کارکنانی ۴۰۱ می‌دهد.
      result = await _provider.listMyCourseExamAssignments();
    } else {
      final caseId = widget.data.caseId;
      if (caseId == null) {
        if (!mounted) return;
        setState(() { _loading = false; _error = 'شناسه پرونده یافت نشد'; });
        return;
      }
      final cp = Provider.of<CenterProvider>(context, listen: false);
      result = await _provider.listCourseExamAssignments(
        caseId: caseId,
        centerId: cp.centerId,
        regionId: cp.regionId,
      );
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result['success'] == true) {
        final data = result['data'];
        final items = (data is Map && data['assignments'] is List)
            ? data['assignments'] as List
            : (data is List ? data : const []);
        _assignments = [
          for (final it in items)
            if (it is Map<String, dynamic>) it,
        ];
        if (data is Map && data.containsKey('is_conditional')) {
          _conditionalFromApi = data['is_conditional'] == true;
        }
      } else {
        _error = result['error'] as String? ?? 'خطا در دریافت تخصیص‌ها';
      }
    });
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'در انتظار';
      case 'in_progress':
        return 'در حال انجام';
      case 'completed':
        return 'تکمیل شده';
      default:
        return status;
    }
  }

  Color _statusColor(AppColorPalette palette, String status) {
    switch (status) {
      case 'completed':
        return palette.success;
      case 'in_progress':
        return palette.info;
      default:
        return palette.onSurfaceVariant;
    }
  }

  String _itemTypeLabel(String? type) =>
      type == 'exam' ? 'آزمون' : type == 'course' ? 'دوره' : '—';

  Future<void> _changeStatus(Map<String, dynamic> item) async {
    final cp = Provider.of<CenterProvider>(context, listen: false);
    final current = _str(item['status']);
    final next = current == 'completed' ? 'pending' : current == 'in_progress' ? 'completed' : 'in_progress';
    final id = item['id'];
    final int assignmentId;
    if (id is int) { assignmentId = id; } else if (id is num) { assignmentId = id.toInt(); } else { return; }
    final result = await _provider.updateCourseExamStatus(
      assignmentId: assignmentId,
      status: next,
      centerId: cp.centerId,
      regionId: cp.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, 'وضعیت به‌روزرسانی شد');
      _load();
      widget.onRefresh();
    } else {
      ToastService().showError(context, result['error'] as String? ?? 'خطا در به‌روزرسانی وضعیت');
    }
  }

  Future<void> _addToCart(Map<String, dynamic> item) async {
    final isCourse = _str(item['item_type']) == 'course';
    final ref = item[isCourse ? 'course_id' : 'exam_id'];
    final int referenceId;
    if (ref is int) { referenceId = ref; } else if (ref is num) { referenceId = ref.toInt(); } else {
      ToastService().showError(context, 'شناسه دوره/آزمون نامعتبر است');
      return;
    }
    final title = _str(item['title']);
    final cart = CartProvider.of(context, listen: false);
    final added = isCourse
        ? cart.addCourse(courseId: referenceId, title: title)
        : cart.addTest(examId: referenceId, title: title);
    if (!mounted) return;
    if (added) {
      ToastService().showSuccess(context, isCourse ? 'دوره به سبد خرید اضافه شد' : 'آزمون به سبد خرید اضافه شد');
    } else {
      ToastService().showError(context, 'این ${isCourse ? 'دوره' : 'آزمون'} قبلاً به سبد خرید اضافه شده است');
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final cp = Provider.of<CenterProvider>(context, listen: false);
    final id = item['id'];
    final int assignmentId;
    if (id is int) { assignmentId = id; } else if (id is num) { assignmentId = id.toInt(); } else { return; }
    final result = await _provider.unassignCourseExam(
      assignmentId: assignmentId,
      centerId: cp.centerId,
      regionId: cp.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, 'تخصیص حذف شد');
      _load();
      widget.onRefresh();
    } else {
      ToastService().showError(context, result['error'] as String? ?? 'خطا در حذف تخصیص');
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف تخصیص', style: TextStyle(fontFamily: 'Vazirmatn')),
          content: Text(
            'آیا از حذف این ${_itemTypeLabel(_str(item['item_type']))} مطمئن هستید؟',
            style: const TextStyle(fontFamily: 'Vazirmatn'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف', style: TextStyle(fontFamily: 'Vazirmatn'))),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
              child: const Text('حذف', style: TextStyle(fontFamily: 'Vazirmatn')),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) _delete(item);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (_loading) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return _CourseExamErrorBox(message: _error!, onRetry: _load);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CaseDetailSectionHeader(
          icon: IconsaxPlusLinear.teacher,
          title: 'دوره و آزمون',
          subtitle: _isConditional
              ? 'تکمیل همه موارد برای رفع محدودیت جستجو ضروری است'
              : 'دوره‌ها و آزمون‌های تخصیص‌داده‌شده به متقاضی',
          color: p.primary500,
        ),
        const SizedBox(height: 16),
        if (_assignments.isEmpty)
          _CourseExamEmpty(isConditional: _isConditional)
        else
          ..._assignments.map((item) => _buildCard(p, item)),
      ],
    );
  }

  Widget _buildCard(dynamic palette, Map<String, dynamic> item) {
    final Color accent = palette.primary500 as Color;
    final title = _str(item['title']);
    final type = _str(item['item_type']);
    final status = _str(item['status']);
    final progress = item['progress_percent'] is num
        ? (item['progress_percent'] as num).toDouble()
        : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _MobileCard(
        accent: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent,
                        Color.lerp(accent, Colors.black, 0.16)!,
                      ],
                    ),
                    boxShadow: CaseDetailTokens.glowShadow(accent),
                  ),
                  child: Icon(type == 'exam' ? IconsaxPlusLinear.note_2 : IconsaxPlusLinear.teacher, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.onSurface)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor(palette, status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_statusLabel(status), style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: _statusColor(palette, status))),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress / 100,
                minHeight: 6,
                backgroundColor: palette.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(_statusColor(palette, status)),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('پیشرفت: ٪', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: palette.onSurfaceVariant)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => _addToCart(item),
                      child: Text('افزودن به سبد', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5)),
                    ),
                    // تغییر وضعیت/حذف فقط برای کارشناس؛ متقاضی فقط مشاهده می‌کند.
                    if (!_isOwn) ...[
                      TextButton(
                        onPressed: () => _changeStatus(item),
                        child: Text('تغییر وضعیت', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5)),
                      ),
                      TextButton(
                        onPressed: () => _confirmDelete(item),
                        style: TextButton.styleFrom(foregroundColor: palette.error),
                        child: Text('حذف', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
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
    return _MobileCard(
      child: Column(
        children: [
          Icon(Icons.school_outlined, size: 34, color: p.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            'دوره یا آزمونی تخصیص داده نشده است',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, fontWeight: FontWeight.w600, color: p.onSurface),
          ),
          if (isConditional) ...[
            const SizedBox(height: 4),
            Text(
              'در فرم ارزیابی مشاور، روی دکمهٔ «افزودن» بزنید',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: p.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _CourseExamErrorBox extends StatelessWidget {
  const _CourseExamErrorBox({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _MobileCard(
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: p.error, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: p.onSurface))),
          TextButton(
            onPressed: onRetry,
            child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
