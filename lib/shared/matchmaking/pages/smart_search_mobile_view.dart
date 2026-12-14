// lib/app/pages/customer/smart_search_mobile_view.dart
//
// «نتایج جستجوی هوشمند» — صفحه موبایل فارسی RTL همسان‌گزینی
// بدنه‌ی اصلی صفحه (بدون هدر و فوتر؛ هدر/فوتر توسط شل پروژه تأمین می‌شود)
// نمایش: «آتلیه پرونده» / Dossier Atelier
//
// ⚠ طرح کاملاً RTL و فارسی است.
// کارت نتیجه: امتیاز تایپوگرافیک، موزاییک درصد، واژه‌های خط‌دار.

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
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/couple_intro_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_add_quota_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_picker_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_kit.dart' show SrPageHeader;
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_section.dart'
    show StrictnessResultArgs;

// ============================================================
// 🎨 Design System — مبتنی بر تم پروژه (Theme-driven)
// ============================================================

const String _font = 'Vazirmatn';
const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(num value) {
  var result = '';
  for (final ch in value.toStringAsFixed(0).split('')) {
    final parsed = int.tryParse(ch);
    result += parsed != null ? _faDigits[parsed] : ch;
  }
  return result;
}

String _faPercent(num value) => '${_faNum(value)}٪';

// ---------- نگاشت رنگ (طبق AGENTS.md؛ همه از پالت تم) ----------
Color _navy(BuildContext c) => c.onSurface;
Color _secondary(BuildContext c) => c.onSurfaceVariant;
Color _border(BuildContext c) => c.outlineVariant;
Color _purple(BuildContext c) =>
    c.primary; // المان اصلی/برند → Primary داینامیک
Color _pink(BuildContext c) => c.error; // علاقه‌مندی/اقدام → صورتی/قرمز
Color _green(BuildContext c) => c.success;

