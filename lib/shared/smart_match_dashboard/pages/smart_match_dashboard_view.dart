// lib/app/pages/customer/smart_match_dashboard/smart_match_dashboard_view.dart
//
// «داشبورد تحلیل همسان‌گزینی»
//  - سه کارت تطابق با خطوط منحنی قلب‌دار
//  - نوار تب (۴ تب) و ردیف‌های اولویت با حلقه‌های درصد پیشرفت
//  - Responsive: دسکتاپ (عریض) و موبایل (باریک)

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/matchmaking/services/smart_match_service.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_details.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/compatibility_report/compatibility_report_view.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ============================================================
// 📄 صفحه اصلی
// ============================================================

class SmartMatchDashboardView extends StatefulWidget {
  const SmartMatchDashboardView({
    super.key,
    this.details,
    this.customerAId,
    this.customerBId,
  });

  /// داده‌ی آماده (از نتایج جستجوی هوشمند) — بدون تماس با API
  final SmartMatchDetails? details;

  /// اگر داده شود، داشبورد خودش از «تحلیل دو نفره» (pair-analysis) می‌گیرد.
  final int? customerAId;
  final int? customerBId;

  @override
  State<SmartMatchDashboardView> createState() =>
      _SmartMatchDashboardViewState();
}

class _SmartMatchDashboardViewState extends State<SmartMatchDashboardView> {
  // 0 = اولویت‌های پسر | 1 = اولویت‌های دختر | 2 = مشخصات فردی
  // 3 = پیشنهاد AI
  int _tab = 0;
  bool _genderTabApplied = false;

  bool _loading = false;
  String? _error;
  SmartMatchDetails? _pairDetails;
  PairAnalysisResponse? _pairResponse;
  bool _aiReportLoading = false;
  String? _aiReportError;
  Map<String, dynamic>? _aiReportData;

  PairAnalysisResponse? get _resolvedPairResponse => _pairResponse;

  /// اگر شناسه دو متقاضی موجود باشد، تحلیل کامل دو نفره از API بارگذاری
  /// می‌شود تا داده‌ی صفحه از هر مسیری (جستجوی هوشمند یا تحلیل دو نفره)
  /// یکسان باشد.
  bool get _canLoadPair =>
      _resolvedCustomerAId != null && _resolvedCustomerBId != null;

  SmartMatchDetails? get _resolvedDetails => _pairDetails ?? widget.details;

  /// شناسهٔ دو متقاضی برای خواندن وضعیت معرفی/وساطت.
  /// اولویت با مقدارهای صریح است؛ سپس از جزئیات (اگر ست شده باشد).
  int? get _resolvedCustomerAId =>
      widget.customerAId ?? _resolvedDetails?.customerAId;
  int? get _resolvedCustomerBId =>
      widget.customerBId ?? _resolvedDetails?.customerBId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // باگ ۹/۱۹ — پیش‌فرض تب با جنسیت؛ اگر هنوز gender لود نشده صبر کن
    // (قبلاً _genderTabApplied=true با raw خالی ⇒ همیشه تب پسر می‌ماند).
    if (_genderTabApplied) return;
    final raw =
        context.read<AuthProvider>().customerGender?.trim().toLowerCase() ?? '';
    if (raw.isEmpty) return;
    _genderTabApplied = true;
    if (raw == 'female' || raw == 'f' || raw == 'زن' || raw == 'girl') {
      _tab = 1;
    }
  }

  @override
  void initState() {
    super.initState();
    if (_canLoadPair) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadPair();
        // گزارش هوشمند موازی با تحلیل دو نفره شروع می‌شود تا منتظر نماند
        _loadAiReport();
        _tryApplyGenderTab();
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryApplyGenderTab());
    }
  }

  void _tryApplyGenderTab() {
    if (!mounted || _genderTabApplied) return;
    final auth = context.read<AuthProvider>();
    final raw = auth.customerGender?.trim().toLowerCase() ?? '';
    if (raw.isEmpty) {
      // یک‌بار بعد از لود نشست دوباره چک کن
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        if (!mounted || _genderTabApplied) return;
        _tryApplyGenderTab();
      });
      return;
    }
    _genderTabApplied = true;
    final wantGirl =
        raw == 'female' || raw == 'f' || raw == 'زن' || raw == 'girl';
    if (wantGirl && _tab != 1) {
      setState(() => _tab = 1);
    }
  }

  Future<void> _loadPair() async {
    final a = _resolvedCustomerAId;
    final b = _resolvedCustomerBId;
    if (a == null || b == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    final result = await SmartMatchService().pairAnalysis(
      customerAId: a,
      customerBId: b,
    );

    if (!mounted) return;

    setState(() {
      _loading = false;
      if (result['success'] == true) {
        _pairResponse = result['data'] as PairAnalysisResponse;
        _pairDetails = buildSmartMatchDetailsFromPair(_pairResponse!);
      } else if (_resolvedDetails == null) {
        // فقط وقتی هیچ داده‌ای برای نمایش نیست خطا نشان داده می‌شود
        _error = result['error'] as String? ?? 'خطا در دریافت تحلیل دو نفره';
      }
    });
  }

  bool get _asCustomerViewer {
    try {
      return ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadAiReport() async {
    final a = _resolvedCustomerAId;
    final b = _resolvedCustomerBId;
    if (a == null || b == null) return;

    setState(() {
      _aiReportLoading = true;
      _aiReportError = null;
      _aiReportData = null;
    });

    // تولید گزارش توسط مدل زبانی ممکن است تا چند دقیقه طول بکشد؛
    // برای مشتری حداقل ۸ ثانیه حالت بارگذاری نشان داده می‌شود تا پیام خطا لحظه‌ای نیاید.
    // برای کارشناس/ادمین تأخیر اجباری نیست تا موبایل هنگ نکند.
    final sw = Stopwatch()..start();
    final result = await SmartMatchService().aiPairReport(
      customerAId: a,
      customerBId: b,
    );
    if (_asCustomerViewer) {
      final int elapsed = sw.elapsedMilliseconds;
      const int minWait = 8000;
      if (elapsed < minWait) {
        await Future<void>.delayed(Duration(milliseconds: minWait - elapsed));
      }
    }

    if (!mounted) return;

    setState(() {
      _aiReportLoading = false;
      if (result['success'] == true && result['data'] is Map<String, dynamic>) {
        _aiReportData = result['data'] as Map<String, dynamic>;
        _aiReportError = null;
      } else {
        _aiReportData = null;
        final code = (result['code'] ?? '').toString();
        // برای کارشناس/ادمین پیام گیت اشتراک نشان داده نمی‌شود
        if (!_asCustomerViewer && CommerceErrorHandler.isGateCode(code)) {
          _aiReportError = null;
        } else {
          _aiReportError = CommerceErrorHandler.formErrorText(
            result['error'],
            result['errors'],
            fallback: 'خطا در برقراری ارتباط با موتور هوشمند',
          );
        }
      }
    });
    await _showGateIfNeeded(result);
  }

  /// سهمیهٔ مقایسه تمام شده یا اشتراک لازم است (§57): فقط برای مشتری.
  /// کارشناس/ادمین نباید با دیالوگ اشتراک مسدود شود.
  Future<void> _showGateIfNeeded(Map<String, dynamic> result) async {
    if (!_asCustomerViewer) return;
    final code = (result['code'] ?? '').toString();
    if (!CommerceErrorHandler.isGateCode(code) || !mounted) return;
    await showSubscriptionGateDialog(
      context,
      errorCode: code,
      messageOverride: result['error']?.toString(),
      nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
        (result['details'] as Map?)?.cast<String, dynamic>(),
      ),
      featureKey: 'matchmaking.ai_compare',
      featureTitle: 'مقایسه هوشمند',
      allowPurchaseCta: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final details = _resolvedDetails;
    // در حالت موبایل بکگراند کل صفحه سفید است (هم‌استایل با smart_search_mobile_view)
    final bool isWideScreen = MediaQuery.sizeOf(context).width >= 960;
    return Scaffold(
      backgroundColor: isWideScreen
          ? p.scaffoldBackground
          : AcnooAppColors.kWhiteColor,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double avail = constraints.maxWidth;
              final bool wide = avail >= 960;
              if (_loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (_error != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Color(0xFFE05252),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF68738A),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _loadPair,
                          icon: const Icon(Icons.refresh),
                          label: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 16 : 0,
                      0,
                      wide ? 16 : 0,
                      32,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: wide ? 24 : 8),
                          RepaintBoundary(
                            child: wide
                                ? _DesktopContent(
                                    tab: _tab,
                                    onSelect: (i) => setState(() => _tab = i),
                                    details: details,
                                    pairResponse: _resolvedPairResponse,
                                    aiReportLoading: _aiReportLoading,
                                    aiReportError: _aiReportError,
                                    aiReportData: _aiReportData,
                                    onRetryAiReport: _loadAiReport,
                                    customerAId: _resolvedCustomerAId,
                                    customerBId: _resolvedCustomerBId,
                                  )
                                : _MobileContent(
                                    tab: _tab,
                                    onSelect: (i) => setState(() => _tab = i),
                                    details: details,
                                    pairResponse: _resolvedPairResponse,
                                    aiReportLoading: _aiReportLoading,
                                    aiReportError: _aiReportError,
                                    aiReportData: _aiReportData,
                                    onRetryAiReport: _loadAiReport,
                                    customerAId: _resolvedCustomerAId,
                                    customerBId: _resolvedCustomerBId,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🖥 چیدمان دسکتاپ (عریض)
// ============================================================

class _DesktopContent extends StatelessWidget {
  const _DesktopContent({
    required this.tab,
    required this.onSelect,
    this.details,
    this.pairResponse,
    this.aiReportLoading = false,
    this.aiReportError,
    this.aiReportData,
    this.onRetryAiReport,
    this.customerAId,
    this.customerBId,
  });
  final int tab;
  final ValueChanged<int> onSelect;
  final SmartMatchDetails? details;
  final PairAnalysisResponse? pairResponse;
  final bool aiReportLoading;
  final String? aiReportError;
  final Map<String, dynamic>? aiReportData;
  final VoidCallback? onRetryAiReport;
  final int? customerAId;
  final int? customerBId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double s = scaleOf(constraints.maxWidth);
        final d = details;

        // ردیف‌های اولویت: تب ۰ = پسر نسبت به دختر | تب ۱ = دختر نسبت به پسر
        final List<_RowData> boyRows;
        final List<_RowData> girlRows;
        if (d != null && d.boyPriorityRows.isNotEmpty) {
          final int? boyAge = _parseAgeFromMeta(d.man.meta);
          final int? girlAge = _parseAgeFromMeta(d.woman.meta);
          boyRows = List<_RowData>.generate(
            d.boyPriorityRows.length,
            (i) => _mapRowFromMap(
              context,
              d.boyPriorityRows[i],
              i,
              isGirlTab: false,
              manName: d.man.name,
              womanName: d.woman.name,
              manAge: boyAge,
              womanAge: girlAge,
            ),
          );
          girlRows = List<_RowData>.generate(
            d.girlPriorityRows.length,
            (i) => _mapRowFromMap(
              context,
              d.girlPriorityRows[i],
              i,
              isGirlTab: true,
              manName: d.man.name,
              womanName: d.woman.name,
              manAge: boyAge,
              womanAge: girlAge,
            ),
          );
        } else {
          boyRows = _rowData;
          girlRows = _rowData.map(_swapRowData).toList();
        }
        final profileRows = d != null
            ? (d.profileRows.isNotEmpty
                  ? List<_ProfileCompareRowData>.generate(
                      d.profileRows.length,
                      (i) => _mapProfileRowFromMap(
                        context,
                        d.profileRows[i],
                        i,
                        manName: d.man.name,
                        womanName: d.woman.name,
                      ),
                    )
                  : List<_ProfileCompareRowData>.generate(
                      d.profiles.length,
                      (i) => _mapProfileRow(
                        context,
                        d.profiles[i],
                        i,
                        manName: d.man.name,
                        womanName: d.woman.name,
                      ),
                    ))
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ─── سه کارت بالایی ───
            _TopCardsSection(
              s: s,
              man: details?.man,
              woman: details?.woman,
              matchFraction: details?.matchFraction,
              matchPercent: details?.matchPercent,
              matchLabel: details?.matchLabel,
            ),
            SizedBox(height: 24 * s),
            // ─── نوار تب‌ها ───
            _TabsSection(s: s, active: tab, onSelect: onSelect),
            SizedBox(height: 12 * s),
            // ─── محتوای تب ───
            if (tab == 0) ...[
              for (int i = 0; i < boyRows.length; i++) ...[
                _PriorityRow(
                  s: s,
                  data: boyRows[i],
                  isGirlTab: false,
                  manName: details?.man.name ?? '',
                  womanName: details?.woman.name ?? '',
                  showHeader: i == 0,
                ),
                if (i < boyRows.length - 1) SizedBox(height: 12 * s),
              ],
            ] else if (tab == 1) ...[
              for (int i = 0; i < girlRows.length; i++) ...[
                _PriorityRow(
                  s: s,
                  data: girlRows[i],
                  isGirlTab: true,
                  manName: details?.man.name ?? '',
                  womanName: details?.woman.name ?? '',
                  showHeader: i == 0,
                ),
                if (i < girlRows.length - 1) SizedBox(height: 12 * s),
              ],
            ] else if (tab == 2)
              _ProfilesContent(
                s: s,
                profileRows: profileRows,
                manName: details?.man.name ?? '',
                womanName: details?.woman.name ?? '',
              )
            else if (tab == 3)
              _AiReportShell(s: s, child: _buildAiReport(context, s)),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildAiReport(BuildContext context, double s) {
    final CompatibilityReportData reportData;
    if (pairResponse != null) {
      reportData = buildCompatibilityReportData(pairResponse!);
    } else if (details != null) {
      reportData = buildCompatibilityReportFromDetails(details!);
    } else {
      // بدون داده‌ی جعلی — باکس‌ها حالت خالی نشان می‌دهند
      reportData = compatibilityReportEmptyData();
    }
    final CompatibilityReportData reportDataWithAi = reportData.withAiReport(
      aiReportData,
    );
    return CompatibilityReportBody(
      data: reportDataWithAi,
      s: s,
      wide: true,
      customerAId: customerAId,
      customerBId: customerBId,
      sourceCaseId: details?.sourceCaseId,
      aiReportLoading: aiReportLoading,
      aiReportError: aiReportError,
      onRetryAiReport: onRetryAiReport,
    );
  }
}

/// قاب درخشان دور محتوای تب AI — حس «تحلیل هوشمند»
class _AiReportShell extends StatelessWidget {
  const _AiReportShell({
    required this.s,
    required this.child,
    this.compact = false,
  });
  final double s;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(2.5 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 20 : 26 * s),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF7C5CFC),
            Color(0xFF06B6D4),
            Color(0xFFE879F9),
            Color(0xFF7C5CFC),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C5CFC).withValues(alpha: 0.28),
            blurRadius: compact ? 20 : 32,
            offset: Offset(0, compact ? 8 : 14),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 18 : 24 * s),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFF8F7FF),
              context.smaCard,
              Color.alphaBlend(
                const Color(0xFF06B6D4).withValues(alpha: 0.04),
                context.smaCard,
              ),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: EdgeInsets.fromLTRB(
                compact ? 10 : 12 * s,
                compact ? 10 : 12 * s,
                compact ? 10 : 12 * s,
                0,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 14 * s,
                vertical: compact ? 10 : 12 * s,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(compact ? 14 : 16 * s),
                gradient: const LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Color(0xFF1E1B4B),
                    Color(0xFF312E81),
                    Color(0xFF0E7490),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: compact ? 34 : 40 * s,
                    height: compact ? 34 : 40 * s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      size: compact ? 17 : 20 * s,
                      color: const Color(0xFFFDE68A),
                    ),
                  ),
                  SizedBox(width: compact ? 10 : 12 * s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'موتور تحلیل هوشمند',
                          style: st(
                            compact ? 13.5 : 14.5 * s,
                            FontWeight.w900,
                            Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 3 * s),
                        Text(
                          compact
                              ? 'پیشنهاد AI و تطابق عمیق'
                              : 'پیشنهاد AI · تطابق عمیق · بینش رابطه‌ای',
                          style: st(
                            compact ? 10.5 : 11 * s,
                            FontWeight.w600,
                            Colors.white.withValues(alpha: 0.72),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (!compact)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10 * s,
                        vertical: 5 * s,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFF9A8D4)],
                        ),
                      ),
                      child: Text(
                        'Neural Match',
                        style: st(
                          10.5 * s,
                          FontWeight.w900,
                          const Color(0xFF3B0764),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFF9A8D4)],
                        ),
                      ),
                      child: Text(
                        'AI',
                        style: st(10, FontWeight.w900, const Color(0xFF3B0764)),
                      ),
                    ),
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 📱 چیدمان موبایل (باریک)
// ============================================================

