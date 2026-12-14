// lib/app/pages/matchmaking/views/case_files_list_view.dart
//
// صفحه «لیست پرونده‌ها» — پنل CRM فارسی RTL
// بازطراحی ۱۴۰۴: کارت‌محور، اتمسفریک، واکنش‌گرا (موبایل + دسکتاپ)
// داده همچنان از CaseProvider خوانده می‌شود.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/views/case_detail_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/mobile_filter_sheet.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/quick_actions_dialog.dart';

// ============================================================
// 🎯 دسته‌های اولویت (۷ گروه)
// ============================================================

enum _PriorityCategory {
  faith('faith', 'دین', IconsaxPlusLinear.moon),
  job('job', 'شغل', IconsaxPlusLinear.briefcase),
  education('education', 'تحصیلات', IconsaxPlusLinear.teacher),
  income('income', 'درآمد', IconsaxPlusLinear.money_3),
  appearance('appearance', 'ظاهر', IconsaxPlusLinear.color_swatch),
  family('family', 'خانواده', IconsaxPlusLinear.profile_2user),
  health('health', 'سلامت', IconsaxPlusLinear.health);

  const _PriorityCategory(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static _PriorityCategory? fromKey(String? key) {
    for (final c in _PriorityCategory.values) {
      if (c.key == key) return c;
    }
    return null;
  }

  Color getBg(BuildContext context) => switch (this) {
        _PriorityCategory.faith => context.accentContainer,
        _PriorityCategory.job => context.warningContainer,
        _PriorityCategory.education => context.infoContainer,
        _PriorityCategory.income => context.successContainer,
        _PriorityCategory.appearance => context.errorContainer,
        _PriorityCategory.family => context.waitingContainer,
        _PriorityCategory.health => context.featContainer,
      };

  Color getFg(BuildContext context) => switch (this) {
        _PriorityCategory.faith => context.primary,
        _PriorityCategory.job => context.warning,
        _PriorityCategory.education => context.info,
        _PriorityCategory.income => context.success,
        _PriorityCategory.appearance => context.error,
        _PriorityCategory.family => context.waiting,
        _PriorityCategory.health => context.feat,
      };
}

// ============================================================
// 📦 مدل ردیف
// ============================================================

class _CounselorInfo {
  final String name;
  final String role;
  const _CounselorInfo({required this.name, required this.role});
}

class _CaseRow {
  const _CaseRow({
    required this.caseId,
    required this.name,
    required this.phone,
    required this.code,
    required this.city,
    required this.age,
    required this.gender,
    required this.statusLabel,
    required this.statusKey,
    required this.strictness,
    this.strictnessSections = const {},
    required this.priorities,
    required this.activity,
    required this.date,
    required this.time,
    required this.counselors,
    this.caseModel,
  });

