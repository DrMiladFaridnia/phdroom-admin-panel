// lib/app/pages/matchmaking/views/smart_search_desktop_view.dart
//
// داشبورد دسکتاپ فارسی RTL — نتایج جستجوی هوشمند
// فقط Main Content (سایدبار و هدر توسط شل پروژه تأمین می‌شود)
// نمایش: «آتلیه پرونده» / Dossier Atelier
// پروندهٔ تحریریه‌ای: نوار سهمیه، باند هویت، بنتو معیار/نمونه، امتیاز تایپوگرافیک

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/matchmaking/services/smart_match_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_details.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_kit.dart'
    show SrPageHeader;
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_section.dart'
    show StrictnessResultArgs;
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_picker_dialog.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

// ============================================================
// 🎨 دسترسی رنگ‌ها از پالت پروژه
// ============================================================

extension _SmartSearchColors on BuildContext {
  Color get scText => palette.onSurface;
  Color get scTextSecondary => palette.onSurfaceVariant;
  Color get scGreen => palette.success;
  Color get scPurple => palette.primary500;
  Color get scPurpleSoft => palette.primaryContainer;
  Color get scOrange => palette.warning;
  Color get scBorder => palette.outlineVariant;
  Color get scCard => palette.cardBackground;
  Color get scPageBg => palette.scaffoldBackground;
}

const String _kFont = 'Vazirmatn';

const List<String> _faDigits = [
  '۰',
  '۱',
  '۲',
  '۳',
  '۴',
  '۵',
  '۶',
  '۷',
  '۸',
  '۹',
];

/// تبدیل ارقام انگلیسی رشته به فارسی (برای اعداد نمایش‌داده‌شده در کارت‌ها)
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

const double _sp8 = 8;
const double _sp10 = 10;
const double _sp12 = 12;
const double _sp16 = 16;
const double _sp24 = 24;

// ============================================================
// 🗂 داده‌های نمونه (Fallback دقیقاً مطابق مشخصات)
// ============================================================

class _DemoCard {
  final int rank;
  final String name;
  final String education;
  final String? gender;
  final int? customerId;
  final int? caseId;
  final String city;
  final String age;
  final double match;
  final double aToB;
  final double bToA;
  final double mutual;
  final double compatibility;
  final List<String> similarities;
  final List<double> progressValues;
  final List<String> progressLabels;
  final String alertTitle;
  final bool alertStrong;
  final String alertText;
  final String reportText;
  final List<Map<String, dynamic>> boyPriorityRows;
  final List<Map<String, dynamic>> girlPriorityRows;
  final List<Map<String, dynamic>> profileRows;

  const _DemoCard({
    required this.rank,
    required this.name,
    required this.education,
    this.gender,
    this.customerId,
    this.caseId,
    required this.city,
    required this.age,
    required this.match,
    this.aToB = 0,
    this.bToA = 0,
    this.mutual = 0,
    this.compatibility = 0,
    required this.similarities,
    required this.progressValues,
    required this.progressLabels,
    required this.alertTitle,
    required this.alertStrong,
    required this.alertText,
    this.reportText = '',
    this.boyPriorityRows = const [],
    this.girlPriorityRows = const [],
    this.profileRows = const [],
  });
}

const List<String> _similarityNames = [
  'ارزش‌های خانوادگی',
  'شخصیت',
  'سبک زندگی',
  'تحصیلات و شغل',
  'اعتقادات و اهداف',
];

const List<_DemoCard> _demoCards = [
  _DemoCard(
    rank: 1,
    name: 'سارا رضایی',
    education: 'پزشک عمومی',
    gender: 'female',
    city: 'تهران',
    age: '۲۶ ساله',
    match: 92,
    similarities: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    progressValues: [0.95, 0.90, 0.88, 0.92, 0.94],
    progressLabels: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    alertTitle: 'نقاط قوت تطابق',
    alertStrong: true,
    alertText:
        'تطابق بالا در ارزش‌های خانوادگی و اعتقادات — گزینه‌ای بسیار مناسب.',
  ),
  _DemoCard(
    rank: 2,
    name: 'نگار صادقی',
    education: 'معمار',
    gender: 'female',
    city: 'تهران',
    age: '۲۷ ساله',
    match: 88,
    similarities: ['ارزش‌های خانوادگی', 'شخصیت', 'سبک زندگی'],
    progressValues: [0.90, 0.86, 0.84, 0.88, 0.90],
    progressLabels: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    alertTitle: 'نقاط قوت تطابق',
    alertStrong: true,
    alertText: 'سازگاری خوب در شخصیت و سبک زندگی.',
  ),
  _DemoCard(
    rank: 3,
    name: 'فاطمه مرادی',
    education: 'دندانپزشک',
    gender: 'female',
    city: 'کرج',
    age: '۲۵ ساله',
    match: 84,
    similarities: ['شخصیت', 'سبک زندگی', 'تحصیلات و شغل'],
    progressValues: [0.86, 0.84, 0.80, 0.86, 0.84],
    progressLabels: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    alertTitle: 'نقاط قابل توجه',
    alertStrong: false,
    alertText: 'اختلاف جزئی در سبک زندگی — نیاز به گفتگو دارد.',
  ),
  _DemoCard(
    rank: 4,
    name: 'پریسا نادری',
    education: 'مشاور املاک',
    gender: 'female',
    city: 'تهران',
    age: '۲۹ ساله',
    match: 79,
    similarities: ['ارزش‌های خانوادگی', 'شخصیت'],
    progressValues: [0.82, 0.78, 0.76, 0.80, 0.78],
    progressLabels: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    alertTitle: 'نقاط قابل توجه',
    alertStrong: false,
    alertText: 'فاصله سنی بیشتر از بازه مدنظر.',
  ),
  _DemoCard(
    rank: 5,
    name: 'الهام حسینی',
    education: 'آموزگار',
    gender: 'female',
    city: 'اصفهان',
    age: '۲۸ ساله',
    match: 74,
    similarities: ['ارزش‌های خانوادگی', 'اعتقادات و اهداف'],
    progressValues: [0.78, 0.72, 0.70, 0.74, 0.76],
    progressLabels: [
      'ارزش‌های خانوادگی',
      'شخصیت',
      'سبک زندگی',
      'تحصیلات و شغل',
      'اعتقادات و اهداف',
    ],
    alertTitle: 'نقاط قابل توجه',
    alertStrong: false,
    alertText: 'اختلاف در محل سکونت و برخی معیارها.',
  ),
];