class _MobileContent extends StatelessWidget {
  const _MobileContent({
    required this.tab,
    required this.onSelect,
    this.details,
    this.pairResponse,
    this.aiReportLoading = false,
    this.aiReportError,
    this.aiReportData,
    this.onRetryAiReport,
    this.customerAId,
    this.customerBId,
  });
  final int tab;
  final ValueChanged<int> onSelect;
  final SmartMatchDetails? details;
  final PairAnalysisResponse? pairResponse;
  final bool aiReportLoading;
  final String? aiReportError;
  final Map<String, dynamic>? aiReportData;
  final VoidCallback? onRetryAiReport;
  final int? customerAId;
  final int? customerBId;

  @override
  Widget build(BuildContext context) {
    final d = details;
    final List<_RowData> boyRows;
    final List<_RowData> girlRows;
    if (d != null && d.boyPriorityRows.isNotEmpty) {
      final int? boyAge = _parseAgeFromMeta(d.man.meta);
      final int? girlAge = _parseAgeFromMeta(d.woman.meta);
      boyRows = List<_RowData>.generate(
        d.boyPriorityRows.length,
        (i) => _mapRowFromMap(
          context,
          d.boyPriorityRows[i],
          i,
          isGirlTab: false,
          manName: d.man.name,
          womanName: d.woman.name,
          manAge: boyAge,
          womanAge: girlAge,
        ),
      );
      girlRows = List<_RowData>.generate(
        d.girlPriorityRows.length,
        (i) => _mapRowFromMap(
          context,
          d.girlPriorityRows[i],
          i,
          isGirlTab: true,
          manName: d.man.name,
          womanName: d.woman.name,
          manAge: boyAge,
          womanAge: girlAge,
        ),
      );
    } else {
      boyRows = _rowData;
      girlRows = _rowData.map(_swapRowData).toList();
    }
    final profileRows = d != null
        ? (d.profileRows.isNotEmpty
              ? List<_ProfileCompareRowData>.generate(
                  d.profileRows.length,
                  (i) => _mapProfileRowFromMap(
                    context,
                    d.profileRows[i],
                    i,
                    manName: d.man.name,
                    womanName: d.woman.name,
                  ),
                )
              : List<_ProfileCompareRowData>.generate(
                  d.profiles.length,
                  (i) => _mapProfileRow(
                    context,
                    d.profiles[i],
                    i,
                    manName: d.man.name,
                    womanName: d.woman.name,
                  ),
                ))
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MobileTopIntro(
          womanName: details?.woman.name,
          womanPhotoUrl: details?.woman.photoUrl,
          womanMeta: details?.woman.meta,
          womanEducation: details?.woman.education,
          manName: details?.man.name,
          manPhotoUrl: details?.man.photoUrl,
          manMeta: details?.man.meta,
          manEducation: details?.man.education,
          fraction: details?.matchFraction,
          percentText: details?.matchPercent,
          matchLabel: details?.matchLabel,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: _MobileTabBar(active: tab, onSelect: onSelect),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tab == 0)
                for (var i = 0; i < boyRows.length; i++) ...[
                  _MobilePriorityCard(
                    data: boyRows[i],
                    manName: details?.man.name ?? '',
                    womanName: details?.woman.name ?? '',
                    isGirlTab: false,
                    showHeader: i == 0,
                  ),
                  const SizedBox(height: 10),
                ]
              else if (tab == 1)
                for (var i = 0; i < girlRows.length; i++) ...[
                  _MobilePriorityCard(
                    data: girlRows[i],
                    manName: details?.man.name ?? '',
                    womanName: details?.woman.name ?? '',
                    isGirlTab: true,
                    showHeader: i == 0,
                  ),
                  const SizedBox(height: 10),
                ]
              else if (tab == 2)
                _MobileProfilesContent(
                  profileRows: profileRows,
                  manName: details?.man.name ?? '',
                  womanName: details?.woman.name ?? '',
                )
              else if (tab == 3)
                _AiReportShell(
                  s: 1.0,
                  compact: true,
                  child: _buildMobileAiReport(),
                ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileAiReport() {
    final CompatibilityReportData reportData;
    if (pairResponse != null) {
      reportData = buildCompatibilityReportData(pairResponse!);
    } else if (details != null) {
      reportData = buildCompatibilityReportFromDetails(details!);
    } else {
      // بدون داده‌ی جعلی — باکس‌ها حالت خالی نشان می‌دهند
      reportData = compatibilityReportEmptyData();
    }
    final CompatibilityReportData reportDataWithAi = reportData.withAiReport(
      aiReportData,
    );
    return CompatibilityReportBody(
      data: reportDataWithAi,
      s: 1.0,
      wide: false,
      customerAId: customerAId,
      customerBId: customerBId,
      sourceCaseId: details?.sourceCaseId,
      aiReportLoading: aiReportLoading,
      aiReportError: aiReportError,
      onRetryAiReport: onRetryAiReport,
    );
  }
}

// ============================================================
// 🎴 بخش بالایی موبایل — هیرو مرتب با کارت‌های شیشه‌ای
// ============================================================

class _MobileTopIntro extends StatelessWidget {
  const _MobileTopIntro({
    this.womanName,
    this.womanPhotoUrl,
    this.womanMeta,
    this.womanEducation,
    this.manName,
    this.manPhotoUrl,
    this.manMeta,
    this.manEducation,
    this.fraction,
    this.percentText,
    this.matchLabel,
  });

  final String? womanName;
  final String? womanPhotoUrl;
  final String? womanMeta;
  final String? womanEducation;
  final String? manName;
  final String? manPhotoUrl;
  final String? manMeta;
  final String? manEducation;
  final double? fraction;
  final String? percentText;
  final String? matchLabel;

  String _fitLabelFor(double f) {
    final v = f.clamp(0.0, 1.0);
    if (v >= 0.9) return 'تناسب عالی';
    if (v >= 0.75) return 'تناسب خوب';
    if (v >= 0.6) return 'تناسب متوسط';
    if (v >= 0.45) return 'تناسب ضعیف';
    return 'تناسب ناچیز';
  }

  @override
  Widget build(BuildContext context) {
    // درصد و لیبل باید از یک fraction واحد بیایند (قبلاً درصد با 0.78
    // پیش‌فرض بود و لیبل با fraction==null → ۰ → «تناسب ناچیز»).
    final double effectiveFraction = (fraction ?? 0.78).clamp(0.0, 1.0);
    final double percent = (effectiveFraction * 100).clamp(0.0, 100.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(
              context.smaPink.withValues(alpha: 0.12),
              context.smaCard,
            ),
            Color.alphaBlend(
              context.smaPurple.withValues(alpha: 0.10),
              const Color(0xFFF8F7FF),
            ),
            Color.alphaBlend(
              const Color(0xFF06B6D4).withValues(alpha: 0.06),
              context.smaCard,
            ),
          ],
        ),
        border: Border.all(color: context.smaPurple.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: context.smaPurple.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MobilePersonCard(
                  name: womanName ?? 'سارا رضایی',
                  meta: womanMeta,
                  education: womanEducation,
                  imageUrl: womanPhotoUrl ?? kSmaWomanPhoto,
                  accent: context.smaPink,
                  soft: context.smaPinkSoft,
                  badge: 'دختر',
                  badgeBg: context.smaPinkSoft,
                  badgeFg: context.smaPinkDeep,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MobilePersonCard(
                  name: manName ?? 'آرمان محمدی',
                  meta: manMeta,
                  education: manEducation,
                  imageUrl: manPhotoUrl ?? kSmaManPhoto,
                  accent: context.smaPurple,
                  soft: context.smaPurpleSoft,
                  badge: 'پسر',
                  badgeBg: context.smaBlueSoft,
                  badgeFg: context.smaBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MobileMatchOrb(
            percent: percent,
            fraction: effectiveFraction,
            percentText: percentText,
            label: matchLabel ?? _fitLabelFor(effectiveFraction),
          ),
        ],
      ),
    );
  }
}

class _MobilePersonCard extends StatelessWidget {
  const _MobilePersonCard({
    required this.name,
    required this.imageUrl,
    required this.accent,
    required this.soft,
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    this.meta,
    this.education,
  });