TextStyle _ts(
  BuildContext c,
  double size,
  FontWeight weight,
  Color color, {
  double? height,
}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

// ============================================================
// 🗂 داده‌های نمونه (Fallback)
// ============================================================

class _Candidate {
  final int rank;
  final String name;
  final String job;
  final String education;
  final String city;
  final double score;
  final String? gender;
  final List<String> tags;
  final List<String> similarities;
  final double aToB;
  final double bToA;
  final double mutual;
  final double compatibility;
  final String alertTitle;
  final bool alertStrong;
  final String alertText;
  final int? age;
  final int? candidateId;
  final int? caseId;

  const _Candidate({
    required this.rank,
    required this.name,
    required this.job,
    required this.education,
    required this.city,
    required this.score,
    required this.tags,
    this.similarities = const [],
    this.aToB = 0,
    this.bToA = 0,
    this.mutual = 0,
    this.compatibility = 0,
    this.alertTitle = '',
    this.alertStrong = true,
    this.alertText = '',
    this.gender,
    this.age,
    this.candidateId,
    this.caseId,
  });
}

// عکس پروفایل بر اساس جنسیت
const String _boyImage = 'assets/images/gender_image/boys.png';
const String _girlImage = 'assets/images/gender_image/girls.png';

String _genderImage(String? gender) =>
    gender == 'male' ? _boyImage : _girlImage;

// ============================================================
// 📄 بدنه صفحه
// ============================================================

class SmartSearchMobileView extends StatefulWidget {
  const SmartSearchMobileView({super.key, this.customerId, this.caseId});

  /// اگر مشخص شود، جستجو برای همین متقاضی انجام می‌شود (از کیس دیستیل).
  /// در غیر این صورت، جستجوی خودِ متقاضیِ لاگین‌شده انجام می‌شود.
  final int? customerId;

  /// شناسه پرونده مبدأ برای معرفی کارشناسی
  final int? caseId;

  @override
  State<SmartSearchMobileView> createState() => _SmartSearchMobileViewState();
}

class _SmartSearchMobileViewState extends State<SmartSearchMobileView> {
  final SmartMatchService _service = SmartMatchService();

  bool _isLoading = true;
  SmartSearchResponse? _response;
  String? _error;
  bool _actionBusy = false;
  /// ریل بینش جستجو — بدون دکمه بستن؛ بستن صفحه از SrPageHeader
  bool _insightRailOpen = true;

  /// متقاضی لاگین‌شده (توکن مشتری): همیشه جستجوی خودش — حتی اگر مسیر با
  /// پارامتر customerId باز شده باشد (پایان‌نقطهٔ کارشناسی با توکن مشتری
  /// مجاز نیست و بیشتر از یک گزینه هم به او نشان داده نمی‌شود).
  /// (در تست‌هایی که AuthProvider ثبت نشده، رفتار کارکنانی حفظ می‌شود.)
  bool get _ownCustomer {
    try {
      return ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
    } catch (_) {
      return false;
    }
  }

  int? get _sourceCaseId => widget.caseId ?? _response?.target?.caseId;

  void _closePage() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final caseId = _sourceCaseId;
    if (caseId != null) {
      context.go('/matchmaking/cases/$caseId');
      return;
    }
    context.go('/matchmaking/cases');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // بدون شناسه متقاضی نباید به این صفحه برگشت (بک از تاریخچه).
      if (!_ownCustomer && widget.customerId == null) {
        ToastService().showErrorGlobal(
          'برای جستجوی هوشمند باید از پرونده متقاضی وارد شوید.',
        );
        _closePage();
        return;
      }
      if (_ownCustomer) {
        context.read<SubscriptionProvider>().load();
      }
      _startSearch();
    });
  }

  /// گیت سهمیه/entitlement (§57/#58) — بر اساس کد ماشین‌خوان سرور.
  Future<void> _handleQuotaCode(
    String code,
    String message, {
    DateTime? nextAvailableAt,
  }) async {
    await showSubscriptionGateDialog(
      context,
      errorCode: code,
      messageOverride: message,
      nextAvailableAt: nextAvailableAt,
      featureKey: 'matchmaking.smart_search',
      featureTitle: 'جستجوی هوشمند',
      // مسیر در go_router تعریف شده؛ pushNamed روی Navigator باعث صفحهٔ سفید
      // و assertion می‌شود (روت در ناوبر شل وجود ندارد).
      onMore: () => context.push('/customer-dashboard/subscriptions'),
    );
    if (!mounted) return;
    await context.read<SubscriptionProvider>().refresh();
  }

  Future<void> _startSearch() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // ادمین (جستجو برای یک متقاضی): همه گزینه‌های برگشتی نمایش داده می‌شود.
    // متقاضی لاگین‌شده: فقط یک نفر (بهترین تطابق) — حتی با پارامتر customerId.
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
      // کارمند با فقط caseId و بدون customerId نباید به پایان‌نقطهٔ مشتری برود.
      result = {
        'success': false,
        'error': 'شناسه متقاضی برای جستجوی کارشناسی مشخص نشده است.',
      };
    }

    if (!mounted) return;

    final code = (result['code'] ?? '').toString();
    final errorMessage =
        result['error']?.toString() ?? 'خطا در انجام جستجوی هوشمند';
    if (result['success'] != true && CommerceErrorHandler.isGateCode(code)) {
      setState(() => _isLoading = false);
      await _handleQuotaCode(
        code,
        errorMessage,
        nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
          (result['details'] as Map?)?.cast<String, dynamic>(),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _response = result['data'] as SmartSearchResponse?;
      } else {
        _error = errorMessage;
      }
    });
  }

  Future<void> _openIntroReport() async {
    final caseId = _sourceCaseId;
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
  Widget build(BuildContext context) {
    final target = _response?.target;
    final matches = _response?.matches ?? const <SmartMatch>[];
    final introduced = _response?.introduced ?? const <IntroducedCandidate>[];
    final hasRealData = _response != null && matches.isNotEmpty;
    final candidates = _buildCandidates(matches, fallback: !hasRealData);
    // شل ادمین فوتر را روی Stack می‌کشد؛ فقط اینسِت اسکرول لازم است.
    // مشتری: اگر فوتر خوشه نشان داده شود از padding شابلون می‌آید.
    final bottomPad = 16 +
        (adminFooterShowsOn(context)
            ? hatefAdminFooterScrollPad(context)
            : MediaQuery.paddingOf(context).bottom);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final insightTags = <String>[
      if (target?.maritalStatus.label.isNotEmpty ?? false)
        target!.maritalStatus.label,
      if (target?.job.label.isNotEmpty ?? false) target!.job.label,
      if (target?.income.label.isNotEmpty ?? false) target!.income.label,
      if (target?.province?.isNotEmpty ?? false) target!.province!,
      if ((target?.education.label.isNotEmpty ?? false))
        'تحصیلات: ${target!.education.label}',
    ];
    final insightSections =
        target?.strictnessSections ?? const <String, double>{};
    final showInsight = _error == null &&
        (insightTags.isNotEmpty || insightSections.isNotEmpty);
    final profileName = (target?.fullName.isNotEmpty ?? false)
        ? target!.fullName
        : '';
    final p = context.palette;

    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _quotaStrip(context),
        if (_error != null) ...[
          _BlockedMessage(message: _error!),
        ] else ...[
          _SubjectDossier(
            target: target,
            caseActions: [
              if (!_ownCustomer)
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
          const SizedBox(height: 22),
          const _ResultsMasthead(),
          const SizedBox(height: 14),
          if (candidates.isEmpty)
            const _EmptyResultMessage()
          else
            for (var i = 0; i < candidates.length; i++) ...[
              _ResultCard(
                candidate: candidates[i],
                onViewDetails: () => _openDetails(candidates[i]),
                onSkip: _actionBusy
                    ? null
                    : () => _skipCandidate(candidates[i]),
                // مشتری دکمهٔ معرفی را نمی‌بیند؛ فقط واسط/کارشناس
                onSendRequest: (_ownCustomer || _actionBusy)
                    ? null
                    : () => _sendRequest(candidates[i]),
                showIntroduce: !_ownCustomer,
              ),
              if (i != candidates.length - 1) const SizedBox(height: 14),
            ],
          if (introduced.isNotEmpty) ...[
            const SizedBox(height: 28),
            _IntroducedHeader(count: introduced.length),
            const SizedBox(height: 12),
            for (var i = 0; i < introduced.length; i++) ...[
              _IntroducedSlip(item: introduced[i]),
              if (i != introduced.length - 1) const SizedBox(height: 12),
            ],
          ],
        ],
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CaseDetailPageBackdrop(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SrPageHeader(
                      title: 'پیشنهاد گزینه',
                      subtitle: profileName,
                      onClose: _closePage,
                      compact: true,
                    ),
                    const SizedBox(height: 12),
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
                      insight: _MobileSearchInsightBody(
                        tags: insightTags,
                        sections: insightSections,
                      ),
                      main: mainColumn,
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

  List<_Candidate> _buildCandidates(
    List<SmartMatch> matches, {
    required bool fallback,
  }) {
    if (matches.isEmpty) return const [];
    if (fallback) return const [];

    return matches.asMap().entries.map((e) {
      final m = e.value;
      final c = m.candidate;
      final String edu = c.education.label.isNotEmpty
          ? c.education.label
          : (c.educationField?.isNotEmpty ?? false
                ? c.educationField!
                : 'نامشخص');
      // تگ‌ها از مشخصات واقعی گزینه (مذهبی بودن، پوشش، وضعیت تاهل و شهر)
      final tags = <String>[
        if (c.religiosity.label.isNotEmpty) c.religiosity.label,
        if (c.hijab.label.isNotEmpty && c.gender == 'female') c.hijab.label,
        if (c.maritalStatus.label.isNotEmpty) c.maritalStatus.label,
        if (c.city?.isNotEmpty ?? false) c.city!,
      ];
      final matched = m.matchedPriorities;
      final similarities = matched.take(5).map((p) => p.label).toList();
      final strong = m.redlines.passed;
      return _Candidate(
        rank: e.key + 1,
        name: c.fullName.isEmpty ? 'گزینه' : c.fullName,
        job: c.job.label.isEmpty ? 'نامشخص' : c.job.label,
        education: edu,
        city: c.city?.isNotEmpty == true ? c.city! : '—',
        score: m.scores.combined,
        gender: c.gender,
        tags: tags,
        similarities: similarities.isNotEmpty ? similarities : tags,
        aToB: m.scores.aToB,
        bToA: m.scores.bToA,
        mutual: m.scores.mutual,
        compatibility: m.scores.similarity,
        alertTitle: strong ? 'نکات قوت' : 'نکات قابل توجه',
        alertStrong: strong,
        alertText: strong
            ? (m.recommendation.isNotEmpty
                  ? m.recommendation
                  : 'تطابق خوب در معیارهای اصلی — گزینه‌ای مناسب.')
            : (m.redlines.reasons.isNotEmpty
                  ? m.redlines.reasons.first
                  : 'برخی معیارها نیاز به بررسی دارند.'),
        age: c.age,
        candidateId: c.id,
        caseId: c.caseId,
      );
    }).toList();
  }

  void _openDetails(_Candidate c) {
    // کارشناس/ادمین: همان مسیر تحلیل دو نفره (API کارشناسی) —
    // CoupleIntroView با mySmartSearchDetail برای توکن staff کند/خطا می‌شود.
    if (!_ownCustomer) {
      final a = widget.customerId ?? _response?.target?.id;
      final b = c.candidateId;
      if (a != null && b != null) {
        context.push(
          '/customer-dashboard/pair-analysis',
          extra: PairAnalysisArgs(customerAId: a, customerBId: b),
        );
        return;
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoupleIntroView(
          candidateName: c.name,
          candidateMeta: '${c.age ?? ''} | ${c.city}',
          candidateJob: c.job,
          matchPercent: c.score,
          candidateId: c.candidateId,
          sourceCaseId: _sourceCaseId,
          targetCaseId: c.caseId,
          allowIntroduce: !_ownCustomer,
        ),
      ),
    );
  }

  Future<void> _skipCandidate(_Candidate c) async {
    if (_actionBusy) return;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'عدم معرفی',
      message: 'آیا از عدم معرفی مجدد این فرد به متقاضی اطمینان دارید؟',
      highlight: c.name,
      consequence:
          'این فرد دیگر در جستجوی هوشمند این متقاضی نمایش داده نمی‌شود و امکان معرفی مجدد از این مسیر وجود نخواهد داشت.',
      confirmText: 'بله، عدم معرفی',
      cancelText: 'انصراف',
      confirmColor: AcnooAppColors.kError,
      icon: Icons.person_off_rounded,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _actionBusy = true);
    try {
      final Map<String, dynamic> result;
      if (_ownCustomer) {
        if (c.candidateId == null) {
          ToastService().showErrorGlobal('شناسه گزینه در دسترس نیست');
          return;
        }
        result = await _service.mySmartSearchSkip(candidateId: c.candidateId!);
      } else {
        final sourceCaseId = _sourceCaseId;
        if (sourceCaseId == null ||
            (c.caseId == null && c.candidateId == null)) {
          ToastService().showErrorGlobal(
            'شناسهٔ متقاضی برای ثبت مسدودسازی در دسترس نیست',
          );
          return;
        }
        result = await AcquaintanceService().caseCreateBlock(
          caseId: sourceCaseId,
          targetCaseId: c.caseId,
          targetCustomerId: c.caseId == null ? c.candidateId : null,
          note: 'عدم معرفی مجدد از جستجوی هوشمند',
        );
      }
      if (!mounted) return;
      if (result['success'] == true) {
        ToastService().showSuccessGlobal('این گزینه از نتایج جستجو حذف شد');
        await _startSearch();
      } else {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در رد گزینه',
        );
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _sendRequest(_Candidate c) async {
    // مشتری نباید معرفی کند؛ دکمه هم برای او مخفی است
    if (_ownCustomer || _actionBusy) return;
    if (c.caseId == null) {
      ToastService().showErrorGlobal(
        'برای «${c.name}» پروندهٔ فعالی ثبت نشده است؛ '
        'امکان ایجاد معرفی وجود ندارد.',
      );
      return;
    }
    final sourceCaseId = _sourceCaseId;
    if (sourceCaseId == null) {
      ToastService().showErrorGlobal(
        'پروندهٔ متقاضی مبدأ در دسترس نیست؛ '
        'از صفحهٔ پروندهٔ فعال برای این متقاضی معرفی انجام شود.',
      );
      return;
    }
    // زیر ۷۵٪: واسط با تأیید نرم می‌تواند ادامه دهد
    final bool lowMatch = c.score < 75;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: lowMatch ? 'درصد تطابق پایین' : 'معرفی به فرد',
      message: lowMatch
          ? 'میزان تطابق «${c.name}» (${c.score.round()}٪) کمتر از ۷۵٪ است. '
                'آیا از معرفی مطمئن هستید؟'
          : 'آیا از معرفی «${c.name}» به این متقاضی اطمینان دارید؟',
      confirmText: 'تایید',
      cancelText: 'انصراف',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _actionBusy = true);
    try {
      final result = await AcquaintanceService().staffCreateRequest(
        caseId: sourceCaseId,
        targetCaseId: c.caseId!,
      );
      if (!mounted) return;
      if (result['success'] == true) {
        ToastService().showSuccessGlobal(
          'درخواست معرفی برای «${c.name}» ارسال شد',
        );
      } else {
        final code = (result['code'] ?? '').toString();
        final message = result['error']?.toString() ?? 'خطا در ارسال درخواست';
        if (CommerceErrorHandler.isGateCode(code)) {
          await showSubscriptionGateDialog(
            context,
            errorCode: code,
            messageOverride: message,
            nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
              (result['details'] as Map?)?.cast<String, dynamic>(),
            ),
            featureKey: 'matchmaking.match_request',
            featureTitle: 'ارسال معرفی',
            allowPurchaseCta: false,
          );
        } else {
          ToastService().showErrorGlobal(message);
        }
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  /// نوار Contextual سهمیه — «X جستجو باقی مانده» + CTA کوچک (§60).
  Widget _quotaStrip(BuildContext context) {
    if (!_ownCustomer) return const SizedBox.shrink();
    final sub = context.watch<SubscriptionProvider>();
    final remaining = sub.smartSearchRemaining;
    if (remaining == null) return const SizedBox.shrink(); // نامحدود/بدون داده
    final exhausted = remaining <= 0;
    final tone = exhausted ? _pink(context) : _purple(context);
    final caption = remaining > 0
        ? '${_faRemainingDigits(remaining)} جستجوی هوشمند باقی مانده'
        : 'سهمیه جستجوی هوشمند شما تمام شده است';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _QuotaBand(
        countLabel: _faRemainingDigits(remaining),
        caption: caption,
        tone: tone,
        onAdd: () => showAddFeatureQuotaDialog(
          context,
          featureKey: 'matchmaking.smart_search',
          featureTitle: 'جستجوی هوشمند',
        ),
      ),
    );
  }

  static String _faRemainingDigits(int n) {
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) {
      final v = int.tryParse(d);
      return v == null ? d : fa[v];
    }).join();
  }
}

// ============================================================
// «آتلیه پرونده» / Dossier Atelier — نمایش موبایل
// منطق، مدل و اقدام‌ها دست‌نخورده؛ فقط قاب دیداری عوض شده است.
// ============================================================

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const widths = <double>[1.2, 2.4, 1.2, 3, 1.2, 1.6, 2.4, 1.2, 3, 1.2];
    var x = 0.0;
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i];
      if (x + w > size.width) break;
      final h = i.isEven ? size.height : size.height * 0.62;
      canvas.drawRect(Rect.fromLTWH(x, size.height - h, w, h), paint);
      x += w + 2.2;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _QuotaBand extends StatelessWidget {
  const _QuotaBand({
    required this.countLabel,
    required this.caption,
    required this.tone,
    required this.onAdd,
  });

  final String countLabel;
  final String caption;
  final Color tone;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 28,
                  child: CustomPaint(painter: _BarcodePainter(color: tone)),
                ),
                const SizedBox(width: 10),
                Text(
                  countLabel,
                  style: _ts(context, 24, FontWeight.w900, tone, height: 1.2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(
                      context,
                      14,
                      FontWeight.w700,
                      _navy(context),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: onAdd,
                style: FilledButton.styleFrom(
                  backgroundColor: _purple(context),
                  foregroundColor: context.onPrimary,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'افزایش سهمیه',
                  style: _ts(
                    context,
                    14,
                    FontWeight.w800,
                    context.onPrimary,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectDossier extends StatelessWidget {
  const _SubjectDossier({
    required this.target,
    this.caseActions = const [],
  });

  final SmartSearchTarget? target;
  final List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> caseActions;

  String get _genderLabel {
    final g = target?.gender;
    if (g == 'female') return 'خانم';
    if (g == 'male') return 'آقا';
    return 'جنسیت نامشخص';
  }

  String get _initial {
    final name = (target?.fullName ?? '').trim();
    if (name.isEmpty || name == '—') return '؟';
    return name.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = target?.fullName ?? '—';
    final education = (target?.education.label.isNotEmpty ?? false)
        ? target!.education.label
        : 'نامشخص';
    final age = target?.age;
    final city = (target?.city?.isNotEmpty ?? false) ? target!.city! : '—';
    final code = (target?.code?.isNotEmpty ?? false) ? target!.code! : '—';
    final ageLabel = age != null ? '${_faNum(age)} ساله' : 'سن نامشخص';
    final marital = (target?.maritalStatus.label.isNotEmpty ?? false)
        ? target!.maritalStatus.label
        : 'نامشخص';
    final job = (target?.job.label.isNotEmpty ?? false) ? target!.job.label : null;
    final gender = target?.gender ?? '';

    final asset = gender == 'female'
        ? 'assets/images/gender_image/girls.png'
        : gender == 'male'
            ? 'assets/images/gender_image/boys.png'
            : null;

    final avatar = CaseDetailHeroAvatar(
      initial: _initial,
      size: 120,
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
                      fontFamily: _font,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: p.primary500,
                    ),
                  ),
                ),
              ),
            ),
    );

    final chips = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.calendar_1,
          label: ageLabel,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.heart,
          label: 'وضعیت تأهل: $marital',
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.profile,
          label: _genderLabel,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.location,
          label: city == '—' ? 'شهر نامشخص' : city,
          color: p.primary500,
        ),
        CaseDetailInfoChip(
          icon: IconsaxPlusLinear.teacher,
          label: education,
          color: p.primary500,
        ),
        if (job != null && job.isNotEmpty)
          CaseDetailInfoChip(
            icon: IconsaxPlusLinear.briefcase,
            label: job,
            color: p.primary500,
          ),
      ],
    );

    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: avatar),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: p.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(IconsaxPlusLinear.verify, size: 20, color: p.primary500),
                  ],
                ),
              ),
              const SizedBox(width: 10),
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
                ? 'کد پرونده: $code'
                : 'کد پرونده: ---',
            style: TextStyle(
              fontFamily: _font,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          chips,
          if (caseActions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final a in caseActions)
                  CaseDetailActionButton(
                    width: 150,
                    compact: true,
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
      ),
    );
  }
}