// ============================================================
// 📄 بدنه اصلی صفحه (فقط Main Content)
// ============================================================
class SmartSearchDesktopView extends StatefulWidget {
  const SmartSearchDesktopView({super.key, this.customerId, this.caseId});

  final int? customerId;
  final int? caseId;

  @override
  State<SmartSearchDesktopView> createState() => _SmartSearchDesktopViewState();
}

class _SmartSearchDesktopViewState extends State<SmartSearchDesktopView> {
  final SmartMatchService _service = SmartMatchService();

  /// متقاضی لاگین‌شده (توکن مشتری) جستجوی خودش را می‌بیند
  /// (در تست‌هایی که AuthProvider ثبت نشده، رفتار کارکنانی حفظ می‌شود).
  bool get _ownCustomer {
    try {
      return ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
    } catch (_) {
      return false;
    }
  }

  bool _loading = false;
  String? _error;
  SmartSearchResponse? _response;
  /// ریل بینش جستجو — بدون دکمه بستن؛ بستن صفحه از SrPageHeader
  bool _insightRailOpen = true;

  void _closePage() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final caseId = widget.caseId ?? _response?.target?.caseId;
    if (caseId != null) {
      context.go('/matchmaking/cases/$caseId');
      return;
    }
    context.go('/matchmaking/cases');
  }

  Future<void> _openIntroReport() async {
    final caseId = widget.caseId ?? _response?.target?.caseId;
    if (caseId == null) {
      ToastService().showErrorGlobal('شناسه پرونده یافت نشد');
      return;
    }
    context.push('/matchmaking/cases/$caseId/intro-report');
  }

  Future<void> _openPairAnalysis() async {
    final t = _response?.target;
    final cid = widget.customerId ?? t?.id;
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }
    final gender = t?.gender ?? '';
    final opposite = gender == 'male' ? 'female' : 'male';
    final selected =
        await showPairAnalysisPickerDialog(context, gender: opposite);
    if (selected == null || !mounted) return;
    context.go(
      '/customer-dashboard/pair-analysis',
      extra: PairAnalysisArgs(
        customerAId: cid,
        customerBId: selected.id,
      ),
    );
  }

  Future<void> _openRedlineDiagnosis() async {
    final t = _response?.target;
    final cid = widget.customerId ?? t?.id;
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }
    await context.push(
      '/customer-dashboard/strictness-result',
      extra: StrictnessResultArgs(
        customerId: cid,
        customerName: t?.fullName ?? '',
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // همیشه جستجو اجرا می‌شود؛ متقاضی (توکن مشتری) فقط بهترین تطابق را
    // می‌بیند و هرگز داده دمو/چند گزینه‌ای به او نمایش داده نمی‌شود.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    if (widget.customerId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ownCustomer) {
          context.read<SubscriptionProvider>().load();
        }
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // متقاضی لاگین‌شده (توکن مشتری): جستجوی خودش با پایان‌نقطهٔ my؛
    // بهترین تطابق (یک نفر) برای او نمایش داده می‌شود.
    final Map<String, dynamic> result;
    if (_ownCustomer) {
      result = await _service.mySmartSearch(topN: 1);
    } else if (widget.customerId != null) {
      final center = Provider.of<CenterProvider>(context, listen: false);
      result = await _service.adminSmartSearch(
        customerId: widget.customerId!,
        topN: 5,
        centerId: center.centerId,
        regionId: center.regionId,
      );
    } else {
      // ادمین بدون متقاضی انتخابی: همان انتخابگر/دموی قبلی، بدون جستجو.
      setState(() => _loading = false);
      return;
    }

    if (!mounted) return;

    final code = (result['code'] ?? '').toString();
    if (result['success'] != true && CommerceErrorHandler.isGateCode(code)) {
      // گیت اشتراک (§57) — همین دیالوگ، بدون CTA خرید (اشتراکِ مرکز/منطقه).
      setState(() => _loading = false);
      await showSubscriptionGateDialog(
        context,
        errorCode: code,
        messageOverride: result['error']?.toString(),
        nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
          (result['details'] as Map?)?.cast<String, dynamic>(),
        ),
        featureKey: 'matchmaking.smart_search',
        featureTitle: 'جستجوی هوشمند',
        allowPurchaseCta: false,
      );
      return;
    }

    setState(() {
      _loading = false;
      if (result['success'] == true) {
        _response = result['data'] as SmartSearchResponse?;
      } else {
        _error = result['error'] as String? ?? 'خطا در جستجوی هوشمند';
      }
    });
  }

  List<String> _buildRealCriteria(SmartSearchTarget? t, {bool own = false}) {
    if (t == null) return const [];
    final items = <String>[];
    final ed = t.education.label;
    final inc = t.income.label;
    final job = t.job.label;
    final marital = t.maritalStatus.label;
    if (ed.isNotEmpty && ed != '—') items.add('تحصیلات: $ed');
    if (inc.isNotEmpty && inc != '—') items.add('درآمد: $inc');
    if (job.isNotEmpty && job != '—') items.add('شغل: $job');
    if (marital.isNotEmpty && marital != '—') {
      items.add('وضعیت تأهل: $marital');
    }
    if (t.city != null && t.city!.isNotEmpty) items.add('شهر: ${t.city}');
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final t = _response?.target;
    final matches = _response?.matches ?? const <SmartMatch>[];
    final introduced = _response?.introduced ?? const <IntroducedCandidate>[];

    // متقاضی (توکن مشتری): فقط داده واقعی خودش — بدون دمو و حداکثر یک گزینه.
    final own = _ownCustomer;
    final hasReal = matches.isNotEmpty && (own || widget.customerId != null);

    final profileName = (t?.fullName.isNotEmpty ?? false)
        ? t!.fullName
        : own
        ? '—'
        : 'آرمان محمدی';
    final profileAge = t?.age != null
        ? '${_fa('${t!.age}')} ساله'
        : (own ? 'سن نامشخص' : '۲۸ ساله');
    final profileEducation = (t?.education.label.isNotEmpty ?? false)
        ? t!.education.label
        : (own ? '—' : 'مهندس نرم‌افزار');
    final profileCity = (t?.city?.isNotEmpty ?? false)
        ? t!.city!
        : (own ? '—' : 'تهران');
    final profileCode = (t?.code?.isNotEmpty ?? false)
        ? t!.code!
        : (own ? '—' : '۱۴۰۵-۰۵۱۹۳');

    final criteriaTags = _buildRealCriteria(t, own: own);
    final strictnessSections = t?.strictnessSections ?? const <String, double>{};
    final showInsight = !_loading &&
        _error == null &&
        (criteriaTags.isNotEmpty || strictnessSections.isNotEmpty);
    final p = context.palette;

    final mainContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (own) _quotaStrip(context),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 120),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorBox(message: _error!)
        else ...[
          _ProfileCard(
            name: profileName,
            age: profileAge,
            education: profileEducation,
            city: profileCity,
            code: profileCode,
            gender: t?.gender ?? (own ? '' : 'male'),
            maritalLabel: (t?.maritalStatus.label.isNotEmpty ?? false)
                ? t!.maritalStatus.label
                : null,
            jobLabel: (t?.job.label.isNotEmpty ?? false)
                ? t!.job.label
                : null,
            caseActions: [
              if (!own)
                (
                  label: 'تحلیل دو نفره',
                  icon: Icons.compare_arrows_rounded,
                  color: p.pairActionColor,
                  textColor: p.onPairActionColor,
                  onTap: _openPairAnalysis,
                ),
              (
                label: 'تشخیص سخت‌گیری',
                icon: Icons.tune_rounded,
                color: p.redlineColor,
                textColor: p.onRedlineColor,
                onTap: _openRedlineDiagnosis,
              ),
              (
                label: 'گزارش معرفی‌ها',
                icon: IconsaxPlusLinear.send_2,
                color: p.primary500,
                textColor: Colors.white,
                onTap: _openIntroReport,
              ),
            ],
          ),
          const SizedBox(height: 28),
          _ResultsHeader(count: hasReal ? matches.length : 0),
          const SizedBox(height: 20),
          _SectionTitle(
            title: 'کاربرهای قابل‌معرفی',
            count: hasReal ? matches.length : 0,
          ),
          const SizedBox(height: 14),
          if (own && !hasReal)
            _EmptyOwnResult(
              message:
                  'در حال حاضر گزینهٔ مناسبی برای شما یافت نشد؛ '
                  'با تکمیل شدن متقاضیان جدید، نتایج جستجو به‌روزرسانی می‌شود.',
            )
          else
            _ResultsGrid(
              cards: hasReal ? _buildRealCards(matches) : const [],
              onViewDetails: _openDetails,
              sourceCaseId: widget.caseId ?? t?.caseId,
              canIntroduce: !own,
            ),
          if (introduced.isNotEmpty) ...[
            const SizedBox(height: 44),
            _SectionTitle(
              title: 'کاربرهای معرفی‌شده',
              count: introduced.length,
              introduced: true,
            ),
            const SizedBox(height: _sp16),
            _IntroducedGrid(items: introduced),
          ],
          const SizedBox(height: _sp24),
        ],
      ],
    );

    return Scaffold(
      backgroundColor: context.scPageBg,
      body: CaseDetailPageBackdrop(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            padding: CaseDetailTokens.pagePadDesktop,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1536),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // هدر بستن — همان الگوی تشخیص سخت‌گیری (SrPageHeader)
                    SrPageHeader(
                      title: 'پیشنهاد گزینه',
                      subtitle: profileName == '—' ? '' : profileName,
                      onClose: _closePage,
                    ),
                    const SizedBox(height: 14),
                    CaseDetailSplitBody(
                      showInsight: showInsight,
                      insightClosable: false,
                      insightOpen: _insightRailOpen,
                      onOpenInsight: () =>
                          setState(() => _insightRailOpen = true),
                      onCloseInsight: () =>
                          setState(() => _insightRailOpen = false),
                      insightTitle: 'بینش جستجوی هوشمند',
                      insightSubtitle: 'معیارها و نمونهٔ سخت‌گیری موضوع',
                      openButtonLabel: 'نمایش بینش جستجو',
                      insightIcon: IconsaxPlusLinear.chart_2,
                      insight: _SearchInsightBody(
                        criteriaTags: criteriaTags,
                        strictnessSections: strictnessSections,
                      ),
                      main: mainContent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// نوار سهمیهٔ متقاضی — «X جستجوی هوشمند باقی مانده» (مطابق موبایل، §60).
  Widget _quotaStrip(BuildContext context) {
    final remaining = context
        .watch<SubscriptionProvider>()
        .smartSearchRemaining;
    if (remaining == null) return const SizedBox.shrink(); // نامحدود/بدون داده
    final exhausted = remaining <= 0;
    final tone = exhausted ? context.palette.error : context.scPurple;
    final caption = remaining > 0
        ? '${_fa('$remaining')} جستجوی هوشمند باقی مانده'
        : 'سهمیه جستجوی هوشمند شما تمام شده است';
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: _QuotaTicket(
        remainingLabel: _fa('$remaining'),
        caption: caption,
        tone: tone,
      ),
    );
  }

  List<_DemoCard> _buildRealCards(List<SmartMatch> matches) {
    return matches.asMap().entries.map((e) {
      final m = e.value;
      final c = m.candidate;
      final scores = m.scores;
      final matched = m.matchedPriorities;

      final progressLabels = <String>[...matched.take(5).map((p) => p.label)];
      final progressValues = <double>[
        ...matched.take(5).map((p) => (p.score.clamp(0, 1)).toDouble()),
      ];
      while (progressValues.length < 5) {
        progressLabels.add(_similarityNames[progressValues.length]);
        progressValues.add(0.8);
      }

      final strong = m.redlines.passed;
      final alertTitle = strong ? 'نقاط قوت تطابق' : 'نقاط قابل توجه';
      final alertText = strong
          ? (m.recommendation.isNotEmpty
                ? m.recommendation
                : 'تطابق خوب در معیارهای اصلی — گزینه‌ای مناسب.')
          : (m.redlines.reasons.isNotEmpty
                ? m.redlines.reasons.first
                : 'برخی معیارها نیاز به بررسی دارند.');

      return _DemoCard(
        rank: e.key + 1,
        name: c.fullName.isEmpty ? 'گزینه' : c.fullName,
        education: c.education.label.isEmpty ? 'نامشخص' : c.education.label,
        gender: c.gender,
        customerId: c.id,
        caseId: c.caseId,
        city: c.city?.isNotEmpty == true ? c.city! : '—',
        age: c.age != null ? _fa('${c.age} ساله') : '—',
        match: scores.combined,
        aToB: scores.aToB,
        bToA: scores.bToA,
        mutual: scores.mutual,
        compatibility: scores.similarity,
        similarities: matched.take(5).map((p) => p.label).toList(),
        progressValues: progressValues,
        progressLabels: progressLabels,
        alertTitle: alertTitle,
        alertStrong: strong,
        alertText: alertText,
        reportText: m.reportText,
        boyPriorityRows: m.boyPriorityRows,
        girlPriorityRows: m.girlPriorityRows,
        profileRows: m.profileRows,
      );
    }).toList();
  }

  /// وقتی روی «مشاهده جزئیات» کارت می‌زنیم، داشبورد تحلیل با داده‌ی همان
  /// تطابق باز می‌شود (تب آخر — ثبت جلسه — دست نمی‌خورد).
  void _openDetails(int index) {
    final matches = _response?.matches ?? const <SmartMatch>[];
    final cards = matches.isNotEmpty ? _buildRealCards(matches) : _demoCards;
    if (index < 0 || index >= cards.length) return;
    final card = cards[index];

    final t = _response?.target;
    // پسر/دختر همیشه بر اساس جنسیت واقعی تعیین می‌شود (نه ترتیب target/card)
    final String targetGender = t?.gender ?? 'male';
    final bool targetIsMale = targetGender == 'male';

    // داده‌های target و card
    final tName = (t?.fullName.isNotEmpty ?? false)
        ? t!.fullName
        : 'فرد متقاضی';
    final tAge = t?.age != null ? '${t!.age} ساله' : '—';
    final tEdu = (t?.education.label.isNotEmpty ?? false)
        ? t!.education.label
        : 'نامشخص';
    final tCity = (t?.city?.isNotEmpty ?? false) ? t!.city! : '—';

    // کارت همیشه جنس مخالف target است؛ با این حال جنسیت خودش را ملاک می‌گیریم
    final SmartMatchPerson man;
    final SmartMatchPerson woman;
    if (targetIsMale) {
      man = SmartMatchPerson(
        name: tName,
        meta: '$tAge | $tCity',
        job: tEdu,
        education: tEdu,
      );
      woman = SmartMatchPerson(
        name: card.name,
        meta: '${card.age} | ${card.city}',
        job: card.education,
        education: card.education,
      );
    } else {
      man = SmartMatchPerson(
        name: card.name,
        meta: '${card.age} | ${card.city}',
        job: card.education,
        education: card.education,
      );
      woman = SmartMatchPerson(
        name: tName,
        meta: '$tAge | $tCity',
        job: tEdu,
        education: tEdu,
      );
    }

    // ردیف‌های اولویت بک‌اند با کلیدهای boy_value/girl_value نسبت به A(متقاضی) ساخته شده‌اند.
    // اگر متقاضی (target) دختر باشد باید کلیدها و لیست‌ها جابه‌جا شوند.
    List<Map<String, dynamic>> swapRoles(List<Map<String, dynamic>> rows) {
      return rows.map((r) {
        return {
          ...r,
          'boy_value': r['girl_value'],
          'girl_value': r['boy_value'],
        };
      }).toList();
    }

    final boyPriorityRows = targetIsMale
        ? card.boyPriorityRows
        : swapRoles(card.girlPriorityRows);
    final girlPriorityRows = targetIsMale
        ? card.girlPriorityRows
        : swapRoles(card.boyPriorityRows);

    final profileRows = targetIsMale
        ? card.profileRows
        : card.profileRows
              .map(
                (r) => {
                  ...r,
                  'man_value': r['woman_value'],
                  'woman_value': r['man_value'],
                },
              )
              .toList();

    final String manName = man.name;
    final String womanName = woman.name;

    final details = SmartMatchDetails(
      // در حالت خود متقاضی customerId پاس داده نمی‌شود؛ شناسه از خود پاسخ است.
      customerAId: widget.customerId ?? t?.id,
      customerBId: card.customerId,
      sourceCaseId: widget.caseId ?? t?.caseId,
      man: man,
      woman: woman,
      matchFraction: (card.match / 100).clamp(0.0, 1.0),
      matchPercent: '${card.match.round()}٪',
      matchLabel: card.match >= 75
          ? 'تناسب خوب'
          : card.match >= 60
          ? 'تناسب متوسط'
          : 'نیاز به بررسی',
      rows: card.progressLabels.asMap().entries.map((e) {
        final v = card.progressValues[e.key];
        return SmartMatchRowData(
          num: '${e.key + 1}',
          title: e.value,
          importanceLabel: v >= 0.8 ? 'بسیار مهم' : 'مهم',
          boyPriority: e.value,
          girlAnswer: '${(v * 100).round()}٪',
          percent: v,
          matchLabel: v >= 0.8 ? 'تطابق' : 'نسبی',
          note: e.value,
          girlCheck: v >= 0.6,
        );
      }).toList(),
      profiles: [
        SmartMatchProfileRow(
          label: 'سن',
          manValue: man.meta.split('|').first.trim(),
          womanValue: woman.meta.split('|').first.trim(),
        ),
        SmartMatchProfileRow(
          label: 'شهر',
          manValue: man.meta.split('|').last.trim(),
          womanValue: woman.meta.split('|').last.trim(),
        ),
        SmartMatchProfileRow(
          label: 'تحصیلات',
          manValue: man.job,
          womanValue: woman.job,
        ),
        SmartMatchProfileRow(
          label: 'تطابق کلی',
          manValue: '—',
          womanValue: '${card.match.round()}٪',
        ),
      ],
      factors: [
        SmartMatchFactor(
          name: 'تطابق $womanName با اولویت‌های $manName',
          description:
              'درصدی که مشخصات $womanName با معیارهای $manName همخوانی دارد',
          fraction: (card.aToB / 100).clamp(0.0, 1.0),
          percent: '${card.aToB.round()}٪',
          status: card.aToB >= 75 ? 'تطابق خوب' : 'تطابق متوسط',
        ),
        SmartMatchFactor(
          name: 'تطابق $manName با اولویت‌های $womanName',
          description:
              'درصدی که مشخصات $manName با معیارهای $womanName همخوانی دارد',
          fraction: (card.bToA / 100).clamp(0.0, 1.0),
          percent: '${card.bToA.round()}٪',
          status: card.bToA >= 75 ? 'تطابق خوب' : 'تطابق متوسط',
        ),
        SmartMatchFactor(
          name: 'سازگاری متقابل اولویت‌ها',
          description: 'میانگین هندسی تطابق دوطرفه',
          fraction: (card.mutual / 100).clamp(0.0, 1.0),
          percent: '${card.mutual.round()}٪',
          status: card.mutual >= 75 ? 'سازگاری خوب' : 'سازگاری متوسط',
        ),
        SmartMatchFactor(
          name: 'سازگاری سبک زندگی و ارزش‌ها',
          description: 'هماهنگی در نگرش‌ها، ارزش‌ها و سبک زندگی',
          fraction: (card.compatibility / 100).clamp(0.0, 1.0),
          percent: '${card.compatibility.round()}٪',
          status: card.compatibility >= 75 ? 'سازگاری خوب' : 'سازگاری متوسط',
        ),
      ],
      aiSummary: card.alertText,
      aiConclusion: card.alertStrong
          ? 'این تطابق از نظر معیارهای اصلی قوی است و برای ادامه فرایند مناسب است.'
          : 'این تطابق نیاز به بررسی بیشتر دارد؛ موارد ذکر شده را در نظر بگیرید.',
      aiStrengths: card.similarities,
      aiWarnings: card.alertStrong ? const [] : [card.alertText],
      aiTips: [
        'پیشنهاد می‌شود قبل از تصمیم نهایی، جلسه مشاوره و گفتگوی مستقیم برگزار شود.',
        'اختلاف‌های جزئی در معیارهای ذکرشده را با گفتگو بررسی کنید.',
      ],
      reportText: card.reportText,
      boyPriorityRows: boyPriorityRows,
      girlPriorityRows: girlPriorityRows,
      profileRows: profileRows,
    );

    context.go('/customer-dashboard/smart-match', extra: details);
  }
}