  final String name;
  final String imageUrl;
  final Color accent;
  final Color soft;
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final String? meta;
  final String? education;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white.withValues(alpha: 0.96),
            soft.withValues(alpha: 0.55),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [accent, Color.lerp(accent, Colors.white, 0.35)!],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: ColoredBox(
                color: context.smaCard,
                child: imageUrl.startsWith('assets/')
                    ? SmartImage.asset(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            Icon(Icons.person_rounded, size: 26, color: accent),
                      )
                    : CachedNetImage(
                        imageUrl,
                        width: 53,
                        height: 53,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            Icon(Icons.person_rounded, size: 26, color: accent),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(badge, style: st(10, FontWeight.w800, badgeFg)),
          ),
          const SizedBox(height: 6),
          Text(
            name.trim().isEmpty ? '—' : name.trim(),
            style: st(12.5, FontWeight.w800, context.smaInk, height: 1.3),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if ((meta ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              meta!.trim(),
              style: st(10.5, FontWeight.w500, context.smaSlate, height: 1.25),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if ((education ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              education!.trim(),
              style: st(10.5, FontWeight.w700, accent, height: 1.25),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class _MobileMatchOrb extends StatelessWidget {
  const _MobileMatchOrb({
    required this.percent,
    required this.fraction,
    required this.label,
    this.percentText,
  });

  final double percent;
  final double fraction;
  final String label;
  final String? percentText;

  int get _starCount {
    final f = fraction.clamp(0.0, 1.0);
    if (f >= 0.9) return 5;
    if (f >= 0.75) return 4;
    if (f >= 0.6) return 3;
    if (f >= 0.45) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            Color(0xFF1E1B4B),
            Color(0xFF312E81),
            Color(0xFF4C1D95),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C5CFC).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF9A8D4).withValues(alpha: 0.4),
                  blurRadius: 14,
                ),
              ],
            ),
            child: CustomPaint(
              painter: _GradientRingPainter(
                fraction: fraction,
                stroke: 6,
                progressGradient: const [
                  Color(0xFFF9A8D4),
                  Color(0xFFA78BFA),
                  Color(0xFF22D3EE),
                ],
                trackColor: const Color(0x33FFFFFF),
              ),
              child: Center(
                child: Text(
                  percentText ?? '${faNum('${percent.round()}')}٪',
                  style: st(16, FontWeight.w900, Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 13,
                      color: Color(0xFFFDE68A),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'درصد تطابق هوشمند',
                      style: st(
                        11.5,
                        FontWeight.w700,
                        Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                StarRow(
                  size: 12,
                  spacing: 2,
                  color: const Color(0xFFFDE68A),
                  count: _starCount,
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF9A8D4), Color(0xFFFDE68A)],
                    ),
                  ),
                  child: Text(
                    label,
                    style: st(11, FontWeight.w800, const Color(0xFF3B0764)),
                  ),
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
// 📑 نوار تب‌های موبایل — کارت‌های آیکون‌دار + تب AI
// ============================================================

class _MobileTabBar extends StatelessWidget {
  const _MobileTabBar({required this.active, required this.onSelect});

  final int active;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <({
      String label,
      String hint,
      IconData icon,
      Color accent,
      Color soft,
      bool ai,
    })>[
      (
        label: 'اولویت\u200Cهای پسر و پاسخ دختر',
        hint: 'دیدگاه پسر',
        icon: Icons.male_rounded,
        accent: context.smaPurple,
        soft: context.smaPurpleSoft,
        ai: false,
      ),
      (
        label: 'اولویت\u200Cهای دختر و پاسخ پسر',
        hint: 'دیدگاه دختر',
        icon: Icons.female_rounded,
        accent: context.smaPink,
        soft: context.smaPinkSoft,
        ai: false,
      ),
      (
        label: 'مقایسه مشخصات فردی',
        hint: 'رو در رو',
        icon: Icons.compare_arrows_rounded,
        accent: const Color(0xFF0EA5A4),
        soft: const Color(0xFFE6F7F6),
        ai: false,
      ),
      (
        label: 'پیشنهاد AI و تحلیل تطابق',
        hint: 'هوشمند',
        icon: Icons.auto_awesome,
        accent: const Color(0xFF7C5CFC),
        soft: const Color(0xFF1E1B4B),
        ai: true,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          context.smaPurple.withValues(alpha: 0.045),
          context.smaCard,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.smaBorder),
      ),
      child: SizedBox(
        height: 62,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.zero,
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (context, i) {
            final item = items[i];
            if (item.ai) {
              return _MobileAiTabButton(
                label: item.label,
                active: active == i,
                onTap: () => onSelect(i),
              );
            }
            return _MobileTabButton(
              label: item.label,
              hint: item.hint,
              icon: item.icon,
              active: active == i,
              accent: item.accent,
              soft: item.soft,
              onTap: () => onSelect(i),
            );
          },
        ),
      ),
    );
  }
}

class _MobileTabButton extends StatelessWidget {
  const _MobileTabButton({
    required this.label,
    required this.hint,
    required this.icon,
    required this.active,
    required this.onTap,
    required this.accent,
    required this.soft,
  });

  final String label;
  final String hint;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final Color accent;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: active ? soft : context.smaCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? accent.withValues(alpha: 0.45) : context.smaBorder,
              width: active ? 1.4 : 1,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.16),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active
                      ? LinearGradient(
                          colors: [
                            accent,
                            Color.lerp(accent, Colors.white, 0.3)!,
                          ],
                        )
                      : null,
                  color: active ? null : soft,
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: active ? Colors.white : accent,
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hint,
                      style: st(
                        10,
                        FontWeight.w700,
                        active ? accent : context.smaSlateLight,
                        height: 1.1,
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: st(
                        11.5,
                        active ? FontWeight.w800 : FontWeight.w600,
                        active ? context.smaInk : context.smaSlate,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileAiTabButton extends StatelessWidget {
  const _MobileAiTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              colors: active
                  ? const [
                      Color(0xFF5B21B6),
                      Color(0xFF0E7490),
                      Color(0xFF9D174D),
                    ]
                  : const [
                      Color(0xFF1E1B4B),
                      Color(0xFF164E63),
                      Color(0xFF4A044E),
                    ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: Color(0xFFFDE68A),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFF9A8D4)],
                        ),
                      ),
                      child: Text(
                        'AI Smart',
                        style: st(9, FontWeight.w900, const Color(0xFF3B0764)),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      style: st(11.5, FontWeight.w800, Colors.white, height: 1.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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
// 🗂 کارت اولویت موبایل — گفتگوی دو حباب
// ============================================================

class _MobilePriorityCard extends StatelessWidget {
  const _MobilePriorityCard({
    required this.data,
    this.manName = '',
    this.womanName = '',
    this.isGirlTab = false,
    this.showHeader = false,
  });
  final _RowData data;
  final String manName;
  final String womanName;
  final bool isGirlTab;

  /// هدر «اولویت ... / پاسخ ...» فقط در کارت اول (مثل حالت دسکتاپ)
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final String boyLabel = manName.trim().isEmpty ? 'پسر' : manName.trim();
    final String girlLabel = womanName.trim().isEmpty
        ? 'دختر'
        : womanName.trim();
    final String priLabel = isGirlTab ? girlLabel : boyLabel;
    final String ansLabel = isGirlTab ? boyLabel : girlLabel;
    final Color ownerAccent = isGirlTab ? context.smaPink : context.smaPurple;
    final Color ownerSoft = isGirlTab
        ? context.smaPinkSoft
        : context.smaPurpleSoft;
    final Color answerAccent = isGirlTab ? context.smaPurple : context.smaPink;
    final Color answerSoft = isGirlTab
        ? context.smaPurpleSoft
        : context.smaPinkSoft;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(ownerSoft.withValues(alpha: 0.55), context.smaCard),
            context.smaCard,
          ],
        ),
        border: Border.all(color: ownerAccent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: ownerAccent.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ownerAccent,
                ),
                child: Text(
                  data.num,
                  style: st(11, FontWeight.w800, Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: ownerSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: ownerAccent.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  data.title,
                  style: st(12.5, FontWeight.w800, ownerAccent, height: 1.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DialogueBubble(
            s: 1,
            accent: ownerAccent,
            soft: ownerSoft,
            icon: isGirlTab ? Icons.female_rounded : Icons.male_rounded,
            caption: 'اولویت $priLabel',
            showCaption: showHeader,
            body: data.prioritySentence.isNotEmpty
                ? data.prioritySentence
                : data.boyPriority,
            alignEnd: false,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Row(
              children: [
                Icon(Icons.south_rounded, size: 14, color: Color(0xFF94A3B8)),
                SizedBox(width: 4),
                Text(
                  'سنجش پاسخ',
                  style: TextStyle(
                    fontFamily: kFont,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          _DialogueBubble(
            s: 1,
            accent: answerAccent,
            soft: answerSoft,
            icon: isGirlTab ? Icons.male_rounded : Icons.female_rounded,
            caption: 'پاسخ $ansLabel',
            showCaption: showHeader,
            body: data.answerSentence.isNotEmpty
                ? data.answerSentence
                : data.girlAnswer1,
            alignEnd: true,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.smaCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.smaBorder),
              boxShadow: [
                BoxShadow(
                  color: data.ringColor.withValues(alpha: 0.10),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  'میزان تطابق',
                  style: st(11, FontWeight.w700, context.smaSlateLight),
                ),
                const Spacer(),
                if (data.isNoCondition ||
                    data.isEmptyAnswer ||
                    data.percent == '—')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.smaSlateLight.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      data.isNoCondition ? 'فرقی نمی\u200Cکند' : 'بدون پاسخ',
                      style: st(11, FontWeight.w700, context.smaSlate),
                    ),
                  )
                else ...[
                  MatchBadge(
                    label: data.importanceLabel,
                    bg: data.importanceBg,
                    fg: data.importanceFg,
                    height: 24,
                    fontSize: 10.5,
                  ),
                  const SizedBox(width: 10),
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: data.ringColor.withValues(alpha: 0.25),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: MatchRing(
                      fraction: data.fraction,
                      value: data.percent,
                      color: data.ringColor,
                      size: 52,
                      stroke: 5,
                      valueSize: 13,
                    ),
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

// ============================================================
// 🃏 سه کارت بالایی (دسکتاپ)
// ============================================================

class _TopCardsSection extends StatelessWidget {
  const _TopCardsSection({
    required this.s,
    this.man,
    this.woman,
    this.matchFraction,
    this.matchPercent,
    this.matchLabel,
  });
  final double s;
  final SmartMatchPerson? man;
  final SmartMatchPerson? woman;
  final double? matchFraction;
  final String? matchPercent;
  final String? matchLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double inset = 48 * s;
        final double gap = 18 * s;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Container(
            width: w,
            constraints: BoxConstraints(minHeight: 210 * s),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28 * s),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color.alphaBlend(
                    context.smaPink.withValues(alpha: 0.10),
                    context.smaCard,
                  ),
                  Color.alphaBlend(
                    context.smaPurple.withValues(alpha: 0.08),
                    const Color(0xFFF8F7FF),
                  ),
                  Color.alphaBlend(
                    const Color(0xFF06B6D4).withValues(alpha: 0.07),
                    context.smaCard,
                  ),
                ],
              ),
              border: Border.all(
                color: context.smaPurple.withValues(alpha: 0.12),
              ),
              boxShadow: [
                BoxShadow(
                  color: context.smaPurple.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            padding: EdgeInsets.all(12 * s),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _WomanCard(
                      s: s,
                      name: woman?.name,
                      meta: woman?.meta,
                      job: woman?.job,
                      education: woman?.education,
                      photoUrl: woman?.photoUrl,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    flex: 4,
                    child: _MatchCard(
                      s: s,
                      fraction: matchFraction,
                      percent: matchPercent,
                      label: matchLabel,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    flex: 5,
                    child: _ManCard(
                      s: s,
                      name: man?.name,
                      meta: man?.meta,
                      job: man?.job,
                      education: man?.education,
                      photoUrl: man?.photoUrl,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// 👤 کارت مرد (دسکتاپ)
// ============================================================

class _ManCard extends StatelessWidget {
  const _ManCard({
    required this.s,
    this.name,
    this.meta,
    this.job,
    this.education,
    this.photoUrl,
  });
  final double s;
  final String? name;
  final String? meta;
  final String? job;
  final String? education;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final double photoSize = 92 * s;
    return _HeroPersonCard(
      s: s,
      accent: context.smaPurple,
      soft: context.smaPurpleSoft,
      badgeLabel: 'پسر',
      badgeBg: context.smaBlueSoft,
      badgeFg: context.smaBlue,
      name: name ?? 'آرمان محمدی',
      meta: meta ?? '۳۲ ساله  |  تهران',
      education: education,
      photoUrl: photoUrl ?? kSmaManPhoto,
      photoSize: photoSize,
      avatarOnStart: true,
      fallbackGradient: [context.smaPurple, context.smaPurpleDeep],
    );
  }
}

/// کارت شیشه‌ای پروفایل با هاله رنگی و حلقه دور آواتار
class _HeroPersonCard extends StatelessWidget {
  const _HeroPersonCard({
    required this.s,
    required this.accent,
    required this.soft,
    required this.badgeLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.name,
    required this.meta,
    required this.photoUrl,
    required this.photoSize,
    required this.avatarOnStart,
    required this.fallbackGradient,
    this.education,
  });

  final double s;
  final Color accent;
  final Color soft;
  final String badgeLabel;
  final Color badgeBg;
  final Color badgeFg;
  final String name;
  final String meta;
  final String? education;
  final String photoUrl;
  final double photoSize;
  final bool avatarOnStart;
  final List<Color> fallbackGradient;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      padding: EdgeInsets.all(3.5 * s),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [accent, Color.lerp(accent, Colors.white, 0.35)!],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: MatchAvatar(
        imageUrl: photoUrl,
        fallbackIcon: Icons.person,
        fallbackGradient: fallbackGradient,
        size: photoSize,
      ),
    );

    final textCol = Expanded(
      child: Column(
        crossAxisAlignment:
            avatarOnStart ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          MatchBadge(
            label: badgeLabel,
            bg: badgeBg,
            fg: badgeFg,
            height: 24 * s,
            fontSize: 11,
          ),
          SizedBox(height: 8 * s),
          Text(
            name,
            style: st(20 * s, FontWeight.w800, context.smaInk, height: 1.25),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: avatarOnStart ? TextAlign.right : TextAlign.left,
          ),
          SizedBox(height: 5 * s),
          Text(
            meta,
            style: st(13.5 * s, FontWeight.w500, context.smaSlate, height: 1.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if ((education ?? '').trim().isNotEmpty) ...[
            SizedBox(height: 3 * s),
            Text(
              education!,
              style: st(
                13.5 * s,
                FontWeight.w700,
                accent.withValues(alpha: 0.85),
                height: 1.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    return Container(
      padding: EdgeInsets.all(14 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20 * s),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white.withValues(alpha: 0.95),
            soft.withValues(alpha: 0.55),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.28), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: avatarOnStart
            ? [avatar, SizedBox(width: 14 * s), textCol]
            : [textCol, SizedBox(width: 14 * s), avatar],
      ),
    );
  }
}

// ============================================================
// 👩 کارت زن (دسکتاپ)
// ============================================================

class _WomanCard extends StatelessWidget {
  const _WomanCard({
    required this.s,
    this.name,
    this.meta,
    this.job,
    this.education,
    this.photoUrl,
  });
  final double s;
  final String? name;
  final String? meta;
  final String? job;
  final String? education;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final double photoSize = 92 * s;
    return _HeroPersonCard(
      s: s,
      accent: context.smaPink,
      soft: context.smaPinkSoft,
      badgeLabel: 'دختر',
      badgeBg: context.smaPinkSoft,
      badgeFg: context.smaPinkDeep,
      name: name ?? 'سارا رضایی',
      meta: meta ?? '۲۹ ساله  |  تهران',
      education: education,
      photoUrl: photoUrl ?? kSmaWomanPhoto,
      photoSize: photoSize,
      avatarOnStart: false,
      fallbackGradient: [context.smaPink, context.smaPinkDeep],
    );
  }
}

// ============================================================
// 💍 کارت درصد تطابق (دسکتاپ)
// ============================================================

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.s, this.fraction, this.percent, this.label});
  final double s;
  final double? fraction;
  final String? percent;
  final String? label;

  /// هم‌تراز با رینگ/درصد پیش‌فرض (۰.۷۸) — قبلاً `fraction ?? 0` لیبل
  /// «تناسب ناچیز» می‌داد در حالی که درصد «۷۸٪» نشان داده می‌شد.
  double get _effectiveFraction => (fraction ?? 0.78).clamp(0.0, 1.0);

  /// تعداد ستاره بر اساس درصد تطابق (۱ تا ۵)
  int get _starCount {
    final f = _effectiveFraction;
    if (f >= 0.9) return 5;
    if (f >= 0.75) return 4;
    if (f >= 0.6) return 3;
    if (f >= 0.45) return 2;
    return 1;
  }

  /// برچسب تناسب بر اساس درصد تطابق
  String get _fitLabel {
    final f = _effectiveFraction;
    if (f >= 0.9) return 'تناسب عالی';
    if (f >= 0.75) return 'تناسب خوب';
    if (f >= 0.6) return 'تناسب متوسط';
    if (f >= 0.45) return 'تناسب ضعیف';
    return 'تناسب ناچیز';
  }

  @override
  Widget build(BuildContext context) {
    final double ringSize = 84 * s;
    final Color starColor = _effectiveFraction >= 0.6
        ? const Color(0xFFFDE68A)
        : context.smaOrange;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20 * s),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1E1B4B),
            Color(0xFF312E81),
            Color(0xFF4C1D95),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C5CFC).withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20 * s),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: -24 * s,
              right: -16 * s,
              child: Container(
                width: 70 * s,
                height: 70 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE879F9).withValues(alpha: 0.22),
                ),
              ),
            ),
            Positioned(
              bottom: -18 * s,
              left: -12 * s,
              child: Container(
                width: 64 * s,
                height: 64 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.22),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(vertical: 10 * s, horizontal: 8 * s),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 12 * s,
                            color: const Color(0xFFFDE68A),
                          ),
                          SizedBox(width: 4 * s),
                          Text(
                            'درصد تطابق هوشمند',
                            style: st(
                              10.5 * s,
                              FontWeight.w700,
                              Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6 * s),
                      Container(
                        padding: EdgeInsets.all(4 * s),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF9A8D4)
                                  .withValues(alpha: 0.4),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: _GradientRing(
                          size: ringSize,
                          fraction: fraction ?? 0.78,
                          child: Text(
                            percent ?? '۷۸٪',
                            textAlign: TextAlign.center,
                            style: st(
                              24 * s,
                              FontWeight.w900,
                              Colors.white,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 5 * s),
                      StarRow(
                        size: 11 * s,
                        spacing: 2,
                        color: starColor,
                        count: _starCount,
                      ),
                      SizedBox(height: 6 * s),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10 * s,
                          vertical: 4 * s,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF9A8D4), Color(0xFFFDE68A)],
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 11 * s,
                              color: const Color(0xFF4C1D95),
                            ),
                            SizedBox(width: 4 * s),
                            Text(
                              label ?? _fitLabel,
                              style: st(
                                10.5 * s,
                                FontWeight.w800,
                                const Color(0xFF3B0764),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

// ============================================================
// 🌈 حلقه درصد با گرادیان (صورتی → بنفش)
// ============================================================

class _GradientRing extends StatelessWidget {
  const _GradientRing({
    required this.size,
    required this.fraction,
    required this.child,
  });

  final double size;
  final double fraction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _GradientRingPainter(
              fraction: fraction,
              stroke: size * 0.11,
              progressGradient: const [
                Color(0xFFF9A8D4),
                Color(0xFFA78BFA),
                Color(0xFF22D3EE),
              ],
              trackColor: const Color(0x33FFFFFF),
            ),
          ),
          Center(child: child),
        ],
      ),
    );
  }
}

class _GradientRingPainter extends CustomPainter {
  _GradientRingPainter({
    required this.fraction,
    required this.stroke,
    required this.progressGradient,
    required this.trackColor,
  });

  final double fraction;
  final double stroke;
  final List<Color> progressGradient;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double radius = (size.width - stroke) / 2;
    final Rect rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
    const double startAngle = -math.pi / 2;

    // Track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(cx, cy), radius, trackPaint);

    // Progress
    final shader = SweepGradient(
      startAngle: startAngle,
      endAngle: startAngle + math.pi * 2,
      colors: progressGradient,
    ).createShader(rect);

    final progressPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      startAngle,
      math.pi * 2 * fraction.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GradientRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.stroke != stroke ||
      oldDelegate.trackColor != trackColor;
}

// ============================================================
// 📋 نوار تب‌ها (دسکتاپ) — کارت‌های شناور + تب AI درخشان
// ============================================================

class _TabsSection extends StatelessWidget {
  const _TabsSection({
    required this.s,
    required this.active,
    required this.onSelect,
  });
  final double s;
  final int active;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(8 * s),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          context.smaPurple.withValues(alpha: 0.04),
          context.smaCard,
        ),
        borderRadius: BorderRadius.circular(22 * s),
        border: Border.all(
          color: context.smaBorder.withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: _CreativeTabChip(
              s: s,
              active: active == 0,
              onTap: () => onSelect(0),
              icon: Icons.male_rounded,
              accent: context.smaPurple,
              soft: context.smaPurpleSoft,
              label: 'اولویت\u200Cهای پسر و پاسخ دختر',
              hint: 'دیدگاه پسر',
            ),
          ),
          SizedBox(width: 8 * s),
          Expanded(
            flex: 5,
            child: _CreativeTabChip(
              s: s,
              active: active == 1,
              onTap: () => onSelect(1),
              icon: Icons.female_rounded,
              accent: context.smaPink,
              soft: context.smaPinkSoft,
              label: 'اولویت\u200Cهای دختر و پاسخ پسر',
              hint: 'دیدگاه دختر',
            ),
          ),
          SizedBox(width: 8 * s),
          Expanded(
            flex: 5,
            child: _CreativeTabChip(
              s: s,
              active: active == 2,
              onTap: () => onSelect(2),
              icon: Icons.compare_arrows_rounded,
              accent: const Color(0xFF0EA5A4),
              soft: const Color(0xFFE6F7F6),
              label: 'مقایسه مشخصات فردی',
              hint: 'رو در رو',
            ),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            flex: 6,
            child: _AiGlowTab(
              s: s,
              active: active == 3,
              onTap: () => onSelect(3),
              label: 'پیشنهاد AI و تحلیل تطابق',
            ),
          ),
        ],
      ),
    );
  }
}

/// تب‌های ۱–۳: چیپ‌های کارت‌مانند با آیکون رنگی و نوار فعال
class _CreativeTabChip extends StatelessWidget {
  const _CreativeTabChip({
    required this.s,
    required this.active,
    required this.onTap,
    required this.icon,
    required this.accent,
    required this.soft,
    required this.label,
    required this.hint,
  });