class _MobileSearchInsightBody extends StatelessWidget {
  const _MobileSearchInsightBody({
    required this.tags,
    required this.sections,
  });

  final List<String> tags;
  final Map<String, double> sections;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tags.isNotEmpty)
          CaseDetailInsightBox(
            accent: p.primary500,
            title: 'معیارهای مهم در انتخاب همسر',
            icon: IconsaxPlusLinear.task_square,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tags.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Text(
                    '${_faNum(i + 1)}. ${tags[i]}',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                      color: p.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (tags.isNotEmpty && sections.isNotEmpty) const SizedBox(height: 12),
        if (sections.isNotEmpty)
          CaseDetailInsightBox(
            accent: p.appsColor,
            title: 'نمونهٔ معیارها',
            icon: IconsaxPlusLinear.chart_2,
            child: Column(
              children: [
                for (final e in sections.entries) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _labelOf(e.key),
                          style: TextStyle(
                            fontFamily: _font,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        _faNum(e.value.round()),
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: p.appsColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
      ],
    );
  }

  String _labelOf(String key) {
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

class _ResultsMasthead extends StatelessWidget {
  const _ResultsMasthead();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 3,
              decoration: BoxDecoration(
                color: _purple(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'آتلیه پرونده',
              style: _ts(
                context,
                13,
                FontWeight.w800,
                _purple(context),
                height: 1.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'گزینه\u200cهای قابل‌معرفی برای شما',
          style: _ts(
            context,
            20,
            FontWeight.w900,
            _navy(context),
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _IntroducedHeader extends StatelessWidget {
  const _IntroducedHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'کاربرهای معرفی‌شده',
            style: _ts(
              context,
              18,
              FontWeight.w800,
              _navy(context),
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(width: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _border(context)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(
              _faNum(count),
              style: _ts(
                context,
                14,
                FontWeight.w800,
                _secondary(context),
                height: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.candidate,
    this.onViewDetails,
    this.onSkip,
    this.onSendRequest,
    this.showIntroduce = true,
  });

  final _Candidate candidate;
  final VoidCallback? onViewDetails;
  final VoidCallback? onSkip;
  final VoidCallback? onSendRequest;
  final bool showIntroduce;

  @override
  Widget build(BuildContext context) {
    final tone = candidate.score >= 75
        ? _green(context)
        : candidate.score >= 55
        ? context.warning
        : _pink(context);
    final similarities = candidate.similarities.isNotEmpty
        ? candidate.similarities
        : candidate.tags;
    final ageLabel = candidate.age != null
        ? '${_faNum(candidate.age!)} ساله'
        : null;
    final secondLine = [?ageLabel, candidate.job].join('   ·   ');
    final tiles = <(String, double)>[
      ('اولویت شما', candidate.aToB > 0 ? candidate.aToB : candidate.score),
      (
        'اولویت او',
        candidate.bToA > 0 ? candidate.bToA : candidate.score * 0.95,
      ),
      (
        'متقابل',
        candidate.mutual > 0 ? candidate.mutual : candidate.score * 0.9,
      ),
      (
        'سبک زندگی',
        candidate.compatibility > 0
            ? candidate.compatibility
            : candidate.score * 0.85,
      ),
    ];

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context).withValues(alpha: 0.9)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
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
                        child: _ScoreHero(percent: candidate.score, tone: tone),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RankStamp(rank: candidate.rank, tone: tone),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  candidate.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(
                    context,
                    20,
                    FontWeight.w800,
                    _navy(context),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${candidate.education}   ·   ${candidate.city}',
                  style: _ts(
                    context,
                    14,
                    FontWeight.w600,
                    _secondary(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  secondLine,
                  style: _ts(
                    context,
                    13,
                    FontWeight.w600,
                    _secondary(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'شباهت‌ها',
                  style: _ts(
                    context,
                    14,
                    FontWeight.w800,
                    _navy(context),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                _KeywordParagraph(labels: similarities),
                const SizedBox(height: 14),
                Text(
                  'شاخص‌های تطابق',
                  style: _ts(
                    context,
                    14,
                    FontWeight.w800,
                    _navy(context),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                _ScoreMosaic(items: tiles),
                if (candidate.alertText.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _QuoteBlock(
                    title: candidate.alertTitle.isEmpty
                        ? 'نکات قوت'
                        : candidate.alertTitle,
                    text: candidate.alertText,
                    strong: candidate.alertStrong,
                  ),
                ],
                const SizedBox(height: 12),
                Container(height: 1, color: _border(context)),
                if (showIntroduce) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: onSendRequest,
                    style: FilledButton.styleFrom(
                      backgroundColor: _purple(context),
                      foregroundColor: context.onPrimary,
                      disabledBackgroundColor: _purple(
                        context,
                      ).withValues(alpha: 0.35),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'معرفی به فرد',
                      style: _ts(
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
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: onViewDetails,
                      style: TextButton.styleFrom(
                        foregroundColor: _purple(context),
                        minimumSize: const Size(0, 44),
                      ),
                      child: Text(
                        'مشاهده جزئیات',
                        style: _ts(
                          context,
                          14,
                          FontWeight.w800,
                          _purple(context),
                          height: 1.3,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        foregroundColor: _pink(context),
                        minimumSize: const Size(0, 44),
                      ),
                      child: Text(
                        'رد',
                        style: _ts(
                          context,
                          14,
                          FontWeight.w800,
                          _pink(context),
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
          _faNum(percent),
          style: _ts(context, 46, FontWeight.w900, tone, height: 1.15),
        ),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            '٪ تطابق',
            style: _ts(
              context,
              13,
              FontWeight.w700,
              _secondary(context),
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
      width: 44,
      height: 44,
      child: Stack(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: Text(
                _faNum(rank),
                style: _ts(
                  context,
                  16,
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
              size: const Size(12, 12),
              painter: _CornerFoldPainter(paper: context.cardBackground),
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
        style: _ts(
          context,
          14,
          FontWeight.w600,
          _secondary(context),
          height: 1.4,
        ),
      );
    }
    final base = _ts(
      context,
      14,
      FontWeight.w500,
      _secondary(context),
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
                color: _navy(context),
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.underline,
                decorationColor: _purple(context),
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
          children: [tile(0), const SizedBox(width: 8), tile(1)],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [tile(2), const SizedBox(width: 8), tile(3)],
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
    final tone = value >= 75
        ? _green(context)
        : value >= 55
        ? context.warning
        : _pink(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.22)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _faPercent(value),
              style: _ts(context, 20, FontWeight.w900, tone, height: 1.2),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: _ts(
                context,
                13,
                FontWeight.w700,
                _navy(context),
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
    final tone = strong ? _green(context) : context.warning;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        border: Border(left: BorderSide(color: tone, width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: _ts(context, 14, FontWeight.w800, tone, height: 1.35),
            ),
            const SizedBox(height: 4),
            Text(
              text,
              style: _ts(
                context,
                13,
                FontWeight.w500,
                _secondary(context),
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroducedSlip extends StatelessWidget {
  const _IntroducedSlip({required this.item});

  final IntroducedCandidate item;

  @override
  Widget build(BuildContext context) {
    final c = item.candidate;
    final meta = <String>[
      if (c.education.label.isNotEmpty) c.education.label,
      if (c.city?.isNotEmpty ?? false) c.city!,
      if (c.age != null) '${_faNum(c.age!)} ساله',
    ];
    final status = item.statusLabel.isEmpty ? item.status : item.statusLabel;
    final direction = item.direction == 'received'
        ? 'درخواست از سوی این فرد'
        : 'درخواست از سوی شما';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.33,
                      0.33,
                      0.33,
                      0,
                      16,
                      0.33,
                      0.33,
                      0.33,
                      0,
                      16,
                      0.33,
                      0.33,
                      0.33,
                      0,
                      16,
                      0,
                      0,
                      0,
                      0.75,
                      0,
                    ]),
                    child: SmartImage.asset(
                      _genderImage(c.gender),
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.fullName.isEmpty ? 'گزینه' : c.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(
                          context,
                          15,
                          FontWeight.w800,
                          _secondary(context),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meta.isEmpty ? '—' : meta.join('   ·   '),
                        style: _ts(
                          context,
                          13,
                          FontWeight.w500,
                          _secondary(context),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _DashedStamp(),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              status,
              style: _ts(
                context,
                14,
                FontWeight.w800,
                _secondary(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              direction,
              style: _ts(
                context,
                13,
                FontWeight.w600,
                _secondary(context),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedStamp extends StatelessWidget {
  const _DashedStamp();

  @override
  Widget build(BuildContext context) {
    final ink = _secondary(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Transform.rotate(
        angle: -0.08,
        child: CustomPaint(
          painter: _DashedRectPainter(color: ink.withValues(alpha: 0.75)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            child: Text(
              'معرفی‌شده',
              style: _ts(context, 13, FontWeight.w900, ink, height: 1.2),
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

class _BlockedMessage extends StatelessWidget {
  const _BlockedMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _pink(context), width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'جستجوی هوشمند در دسترس نیست',
              style: _ts(
                context,
                15,
                FontWeight.w800,
                _navy(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: _ts(
                context,
                13,
                FontWeight.w500,
                _secondary(context),
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResultMessage extends StatelessWidget {
  const _EmptyResultMessage();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'در حال حاضر گزینهٔ مناسبی برای شما یافت نشد',
              style: _ts(
                context,
                15,
                FontWeight.w800,
                _navy(context),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'با تکمیل شدن متقاضیان جدید، نتایج جستجو به‌روزرسانی می‌شود',
              style: _ts(
                context,
                13,
                FontWeight.w500,
                _secondary(context),
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