// ============================================================
// «آتلیه پرونده» / Dossier Atelier — نمایش دسکتاپ
// منطق، مدل و اقدام‌ها دست‌نخورده؛ فقط قاب دیداری عوض شده است.
// ============================================================

TextStyle _tx(
  BuildContext context,
  double size,
  FontWeight weight,
  Color color, {
  double height = 1.4,
}) {
  return TextStyle(
    fontFamily: _kFont,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

Color _scoreTone(BuildContext context, double value) {
  if (value >= 75) return context.scGreen;
  if (value >= 55) return context.scOrange;
  return context.palette.error;
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const widths = <double>[
      1.2,
      2.4,
      1.2,
      3.2,
      1.2,
      1.6,
      2.6,
      1.2,
      3,
      1.2,
      2.2,
      1.4,
    ];
    var x = 0.0;
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i];
      if (x + w > size.width) break;
      final h = i.isEven ? size.height : size.height * 0.62;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - h, w, h),
          const Radius.circular(0.6),
        ),
        paint,
      );
      x += w + 2.1;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _QuotaTicket extends StatelessWidget {
  const _QuotaTicket({
    required this.remainingLabel,
    required this.caption,
    required this.tone,
  });

  final String remainingLabel;
  final String caption;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.scBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sp16, vertical: _sp12),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              height: 32,
              child: CustomPaint(painter: _BarcodePainter(color: tone)),
            ),
            const SizedBox(width: _sp12),
            Text(
              remainingLabel,
              style: _tx(context, 26, FontWeight.w900, tone, height: 1.2),
            ),
            const SizedBox(width: _sp12),
            Container(width: 1, height: 28, color: context.scBorder),
            const SizedBox(width: _sp12),
            Expanded(
              child: Text(
                caption,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: _tx(
                  context,
                  14,
                  FontWeight.w700,
                  context.scText,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.age,
    required this.education,
    required this.city,
    required this.code,
    required this.gender,
    this.maritalLabel,
    this.jobLabel,
    this.caseActions = const [],
  });

  final String name;
  final String age;
  final String education;
  final String city;
  final String code;
  final String gender;
  final String? maritalLabel;
  final String? jobLabel;
  final List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> caseActions;

  String get _genderLabel {
    if (gender == 'female') return 'خانم';
    if (gender == 'male') return 'آقا';
    return 'جنسیت نامشخص';
  }

  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == '—') return '؟';
    return trimmed.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final asset = gender == 'female'
        ? 'assets/images/gender_image/girls.png'
        : gender == 'male'
            ? 'assets/images/gender_image/boys.png'
            : null;

    final avatar = CaseDetailHeroAvatar(
      initial: _initial,
      size: 150,
      image: asset == null
          ? null
          : SmartImage.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => ColoredBox(
                color: Color.lerp(p.primaryContainer, p.cardBackground, 0.35)!,
                child: Center(
                  child: Text(
                    _initial,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 54,
                      fontWeight: FontWeight.w800,
                      color: p.primary500,
                    ),
                  ),
                ),
              ),
            ),
    );

    final chips = Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.calendar_1,
          label: age,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.heart,
          label: 'وضعیت تأهل: ${maritalLabel == null || maritalLabel!.isEmpty ? 'نامشخص' : maritalLabel!}',
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.profile,
          label: _genderLabel,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.location,
          label: city.isEmpty || city == '—' ? 'شهر نامشخص' : city,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.teacher,
          label: education.isEmpty || education == '—' ? 'تحصیلات نامشخص' : education,
          color: p.primary500,
        ),
        if (jobLabel != null && jobLabel!.isNotEmpty && jobLabel != '—')
          CaseDetailInfoChip(
            icon: IconsaxPlusLinear.briefcase,
            label: jobLabel!,
            color: p.primary500,
          ),
      ],
    );

    final details = Column(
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
                      name,
                      style: TextStyle(
                        fontFamily: _kFont,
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
            const SizedBox(width: 12),
            CaseDetailStatusBadge(
              wide: false,
              color: p.info,
              label: 'موضوع جستجو',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          code.isNotEmpty && code != '—'
              ? 'کد پرونده: ${_fa(code)}'
              : 'کد پرونده: ---',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        chips,
        if (caseActions.isNotEmpty) ...[
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final a in caseActions)
                CaseDetailActionButton(
                  width: 166,
                  label: a.label,
                  icon: a.icon,
                  color: a.color,
                  textColor: a.textColor ?? Colors.white,
                  onTap: a.onTap,
                ),
            ],
          ),
        ],
      ],
    );

    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(28, 28, 32, 28),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 640;
          if (!horizontal) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: avatar),
                const SizedBox(height: 24),
                details,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: 176, child: Center(child: avatar)),
              const SizedBox(width: 32),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