  final double s;
  final bool active;
  final VoidCallback onTap;
  final IconData icon;
  final Color accent;
  final Color soft;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16 * s),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 68 * s,
          padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 8 * s),
          decoration: BoxDecoration(
            color: active ? soft : context.smaCard,
            borderRadius: BorderRadius.circular(16 * s),
            border: Border.all(
              color: active ? accent.withValues(alpha: 0.45) : context.smaBorder,
              width: active ? 1.6 : 1,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 40 * s,
                height: 40 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active
                      ? LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            accent,
                            Color.lerp(accent, Colors.white, 0.25)!,
                          ],
                        )
                      : null,
                  color: active ? null : soft,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  size: 20 * s,
                  color: active ? Colors.white : accent,
                ),
              ),
              SizedBox(width: 10 * s),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hint,
                      style: st(
                        10.5 * s,
                        FontWeight.w600,
                        active ? accent : context.smaSlateLight,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3 * s),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        label,
                        style: st(
                          12.5 * s,
                          active ? FontWeight.w800 : FontWeight.w600,
                          active ? context.smaInk : context.smaSlate,
                          height: 1.25,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// تب ۴: درخشش گرادیانی و انیمیشن — کاملاً متمایز از بقیه
class _AiGlowTab extends StatefulWidget {
  const _AiGlowTab({
    required this.s,
    required this.active,
    required this.onTap,
    required this.label,
  });

  final double s;
  final bool active;
  final VoidCallback onTap;
  final String label;

  @override
  State<_AiGlowTab> createState() => _AiGlowTabState();
}

class _AiGlowTabState extends State<_AiGlowTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  static const List<Color> _aiColors = [
    Color(0xFF7C5CFC),
    Color(0xFF06B6D4),
    Color(0xFFE879F9),
    Color(0xFF7C5CFC),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double s = widget.s;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final double t = _ctrl.value;
        final Alignment begin = Alignment(
          math.cos(t * math.pi * 2),
          math.sin(t * math.pi * 2),
        );
        final Alignment end = Alignment(-begin.x, -begin.y);
        final List<Color> sweep = [
          Color.lerp(_aiColors[0], _aiColors[1], t)!,
          Color.lerp(_aiColors[1], _aiColors[2], t)!,
          Color.lerp(_aiColors[2], _aiColors[0], (t + 0.35) % 1)!,
        ];

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(18 * s),
            child: Container(
              height: 68 * s,
              padding: EdgeInsets.all(2.2 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18 * s),
                gradient: LinearGradient(
                  begin: begin,
                  end: end,
                  colors: sweep,
                ),
                boxShadow: [
                  BoxShadow(
                    color: sweep[1].withValues(
                      alpha: widget.active ? 0.45 : 0.28,
                    ),
                    blurRadius: widget.active ? 22 : 14,
                    spreadRadius: widget.active ? 1 : 0,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12 * s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16 * s),
                  gradient: widget.active
                      ? LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            const Color(0xFF5B21B6),
                            const Color(0xFF0E7490),
                            const Color(0xFF9D174D),
                          ],
                        )
                      : LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            const Color(0xFF1E1B4B),
                            const Color(0xFF164E63),
                            const Color(0xFF4A044E),
                          ],
                        ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38 * s,
                      height: 38 * s,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 18 * s,
                            color: Colors.white,
                          ),
                          Positioned(
                            top: 6 * s,
                            left: 7 * s,
                            child: Icon(
                              Icons.star_rounded,
                              size: 9 * s,
                              color: const Color(0xFFFDE68A).withValues(
                                alpha: 0.55 + 0.45 * math.sin(t * math.pi * 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 10 * s),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7 * s,
                                  vertical: 2 * s,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFDE68A),
                                      Color(0xFFF9A8D4),
                                    ],
                                  ),
                                ),
                                child: Text(
                                  'AI Smart',
                                  style: st(
                                    9.5 * s,
                                    FontWeight.w800,
                                    const Color(0xFF3B0764),
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              SizedBox(width: 6 * s),
                              Icon(
                                Icons.bolt_rounded,
                                size: 14 * s,
                                color: const Color(0xFFFDE68A),
                              ),
                            ],
                          ),
                          SizedBox(height: 4 * s),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              widget.label,
                              style: st(
                                12.5 * s,
                                FontWeight.w800,
                                Colors.white,
                                height: 1.2,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// 👥 محتوای تب «مشخصات فردی» (جدول مشخصات — دسکتاپ)
// ============================================================

class _ProfilesContent extends StatelessWidget {
  const _ProfilesContent({
    required this.s,
    this.profileRows,
    this.manName = '',
    this.womanName = '',
  });
  final double s;
  final List<_ProfileCompareRowData>? profileRows;
  final String manName;
  final String womanName;

  @override
  Widget build(BuildContext context) {
    final List<_ProfileCompareRowData> rows =
        profileRows ?? _profileCompareRows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          _ProfileCompareRow(
            s: s,
            data: rows[i],
            manName: manName,
            womanName: womanName,
            showHeader: i == 0,
          ),
          if (i < rows.length - 1) SizedBox(height: 10 * s),
        ],
      ],
    );
  }
}