  final int caseId;
  final String name;
  final String phone;
  final String code;
  final String city;
  final int age;
  final bool gender; // true = مرد
  final String statusLabel;
  final String statusKey;
  final double strictness;
  final Map<String, double> strictnessSections;
  final List<_PriorityCategory> priorities;
  final String activity;
  final String date;
  final String time;
  final List<_CounselorInfo> counselors;
  final MatchmakingCaseModel? caseModel;
}

// ============================================================
// 🧮 توابع کمکی
// ============================================================

const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(int value) {
  var result = '';
  for (final ch in value.toString().split('')) {
    final parsed = int.tryParse(ch);
    result += parsed != null ? _faDigits[parsed] : ch;
  }
  return result;
}

String _faNumDouble(double value) => NumberHelper.toPersian(value.round());

const Map<String, String> _cityMap = {
  'tehran': 'تهران',
  'shiraz': 'شیراز',
  'isfahan': 'اصفهان',
  'esfahan': 'اصفهان',
  'mashhad': 'مشهد',
  'tabriz': 'تبریز',
  'rasht': 'رشت',
  'ahvaz': 'اهواز',
  'kerman': 'کرمان',
  'kermanshah': 'کرمانشاه',
  'qom': 'قم',
  'karaj': 'کرج',
  'urmia': 'ارومیه',
  'orumiyeh': 'ارومیه',
  'oromieh': 'ارومیه',
  'zahedan': 'زاهدان',
  'hamedan': 'همدان',
  'hamadan': 'همدان',
  'yazd': 'یزد',
  'ardabil': 'اردبیل',
  'sari': 'ساری',
  'gorgan': 'گرگان',
  'arak': 'اراک',
  'birjand': 'بیرجند',
  'bojnord': 'بجنورد',
  'bandarabbas': 'بندرعباس',
  'bushehr': 'بوشهر',
  'ilam': 'ایلام',
  'sanandaj': 'سنندج',
  'yasuj': 'یاسوج',
  'zanjan': 'زنجان',
  'semnan': 'سمنان',
  'shahrkord': 'شهرکرد',
  'qazvin': 'قزوین',
  'khorramabad': 'خرم‌آباد',
  'sabzevar': 'سبزوار',
  'kashan': 'کاشان',
  'kish': 'کیش',
  'qeshm': 'قشم',
  'amol': 'آمل',
  'babol': 'بابل',
  'neyshabur': 'نیشابور',
  'mazandaran': 'مازندران',
  'gilan': 'گیلان',
  'fars': 'فارس',
  'khorasan': 'خراسان',
};

String _faCity(String? input) {
  final raw = (input ?? '').trim();
  if (raw.isEmpty) return '—';
  final mapped = _cityMap[raw.toLowerCase()];
  if (mapped != null) return mapped;
  final hasPersian = raw.codeUnits.any((u) => u >= 0x0600 && u <= 0x06FF);
  return hasPersian ? raw : '—';
}

Color _scoreColor(BuildContext context, double value) {
  if (value >= 75) return context.primary;
  if (value >= 60) return context.info;
  if (value >= 45) return context.warning;
  if (value >= 30) return context.waiting;
  return context.error;
}

const Map<String, (Color, Color)> _statusColorMap = {
  MatchmakingConstants.stepDashboard: (Color(0xFFEAF2FF), Color(0xFF2563EB)),
  MatchmakingConstants.stepFormCompleted: (
    Color(0xFFE7F5F0),
    Color(0xFF0F9F7A),
  ),
  MatchmakingConstants.stepAiReviewed: (
    Color(0xFFF1EAFE),
    Color(0xFF7C3AED),
  ),
  MatchmakingConstants.stepSecretaryPending: (
    Color(0xFFE0F2FE),
    Color(0xFF0284C7),
  ),
  MatchmakingConstants.stepMediatorPending: (
    Color(0xFFFFF7D6),
    Color(0xFFCA8A04),
  ),
  MatchmakingConstants.stepMediatorDone: (
    Color(0xFFFDECEC),
    Color(0xFFDC2626),
  ),
  MatchmakingConstants.stepCounselorPending: (
    Color(0xFFFFF3E2),
    Color(0xFFD97706),
  ),
  MatchmakingConstants.stepCounselorDone: (
    Color(0xFFE0F2FE),
    Color(0xFF0284C7),
  ),
  MatchmakingConstants.stepClinicalPending: (
    Color(0xFFFCE7F3),
    Color(0xFFDB2777),
  ),
  MatchmakingConstants.stepClinicalDone: (
    Color(0xFFF5F3FF),
    Color(0xFF6D28D9),
  ),
  MatchmakingConstants.stepPsychiatricPending: (
    Color(0xFFFEF3C7),
    Color(0xFFB45309),
  ),
  MatchmakingConstants.stepPsychiatricApproved: (
    Color(0xFFCCFBF1),
    Color(0xFF0D9488),
  ),
  MatchmakingConstants.stepSmartSearch: (
    Color(0xFFFDF2F8),
    Color(0xFFC026D3),
  ),
  MatchmakingConstants.stepMediation: (
    Color(0xFFF0FDF4),
    Color(0xFF16A34A),
  ),
  MatchmakingConstants.stepMarried: (
    Color(0xFFD1FAE5),
    Color(0xFF059669),
  ),
  MatchmakingConstants.stepClosed: (
    Color(0xFFF1F5F9),
    Color(0xFF475569),
  ),
  MatchmakingConstants.stepCancelled: (
    Color(0xFFFEE2E2),
    Color(0xFFB91C1C),
  ),
};

(Color, Color) _statusColors(String step) =>
    _statusColorMap[step] ?? (const Color(0xFFF8FAFC), const Color(0xFF334155));

const Map<String, (Color, Color)> _activityColorMap = {
  'داشبورد': (Color(0xFFEAF2FF), Color(0xFF2563EB)),
  'تکمیل فرم': (Color(0xFFE7F5F0), Color(0xFF0F9F7A)),
  'بررسی هوش مصنوعی': (Color(0xFFF1EAFE), Color(0xFF7C3AED)),
  'در انتظار منشی': (Color(0xFFE0F2FE), Color(0xFF0284C7)),
  'در انتظار واسط': (Color(0xFFFFF7D6), Color(0xFFCA8A04)),
  'تکمیل جلسه واسط': (Color(0xFFFDECEC), Color(0xFFDC2626)),
  'در انتظار مشاور': (Color(0xFFFFF3E2), Color(0xFFD97706)),
  'تکمیل جلسه مشاور': (Color(0xFFE0F2FE), Color(0xFF0284C7)),
  'در انتظار بالینی': (Color(0xFFFCE7F3), Color(0xFFDB2777)),
  'تکمیل بررسی بالینی': (Color(0xFFF5F3FF), Color(0xFF6D28D9)),
  'در انتظار روانپزشک': (Color(0xFFFEF3C7), Color(0xFFB45309)),
  'تأیید روانپزشک': (Color(0xFFCCFBF1), Color(0xFF0D9488)),
  'جستجوی هوشمند': (Color(0xFFFDF2F8), Color(0xFFC026D3)),
  'معرفی': (Color(0xFFF0FDF4), Color(0xFF16A34A)),
  'ازدواج موفق': (Color(0xFFD1FAE5), Color(0xFF059669)),
  'بسته شده': (Color(0xFFF1F5F9), Color(0xFF475569)),
  'لغو شده': (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  'پیش‌نویس': (Color(0xFFFFEDD5), Color(0xFFC2410C)),
  'تخصیص به واسط': (Color(0xFFDBEAFE), Color(0xFF1D4ED8)),
  'جلسه واسط': (Color(0xFFFEF9C3), Color(0xFFA16207)),
  'بررسی مشاور': (Color(0xFFECFDF5), Color(0xFF047857)),
  'بررسی بالینی': (Color(0xFFEFF6FF), Color(0xFF1E40AF)),
  'رد توسط روانپزشک': (Color(0xFFFED7AA), Color(0xFF9A3412)),
};

(Color, Color) _activityColors(String label) =>
    _activityColorMap[label] ??
    (const Color(0xFFF8FAFC), const Color(0xFF334155));

(Color, Color) _avatarColors(BuildContext context, String seed) {
  final index = seed.codeUnits.fold<int>(0, (sum, code) => sum + code) % 6;
  final List<Color> bgs = [
    context.accentContainer,
    context.infoContainer,
    context.warningContainer,
    context.waitingContainer,
    context.errorContainer,
    context.featContainer,
  ];
  final List<Color> fgs = [
    context.primary,
    context.info,
    context.warning,
    context.waiting,
    context.error,
    context.feat,
  ];
  return (bgs[index], fgs[index]);
}

Future<void> _callPhone(BuildContext context, String phone) async {
  final messenger = ScaffoldMessenger.of(context);
  final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (cleaned.isNotEmpty) {
    try {
      final uri = Uri.parse('tel:$cleaned');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        return;
      }
    } catch (_) {}
  }
  Clipboard.setData(ClipboardData(text: phone));
  messenger.showSnackBar(
    SnackBar(
      content: Text('شماره $phone کپی شد'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

void _copyCode(BuildContext context, String code) {
  Clipboard.setData(ClipboardData(text: code));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('کد $code کپی شد'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

// ============================================================
// 📄 صفحه اصلی
// ============================================================

class CaseFilesListView extends StatefulWidget {
  const CaseFilesListView({
    super.key,
    this.onCaseTap,
  });

  final ValueChanged<int>? onCaseTap;

  static const double _mobileBreakpoint = 720;

  @override
  State<CaseFilesListView> createState() => _CaseFilesListViewState();
}

class _CaseFilesListViewState extends State<CaseFilesListView> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _desktopScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  List<String> _stepFilters = const [];
  List<String> _genderFilters = const [];
  List<String> _stateFilters = const [];
  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _scopeWaitStarted = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onMobileScroll);
  }

  void _onMobileScroll() {
    if (_isDisposed || !mounted || !_scrollController.hasClients) return;
    if (_scrollController.position.pixels <
        _scrollController.position.maxScrollExtent - 200) {
      return;
    }
    _loadMoreCases();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<CenterProvider>(context, listen: true);
    _maybeLoadCases();
  }

  void _maybeLoadCases() {
    if (_isDisposed || !mounted || _isInitialized || _scopeWaitStarted) return;
    _scopeWaitStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startLoadWhenScoped());
  }

  /// تا دامنهٔ واقعی ننشسته با (-1,-1) یا سنبلهٔ (-1,0) لیست خالی نگیر.
  Future<void> _startLoadWhenScoped() async {
    if (_isDisposed || !mounted || _isInitialized) return;
    final scopeReady = await waitForConcreteCenterScope(context);
    if (_isDisposed || !mounted) return;
    if (!scopeReady) {
      _scopeWaitStarted = false;
      return;
    }
    if (_isInitialized) return;
    _isInitialized = true;
    await _loadCases();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _scrollController.dispose();
    _desktopScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCases() async {
    if (_isDisposed || !mounted) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadCases(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      step: _stepFilters,
      gender: _genderFilters,
      state: _stateFilters,
      search: _searchQuery,
      refresh: true,
    );
  }

  Future<void> _loadMoreCases() async {
    if (_isDisposed || !mounted) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    if (caseProvider.isLoading || !caseProvider.hasMore) return;
    await caseProvider.loadMoreCases(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      step: _stepFilters,
      gender: _genderFilters,
      state: _stateFilters,
      search: _searchQuery,
    );
  }

  Future<void> _goToPreviousPage() async {
    if (_isDisposed || !mounted) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    if (caseProvider.currentPage <= 0) return;
    await caseProvider.loadPage(
      page: caseProvider.currentPage - 1,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      step: _stepFilters,
      gender: _genderFilters,
      state: _stateFilters,
      search: _searchQuery,
    );
    _scrollToTop();
  }

  Future<void> _goToNextPage() async {
    if (_isDisposed || !mounted) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    if (!caseProvider.hasMore) return;
    await caseProvider.loadPage(
      page: caseProvider.currentPage + 1,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      step: _stepFilters,
      gender: _genderFilters,
      state: _stateFilters,
      search: _searchQuery,
    );
    _scrollToTop();
  }

  void _scrollToTop() {
    if (_isDisposed || !mounted) return;
    if (_desktopScrollController.hasClients) {
      _desktopScrollController.jumpTo(0);
    }
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _setSearchQuery(String query) {
    if (_isDisposed || !mounted) return;
    setState(() => _searchQuery = query);
    _loadCases();
  }

  void _setStepFilter(List<String> value) {
    if (_isDisposed || !mounted) return;
    setState(() => _stepFilters = value);
    _loadCases();
  }

  void _setGenderFilter(List<String> value) {
    if (_isDisposed || !mounted) return;
    setState(() => _genderFilters = value);
    _loadCases();
  }

  void _setStateFilter(List<String> value) {
    if (_isDisposed || !mounted) return;
    setState(() => _stateFilters = value);
    _loadCases();
  }

  void _resetFilters() {
    if (_isDisposed || !mounted) return;
    setState(() {
      _stepFilters = const [];
      _genderFilters = const [];
      _stateFilters = const [];
    });
    _loadCases();
  }

  Future<void> _openMobileFilters() async {
    if (_isDisposed || !mounted) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await showMobileFilterSheet(
      context,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      search: _searchQuery,
      initialSteps: _stepFilters,
      initialGenders: _genderFilters,
      initialStates: _stateFilters,
    );
    if (_isDisposed || !mounted || result == null) return;
    setState(() {
      _stepFilters = result.steps;
      _genderFilters = result.genders;
      _stateFilters = result.states;
    });
    _loadCases();
  }

  List<_CaseRow> get _rows {
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    final sorted = List<MatchmakingCaseModel>.of(caseProvider.cases)
      ..sort((a, b) {
        final aDate = a.lastActivityDate ?? a.currentStepChangedAt;
        final bDate = b.lastActivityDate ?? b.currentStepChangedAt;
        return bDate.compareTo(aDate);
      });
    return sorted.map(_rowFromCase).toList();
  }

  _CaseRow _rowFromCase(MatchmakingCaseModel c) {
    final gender = c.customerGender == 'male';
    final activityDate = c.lastActivityDate ?? c.currentStepChangedAt;
    final activityLabel =
        (c.lastActivityLabel != null && c.lastActivityLabel!.isNotEmpty)
            ? c.lastActivityLabel!
            : (c.currentStepLabel.isNotEmpty
                ? c.currentStepLabel
                : c.statusDisplay);

    return _CaseRow(
      caseId: c.id,
      name: c.customerFullName,
      phone: c.customerPhone,
      code: c.caseNumber,
      city: c.customerCity ?? '—',
      age: c.customerAge ?? 0,
      gender: gender,
      // مرحلهٔ واقعی گردش‌کار؛ «پیش‌نویس» فقط وقتی مرحله‌ای نیست.
      statusLabel: c.currentStepLabel.isNotEmpty
          ? c.currentStepLabel
          : (c.statusDisplay.isNotEmpty ? c.statusDisplay : '—'),
      statusKey: c.currentStep,
      strictness: c.strictness ?? 0,
      strictnessSections: c.strictnessSections,
      priorities: _prioritiesFromKeys(c.priorityCategories),
      activity: activityLabel,
      date: DateHelper.toPersianDateShort(activityDate),
      time: DateHelper.toPersianTime(activityDate),
      counselors: _counselorsFor(c),
      caseModel: c,
    );
  }

  List<_PriorityCategory> _prioritiesFromKeys(List<String> keys) {
    final result = <_PriorityCategory>[];
    for (final key in keys) {
      final c = _PriorityCategory.fromKey(key);
      if (c != null) result.add(c);
      if (result.length >= 4) break;
    }
    return result;
  }

  List<_CounselorInfo> _counselorsFor(MatchmakingCaseModel c) {
    UserSimpleModel? userFor(String key) => switch (key) {
          'mediator' => c.assignedMediator,
          'counselor' => c.assignedCounselor,
          'clinical' => c.assignedClinical,
          _ => null,
        };

    final list = <_CounselorInfo>[];
    if (c.workflowStaff.isNotEmpty) {
      for (final slot in c.workflowStaff) {
        final user = userFor(slot['key'] ?? '');
        if (user != null) {
          list.add(
            _CounselorInfo(name: user.fullName, role: slot['label'] ?? '—'),
          );
        }
      }
    } else {
      if (c.assignedMediator != null) {
        list.add(_CounselorInfo(
          name: c.assignedMediator!.fullName,
          role: 'واسط',
        ));
      }
      if (c.assignedCounselor != null) {
        list.add(_CounselorInfo(
          name: c.assignedCounselor!.fullName,
          role: 'مشاور',
        ));
      }
      if (c.assignedClinical != null) {
        list.add(_CounselorInfo(
          name: c.assignedClinical!.fullName,
          role: 'بالینی',
        ));
      }
    }
    if (list.isEmpty) {
      list.add(const _CounselorInfo(name: 'تعیین نشده', role: '—'));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isMobile =
              constraints.maxWidth < CaseFilesListView._mobileBreakpoint;

          // بدون Stack/_PageAtmosphere — CustomPaint تمام‌صفحه پشت لیست
          // روی وب هر فریم اسکرول را سنگین می‌کند.
          final Color pageBg = Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF0B1520)
              : const Color(0xFFF3F8F7);
          return ColoredBox(
            color: pageBg,
            child: isMobile
                ? Consumer<CaseProvider>(
                    builder: (context, caseProvider, child) =>
                        _MobileCaseFilesView(
                      scrollController: _scrollController,
                      rows: _rows,
                      searchController: _searchController,
                      onSearchChanged: _setSearchQuery,
                      onCaseTap: widget.onCaseTap,
                      isLoading: caseProvider.isLoading,
                      hasMore: caseProvider.hasMore,
                      error: caseProvider.error,
                      onRetry: () => _loadCases(),
                      onOpenFilters: _openMobileFilters,
                      onClearFilters: _resetFilters,
                      stepFilter: _stepFilters,
                      genderFilter: _genderFilters,
                      stateFilter: _stateFilters,
                    ),
                  )
                : _buildDesktop(context),
          );
        },
      ),
    );
  }

  Widget _buildDesktop(BuildContext context) {
    final caseProvider = context.watch<CaseProvider>();
    return CustomScrollView(
      controller: _desktopScrollController,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Toolbar(
                  searchController: _searchController,
                  onSearchChanged: _setSearchQuery,
                  stepFilter: _stepFilters,
                  onStepChanged: _setStepFilter,
                  genderFilter: _genderFilters,
                  onGenderChanged: _setGenderFilter,
                  stateFilter: _stateFilters,
                  onStateChanged: _setStateFilter,
                  onReset: _resetFilters,
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          sliver: _buildDesktopListSliver(caseProvider),
        ),
      ],
    );
  }

  Widget _buildDesktopListSliver(CaseProvider caseProvider) {
    final rows = _rows;
    final isLoading = caseProvider.isLoading;
    final hasError = caseProvider.error != null && rows.isEmpty;

    if (isLoading && rows.isEmpty) {
      return const SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (hasError) {
      return SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: _ErrorBlock(
            message: caseProvider.error!,
            onRetry: _loadCases,
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      final hasFilters = _stepFilters.isNotEmpty ||
          _genderFilters.isNotEmpty ||
          _stateFilters.isNotEmpty;
      return SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: _EmptyBlock(
            message: 'هیچ پرونده‌ای یافت نشد',
            onClearFilters: hasFilters ? _resetFilters : null,
          ),
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverList.builder(
          itemCount: rows.length,
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemBuilder: (context, i) => Padding(
            padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 12),
            child: _DesktopCaseCard(
              row: rows[i],
              onCaseTap: widget.onCaseTap,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverToBoxAdapter(
          child: _PaginationBar(
            onPrevious: _goToPreviousPage,
            onNext: _goToNextPage,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🃏 کارت دسکتاپ
// ============================================================

class _DesktopCaseCard extends StatelessWidget {
  const _DesktopCaseCard({required this.row, this.onCaseTap});

  final _CaseRow row;
  final ValueChanged<int>? onCaseTap;

  @override
  Widget build(BuildContext context) {
    final (_, statusFg) = _statusColors(row.statusKey);

    // بدون MouseRegion/AnimatedContainer/Matrix4 — هاور روی ده‌ها کارت
    // در وب اسکرول را قفل می‌کرد.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onCaseTap != null ? () => onCaseTap!(row.caseId) : null,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: statusFg,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: _PersonalBlock(row: row),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: _ActivityBlock(row: row),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: _PriorityStrip(
                            items: row.priorities,
                            sections: row.strictnessSections,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StrictnessRing(value: row.strictness, size: 64),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 3,
                          child: _CounselorBlock(row: row),
                        ),
                        const SizedBox(width: 8),
                        _ActionsCluster(
                          row: row,
                          onCaseTap: onCaseTap,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonalBlock extends StatelessWidget {
  const _PersonalBlock({required this.row});

  final _CaseRow row;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _GenderAvatar(row: row, size: 58),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      row.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => _copyCode(context, row.code),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        IconsaxPlusLinear.copy,
                        size: 14,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    IconsaxPlusLinear.location,
                    size: 13,
                    color: context.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${row.age > 0 ? '${_faNum(row.age)} ساله' : 'نامشخص'} · ${_faCity(row.city)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityBlock extends StatelessWidget {
  const _ActivityBlock({required this.row});
  final _CaseRow row;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _activityColors(row.activity);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  row.activity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${row.date}  ·  ${row.time}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PriorityStrip extends StatelessWidget {
  const _PriorityStrip({required this.items, required this.sections});

  final List<_PriorityCategory> items;
  final Map<String, double> sections;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        '—',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          color: context.outline,
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final it in items)
          Tooltip(
            message:
                '${it.label} — اهمیت: ${_faNumDouble(sections[it.key] ?? 0)}٪',
            waitDuration: const Duration(milliseconds: 200),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: it.getBg(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(it.icon, size: 16, color: it.getFg(context)),
            ),
          ),
      ],
    );
  }
}

class _CounselorBlock extends StatefulWidget {
  const _CounselorBlock({required this.row});
  final _CaseRow row;

  @override
  State<_CounselorBlock> createState() => _CounselorBlockState();
}

class _CounselorBlockState extends State<_CounselorBlock> {
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staff = widget.row.counselors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 48,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
              },
            ),
            child: PageView.builder(
              controller: _pageController,
              itemCount: staff.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, index) {
                final c = staff[index];
                final (bg, fg) = _avatarColors(context, c.name);
                return Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: bg,
                        border: Border.all(
                          color: context.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        c.name.isEmpty ? '؟' : c.name.characters.first,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: context.onSurface,
                            ),
                          ),
                          Text(
                            c.role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        if (staff.length > 1) ...[
          const SizedBox(height: 4),
          _Dots(count: staff.length, index: _page),
        ],
      ],
    );
  }
}

class _ActionsCluster extends StatelessWidget {
  const _ActionsCluster({required this.row, this.onCaseTap});

  final _CaseRow row;
  final ValueChanged<int>? onCaseTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onCaseTap != null)
          _ActionOrb(
            icon: IconsaxPlusLinear.eye,
            color: context.primary,
            tooltip: 'مشاهده',
            filled: true,
            onTap: () => onCaseTap!(row.caseId),
          ),
        const SizedBox(width: 6),
        _ActionOrb(
          icon: Icons.bolt_rounded,
          color: context.primary,
          tooltip: 'عملیات سریع',
          onTap: () => showQuickActionsDialog(
            context,
            caseId: row.caseId,
            caseData: row.caseModel,
          ),
        ),
        const SizedBox(width: 6),
        _ActionOrb(
          icon: IconsaxPlusLinear.grid_2,
          color: context.onSurfaceVariant,
          tooltip: 'تب‌ها',
          onTap: () => showCaseDetailTabsDialog(context, row.caseId),
        ),
        const SizedBox(width: 6),
        _ActionOrb(
          icon: IconsaxPlusLinear.call,
          color: context.success,
          tooltip: 'تماس',
          onTap: () => _callPhone(context, row.phone),
        ),
      ],
    );
  }
}

class _ActionOrb extends StatefulWidget {
  const _ActionOrb({
    required this.icon,
    required this.color,
    required this.tooltip,
    this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;
  final bool filled;

  @override
  State<_ActionOrb> createState() => _ActionOrbState();
}

class _ActionOrbState extends State<_ActionOrb> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: widget.filled
                  ? widget.color
                  : (_hover
                      ? widget.color.withValues(alpha: 0.12)
                      : context.cardBackground),
              border: Border.all(
                color: widget.filled
                    ? widget.color
                    : context.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: _hover
                  ? [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              widget.icon,
              size: 18,
              color: widget.filled ? Colors.white : widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📱 نسخه موبایل
// ============================================================

class _MobileCaseFilesView extends StatelessWidget {
  const _MobileCaseFilesView({
    this.scrollController,
    required this.rows,
    required this.searchController,
    required this.onSearchChanged,
    this.onCaseTap,
    required this.isLoading,
    this.hasMore = false,
    this.error,
    this.onRetry,
    required this.onOpenFilters,
    this.onClearFilters,
    this.stepFilter = const [],
    this.genderFilter = const [],
    this.stateFilter = const [],
  });

  final ScrollController? scrollController;
  final List<_CaseRow> rows;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<int>? onCaseTap;
  final bool isLoading;
  final bool hasMore;
  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback onOpenFilters;
  final VoidCallback? onClearFilters;
  final List<String> stepFilter;
  final List<String> genderFilter;
  final List<String> stateFilter;

  @override
  Widget build(BuildContext context) {
    final bool loading = isLoading && rows.isEmpty;
    final bool failed = error != null && rows.isEmpty;
    final activeFilters =
        stepFilter.length + genderFilter.length + stateFilter.length;
    final bool showLoadMore = isLoading && rows.isNotEmpty;
    final int bodyCount = loading || failed || rows.isEmpty ? 1 : rows.length;
    final int extra = showLoadMore || (hasMore && rows.isNotEmpty) ? 1 : 0;

    // عین کاستومر: فاصله داخل اسکرول، ویوپورت تا کف (بدون باند خاکستری).
    final footerInset = hatefAdminFooterScrollPad(context);
    return SafeArea(
      bottom: false,
      child: ListView.builder(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(14, 10, 14, 20 + footerInset),
        addAutomaticKeepAlives: false,
        itemCount: 2 + bodyCount + extra,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _MobileToolbarChips(
              controller: searchController,
              onSearchChanged: onSearchChanged,
              onOpenFilters: onOpenFilters,
              stepFilter: stepFilter,
              genderFilter: genderFilter,
              stateFilter: stateFilter,
            );
          }
          if (index == 1) return const SizedBox(height: 14);
          final bodyIndex = index - 2;
          if (loading) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (failed) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: _ErrorBlock(message: error!, onRetry: onRetry),
            );
          }
          if (rows.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: _EmptyBlock(
                message: 'هیچ پرونده‌ای یافت نشد',
                onClearFilters: activeFilters > 0 ? onClearFilters : null,
              ),
            );
          }
          if (bodyIndex < rows.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _MobileCaseCard(
                row: rows[bodyIndex],
                onCaseTap: onCaseTap,
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

class _MobileToolbarChips extends StatelessWidget {
  const _MobileToolbarChips({
    required this.controller,
    required this.onSearchChanged,
    required this.onOpenFilters,
    this.stepFilter = const [],
    this.genderFilter = const [],
    this.stateFilter = const [],
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onOpenFilters;
  final List<String> stepFilter;
  final List<String> genderFilter;
  final List<String> stateFilter;

  @override
  Widget build(BuildContext context) {
    final isActive = stepFilter.isNotEmpty ||
        genderFilter.isNotEmpty ||
        stateFilter.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: _SearchField(
            controller: controller,
            onChanged: onSearchChanged,
            compact: true,
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onOpenFilters,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isActive ? context.primary : context.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive ? context.primary : context.outlineVariant,
              ),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: context.primary.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  IconsaxPlusLinear.filter,
                  size: 18,
                  color: isActive ? context.onPrimary : context.onSurface,
                ),
                const SizedBox(width: 6),
                Text(
                  'فیلتر',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isActive ? context.onPrimary : context.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileCaseCard extends StatelessWidget {
  const _MobileCaseCard({required this.row, this.onCaseTap});

  final _CaseRow row;
  final ValueChanged<int>? onCaseTap;

  @override
  Widget build(BuildContext context) {
    final (statusBg, statusFg) = _statusColors(row.statusKey);

    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // نوار گرادیان وضعیت
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusFg, statusFg.withValues(alpha: 0.35)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MobileCaseAvatar(row: row),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: onCaseTap != null
                                ? () => onCaseTap!(row.caseId)
                                : null,
                            borderRadius: BorderRadius.circular(6),
                            child: Text(
                              row.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: context.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  row.code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: context.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => _copyCode(context, row.code),
                                child: Icon(
                                  IconsaxPlusLinear.copy,
                                  size: 14,
                                  color: context.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${row.age > 0 ? '${_faNum(row.age)} ساله' : 'نامشخص'} · ${_faCity(row.city)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            row.statusLabel,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusFg,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          row.date,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          row.time,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.primary.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _MobileCounselorCell(row: row)),
                      Container(
                        width: 1,
                        height: 64,
                        color: context.divider,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      Expanded(child: _MobilePriorityCell(row: row)),
                      Container(
                        width: 1,
                        height: 64,
                        color: context.divider,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      _StrictnessRing(value: row.strictness, size: 54),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MobileViewButton(row: row, onCaseTap: onCaseTap),
                    ),
                    const SizedBox(width: 8),
                    _MobileIconAction(
                      icon: IconsaxPlusLinear.call,
                      onTap: () => _callPhone(context, row.phone),
                    ),
                    const SizedBox(width: 8),
                    _MobileIconAction(
                      icon: IconsaxPlusLinear.grid_2,
                      tooltip: 'تب‌ها',
                      onTap: () =>
                          showCaseDetailTabsDialog(context, row.caseId),
                    ),
                    const SizedBox(width: 8),
                    _MobileIconAction(
                      icon: Icons.bolt_rounded,
                      tooltip: 'عملیات سریع',
                      accent: true,
                      onTap: () => showQuickActionsDialog(
                        context,
                        caseId: row.caseId,
                        caseData: row.caseModel,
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

class _MobileCaseAvatar extends StatelessWidget {
  const _MobileCaseAvatar({required this.row});
  final _CaseRow row;

  @override
  Widget build(BuildContext context) {
    final (_, fg) = _statusColors(row.statusKey);
    return Stack(
      children: [
        _GenderAvatar(row: row, size: 52),
        Positioned(
          bottom: 0,
          left: 0,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: fg,
              shape: BoxShape.circle,
              border: Border.all(color: context.cardBackground, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileCounselorCell extends StatefulWidget {
  const _MobileCounselorCell({required this.row});
  final _CaseRow row;

  @override
  State<_MobileCounselorCell> createState() => _MobileCounselorCellState();
}

class _MobileCounselorCellState extends State<_MobileCounselorCell> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staff = widget.row.counselors;
    final current = staff[_page.clamp(0, staff.length - 1)];
    return Column(
      children: [
        Text(
          current.role,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 20,
          child: PageView.builder(
            controller: _controller,
            itemCount: staff.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, index) => Text(
              staff[index].name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
          ),
        ),
        if (staff.length > 1) ...[
          const SizedBox(height: 4),
          _Dots(count: staff.length, index: _page),
        ],
      ],
    );
  }
}

class _MobilePriorityCell extends StatefulWidget {
  const _MobilePriorityCell({required this.row});
  final _CaseRow row;

  @override
  State<_MobilePriorityCell> createState() => _MobilePriorityCellState();
}

class _MobilePriorityCellState extends State<_MobilePriorityCell> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final items = widget.row.priorities;
    return Column(
      children: [
        Text(
          'اولویت',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        if (items.isEmpty)
          Text(
            '—',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: context.outline,
            ),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final it in items)
                  GestureDetector(
                    onTap: () => setState(
                      () => _selected = _selected == it.key ? null : it.key,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 14,
                            child: _selected == it.key
                                ? Text(
                                    '${_faNumDouble(widget.row.strictnessSections[it.key] ?? 0)}٪',
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: it.getFg(context),
                                    ),
                                  )
                                : null,
                          ),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: it.getBg(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _selected == it.key
                                    ? it.getFg(context)
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              it.icon,
                              size: 13,
                              color: it.getFg(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MobileViewButton extends StatelessWidget {
  const _MobileViewButton({required this.row, this.onCaseTap});

  final _CaseRow row;
  final ValueChanged<int>? onCaseTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onCaseTap != null ? () => onCaseTap!(row.caseId) : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [
              context.primary,
              Color.lerp(
                    context.primary,
                    AcnooAppColors.kHatefTealDeep,
                    0.35,
                  ) ??
                  context.primary,
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: context.primary.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'مشاهده پرونده',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.onPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              IconsaxPlusLinear.arrow_left,
              size: 16,
              color: context.onPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileIconAction extends StatelessWidget {
  const _MobileIconAction({
    required this.icon,
    this.tooltip,
    this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 46,
        height: 48,
        decoration: BoxDecoration(
          color: accent
              ? context.primary.withValues(alpha: 0.10)
              : context.cardBackground,
          border: Border.all(
            color: accent
                ? context.primary.withValues(alpha: 0.3)
                : context.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          size: 20,
          color: accent ? context.primary : context.onSurface,
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

// ============================================================
// 🔎 جستجو و فیلتر دسکتاپ
// ============================================================

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    this.compact = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: compact ? 13 : 14,
        color: context.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'جستجو نام، کد پرونده، تماس...',
        hintStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: compact ? 12 : 14,
          fontWeight: FontWeight.w600,
          color: context.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          IconsaxPlusLinear.search_normal_1,
          size: 20,
          color: context.onSurfaceVariant,
        ),
        filled: true,
        fillColor: context.cardBackground.withValues(alpha: 0.95),
        contentPadding: EdgeInsets.symmetric(
          vertical: compact ? 12 : 14,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.primary, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _Toolbar extends StatefulWidget {
  const _Toolbar({
    required this.searchController,
    required this.onSearchChanged,
    required this.stepFilter,
    required this.onStepChanged,
    required this.genderFilter,
    required this.onGenderChanged,
    required this.stateFilter,
    required this.onStateChanged,
    required this.onReset,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final List<String> stepFilter;
  final ValueChanged<List<String>> onStepChanged;
  final List<String> genderFilter;
  final ValueChanged<List<String>> onGenderChanged;
  final List<String> stateFilter;
  final ValueChanged<List<String>> onStateChanged;
  final VoidCallback onReset;

  @override
  State<_Toolbar> createState() => _ToolbarState();
}

class _ToolbarState extends State<_Toolbar> {
  bool _expanded = false;

  bool get _hasActiveFilter =>
      widget.stepFilter.isNotEmpty ||
      widget.genderFilter.isNotEmpty ||
      widget.stateFilter.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final isActive = _expanded || _hasActiveFilter;
    return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBackground.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _ToolBtn(
                    icon: _expanded
                        ? IconsaxPlusLinear.close_circle
                        : IconsaxPlusLinear.filter_search,
                    label: _expanded ? 'بستن' : 'فیلترها',
                    active: isActive,
                    onTap: () => setState(() => _expanded = !_expanded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SearchField(
                      controller: widget.searchController,
                      onChanged: widget.onSearchChanged,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ToolBtn(
                    icon: IconsaxPlusLinear.refresh,
                    label: 'بازنشانی',
                    active: _hasActiveFilter,
                    danger: true,
                    onTap: _hasActiveFilter ? widget.onReset : null,
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                alignment: AlignmentDirectional.centerStart,
                child: _expanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: _FiltersPanel(
                          stepFilter: widget.stepFilter,
                          onStepChanged: widget.onStepChanged,
                          genderFilter: widget.genderFilter,
                          onGenderChanged: widget.onGenderChanged,
                          stateFilter: widget.stateFilter,
                          onStateChanged: widget.onStateChanged,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.label,
    required this.active,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger && active
        ? context.error
        : (active ? context.primary : context.onSurfaceVariant);
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active
                ? (danger
                    ? context.error.withValues(alpha: 0.08)
                    : context.primaryContainer)
                : context.cardBackground,
            border: Border.all(
              color: active
                  ? (danger ? context.error : context.primary)
                  : context.outlineVariant,
              width: active ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FiltersPanel extends StatelessWidget {
  const _FiltersPanel({
    required this.stepFilter,
    required this.onStepChanged,
    required this.genderFilter,
    required this.onGenderChanged,
    required this.stateFilter,
    required this.onStateChanged,
  });

  final List<String> stepFilter;
  final ValueChanged<List<String>> onStepChanged;
  final List<String> genderFilter;
  final ValueChanged<List<String>> onGenderChanged;
  final List<String> stateFilter;
  final ValueChanged<List<String>> onStateChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _FilterDropdown<String>(
          label: 'مرحله',
          values: stepFilter,
          items: MatchmakingConstants.stepLabels,
          onChanged: onStepChanged,
        ),
        _FilterDropdown<String>(
          label: 'جنسیت',
          values: genderFilter,
          items: const {'male': 'پسر', 'female': 'دختر'},
          onChanged: onGenderChanged,
        ),
        _FilterDropdown<String>(
          label: 'وضعیت',
          values: stateFilter,
          items: const {
            'active': 'فعال',
            'inactive': 'غیرفعال',
            'finished': 'تمام شده',
            'archived': 'بایگانی',
          },
          onChanged: onStateChanged,
        ),
      ],
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.values,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final List<T> values;
  final Map<T, String> items;
  final ValueChanged<List<T>> onChanged;

  void _toggle(T key) {
    final next = List<T>.of(values);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final selectedLabels =
        values.map((v) => items[v] ?? v.toString()).toList();
    final isActive = values.isNotEmpty;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isActive ? context.primaryContainer : context.cardBackground,
        border: Border.all(
          color: isActive ? context.primary : context.outlineVariant,
          width: isActive ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: null,
          isDense: true,
          dropdownColor: context.cardBackground,
          items: [
            for (final entry in items.entries)
              DropdownMenuItem<T>(
                value: entry.key,
                child: Row(
                  children: [
                    Icon(
                      values.contains(entry.key)
                          ? IconsaxPlusLinear.tick_square
                          : IconsaxPlusLinear.square,
                      size: 16,
                      color: values.contains(entry.key)
                          ? context.primary
                          : context.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.value,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: context.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (key) {
            if (key != null) _toggle(key);
          },
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.onSurface,
          ),
          icon: Icon(
            IconsaxPlusLinear.arrow_down_1,
            size: 15,
            color: context.onSurfaceVariant,
          ),
          hint: Text(
            isActive
                ? selectedLabels.length == 1
                    ? selectedLabels.first
                    : '$label (${selectedLabels.length})'
                : label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: isActive ? context.primary : context.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 اجزای مشترک
// ============================================================

class _GenderAvatar extends StatelessWidget {
  const _GenderAvatar({required this.row, required this.size});

  final _CaseRow row;
  final double size;

  @override
  Widget build(BuildContext context) {
    // بدون PNG جنسیت (پس‌زمینهٔ سیاه) — فقط حروف رنگی روی سطح تم.
    final (bg, fg) = _avatarColors(context, row.name);
    final initial = row.name.trim().isEmpty
        ? (row.gender ? 'آ' : 'خ')
        : row.name.trim().characters.first;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: context.outlineVariant, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: size * 0.38,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _StrictnessRing extends StatelessWidget {
  const _StrictnessRing({required this.value, this.size = 72});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = _scoreColor(context, value);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CircularPainter(
          progress: (value.clamp(0, 100)) / 100,
          color: color,
          emptyColor: context.outlineVariant,
          strokeWidth: 6.5 * size / 72,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _faNumDouble(value),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16 * size / 72,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                  height: 1,
                ),
              ),
              Text(
                'سخت‌گیری',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 8 * size / 72,
                  fontWeight: FontWeight.w700,
                  color: context.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircularPainter extends CustomPainter {
  _CircularPainter({
    required this.progress,
    required this.color,
    required this.emptyColor,
    this.strokeWidth = 7,
  });
  final double progress;
  final Color color;
  final Color emptyColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4;

    paint.color = emptyColor;
    canvas.drawCircle(center, radius, paint);

    paint.color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.emptyColor != emptyColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: i == index ? 12 : 5,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: i == index ? context.primary : context.outlineVariant,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _EmptyStateBox extends StatelessWidget {
  const _EmptyStateBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 280,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.outlineVariant),
      ),
      child: child,
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          IconsaxPlusLinear.danger,
          size: 48,
          color: context.error.withValues(alpha: 0.45),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
          label: const Text('تلاش مجدد'),
        ),
      ],
    );
  }
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({required this.message, this.onClearFilters});
  final String message;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          IconsaxPlusLinear.search_status,
          size: 48,
          color: context.onSurfaceVariant.withValues(alpha: 0.3),
        ),
        const SizedBox(height: 12),
        Text(
          message,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
        if (onClearFilters != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onClearFilters,
            icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
            label: const Text('پاک کردن فیلترها'),
          ),
        ],
      ],
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    this.onPrevious,
    this.onNext,
  });

  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Consumer<CaseProvider>(
      builder: (context, caseProvider, child) {
        final total = caseProvider.totalCount;
        final count = caseProvider.cases.length;
        final start = total == 0 ? 0 : caseProvider.currentPage * 20 + 1;
        final end = total == 0 ? 0 : (start + count - 1).clamp(1, total);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: context.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.outlineVariant),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'نمایش ${NumberHelper.toPersian(start)} تا ${NumberHelper.toPersian(end)} از ${NumberHelper.toPersian(total)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
              Row(
                children: [
                  _PageBtn(
                    icon: IconsaxPlusLinear.arrow_right_2,
                    onTap: onPrevious,
                  ),
                  const SizedBox(width: 8),
                  _PageBtn(
                    icon: IconsaxPlusLinear.arrow_left_2,
                    onTap: onNext,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PageBtn extends StatelessWidget {
  const _PageBtn({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: context.cardBackground,
          border: Border.all(color: context.outlineVariant),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: context.onSurface),
      ),
    );
  }
}