/// بینش مخصوص صفحه پیشنهاد گزینه
class _SearchInsightBody extends StatelessWidget {
  const _SearchInsightBody({
    required this.criteriaTags,
    required this.strictnessSections,
  });

  final List<String> criteriaTags;
  final Map<String, double> strictnessSections;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (criteriaTags.isNotEmpty)
          CaseDetailInsightBox(
            accent: p.primary500,
            title: 'معیارهای مهم در انتخاب همسر',
            icon: IconsaxPlusLinear.task_square,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < criteriaTags.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.primary500.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _fa('${i + 1}'),
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.primary500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            criteriaTags[i],
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.45,
                              color: p.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        if (criteriaTags.isNotEmpty && strictnessSections.isNotEmpty)
          const SizedBox(height: 12),
        if (strictnessSections.isNotEmpty)
          CaseDetailInsightBox(
            accent: p.appsColor,
            title: 'نمونهٔ معیارها',
            icon: IconsaxPlusLinear.chart_2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in strictnessSections.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _strictnessLabel(e.key),
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          _fa('${e.value.round()}'),
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: p.appsColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (e.value / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: p.appsColor.withValues(alpha: 0.12),
                      color: p.appsColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        if (criteriaTags.isEmpty && strictnessSections.isEmpty)
          CaseDetailInsightBox(
            accent: p.info,
            title: 'راهنمای جستجو',
            icon: IconsaxPlusLinear.info_circle,
            child: Text(
              'پس از بارگذاری موضوع جستجو، معیارها و نمونهٔ سخت‌گیری اینجا نمایش داده می‌شود.',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                height: 1.7,
                color: p.onSurface,
              ),
            ),
          ),
      ],
    );
  }

  String _strictnessLabel(String key) {
    switch (key) {
      case 'faith':
        return 'دین';
      case 'job':
        return 'شغل';
      case 'education':
        return 'تحصیلات';
      case 'income':
        return 'درآمد';
      case 'appearance':
        return 'ظاهر';
      case 'family':
        return 'خانواده';
      default:
        return key;
    }
  }
}