// ============================================================
// 🧾 ردیف جدول مشخصات (مشخصه | سارا | آرمان | وضعیت)
// ============================================================

class _ProfileCompareRow extends StatelessWidget {
  const _ProfileCompareRow({
    required this.s,
    required this.data,
    this.manName = '',
    this.womanName = '',
    this.showHeader = false,
  });
  final double s;
  final _ProfileCompareRowData data;
  final String manName;
  final String womanName;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final String girlLabel = womanName.trim().isEmpty
        ? 'دختر'
        : womanName.trim();
    final String boyLabel = manName.trim().isEmpty ? 'پسر' : manName.trim();
    final bool same = data.status.contains('یکسان');
    final bool close = data.status.contains('شباهت');

    return Container(
      constraints: BoxConstraints(minHeight: 108 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20 * s),
        color: context.smaCard,
        border: Border.all(
          color: same
              ? context.smaGreen.withValues(alpha: 0.35)
              : close
                  ? context.smaPurple.withValues(alpha: 0.28)
                  : context.smaBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: (same ? context.smaGreen : context.smaPurple)
                .withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20 * s),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // طرف دختر
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14 * s,
                    vertical: 14 * s,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        context.smaPinkSoft.withValues(alpha: 0.85),
                        context.smaPinkSoft.withValues(alpha: 0.25),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      _numberBadge(
                        label: data.num,
                        bg: context.smaPinkSoft,
                        fg: context.smaPinkDeep,
                        size: 30 * s,
                      ),
                      SizedBox(width: 10 * s),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showHeader) ...[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.female_rounded,
                                    size: 14 * s,
                                    color: context.smaPink,
                                  ),
                                  SizedBox(width: 4 * s),
                                  Text(
                                    girlLabel,
                                    style: st(
                                      12 * s,
                                      FontWeight.w700,
                                      context.smaPink,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6 * s),
                            ],
                            Text(
                              data.girlValue,
                              style: st(
                                15.5 * s,
                                FontWeight.w800,
                                context.smaInk,
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // مرکز VS
              SizedBox(
                width: 150 * s,
                child: Container(
                  color: Color.alphaBlend(
                    context.smaPurple.withValues(alpha: 0.03),
                    context.smaCard,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 8 * s,
                    vertical: 10 * s,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (showHeader) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              data.sectionIcon,
                              size: 12 * s,
                              color: context.smaSlateLight,
                            ),
                            SizedBox(width: 4 * s),
                            Text(
                              'عنوان',
                              style: st(
                                10.5 * s,
                                FontWeight.w500,
                                context.smaSlateLight,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6 * s),
                      ],
                      Text(
                        data.title,
                        textAlign: TextAlign.center,
                        style: st(
                          14 * s,
                          FontWeight.w800,
                          context.smaInk,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 8 * s),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12 * s,
                          vertical: 4 * s,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: same
                                ? [
                                    context.smaGreen,
                                    Color.lerp(
                                      context.smaGreen,
                                      Colors.teal,
                                      0.3,
                                    )!,
                                  ]
                                : close
                                    ? [
                                        context.smaPurple,
                                        const Color(0xFF06B6D4),
                                      ]
                                    : [
                                        context.smaOrange,
                                        context.smaPink,
                                      ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (same
                                      ? context.smaGreen
                                      : close
                                          ? context.smaPurple
                                          : context.smaOrange)
                                  .withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'VS',
                          style: st(
                            11 * s,
                            FontWeight.w900,
                            Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      SizedBox(height: 6 * s),
                      Text(
                        data.status,
                        textAlign: TextAlign.center,
                        style: st(
                          10.5 * s,
                          FontWeight.w700,
                          data.statusFg,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              // طرف پسر
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14 * s,
                    vertical: 14 * s,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        context.smaPurpleSoft.withValues(alpha: 0.85),
                        context.smaPurpleSoft.withValues(alpha: 0.25),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (showHeader) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              boyLabel,
                              style: st(
                                12 * s,
                                FontWeight.w700,
                                context.smaPurple,
                              ),
                            ),
                            SizedBox(width: 4 * s),
                            Icon(
                              Icons.male_rounded,
                              size: 14 * s,
                              color: context.smaPurple,
                            ),
                          ],
                        ),
                        SizedBox(height: 6 * s),
                      ],
                      Text(
                        data.boyValue,
                        textAlign: TextAlign.left,
                        style: st(
                          15.5 * s,
                          FontWeight.w800,
                          context.smaInk,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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
// 📦 داده‌های جدول مشخصات
// ============================================================

class _ProfileCompareRowData {
  const _ProfileCompareRowData({
    required this.num,
    required this.section,
    required this.sectionIcon,
    required this.title,
    required this.girlValue,
    required this.boyValue,
    required this.status,
    required this.statusIcon,
    required this.statusBg,
    required this.statusFg,
  });

  final String num;
  final String section;
  final IconData sectionIcon;
  final String title;
  final String girlValue;
  final String boyValue;
  final String status;
  final IconData statusIcon;
  final Color statusBg;
  final Color statusFg;
}

final List<_ProfileCompareRowData> _profileCompareRows = [
  // ── اطلاعات پایه ──
  _ProfileCompareRowData(
    num: '۱',
    section: 'اطلاعات پایه',
    sectionIcon: Icons.badge_outlined,
    title: 'سن',
    girlValue: '۲۹ ساله',
    boyValue: '۳۲ ساله',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  _ProfileCompareRowData(
    num: '۲',
    section: 'اطلاعات پایه',
    sectionIcon: Icons.badge_outlined,
    title: 'قد',
    girlValue: '۱۶۵ سانتی‌متر',
    boyValue: '۱۷۸ سانتی‌متر',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  _ProfileCompareRowData(
    num: '۳',
    section: 'اطلاعات پایه',
    sectionIcon: Icons.badge_outlined,
    title: 'وزن',
    girlValue: '۵۸ کیلوگرم',
    boyValue: '۷۵ کیلوگرم',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  _ProfileCompareRowData(
    num: '۴',
    section: 'اطلاعات پایه',
    sectionIcon: Icons.badge_outlined,
    title: 'محل سکونت',
    girlValue: 'تهران - موسسه ۲',
    boyValue: 'تهران',
    status: 'شباهت نسبی',
    statusIcon: Icons.adjust,
    statusBg: kPurpleSoft,
    statusFg: kPurple,
  ),
  _ProfileCompareRowData(
    num: '۵',
    section: 'اطلاعات پایه',
    sectionIcon: Icons.badge_outlined,
    title: 'وضعیت تأهل',
    girlValue: 'مجرد',
    boyValue: 'مجرد',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  // ── ظاهری ──
  _ProfileCompareRowData(
    num: '۶',
    section: 'ظاهری',
    sectionIcon: Icons.face_retouching_natural_outlined,
    title: 'رنگ پوست',
    girlValue: 'گندمی',
    boyValue: 'گندمی',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۷',
    section: 'ظاهری',
    sectionIcon: Icons.face_retouching_natural_outlined,
    title: 'رنگ چشم',
    girlValue: 'قهوه‌ای',
    boyValue: 'قهوه‌ای',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۸',
    section: 'ظاهری',
    sectionIcon: Icons.face_retouching_natural_outlined,
    title: 'رنگ مو',
    girlValue: 'قهوه‌ای',
    boyValue: 'قهوه‌ای تیره',
    status: 'شباهت نسبی',
    statusIcon: Icons.adjust,
    statusBg: kPurpleSoft,
    statusFg: kPurple,
  ),
  _ProfileCompareRowData(
    num: '۹',
    section: 'ظاهری',
    sectionIcon: Icons.face_retouching_natural_outlined,
    title: 'آراستگی',
    girlValue: 'حجاب - چادر',
    boyValue: 'ریش کوتاه',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  // ── تحصیلات ──
  _ProfileCompareRowData(
    num: '۱۰',
    section: 'تحصیلات',
    sectionIcon: Icons.school_outlined,
    title: 'مقطع تحصیلی',
    girlValue: 'فوق لیسانس',
    boyValue: 'فوق لیسانس',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۱',
    section: 'تحصیلات',
    sectionIcon: Icons.school_outlined,
    title: 'رشته',
    girlValue: 'معماری',
    boyValue: 'مهندسی نرم‌افزار',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۲',
    section: 'تحصیلات',
    sectionIcon: Icons.school_outlined,
    title: 'دانشگاه',
    girlValue: 'دانشگاه تهران',
    boyValue: 'دانشگاه صنعتی شریف',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  // ── شغل ──
  _ProfileCompareRowData(
    num: '۱۳',
    section: 'شغل',
    sectionIcon: Icons.business_center_outlined,
    title: 'عنوان شغل',
    girlValue: 'مهندس معمار',
    boyValue: 'مهندس نرم‌افزار',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۴',
    section: 'شغل',
    sectionIcon: Icons.business_center_outlined,
    title: 'وضعیت شغلی',
    girlValue: 'شاغل',
    boyValue: 'شاغل',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  // ── سبک زندگی ──
  _ProfileCompareRowData(
    num: '۱۵',
    section: 'سبک زندگی',
    sectionIcon: Icons.home_outlined,
    title: 'مذهب',
    girlValue: 'مسلمان شیعه',
    boyValue: 'مسلمان شیعه',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۶',
    section: 'سبک زندگی',
    sectionIcon: Icons.home_outlined,
    title: 'سبک زندگی',
    girlValue: 'مذهبی، خانواده‌محور',
    boyValue: 'مذهبی، خانواده‌محور',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۷',
    section: 'سبک زندگی',
    sectionIcon: Icons.home_outlined,
    title: 'تفریحات',
    girlValue: 'کتاب‌خوانی، طبیعت‌گردی',
    boyValue: 'مطالعه، ورزش',
    status: 'شباهت نسبی',
    statusIcon: Icons.adjust,
    statusBg: kPurpleSoft,
    statusFg: kPurple,
  ),
  // ── خانواده ──
  _ProfileCompareRowData(
    num: '۱۸',
    section: 'خانواده',
    sectionIcon: Icons.family_restroom_rounded,
    title: 'وضعیت خانواده',
    girlValue: 'مذهبی',
    boyValue: 'مذهبی',
    status: 'یکسان',
    statusIcon: Icons.check_circle_outline,
    statusBg: kGreenSoft,
    statusFg: kGreenDeep,
  ),
  _ProfileCompareRowData(
    num: '۱۹',
    section: 'خانواده',
    sectionIcon: Icons.family_restroom_rounded,
    title: 'جایگاه در خانواده',
    girlValue: 'فرزند دوم',
    boyValue: 'فرزند اول',
    status: 'متفاوت',
    statusIcon: Icons.info_outline,
    statusBg: kOrangeSoft,
    statusFg: kOrangeDeep,
  ),
  // ── ارزش‌ها و اهداف ──
  _ProfileCompareRowData(
    num: '۲۰',
    section: 'ارزش‌ها و اهداف',
    sectionIcon: Icons.favorite_outline_rounded,
    title: 'ارزش‌های اصلی',
    girlValue: 'خانواده، ایمان',
    boyValue: 'خانواده، صداقت',
    status: 'شباهت نسبی',
    statusIcon: Icons.adjust,
    statusBg: kPurpleSoft,
    statusFg: kPurple,
  ),
  _ProfileCompareRowData(
    num: '۲۱',
    section: 'ارزش‌ها و اهداف',
    sectionIcon: Icons.favorite_outline_rounded,
    title: 'اهداف زندگی',
    girlValue: 'تشکیل خانواده پایدار',
    boyValue: 'استقلال مالی و تشکیل خانواده',
    status: 'شباهت نسبی',
    statusIcon: Icons.adjust,
    statusBg: kPurpleSoft,
    statusFg: kPurple,
  ),
];

// ============================================================
// 📱 محتوای تب مشخصات فردی (موبایل)
// ============================================================

class _MobileProfilesContent extends StatelessWidget {
  const _MobileProfilesContent({
    this.profileRows,
    this.manName = '',
    this.womanName = '',
  });
  final List<_ProfileCompareRowData>? profileRows;
  final String manName;
  final String womanName;

  @override
  Widget build(BuildContext context) {
    final List<_ProfileCompareRowData> rows =
        profileRows ?? _profileCompareRows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          _MobileProfileCompareCard(
            data: rows[i],
            manName: manName,
            womanName: womanName,
            showHeader: i == 0,
          ),
          if (i < rows.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MobileProfileCompareCard extends StatelessWidget {
  const _MobileProfileCompareCard({
    required this.data,
    this.manName = '',
    this.womanName = '',
    this.showHeader = false,
  });
  final _ProfileCompareRowData data;
  final String manName;
  final String womanName;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final String girlLabel = womanName.trim().isEmpty
        ? 'دختر'
        : womanName.trim();
    final String boyLabel = manName.trim().isEmpty ? 'پسر' : manName.trim();
    final bool same = data.status.contains('یکسان');
    final bool close = data.status.contains('شباهت');
    final Color edge = same
        ? context.smaGreen
        : close
            ? context.smaPurple
            : context.smaOrange;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white,
            Color.alphaBlend(edge.withValues(alpha: 0.05), Colors.white),
          ],
        ),
        border: Border.all(color: edge.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: edge.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _numberBadge(
                label: data.num,
                bg: softColor(edge),
                fg: edge,
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: st(13.5, FontWeight.w800, context.smaInk),
                    ),
                    if (showHeader) ...[
                      const SizedBox(height: 2),
                      Text(
                        data.section,
                        style: st(10.5, FontWeight.w500, context.smaSlateLight),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    colors: same
                        ? [context.smaGreen, const Color(0xFF14B8A6)]
                        : close
                            ? [context.smaPurple, const Color(0xFF06B6D4)]
                            : [context.smaOrange, context.smaPink],
                  ),
                ),
                child: Text(
                  'VS',
                  style: st(10, FontWeight.w900, Colors.white, letterSpacing: 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _mobileVsSide(
                  context: context,
                  label: girlLabel,
                  value: data.girlValue,
                  soft: context.smaPinkSoft,
                  accent: context.smaPink,
                  showLabel: true,
                  alignEnd: false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _mobileVsSide(
                  context: context,
                  label: boyLabel,
                  value: data.boyValue,
                  soft: context.smaPurpleSoft,
                  accent: context.smaPurple,
                  showLabel: true,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: data.statusBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                data.status,
                style: st(11, FontWeight.w800, data.statusFg),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color softColor(Color c) => Color.alphaBlend(c.withValues(alpha: 0.14), Colors.white);

  Widget _mobileVsSide({
    required BuildContext context,
    required String label,
    required String value,
    required Color soft,
    required Color accent,
    required bool showLabel,
    required bool alignEnd,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [soft.withValues(alpha: 0.95), soft.withValues(alpha: 0.35)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment:
            alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showLabel)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(label, style: st(10.5, FontWeight.w700, accent)),
            ),
          Text(
            value,
            textAlign: alignEnd ? TextAlign.left : TextAlign.right,
            style: st(12.5, FontWeight.w800, context.smaInk, height: 1.3),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📊 ردیف اولویت (دسکتاپ) — گفتگوی دو حباب + امتیاز مرکزی
// ============================================================

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    required this.s,
    required this.data,
    this.isGirlTab = false,
    this.manName = '',
    this.womanName = '',
    this.showHeader = false,
  });
  final double s;
  final _RowData data;
  final bool isGirlTab;
  final String manName;
  final String womanName;

  /// هدر «پاسخ ...» فقط در ردیف اول نمایش داده شود.
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final String boyLabel = manName.trim().isEmpty ? 'پسر' : manName.trim();
    final String girlLabel = womanName.trim().isEmpty
        ? 'دختر'
        : womanName.trim();
    final String priLabel = isGirlTab ? girlLabel : boyLabel;
    final String ansLabel = isGirlTab ? boyLabel : girlLabel;
    final Color ownerAccent = isGirlTab ? context.smaPink : context.smaPurple;
    final Color ownerSoft = isGirlTab
        ? context.smaPinkSoft
        : context.smaPurpleSoft;
    final Color answerAccent = isGirlTab ? context.smaPurple : context.smaPink;
    final Color answerSoft = isGirlTab
        ? context.smaPurpleSoft
        : context.smaPinkSoft;
    final String priorityText = data.prioritySentence.isNotEmpty
        ? data.prioritySentence
        : data.boyPriority;
    final String answerText = data.answerSentence.isNotEmpty
        ? data.answerSentence
        : data.girlAnswer1;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20 * s),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(ownerSoft.withValues(alpha: 0.55), context.smaCard),
            context.smaCard,
            Color.alphaBlend(
              answerSoft.withValues(alpha: 0.35),
              context.smaCard,
            ),
          ],
        ),
        border: Border.all(
          color: ownerAccent.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: ownerAccent.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20 * s),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // نوار رنگی سمت راست
              Container(
                width: 5 * s,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [ownerAccent, answerAccent],
                  ),
                ),
              ),
              // گفتگو
              Expanded(
                flex: 82,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(14 * s, 14 * s, 10 * s, 14 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // هدر ردیف: شماره + عنوان موضوع
                      Row(
                        children: [
                          Container(
                            width: 28 * s,
                            height: 28 * s,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ownerAccent,
                              boxShadow: [
                                BoxShadow(
                                  color: ownerAccent.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              data.num,
                              style: st(
                                12 * s,
                                FontWeight.w800,
                                Colors.white,
                              ),
                            ),
                          ),
                          SizedBox(width: 8 * s),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12 * s,
                              vertical: 5 * s,
                            ),
                            decoration: BoxDecoration(
                              color: ownerSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: ownerAccent.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              data.title,
                              style: st(
                                12.5 * s,
                                FontWeight.w800,
                                ownerAccent,
                                height: 1.2,
                              ),
                            ),
                          ),
                          if (showHeader) ...[
                            const Spacer(),
                            Text(
                              'گفتگوی اولویت ↔ پاسخ',
                              style: st(
                                11 * s,
                                FontWeight.w600,
                                context.smaSlateLight,
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 12 * s),
                      // حباب اولویت
                      _DialogueBubble(
                        s: s,
                        accent: ownerAccent,
                        soft: ownerSoft,
                        icon: isGirlTab
                            ? Icons.female_rounded
                            : Icons.male_rounded,
                        caption: 'اولویت $priLabel',
                        showCaption: showHeader,
                        body: priorityText,
                        alignEnd: false,
                      ),
                      // فلش اتصال
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 6 * s),
                        child: Row(
                          children: [
                            SizedBox(width: 18 * s),
                            Icon(
                              Icons.south_rounded,
                              size: 16 * s,
                              color: context.smaSlateLight,
                            ),
                            SizedBox(width: 6 * s),
                            Text(
                              'سنجش پاسخ',
                              style: st(
                                10.5 * s,
                                FontWeight.w600,
                                context.smaSlateLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // حباب پاسخ
                      _DialogueBubble(
                        s: s,
                        accent: answerAccent,
                        soft: answerSoft,
                        icon: isGirlTab
                            ? Icons.male_rounded
                            : Icons.female_rounded,
                        caption: 'پاسخ $ansLabel',
                        showCaption: showHeader,
                        body: answerText,
                        alignEnd: true,
                      ),
                    ],
                  ),
                ),
              ),
              // پنل امتیاز
              Container(
                width: 128 * s,
                margin: EdgeInsets.all(10 * s),
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * s,
                  vertical: 12 * s,
                ),
                decoration: BoxDecoration(
                  color: context.smaCard,
                  borderRadius: BorderRadius.circular(16 * s),
                  border: Border.all(color: context.smaBorder),
                  boxShadow: [
                    BoxShadow(
                      color: data.ringColor.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'میزان تطابق',
                      style: st(
                        10.5 * s,
                        FontWeight.w700,
                        context.smaSlateLight,
                      ),
                    ),
                    SizedBox(height: 10 * s),
                    if (data.isNoCondition ||
                        data.isEmptyAnswer ||
                        data.percent == '—')
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10 * s,
                          vertical: 10 * s,
                        ),
                        decoration: BoxDecoration(
                          color: context.smaSlateLight.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12 * s),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.remove_circle_outline,
                              size: 20 * s,
                              color: context.smaSlate,
                            ),
                            SizedBox(height: 4 * s),
                            Text(
                              data.isNoCondition
                                  ? 'فرقی نمی\u200Cکند'
                                  : 'بدون پاسخ',
                              style: st(
                                10.5 * s,
                                FontWeight.w700,
                                context.smaSlate,
                                height: 1.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      MatchRing(
                        fraction: data.fraction,
                        value: data.percent,
                        color: data.ringColor,
                        size: 64 * s,
                        stroke: 5.5 * s,
                        valueSize: 16 * s,
                        trackColor: const Color(0xFFF0F1F7),
                      ),
                    if (!data.isNoCondition &&
                        !data.isEmptyAnswer &&
                        data.percent != '—') ...[
                      SizedBox(height: 10 * s),
                      MatchBadge(
                        label: data.importanceLabel,
                        bg: data.importanceBg,
                        fg: data.importanceFg,
                        height: 24 * s,
                        fontSize: 11 * s,
                        paddingH: 10 * s,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogueBubble extends StatelessWidget {
  const _DialogueBubble({
    required this.s,
    required this.accent,
    required this.soft,
    required this.icon,
    required this.caption,
    required this.showCaption,
    required this.body,
    required this.alignEnd,
  });

  final double s;
  final Color accent;
  final Color soft;
  final IconData icon;
  final String caption;
  final bool showCaption;
  final String body;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignEnd ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: double.infinity),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(12 * s, 10 * s, 12 * s, 12 * s),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(alignEnd ? 16 * s : 4 * s),
              topLeft: Radius.circular(alignEnd ? 4 * s : 16 * s),
              bottomLeft: Radius.circular(16 * s),
              bottomRight: Radius.circular(16 * s),
            ),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showCaption) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22 * s,
                      height: 22 * s,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                      child: Icon(icon, size: 13 * s, color: Colors.white),
                    ),
                    SizedBox(width: 6 * s),
                    Text(
                      caption,
                      style: st(12 * s, FontWeight.w800, accent),
                    ),
                  ],
                ),
                SizedBox(height: 7 * s),
              ],
              Text(
                body,
                style: st(
                  14.5 * s,
                  FontWeight.w600,
                  context.smaInk,
                  height: 1.55,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 ستون اولویت
// ============================================================

Widget _numberBadge({
  required String label,
  required Color bg,
  required Color fg,
  required double size,
}) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
  child: Text(label, style: st(size * 0.4, FontWeight.w700, fg)),
);

// ============================================================
// 📦 داده‌های پنج ردیف اولویت
// ============================================================

class _RowData {
  const _RowData({
    required this.num,
    required this.title,
    required this.importanceLabel,
    required this.importanceBg,
    required this.importanceFg,
    required this.dots,
    required this.boyPriority,
    required this.boyIcon,
    required this.girlAnswer1,
    required this.girlAnswer2,
    required this.girlIcon,
    required this.girlCheck,
    required this.percent,
    required this.fraction,
    required this.ringColor,
    required this.matchLabel,
    required this.matchBg,
    required this.matchFg,
    required this.matchIcon,
    required this.note,
    required this.noteColor,
    this.prioritySentence = '',
    this.answerSentence = '',
    this.isNoCondition = false,
    this.isEmptyAnswer = false,
  });

  final String num;
  final String title;
  final String importanceLabel;
  final Color importanceBg;
  final Color importanceFg;
  final bool dots;
  final String boyPriority;
  final IconData boyIcon;
  final String girlAnswer1;
  final String girlAnswer2;
  final IconData girlIcon;
  final bool girlCheck;
  final String percent;
  final double fraction;
  final Color ringColor;
  final String matchLabel;
  final Color matchBg;
  final Color matchFg;
  final IconData matchIcon;
  final String note;
  final Color noteColor;

  /// جملهٔ روان فارسی دربارهٔ اولویت (ستون اولویت).
  final String prioritySentence;

  /// جملهٔ روان فارسی دربارهٔ پاسخ/مشخصات سنجیده‌شده (ستون پاسخ).
  final String answerSentence;

  /// اگر اولویت «فرقی نمی‌کند» باشد true.
  final bool isNoCondition;

  /// اگر پاسخ خالی/«—» باشد true (لیبل به‌جای درصد).
  final bool isEmptyAnswer;
}

/// تبدیل ارقام فارسی به انگلیسی.
int? _enNum(String input) {
  if (input.isEmpty) return null;
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  var result = input;
  for (var i = 0; i < fa.length; i++) {
    result = result.replaceAll(fa[i], en[i]);
  }
  return int.tryParse(result);
}

/// استخراج سن از رشتهٔ متا (مثال: «۳۲ ساله  |  تهران» → ۳۲).
int? _parseAgeFromMeta(String meta) {
  final m = RegExp(r'([۰-۹0-9]+)\s*ساله').firstMatch(meta);
  if (m == null) return null;
  return _enNum(m.group(1)!);
}

/// ساخت جملات فارسی برای یک ردیف اولویت.
///
/// برمی‌گرداند: `priority` برای ستون اولویت (ستون ۲) و
/// `answer` برای ستون پاسخ (ستون ۳).
///
/// الگو:
///  - priority: «در اولویت «{عنوان}»، {مقدار صاحب اولویت} برای {اسم صاحب} {اهمیت}»
///  - answer: «{اسم پاسخ‌دهنده} {پاسخ/مشخصات سنجیده‌شده} است»
({String priority, String answer}) _buildPrioritySentence({
  required String title,
  required String ownerValue,
  required String ownerName,
  required String importance,
  required String responderName,
  required String responderValue,
}) {
  final String cleanOwner = ownerValue.trim().isEmpty ? '' : ownerValue.trim();
  final String cleanResp = responderValue.trim().isEmpty
      ? ''
      : responderValue.trim();

  String importancePhrase;
  if (importance.contains('خط قرمز')) {
    importancePhrase = 'خط قرمز بوده است';
  } else if (importance.contains('خیلی') || importance.contains('بسیار')) {
    importancePhrase = 'خیلی مهم بوده است';
  } else if (importance.contains('نسبتاً') || importance.contains('متوسط')) {
    importancePhrase = 'نسبتاً مهم بوده است';
  } else if (importance.contains('مهم') || importance.contains('زیاد')) {
    importancePhrase = 'مهم بوده است';
  } else if (importance.contains('کمی')) {
    importancePhrase = 'کم‌اهمیت بوده است';
  } else if (importance.contains('فرقی')) {
    importancePhrase = 'شرط خاصی قائل نبوده است';
  } else {
    importancePhrase = 'در نظر گرفته شده است';
  }

  final String ownerLabel = ownerName.trim().isEmpty
      ? 'کاربر'
      : ownerName.trim();
  final String respLabel = responderName.trim().isEmpty
      ? 'طرف مقابل'
      : responderName.trim();

  final String priority;
  if (cleanOwner.isEmpty) {
    priority = 'در اولویت «$title»، برای $ownerLabel $importancePhrase.';
  } else if (importance.contains('فرقی')) {
    priority = 'در اولویت «$title»، $ownerLabel شرط خاصی قائل نشده است.';
  } else {
    priority =
        'در اولویت «$title»، $cleanOwner برای $ownerLabel $importancePhrase.';
  }

  final String answer = (cleanResp.isEmpty || cleanResp == '—')
      ? ''
      : '$respLabel $cleanResp است.';

  return (priority: priority, answer: answer);
}

/// ساخت جملهٔ فارسی برای یک ردیف مشخصات فردی (تب ۲).
///
/// الگو: «{عنوان}: {مقدار پسر} در مقابل {مقدار دختر} → وضعیت»
final List<_RowData> _rowData = [
  // ── ردیف ۱: تحصیلات ──
  _RowData(
    num: '۱',
    title: 'تحصیلات',
    importanceLabel: 'خیلی زیاد',
    importanceBg: kPinkSoft,
    importanceFg: kPinkDeep,
    dots: true,
    boyPriority: 'حداقل فوق لیسانس',
    boyIcon: Icons.school_outlined,
    girlAnswer1: 'فوق لیسانس معماری',
    girlAnswer2: 'دانشگاه تهران',
    girlIcon: Icons.school_outlined,
    girlCheck: false,
    percent: '۹۰٪',
    fraction: 0.90,
    ringColor: kGreen,
    matchLabel: 'تطابق بسیار خوب',
    matchBg: kGreenSoft,
    matchFg: kGreenDeep,
    matchIcon: Icons.check_circle_outline,
    note: 'تحصیلات عالی و مرتبط با حوزه مورد نظر پسر',
    noteColor: kPink,
    prioritySentence:
        'در اولویت «تحصیلات»، حداقل فوق لیسانس برای پسر خیلی مهم بوده است.',
    answerSentence: 'دختر فوق لیسانس معماری است.',
  ),
  // ── ردیف ۲: سن ──
  _RowData(
    num: '۲',
    title: 'سن',
    importanceLabel: 'زیاد',
    importanceBg: kOrangeSoft,
    importanceFg: kOrangeDeep,
    dots: false,
    boyPriority: 'حداکثر ۳ سال اختلاف سن',
    boyIcon: Icons.calendar_month_outlined,
    girlAnswer1: '۲ سال کوچکتر',
    girlAnswer2: '(متولد ۱۳۷۴)',
    girlIcon: Icons.check_circle,
    girlCheck: true,
    percent: '۱۰۰٪',
    fraction: 1.0,
    ringColor: kGreen,
    matchLabel: 'تطابق کامل',
    matchBg: kGreenSoft,
    matchFg: kGreenDeep,
    matchIcon: Icons.check_circle_outline,
    note: 'اختلاف سنی در محدوده مطلوب و ایده\u200Cآل',
    noteColor: kOrange,
    prioritySentence:
        'در اولویت «سن»، حداکثر ۳ سال اختلاف سن برای پسر مهم بوده است.',
    answerSentence: 'دختر ۲ سال کوچکتر است.',
  ),
  // ── ردیف ۳: محل سکونت ──
  _RowData(
    num: '۳',
    title: 'محل سکونت',
    importanceLabel: 'متوسط',
    importanceBg: kAmberSoft,
    importanceFg: kOrangeDeep,
    dots: false,
    boyPriority: 'تهران یا حومه',
    boyIcon: Icons.location_on_outlined,
    girlAnswer1: 'تهران - موسسه ۲',
    girlAnswer2: '',
    girlIcon: Icons.check_circle,
    girlCheck: true,
    percent: '۱۰۰٪',
    fraction: 1.0,
    ringColor: kGreen,
    matchLabel: 'تطابق کامل',
    matchBg: kGreenSoft,
    matchFg: kGreenDeep,
    matchIcon: Icons.check_circle_outline,
    note: 'هم\u200Cمکانی کامل از نظر محدوده سکونت',
    noteColor: kOrange,
    prioritySentence:
        'در اولویت «محل سکونت»، تهران یا حومه برای پسر نسبتاً مهم بوده است.',
    answerSentence: 'دختر تهران - موسسه ۲ است.',
  ),
  // ── ردیف ۴: سبک زندگی ──
  _RowData(
    num: '۴',
    title: 'سبک زندگی',
    importanceLabel: 'زیاد',
    importanceBg: kOrangeSoft,
    importanceFg: kOrangeDeep,
    dots: false,
    boyPriority: 'مذهبی، خانواده\u200Cمحور',
    boyIcon: Icons.favorite_border_rounded,
    girlAnswer1: 'مذهبی و پایبند به ارزش\u200Cهای خانوادگی',
    girlAnswer2: '',
    girlIcon: Icons.check_circle,
    girlCheck: true,
    percent: '۸۵٪',
    fraction: 0.85,
    ringColor: kGreen,
    matchLabel: 'تطابق خوب',
    matchBg: kGreenSoft,
    matchFg: kGreenDeep,
    matchIcon: Icons.check_circle_outline,
    note: 'ارزش\u200Cهای مشترک خوب در سبک زندگی',
    noteColor: kOrange,
    prioritySentence:
        'در اولویت «سبک زندگی»، مذهبی و خانواده\u200Cمحور بودن برای پسر مهم بوده است.',
    answerSentence: 'دختر مذهبی و پایبند به ارزش\u200Cهای خانوادگی است.',
  ),
  // ── ردیف ۵: شغل ──
  _RowData(
    num: '۵',
    title: 'شغل',
    importanceLabel: 'متوسط',
    importanceBg: kAmberSoft,
    importanceFg: kOrangeDeep,
    dots: false,
    boyPriority: 'شغل پایدار و درآمد مناسب',
    boyIcon: Icons.business_center_outlined,
    girlAnswer1: 'مهندس معمار - شرکت خصوصی',
    girlAnswer2: '',
    girlIcon: Icons.check_circle,
    girlCheck: true,
    percent: '۷۰٪',
    fraction: 0.70,
    ringColor: kOrange,
    matchLabel: 'تطابق متوسط',
    matchBg: kOrangeSoft,
    matchFg: kOrangeDeep,
    matchIcon: Icons.info_outline,
    note: 'شغل مناسب اما امکان رشد بیشتری وجود دارد',
    noteColor: kOrange,
    prioritySentence:
        'در اولویت «شغل»، شغل پایدار و درآمد مناسب برای پسر نسبتاً مهم بوده است.',
    answerSentence: 'دختر مهندس معمار است.',
  ),
];

// ============================================================
// 🔄 تبدیل داده‌های SmartMatchDetails به داده‌های نمایشی داخلی
// ============================================================

/// جابه‌جایی مقادیر پسر/دختر در ردیف‌های پیش‌فرض (برای تب دختر)
_RowData _swapRowData(_RowData r) {
  final s = _buildPrioritySentence(
    title: r.title,
    ownerValue: r.boyPriority,
    ownerName: 'دختر',
    importance: r.importanceLabel,
    responderName: 'پسر',
    responderValue: r.girlAnswer1,
  );
  return _RowData(
    num: r.num,
    title: r.title,
    importanceLabel: r.importanceLabel,
    importanceBg: r.importanceBg,
    importanceFg: r.importanceFg,
    dots: r.dots,
    boyPriority: r.girlAnswer1,
    boyIcon: r.girlIcon,
    girlAnswer1: r.boyPriority,
    girlAnswer2: r.girlAnswer2,
    girlIcon: r.boyIcon,
    girlCheck: r.girlCheck,
    percent: r.percent,
    fraction: r.fraction,
    ringColor: r.ringColor,
    matchLabel: r.matchLabel,
    matchBg: r.matchBg,
    matchFg: r.matchFg,
    matchIcon: r.matchIcon,
    note: r.note,
    noteColor: r.noteColor,
    prioritySentence: s.priority,
    answerSentence: s.answer,
    isNoCondition: r.isNoCondition,
  );
}

/// تبدیل ردیف API (Map) به _RowData برای نمایش همه فیلدهای مدل customer
_RowData _mapRowFromMap(
  BuildContext context,
  Map<String, dynamic> row,
  int index, {
  bool isGirlTab = false,
  String manName = 'پسر',
  String womanName = 'دختر',
  int? manAge,
  int? womanAge,
}) {
  final percent = (row['percent'] as num?)?.toDouble() ?? 0;
  final title = (row['title'] as String?) ?? '';
  final imp = (row['importance'] as String?) ?? '—';
  final boyValue = (row['boy_value'] as String?) ?? '—';
  final girlValue = (row['girl_value'] as String?) ?? '—';

  // «فرقی نمی‌کند» هم در اهمیت و هم در گزینهٔ پاسخ/اولویت صادق است.
  final bool isNoCondition =
      imp.contains('فرقی') ||
      boyValue.contains('فرقی') ||
      girlValue.contains('فرقی');
  final bool good = isNoCondition ? false : percent >= 75;

  // محاسبهٔ اختلاف سنی در فرانت‌اند وقتی پاسخ از سمت API خالی/«—» است.
  // boyValue = سن پسر نسبت به دختر | girlValue = سن دختر نسبت به پسر
  String resolvedBoyValue = boyValue;
  String resolvedGirlValue = girlValue;
  if ((title.contains('سن') || title.contains('اختلاف')) &&
      manAge != null &&
      womanAge != null) {
    if (resolvedBoyValue.isEmpty || resolvedBoyValue == '—') {
      resolvedBoyValue = _ageDiffPhrase(manAge, womanAge);
    }
    if (resolvedGirlValue.isEmpty || resolvedGirlValue == '—') {
      resolvedGirlValue = _ageDiffPhrase(womanAge, manAge);
    }
  }

  Color importanceBg;
  Color importanceFg;
  if (imp.contains('خط قرمز')) {
    importanceBg = context.smaPinkSoft;
    importanceFg = context.smaPinkDeep;
  } else if (imp.contains('زیاد') ||
      imp.contains('مهم') ||
      imp.contains('خیلی')) {
    importanceBg = context.smaOrangeSoft;
    importanceFg = context.smaOrangeDeep;
  } else {
    importanceBg = context.smaAmberSoft;
    importanceFg = context.smaOrangeDeep;
  }
  final String boyLabel = manName.trim().isEmpty ? 'پسر' : manName.trim();
  final String girlLabel = womanName.trim().isEmpty ? 'دختر' : womanName.trim();

  // جمله‌ها از بکند می‌آیند؛ فقط وقتی نبودند خود فرانت‌اند می‌سازد (fallback).
  String prioritySentence = (row['priority_sentence'] as String?) ?? '';
  String answerSentence = (row['answer_sentence'] as String?) ?? '';
  if (prioritySentence.isEmpty || answerSentence.isEmpty) {
    final s = _buildPrioritySentence(
      title: title,
      ownerValue: isGirlTab ? resolvedGirlValue : resolvedBoyValue,
      ownerName: isGirlTab ? girlLabel : boyLabel,
      importance: imp,
      responderName: isGirlTab ? boyLabel : girlLabel,
      responderValue: isGirlTab ? resolvedBoyValue : resolvedGirlValue,
    );
    if (prioritySentence.isEmpty) prioritySentence = s.priority;
    if (answerSentence.isEmpty) answerSentence = s.answer;
  }
  return _RowData(
    num: faNum('${index + 1}'),
    title: title,
    importanceLabel: imp,
    importanceBg: importanceBg,
    importanceFg: importanceFg,
    dots: false,
    boyPriority: resolvedBoyValue,
    boyIcon: Icons.favorite_border_rounded,
    girlAnswer1: resolvedGirlValue,
    girlAnswer2: '',
    girlIcon: good ? Icons.check_circle : Icons.help_outline,
    girlCheck: good,
    percent: isNoCondition ? '—' : faNum('${percent.round()}٪'),
    fraction: isNoCondition ? 0 : percent / 100.0,
    ringColor: good ? context.smaGreen : context.smaOrange,
    matchLabel: isNoCondition
        ? 'فرقی نمی\u200Cکند'
        : (row['match_label'] as String?) ?? (good ? 'تطابق' : 'نسبی'),
    matchBg: good ? context.smaGreenSoft : context.smaOrangeSoft,
    matchFg: good ? context.smaGreenDeep : context.smaOrangeDeep,
    matchIcon: isNoCondition
        ? Icons.block
        : (good ? Icons.check_circle_outline : Icons.info_outline),
    note: title,
    noteColor: context.smaOrange,
    prioritySentence: prioritySentence,
    answerSentence: answerSentence,
    isNoCondition: isNoCondition,
    isEmptyAnswer:
        answerSentence.trim().isEmpty ||
        answerSentence == '—' ||
        answerSentence.contains('—.') ||
        (isGirlTab ? resolvedBoyValue : resolvedGirlValue).trim() == '—',
  );
}

/// عبارت اختلاف سنی دو نفر. `x` سن فرد مقابل و `y` سن فرد اصلی است.
String _ageDiffPhrase(int x, int y) {
  final diff = x - y;
  if (diff == 0) return 'همسن';
  if (diff > 0) return '${faNum('$diff')} سال بزرگ\u200Cتر';
  return '${faNum('${-diff}')} سال کوچک\u200Cتر';
}

_ProfileCompareRowData _mapProfileRow(
  BuildContext context,
  SmartMatchProfileRow p,
  int index, {
  String manName = 'پسر',
  String womanName = 'دختر',
}) {
  final bool equal = p.manValue.trim() == p.womanValue.trim();
  final status = equal ? 'یکسان' : 'متفاوت';
  return _ProfileCompareRowData(
    num: faNum('${index + 1}'),
    section: 'عنوان',
    sectionIcon: Icons.badge_outlined,
    title: p.label,
    girlValue: p.womanValue,
    boyValue: p.manValue,
    status: status,
    statusIcon: equal ? Icons.check_circle_outline : Icons.info_outline,
    statusBg: equal ? context.smaGreenSoft : context.smaOrangeSoft,
    statusFg: equal ? context.smaGreenDeep : context.smaOrangeDeep,
  );
}

/// تبدیل ردیف API مشخصات به _ProfileCompareRowData
_ProfileCompareRowData _mapProfileRowFromMap(
  BuildContext context,
  Map<String, dynamic> row,
  int index, {
  String manName = 'پسر',
  String womanName = 'دختر',
}) {
  final manVal = (row['man_value'] as String?) ?? '—';
  final womanVal = (row['woman_value'] as String?) ?? '—';
  final equal = manVal == womanVal;
  final status = equal ? 'یکسان' : 'متفاوت';
  final label = (row['label'] as String?) ?? '';
  return _ProfileCompareRowData(
    num: faNum('${index + 1}'),
    section: 'عنوان',
    sectionIcon: Icons.badge_outlined,
    title: label,
    girlValue: womanVal,
    boyValue: manVal,
    status: status,
    statusIcon: equal ? Icons.check_circle_outline : Icons.info_outline,
    statusBg: equal ? context.smaGreenSoft : context.smaOrangeSoft,
    statusFg: equal ? context.smaGreenDeep : context.smaOrangeDeep,
  );
}