class _QuietBadge extends StatelessWidget {
  const _QuietBadge({required this.count, this.muted = false});

  final int count;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tone = muted ? context.scTextSecondary : context.scText;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: muted ? context.scPageBg : context.scCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.scBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          _fa('$count'),
          style: _tx(context, 15, FontWeight.w800, tone, height: 1.2),
        ),
      ),
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 3,
              decoration: BoxDecoration(
                color: context.scPurple,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: _sp8),
            Text(
              'آتلیه پرونده',
              style: _tx(
                context,
                13,
                FontWeight.w800,
                context.scPurple,
                height: 1.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: _sp10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نتایج جستجوی هوشمند',
                    style: _tx(
                      context,
                      26,
                      FontWeight.w900,
                      context.scText,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'بر اساس تطابق معیارها و الگوریتم هوشمند همسان‌گزینی',
                    style: _tx(
                      context,
                      14,
                      FontWeight.w500,
                      context.scTextSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _sp12),
            _QuietBadge(count: count),
          ],
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.count,
    this.introduced = false,
  });

  final String title;
  final int count;
  final bool introduced;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _tx(
              context,
              18,
              FontWeight.w800,
              introduced ? context.scTextSecondary : context.scText,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(width: _sp12),
        _QuietBadge(count: count, muted: introduced),
      ],
    );
  }
}

class _EmptyOwnResult extends StatelessWidget {
  const _EmptyOwnResult({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.scBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: context.scPurple, width: 1.4),
              ),
              child: Icon(
                Icons.remove_rounded,
                color: context.scPurple,
                size: 18,
              ),
            ),
            const SizedBox(width: _sp12),
            Expanded(
              child: Text(
                message,
                style: _tx(
                  context,
                  14,
                  FontWeight.w700,
                  context.scText,
                  height: 1.7,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultsGrid extends StatelessWidget {
  const _ResultsGrid({
    required this.cards,
    this.onViewDetails,
    this.sourceCaseId,
    this.canIntroduce = true,
  });

  final List<_DemoCard> cards;
  final void Function(int index)? onViewDetails;
  final int? sourceCaseId;
  final bool canIntroduce;

  int _columnsFor(double width) {
    if (width >= 1100) return 3;
    if (width >= 720) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0 || cards.isEmpty) {
          return const SizedBox.shrink();
        }
        final cols = _columnsFor(maxW);
        const gap = 16.0;
        final raw = (maxW - gap * (cols - 1)) / cols;
        final itemWidth = raw.isFinite && raw > 0 ? raw : maxW;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < cards.length; i++)
              SizedBox(
                width: itemWidth,
                child: _ResultCard(
                  card: cards[i],
                  onViewDetails: () => onViewDetails?.call(i),
                  sourceCaseId: sourceCaseId,
                  canIntroduce: canIntroduce,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.card,
    this.onViewDetails,
    this.sourceCaseId,
    this.canIntroduce = true,
  });

  final _DemoCard card;
  final VoidCallback? onViewDetails;
  final int? sourceCaseId;
  final bool canIntroduce;

  Future<void> _onIntroduce(BuildContext context) async {
    // پروندهٔ مبدأ و مقصد باید قبل از تایید نهایی در دسترس باشند
    if (sourceCaseId == null) {
      ToastService().showErrorGlobal(
        'پروندهٔ متقاضی مبدأ در دسترس نیست؛ '
        'از صفحهٔ پروندهٔ فعال برای این متقاضی معرفی انجام شود.',
      );
      return;
    }
    if (card.caseId == null) {
      ToastService().showErrorGlobal(
        'برای «${card.name}» پروندهٔ فعالی ثبت نشده است؛ '
        'امکان ایجاد معرفی وجود ندارد.',
      );
      return;
    }
    // زیر ۷۵٪: واسط با تأیید نرم می‌تواند ادامه دهد؛ مشتری دکمه را نمی‌بیند
    final bool lowMatch = card.match < 75;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: lowMatch ? 'درصد تطابق پایین' : 'معرفی به فرد',
      message: lowMatch
          ? 'میزان تطابق «${card.name}» (${card.match.round()}٪) کمتر از ۷۵٪ است. '
                'آیا از معرفی مطمئن هستید؟'
          : 'آیا از معرفی «${card.name}» به این متقاضی اطمینان دارید؟',
      confirmText: 'تایید',
      cancelText: 'انصراف',
    );
    if (!confirmed || !context.mounted) return;
    final svc = AcquaintanceService();
    final result = await svc.staffCreateRequest(
      caseId: sourceCaseId!,
      targetCaseId: card.caseId!,
    );
    if (!context.mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        'درخواست معرفی برای «${card.name}» ارسال شد',
      );
    } else {
      final code = (result['code'] ?? '').toString();
      if (CommerceErrorHandler.isGateCode(code)) {
        await showSubscriptionGateDialog(
          context,
          errorCode: code,
          messageOverride: result['error']?.toString(),
          nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
            (result['details'] as Map?)?.cast<String, dynamic>(),
          ),
          featureKey: 'matchmaking.match_request',
          featureTitle: 'ارسال معرفی',
          allowPurchaseCta: false,
        );
        return;
      }
      ToastService().showErrorGlobal(
        CommerceErrorHandler.formErrorText(
          result['error'],
          result['errors'],
          fallback: 'خطا در ایجاد درخواست معرفی',
        ),
      );
    }
  }

  Future<void> _onBlock(BuildContext context) async {
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'عدم معرفی',
      message: 'آیا از عدم معرفی مجدد این فرد به متقاضی اطمینان دارید؟',
      highlight: card.name,
      consequence:
          'این فرد دیگر در جستجوی هوشمند این متقاضی نمایش داده نمی‌شود و امکان معرفی مجدد از این مسیر وجود نخواهد داشت.',
      confirmText: 'بله، عدم معرفی',
      cancelText: 'انصراف',
      confirmColor: AcnooAppColors.kError,
      icon: Icons.person_off_rounded,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    // پروندهٔ مبدأ لازم است؛ مقصد می‌تواند با شناسهٔ پرونده یا متقاضی ثبت شود
    // (گزینهٔ بدون پروندهٔ فعال هم قابل مسدودسازی است).
    if (sourceCaseId == null ||
        (card.caseId == null && card.customerId == null)) {
      if (context.mounted) {
        ToastService().showErrorGlobal(
          'شناسهٔ متقاضی برای ثبت مسدودسازی در دسترس نیست',
        );
      }
      return;
    }

    final svc = AcquaintanceService();

    // اگر درخواست فعالی به این گزینه وجود داشته باشد، آن را لغو کن
    if (card.caseId != null) {
      final status = await svc.caseAcquaintanceStatus(caseId: sourceCaseId!);
      if (status['success'] == true && status['data'] is Map<String, dynamic>) {
        final data = status['data'] as Map<String, dynamic>;
        final active = data['active_request'];
        if (active is Map<String, dynamic>) {
          final targetCaseId = active['target_case_id'];
          final requestId = active['id'];
          if (targetCaseId == card.caseId && requestId is num) {
            await svc.staffCancel(requestId: requestId.toInt());
          }
        }
      }
    }

    // ثبت رکورد مسدودسازی (جستجوی هوشمند دیگر این فرد را نشان نمی‌دهد)
    final blockResult = await svc.caseCreateBlock(
      caseId: sourceCaseId!,
      targetCaseId: card.caseId,
      targetCustomerId: card.caseId == null ? card.customerId : null,
      note: 'عدم معرفی مجدد از جستجوی هوشمند',
    );
    if (!context.mounted) return;
    if (blockResult['success'] == true) {
      ToastService().showSuccessGlobal(
        '«${card.name}» مسدود شد و دیگر به این متقاضی معرفی نخواهد شد',
      );
    } else {
      ToastService().showErrorGlobal(
        blockResult['error'] as String? ?? 'خطا در ثبت مسدودسازی',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = _scoreTone(context, card.match);
    final meta = '${card.education}   ·   ${card.city}   ·   ${card.age}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.scCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.scBorder.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: context.scText.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: _ScoreHero(percent: card.match, tone: tone),
                      ),
                    ),
                    const SizedBox(width: _sp8),
                    _RankStamp(rank: card.rank, tone: tone),
                  ],
                ),
                const SizedBox(height: _sp12),
                Text(
                  card.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _tx(
                    context,
                    22,
                    FontWeight.w800,
                    context.scText,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _fa(meta),
                  style: _tx(
                    context,
                    14,
                    FontWeight.w600,
                    context.scTextSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: _sp16),
                Text(
                  'شباهت‌ها',
                  style: _tx(
                    context,
                    14,
                    FontWeight.w800,
                    context.scText,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: _sp8),
                _KeywordParagraph(labels: card.similarities),
                const SizedBox(height: _sp16),
                Text(
                  'شاخص‌های تطابق',
                  style: _tx(
                    context,
                    14,
                    FontWeight.w800,
                    context.scText,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: _sp10),
                _ScoreMosaic(
                  items: [
                    ('اولویت شما', card.aToB),
                    ('اولویت او', card.bToA),
                    ('متقابل', card.mutual),
                    ('سبک زندگی', card.compatibility),
                  ],
                ),
                const SizedBox(height: _sp16),
                _QuoteBlock(
                  title: card.alertTitle,
                  text: card.alertText,
                  strong: card.alertStrong,
                ),
                const SizedBox(height: _sp12),
                Container(height: 1, color: context.scBorder),
                if (canIntroduce) ...[
                  const SizedBox(height: _sp12),
                  FilledButton(
                    onPressed: () => _onIntroduce(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.scPurple,
                      foregroundColor: context.onPrimary,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'معرفی به فرد',
                      style: _tx(
                        context,
                        15,
                        FontWeight.w800,
                        context.onPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
                Wrap(
                  spacing: 4,
                  runSpacing: 0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (canIntroduce)
                      TextButton(
                        onPressed: () => _onBlock(context),
                        style: TextButton.styleFrom(
                          foregroundColor: context.palette.error,
                          minimumSize: const Size(0, 44),
                        ),
                        child: Text(
                          'عدم معرفی',
                          style: _tx(
                            context,
                            14,
                            FontWeight.w800,
                            context.palette.error,
                            height: 1.3,
                          ),
                        ),
                      ),
                    TextButton(
                      onPressed: onViewDetails,
                      style: TextButton.styleFrom(
                        foregroundColor: context.scPurple,
                        minimumSize: const Size(0, 44),
                      ),
                      child: Text(
                        'مشاهده جزئیات',
                        style: _tx(
                          context,
                          14,
                          FontWeight.w800,
                          context.scPurple,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 6,
            child: ColoredBox(color: tone),
          ),
        ],
      ),
    );
  }
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({required this.percent, required this.tone});

  final double percent;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _fa('${percent.round()}'),
          style: _tx(context, 52, FontWeight.w900, tone, height: 1.15),
        ),
        const SizedBox(width: _sp8),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '٪ تطابق',
            style: _tx(
              context,
              14,
              FontWeight.w700,
              context.scTextSecondary,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankStamp extends StatelessWidget {
  const _RankStamp({required this.rank, required this.tone});

  final int rank;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: Text(
                _fa('$rank'),
                style: _tx(
                  context,
                  18,
                  FontWeight.w900,
                  context.onPrimary,
                  height: 1.2,
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: CustomPaint(
              size: const Size(14, 14),
              painter: _CornerFoldPainter(paper: context.scCard),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerFoldPainter extends CustomPainter {
  const _CornerFoldPainter({required this.paper});

  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = paper);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, 0),
      Paint()
        ..color = const Color(0x33000000)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerFoldPainter oldDelegate) =>
      oldDelegate.paper != paper;
}

class _KeywordParagraph extends StatelessWidget {
  const _KeywordParagraph({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) {
      return Text(
        '—',
        style: _tx(
          context,
          14,
          FontWeight.w600,
          context.scTextSecondary,
          height: 1.4,
        ),
      );
    }
    final base = _tx(
      context,
      14,
      FontWeight.w500,
      context.scTextSecondary,
      height: 1.85,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            TextSpan(
              text: labels[i],
              style: base.copyWith(
                color: context.scText,
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.underline,
                decorationColor: context.scPurple,
                decorationThickness: 1.4,
              ),
            ),
            if (i != labels.length - 1) const TextSpan(text: '    ·    '),
          ],
        ],
      ),
    );
  }
}

class _ScoreMosaic extends StatelessWidget {
  const _ScoreMosaic({required this.items});

  final List<(String, double)> items;

  @override
  Widget build(BuildContext context) {
    Widget tile(int index) {
      return Expanded(
        child: _ScoreTile(label: items[index].$1, value: items[index].$2),
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tile(0),
            const SizedBox(width: _sp8),
            tile(1),
          ],
        ),
        const SizedBox(height: _sp8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tile(2),
            const SizedBox(width: _sp8),
            tile(3),
          ],
        ),
      ],
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final tone = _scoreTone(context, value);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _fa('${value.round()}٪'),
              style: _tx(context, 22, FontWeight.w900, tone, height: 1.2),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: _tx(
                context,
                13,
                FontWeight.w700,
                context.scText,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteBlock extends StatelessWidget {
  const _QuoteBlock({
    required this.title,
    required this.text,
    required this.strong,
  });

  final String title;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final tone = strong ? context.scGreen : context.scOrange;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        border: Border(left: BorderSide(color: tone, width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: _tx(context, 14, FontWeight.w800, tone, height: 1.35),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: _tx(
                context,
                14,
                FontWeight.w500,
                context.scText,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const ColorFilter _fadedPortrait = ColorFilter.matrix(<double>[
  0.33,
  0.33,
  0.33,
  0,
  18,
  0.33,
  0.33,
  0.33,
  0,
  18,
  0.33,
  0.33,
  0.33,
  0,
  18,
  0,
  0,
  0,
  0.78,
  0,
]);

class _IntroducedGrid extends StatelessWidget {
  const _IntroducedGrid({required this.items});

  final List<IntroducedCandidate> items;

  int _columnsFor(double width) {
    if (width >= 768) return 3;
    if (width >= 560) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0 || items.isEmpty) {
          return const SizedBox.shrink();
        }
        final cols = _columnsFor(maxW);
        const gap = 14.0;
        final raw = (maxW - gap * (cols - 1)) / cols;
        final itemWidth = raw.isFinite && raw > 0 ? raw : maxW;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: _IntroducedSlip(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _IntroducedSlip extends StatelessWidget {
  const _IntroducedSlip({required this.item});

  final IntroducedCandidate item;

  @override
  Widget build(BuildContext context) {
    final c = item.candidate;
    final education = c.education.label.isEmpty ? 'نامشخص' : c.education.label;
    final city = (c.city?.isNotEmpty ?? false) ? c.city! : '—';
    final age = c.age != null ? _fa('${c.age} ساله') : '—';
    final directionLabel = item.direction == 'received'
        ? 'درخواست از سوی این فرد'
        : 'درخواست از سوی این متقاضی';
    final status = item.statusLabel.isEmpty ? item.status : item.statusLabel;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.scBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SquarePortrait(gender: c.gender ?? 'female', size: 52),
                const SizedBox(width: _sp12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.fullName.isEmpty ? 'گزینه' : c.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _tx(
                          context,
                          16,
                          FontWeight.w800,
                          context.scTextSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$education   ·   $city   ·   $age',
                        style: _tx(
                          context,
                          13,
                          FontWeight.w500,
                          context.scTextSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: _sp8),
                const _DashedStamp(label: 'معرفی‌شده'),
              ],
            ),
            const SizedBox(height: _sp12),
            Text(
              directionLabel,
              style: _tx(
                context,
                13,
                FontWeight.w600,
                context.scTextSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: _tx(
                context,
                14,
                FontWeight.w800,
                context.scTextSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: _sp8),
            Text(
              'قبلاً معرفی شده — امکان معرفی مجدد نیست',
              style: _tx(
                context,
                13,
                FontWeight.w700,
                context.scTextSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SquarePortrait extends StatelessWidget {
  const _SquarePortrait({required this.gender, required this.size});

  final String gender;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = gender == 'male'
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColorFiltered(
        colorFilter: _fadedPortrait,
        child: SizedBox(
          width: size,
          height: size,
          child: SmartImage.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => ColoredBox(
              color: context.scPurpleSoft,
              child: Icon(
                Icons.person_rounded,
                size: size * 0.5,
                color: context.scPurple,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedStamp extends StatelessWidget {
  const _DashedStamp({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = context.scTextSecondary;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Transform.rotate(
        angle: -0.08,
        child: CustomPaint(
          painter: _DashedRectPainter(color: ink.withValues(alpha: 0.75)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Text(
              label,
              style: _tx(context, 13, FontWeight.w900, ink, height: 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 5, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 3;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: tone, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, color: tone, size: 22),
            const SizedBox(width: _sp12),
            Expanded(
              child: Text(
                message,
                style: _tx(context, 14, FontWeight.w600, tone, height: 1.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
