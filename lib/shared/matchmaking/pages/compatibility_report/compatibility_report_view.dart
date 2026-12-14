// lib/app/pages/customer/compatibility_report/compatibility_report_view.dart
//
// «گزارش کامل تحلیل سازگاری» — نسخه داده‌محور (Desktop, RTL)
// تمام بخش‌ها از روی یک مدل داده (CompatibilityReportData) رندر می‌شوند.
// این مدل را می‌توان از پاسخ کامل تحلیل دو نفره (PairAnalysisResponse)
// یا از SmartMatchDetails ساخت؛ برای نمایش مستقل نیز داده‌ی نمونه موجود است.
//
// ساختار:
//   ردیف درصدها (اصلی + تکمیلی) → سه کارت تحلیلی → سه کارت وضعیت
//   → سه کارت بزرگ تحلیلی → کارت نکات مهم → نوار پیام پایانی

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_details.dart';
import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_kit.dart';

// ============================================================
// 🎨 پالت رنگی (منطبق بر مشخصات)
// ============================================================

const Color kRepBg = Color(0xFFFAFAFD);
const Color kRepCard = Color(0xFFFFFFFF);
const Color kRepBorder = Color(0xFFECEDF6);

const Color kRepPurpleDeep = Color(0xFF4F2AA8);
const Color kRepPurple = Color(0xFF7C3AED);
const Color kRepPurpleSoft = Color(0xFFF1EEFF);

const Color kRepGreen = Color(0xFF159B68);
const Color kRepGreenSoft = Color(0xFFE4F6EF);

const Color kRepPink = Color(0xFFE83D86);
const Color kRepPinkSoft = Color(0xFFFDEAF2);

const Color kRepOrange = Color(0xFFF4A62A);
const Color kRepOrangeSoft = Color(0xFFFDF1DE);

const Color kRepRed = Color(0xFFEF476F);
const Color kRepRedSoft = Color(0xFFFDECEF);

const Color kRepBlue = Color(0xFF3B82F6);
const Color kRepBlueSoft = Color(0xFFEAF1FE);

const Color kRepInk = Color(0xFF1B1F36);
const Color kRepSlate = Color(0xFF64748B);

// ============================================================
// 🧩 مدل‌های داده‌ی گزارش
// ============================================================

class ReportRing {
  final String label;
  final String percent;
  final double fraction;
  final Color color;
  final double size;
  final double titleSize;

  const ReportRing({
    required this.label,
    required this.percent,
    required this.fraction,
    required this.color,
    this.size = 60,
    this.titleSize = 9.5,
  });
}

class ReportDimensionRow {
  final String label;
  final String percent;
  final double fraction;
  final IconData icon;

  const ReportDimensionRow({
    required this.label,
    required this.percent,
    required this.fraction,
    required this.icon,
  });
}

class ReportRedlineRow {
  final String topic;
  final String manValue;
  final String womanValue;
  final String status;
  final bool ok;

  const ReportRedlineRow({
    required this.topic,
    required this.manValue,
    required this.womanValue,
    required this.status,
    required this.ok,
  });
}

class ReportTip {
  final String text;
  final IconData icon;
  final Color color;

  const ReportTip({
    required this.text,
    required this.icon,
    required this.color,
  });
}

class CompatibilityReportData {
  final String manName;
  final String womanName;
  final List<ReportRing> mainPercents;
  final List<ReportRing> extraPercents;
  final List<String> notableItems;
  final List<String> strengths;
  final List<ReportDimensionRow> dimensions;
  final List<String> weakPoints;
  final List<String> warnings;
  final List<ReportRedlineRow> redlineRows;
  final List<String> aiParagraphs;
  final String aiGreenNote;

  /// آیا پاراگراف‌های باکس «گزارش تحلیلی هوش مصنوعی» از خروجی واقعی
  /// موتور هوشمند (LLM) آمده‌اند؟ اگر false باشد به‌جای متن، خطا نمایش داده می‌شود.
  final bool aiFromLlm;
  final String conclusionTitle;
  final String conclusionBody;
  final String successPercent;

  /// درصد تطابق ترکیبی (۰ تا ۱۰۰) — برای متن/رنگ نتیجه‌گیری نهایی
  final double matchValue;

  /// آیا خط قرمزهای طرفین رد شده است؟
  final bool redlinesPassed;

  final List<ReportTip> tips;
  final String endMessage;

  const CompatibilityReportData({
    required this.manName,
    required this.womanName,
    this.mainPercents = const [],
    this.extraPercents = const [],
    this.notableItems = const [],
    this.strengths = const [],
    this.dimensions = const [],
    this.weakPoints = const [],
    this.warnings = const [],
    this.redlineRows = const [],
    this.aiParagraphs = const [],
    this.aiGreenNote = '',
    this.aiFromLlm = false,
    this.conclusionTitle = '',
    this.conclusionBody = '',
    this.successPercent = '',
    this.matchValue = 0,
    this.redlinesPassed = false,
    this.tips = const [],
    this.endMessage = '',
  });

  /// اعمال خروجی مدل زبانی (LLM) فقط روی باکس «گزارش تحلیلی هوش مصنوعی».
  /// بخش‌های دیگر (نتیجه‌گیری، نقاط قوت، هشدارها و ...) تغییری نمی‌کنند.
  CompatibilityReportData withAiReport(Map<String, dynamic>? aiReport) {
    if (aiReport == null) return this;

    final List<String> paragraphs = _strList(aiReport['paragraphs']);
    final String note = (aiReport['note'] as String?)?.trim() ?? '';

    return CompatibilityReportData(
      manName: manName,
      womanName: womanName,
      mainPercents: mainPercents,
      extraPercents: extraPercents,
      notableItems: notableItems,
      strengths: strengths,
      dimensions: dimensions,
      weakPoints: weakPoints,
      warnings: warnings,
      redlineRows: redlineRows,
      aiParagraphs: paragraphs.isNotEmpty ? paragraphs : aiParagraphs,
      aiGreenNote: note.isNotEmpty ? note : aiGreenNote,
      aiFromLlm: paragraphs.isNotEmpty,
      conclusionTitle: conclusionTitle,
      conclusionBody: conclusionBody,
      successPercent: successPercent,
      matchValue: matchValue,
      redlinesPassed: redlinesPassed,
      tips: tips,
      endMessage: endMessage,
    );
  }

  static List<String> _strList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}

// ============================================================
// 🔢 ابزارهای کوچک کمکی
// ============================================================

String _pct(double value) => '${faNum(value.round().toString())}٪';

IconData _dimIcon(String label) {
  if (label.contains('ارزش') || label.contains('باور')) {
    return Icons.favorite_outline;
  }
  if (label.contains('زندگی')) return Icons.home_outlined;
  if (label.contains('مالی') || label.contains('اقتصاد')) {
    return Icons.account_balance_wallet_outlined;
  }
  if (label.contains('ارتباط') || label.contains('گفت'))
    return Icons.forum_outlined;
  if (label.contains('عاطفی') || label.contains('احساس')) {
    return Icons.favorite_border_rounded;
  }
  if (label.contains('شغلی') || label.contains('پیشرفت'))
    return Icons.trending_up;
  if (label.contains('خانواده') || label.contains('فامیل')) {
    return Icons.family_restroom_outlined;
  }
  if (label.contains('تفریح') ||
      label.contains('علاقه') ||
      label.contains('سرگرمی')) {
    return Icons.sports_esports_outlined;
  }
  return Icons.check_circle_outline;
}

// ============================================================
// 📭 داده‌ی خالی — وقتی هیچ داده‌ای از سرور در دسترس نیست
// ============================================================

CompatibilityReportData compatibilityReportEmptyData() {
  return const CompatibilityReportData(manName: '', womanName: '');
}

// ============================================================
// 🖼 صفحه اصلی (نمایش مستقل — بدون داده از بیرون)
// ============================================================

class CompatibilityReportView extends StatelessWidget {
  const CompatibilityReportView({super.key, this.data});

  final CompatibilityReportData? data;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kRepBg,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: CompatibilityReportBody(
            data: data ?? compatibilityReportEmptyData(),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📄 بدنه‌ی گزارش — همه‌ی بخش‌ها از روی داده رندر می‌شوند
// ============================================================

class CompatibilityReportBody extends StatelessWidget {
  const CompatibilityReportBody({
    super.key,
    required this.data,
    this.s,
    this.wide,
    this.customerAId,
    this.customerBId,
    this.sourceCaseId,
    this.aiReportLoading = false,
    this.aiReportError,
    this.onRetryAiReport,
  });

  final CompatibilityReportData data;
  final double? s;
  final bool? wide;
  final int? customerAId;
  final int? customerBId;

  /// پرونده‌ی متقاضیِ اصلی (که برایش جستجو شده) — برای بازگشت بعد از معرفی
  final int? sourceCaseId;

  /// وضعیت درخواست گزارش هوش مصنوعی — تا وقتی پاسخ LLM نیامده،
  /// باکس «گزارش تحلیلی هوش مصنوعی» حالت بارگذاری نشان می‌دهد.
  final bool aiReportLoading;

  /// پیام خطای درخواست گزارش هوش مصنوعی (null = بدون خطا)
  final String? aiReportError;

  /// تلاش مجدد برای گرفتن گزارش هوش مصنوعی
  final VoidCallback? onRetryAiReport;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double avail = constraints.maxWidth;
        final bool effectiveWide = wide ?? avail >= 920;
        final double effectiveS = s ?? scaleOf(avail);

        // ترتیب ردیف‌ها: همه باکس‌ها دو به دو کنار هم
        //   درصدها → قابل‌توجه/قوت → ابعاد/ضعف → هشدار/خط‌قرمز → AI/نتیجه‌گیری
        final List<Widget> rows = [
          _AnalyticRow(data: data, s: effectiveS, wide: effectiveWide),
          SizedBox(height: 12 * effectiveS),
          _StatusRow(data: data, s: effectiveS, wide: effectiveWide),
          SizedBox(height: 12 * effectiveS),
          _BigReportRow(
            data: data,
            s: effectiveS,
            wide: effectiveWide,
            customerAId: customerAId,
            customerBId: customerBId,
            sourceCaseId: sourceCaseId,
            aiReportLoading: aiReportLoading,
            aiReportError: aiReportError,
            onRetryAiReport: onRetryAiReport,
          ),
        ];

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: 12 * effectiveS,
            vertical: 14 * effectiveS,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: avail * 0.99),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PercentRow(data: data, s: effectiveS, wide: effectiveWide),
                  SizedBox(height: 14 * effectiveS),
                  ...rows,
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
// 📊 کارت سفید مشترک
// ============================================================

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    this.height,
    this.aiStyle = false,
    this.accent,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;
  final bool aiStyle;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final Color edge = accent ?? kRepPurple;
    if (aiStyle) {
      return Container(
        height: height,
        padding: const EdgeInsets.all(1.6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              edge,
              const Color(0xFF06B6D4),
              const Color(0xFFE879F9),
              edge,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: edge.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.5),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white,
                Color.alphaBlend(edge.withValues(alpha: 0.04), Colors.white),
              ],
            ),
          ),
          child: child,
        ),
      );
    }
    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: kRepCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: edge.withValues(alpha: 0.16), width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white,
            Color.alphaBlend(edge.withValues(alpha: 0.05), Colors.white),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: edge.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ============================================================
// 📛 عنوان کارت
// ============================================================

class _CardTitle extends StatelessWidget {
  const _CardTitle(
    this.text, {
    this.color = kRepPurpleDeep,
    this.icon,
  });

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: st(15.5, FontWeight.w800, color, height: 1.35),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: 42,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.15), color, color.withValues(alpha: 0.15)],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 📭 حالت خالی مشترک — وقتی داده‌ای برای نمایش وجود ندارد
// ============================================================

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.message = 'داده‌ای برای نمایش وجود ندارد'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4FA),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.inbox_outlined, size: 24, color: kRepSlate),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: st(12.5, FontWeight.w600, kRepSlate, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 💍 شاخص دایره‌ای پیشرفت
// ============================================================

class _RingItem extends StatelessWidget {
  const _RingItem({required this.ring});

  final ReportRing ring;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                ring.color.withValues(alpha: 0.18),
                ring.color.withValues(alpha: 0.02),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: ring.color.withValues(alpha: 0.22),
                blurRadius: 14,
                spreadRadius: 0.5,
              ),
            ],
          ),
          child: MatchRing(
            fraction: ring.fraction,
            value: ring.percent,
            color: ring.color,
            size: ring.size,
            stroke: 5,
            valueSize: ring.size * 0.24,
            trackColor: const Color(0xFFF0F1F8),
          ),
        ),
        const SizedBox(height: 8),
        Flexible(
          child: Text(
            ring.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: st(11.5, FontWeight.w700, kRepInk, height: 1.3),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 📊 ردیف اول: درصدهای اصلی + تکمیلی
// ============================================================

class _PercentRow extends StatelessWidget {
  const _PercentRow({required this.data, required this.s, required this.wide});

  final CompatibilityReportData data;
  final double s;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final main = _Card(
      height: wide ? 188 * s : 190,
      aiStyle: true,
      accent: kRepPink,
      padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 14 * s),
      child: _MainPercentCard(data: data, s: s),
    );
    final extra = _Card(
      height: wide ? 188 * s : 190,
      aiStyle: true,
      accent: kRepPurple,
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 14 * s),
      child: _ExtraPercentCard(data: data, s: s),
    );

    if (wide) {
      // دو باکس هم‌عرض و هم‌راستا مثل بقیه ردیف‌ها
      return SizedBox(
        height: 188 * s,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: main),
            SizedBox(width: 12 * s),
            Expanded(child: extra),
          ],
        ),
      );
    }
    return Column(
      children: [
        main,
        SizedBox(height: 12 * s),
        extra,
      ],
    );
  }
}

class _MainPercentCard extends StatelessWidget {
  const _MainPercentCard({required this.data, required this.s});

  final CompatibilityReportData data;
  final double s;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AiSectionHeader(
          s: s,
          title: 'درصدهای اصلی سازگاری',
          color: kRepPink,
          icon: Icons.favorite_rounded,
        ),
        SizedBox(height: 12 * s),
        Expanded(
          child: data.mainPercents.isEmpty
              ? const _EmptyState(
                message: 'درصد سازگاری محاسبه نشده است')
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (final ring in data.mainPercents)
                      Expanded(child: _RingItem(ring: ring)),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ExtraPercentCard extends StatelessWidget {
  const _ExtraPercentCard({required this.data, required this.s});

  final CompatibilityReportData data;
  final double s;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AiSectionHeader(
          s: s,
          title: 'درصدهای تکمیلی',
          color: kRepPurpleDeep,
          icon: Icons.hub_outlined,
        ),
        SizedBox(height: 10 * s),
        Expanded(
          child: data.extraPercents.isEmpty
              ? const _EmptyState(
                message: 'درصد تکمیلی ثبت نشده است')
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (final ring in data.extraPercents)
                      Expanded(child: _RingItem(ring: ring)),
                  ],
                ),
        ),
      ],
    );
  }
}

/// هدر بخش‌های گزارش با حس AI
class _AiSectionHeader extends StatelessWidget {
  const _AiSectionHeader({
    required this.s,
    required this.title,
    required this.color,
    required this.icon,
  });

  final double s;
  final String title;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(6 * s),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [color, Color.lerp(color, Colors.white, 0.35)!],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 13 * s, color: Colors.white),
        ),
        SizedBox(width: 8 * s),
        Text(
          title,
          style: st(15 * s, FontWeight.w800, color),
        ),
      ],
    );
  }
}
// ============================================================
// 📈 ردیف دوم: سه کارت تحلیلی
// ============================================================

class _AnalyticRow extends StatelessWidget {
  const _AnalyticRow({required this.data, required this.s, required this.wide});

  final CompatibilityReportData data;
  final double s;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    // ردیف اول: موارد قابل توجه + نقاط قوت | ردیف دوم: ابعاد + نقاط ضعف
    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 312,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _NotableCard(data: data)),
                SizedBox(width: 12 * s),
                Expanded(child: _StrengthsCard(data: data)),
              ],
            ),
          ),
          SizedBox(height: 12 * s),
          SizedBox(
            height: 312,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _DimensionsCard(data: data)),
                SizedBox(width: 12 * s),
                Expanded(child: _WeakCard(data: data)),
              ],
            ),
          ),
        ],
      );
    }
    final items = <Widget>[
      _NotableCard(data: data),
      _StrengthsCard(data: data),
      _DimensionsCard(data: data),
      _WeakCard(data: data),
    ];
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: 12 * s),
          items[i],
        ],
      ],
    );
  }
}

// ── موارد قابل توجه ──

class _NotableCard extends StatelessWidget {
  const _NotableCard({required this.data});

  final CompatibilityReportData data;

  @override
  Widget build(BuildContext context) {
    final items = data.notableItems;
    return _Card(
      height: 312,
      accent: kRepOrange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            'موارد قابل توجه',
            color: kRepOrange,
            icon: Icons.tips_and_updates_rounded,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                  message: 'مورد قابل توجهی ثبت نشده است')
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          _InsightChip(
                            text: items[i],
                            soft: kRepOrangeSoft,
                            accent: kRepOrange,
                            icon: Icons.warning_amber_rounded,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  const _InsightChip({
    required this.text,
    required this.soft,
    required this.accent,
    required this.icon,
  });

  final String text;
  final Color soft;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [soft, soft.withValues(alpha: 0.45)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: st(13, FontWeight.w600, kRepInk, height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── نقاط قوت این رابطه ──

class _StrengthsCard extends StatelessWidget {
  const _StrengthsCard({required this.data});

  final CompatibilityReportData data;

  @override
  Widget build(BuildContext context) {
    final items = data.strengths;
    return _Card(
      height: 312,
      accent: kRepGreen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            'نقاط قوت این رابطه',
            color: kRepGreen,
            icon: Icons.verified_rounded,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                  message: 'نقطه قوتی ثبت نشده است')
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          _InsightChip(
                            text: items[i],
                            soft: kRepGreenSoft,
                            accent: kRepGreen,
                            icon: Icons.check_rounded,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── تحلیل ابعاد زندگی مشترک ──

class _DimensionsCard extends StatelessWidget {
  const _DimensionsCard({required this.data});

  final CompatibilityReportData data;

  @override
  Widget build(BuildContext context) {
    final rows = data.dimensions;
    return _Card(
      height: 312,
      accent: kRepPurple,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            'تحلیل ابعاد زندگی مشترک',
            icon: Icons.radar_rounded,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: rows.isEmpty
                ? const _EmptyState(
                  message: 'ابعاد زندگی مشترک ثبت نشده است')
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < rows.length; i++) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: kRepPurpleSoft.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: kRepPurple.withValues(alpha: 0.12),
                                  ),
                                  child: Icon(
                                    rows[i].icon,
                                    size: 15,
                                    color: kRepPurple,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    rows[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: st(12.5, FontWeight.w700, kRepInk),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 5,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: rows[i].fraction,
                                      minHeight: 7,
                                      backgroundColor: const Color(0xFFE8E7F5),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            kRepPurple,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 42,
                                  child: Text(
                                    rows[i].percent,
                                    textAlign: TextAlign.left,
                                    style: st(
                                      12.5,
                                      FontWeight.w800,
                                      kRepPurpleDeep,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i < rows.length - 1) const SizedBox(height: 7),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
// ============================================================
// 🟢 ردیف سوم: نقاط ضعف / هشدارها / خط قرمزها
// ============================================================

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.data, required this.s, required this.wide});

  final CompatibilityReportData data;
  final double s;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    // نقاط ضعف در ردیف «ابعاد» (آنالیتیک) نمایش داده می‌شود
    final items = <Widget>[_WarningsCard(data: data), _RedLineCard(data: data)];
    if (wide) {
      return SizedBox(
        height: 260,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) SizedBox(width: 12 * s),
              Expanded(child: items[i]),
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: 12 * s),
          items[i],
        ],
      ],
    );
  }
}

// ── نقاط ضعف ──

class _WeakCard extends StatelessWidget {
  const _WeakCard({required this.data});

  final CompatibilityReportData data;

  @override
  Widget build(BuildContext context) {
    final items = data.weakPoints;
    return _Card(
      height: 260,
      accent: kRepOrange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            'نقاط ضعف',
            color: kRepOrange,
            icon: Icons.trending_down_rounded,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                  message: 'نقطه ضعفی ثبت نشده است')
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          _InsightChip(
                            text: items[i],
                            soft: kRepOrangeSoft,
                            accent: kRepOrange,
                            icon: Icons.remove_rounded,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── هشدارها ──

class _WarningsCard extends StatelessWidget {
  const _WarningsCard({required this.data});

  final CompatibilityReportData data;

  @override
  Widget build(BuildContext context) {
    final items = data.warnings;
    return _Card(
      height: 260,
      accent: kRepPink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            'هشدارها',
            color: kRepPink,
            icon: Icons.notification_important_rounded,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                  message: 'هشداری ثبت نشده است')
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          _InsightChip(
                            text: items[i],
                            soft: kRepPinkSoft,
                            accent: kRepRed,
                            icon: Icons.priority_high_rounded,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── وضعیت خط قرمزها ──

class _RedLineCard extends StatelessWidget {
  const _RedLineCard({required this.data});

  final CompatibilityReportData data;

  Color _badgeColor(String label) {
    switch (label) {
      case 'ناسازگار':
      case 'قرمز':
        return kRepRed;
      case 'سبک مهم':
        return kRepOrange;
      case 'مهم':
        return kRepPurple;
      case 'متوسط':
        return kRepBlue;
      default:
        return kRepGreen;
    }
  }

  Color _badgeBg(String label) {
    switch (label) {
      case 'ناسازگار':
      case 'قرمز':
        return kRepRedSoft;
      case 'سبک مهم':
        return kRepOrangeSoft;
      case 'مهم':
        return kRepPurpleSoft;
      case 'متوسط':
        return kRepBlueSoft;
      default:
        return kRepGreenSoft;
    }
  }

  Widget _miniBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _badgeBg(label),
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: st(10.5, FontWeight.w600, _badgeColor(label)),
        ),
      ),
    );
  }

  Widget _statusBadge(String status, bool ok) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: ok ? kRepGreenSoft : kRepRedSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ok ? Icons.check_rounded : Icons.close_rounded,
                size: 12,
                color: ok ? kRepGreen : kRepRed,
              ),
              const SizedBox(width: 3),
              Text(
                status,
                style: st(10.5, FontWeight.w600, ok ? kRepGreen : kRepRed),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = data.redlineRows;
    return _Card(
      height: 260,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle('وضعیت خط قرمزها'),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            const Expanded(
              child: _EmptyState(
                message: 'خط قرمزی برای بررسی ثبت نشده است'),
            )
          else ...[
            // هدر جدول
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(
                color: kRepPurpleSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Expanded(flex: 2, child: _MiniHeader('موضوع خط قرمز')),
                  Expanded(child: _MiniHeader(data.manName)),
                  Expanded(child: _MiniHeader(data.womanName)),
                  const Expanded(child: _MiniHeader('وضعیت')),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < rows.length; i++) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: i.isEven
                              ? const Color(0xFFFAFAFE)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                rows[i].topic,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: st(11.5, FontWeight.w600, kRepInk),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: _miniBadge(rows[i].manValue),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: _miniBadge(rows[i].womanValue),
                              ),
                            ),
                            Expanded(
                              child: _statusBadge(rows[i].status, rows[i].ok),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniHeader extends StatelessWidget {
  const _MiniHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: st(11, FontWeight.w700, kRepPurpleDeep),
    );
  }
}
// ============================================================
// 📑 ردیف چهارم: سه کارت بزرگ تحلیلی
// ============================================================

class _BigReportRow extends StatelessWidget {
  const _BigReportRow({
    required this.data,
    required this.s,
    required this.wide,
    this.customerAId,
    this.customerBId,
    this.sourceCaseId,
    this.aiReportLoading = false,
    this.aiReportError,
    this.onRetryAiReport,
  });

  final CompatibilityReportData data;
  final double s;
  final bool wide;
  final int? customerAId;
  final int? customerBId;
  final int? sourceCaseId;
  final bool aiReportLoading;
  final String? aiReportError;
  final VoidCallback? onRetryAiReport;

  @override
  Widget build(BuildContext context) {
    // در موبایل کارت «سازگاری در علایق» به بالای «هشدارها» منتقل می‌شود
    final Widget aiCard = _AiReportCard(
      data: data,
      s: s,
      loading: aiReportLoading,
      errorText: aiReportError,
      onRetry: onRetryAiReport,
    );
    final Widget conclusionCard = _ConclusionCard(
      data: data,
      customerAId: customerAId,
      customerBId: customerBId,
      targetCaseId: sourceCaseId,
    );
    if (wide) {
      // چیدمان دو ستونه: در هر ردیف دو باکس کنار هم
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 380,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: aiCard),
                SizedBox(width: 12 * s),
                Expanded(child: conclusionCard),
              ],
            ),
          ),
        ],
      );
    }
    final items = <Widget>[aiCard, conclusionCard];
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: 12 * s),
          items[i],
        ],
      ],
    );
  }
}

// ── گزارش تحلیلی هوش مصنوعی ──

class _AiReportCard extends StatelessWidget {
  const _AiReportCard({
    required this.data,
    required this.s,
    this.loading = false,
    this.errorText,
    this.onRetry,
  });

  final CompatibilityReportData data;

  /// مقیاس واکنش‌گرا — برای هم‌اندازه‌سازی متن با تب‌های اول/دوم
  final double s;

  /// درخواست گزارش هوش مصنوعی هنوز در جریان است (منتظر پاسخ LLM می‌مانیم)
  final bool loading;

  /// خطای درخواست گزارش (null = بدون خطا)
  final String? errorText;

  /// تلاش مجدد
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final paragraphs = data.aiParagraphs;
    // تا وقتی درخواست در جریان است، حالت بارگذاری نشان داده می‌شود و
    // فقط پس از پایان درخواست (خطا یا خروجی خالی) پیام خطا می‌آید.
    final bool showLoading = loading;
    final bool showLlmError = !loading && !data.aiFromLlm;
    return _Card(
      height: 360,
      aiStyle: true,
      accent: kRepPurple,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: showLlmError
                    ? [kRepRedSoft, Colors.white]
                    : const [
                        Color(0xFF1E1B4B),
                        Color(0xFF312E81),
                        Color(0xFF0E7490),
                      ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    showLlmError
                        ? Icons.cloud_off_rounded
                        : Icons.auto_awesome,
                    size: 18,
                    color: showLlmError ? kRepRed : const Color(0xFFFDE68A),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'گزارش تحلیلی هوش مصنوعی',
                    style: st(
                      14.5,
                      FontWeight.w800,
                      showLlmError ? kRepRed : Colors.white,
                    ),
                  ),
                ),
                if (!showLlmError)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFDE68A), Color(0xFFF9A8D4)],
                      ),
                    ),
                    child: Text(
                      'LLM',
                      style: st(10, FontWeight.w900, const Color(0xFF3B0764)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: showLoading
                ? _llmLoadingBox()
                : showLlmError
                ? _llmErrorBox()
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < paragraphs.length; i++) ...[
                          _aiParagraph(paragraphs[i]),
                          if (i < paragraphs.length - 1)
                            const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
          ),
          if (!showLoading &&
              !showLlmError &&
              data.aiGreenNote.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    kRepGreenSoft,
                    kRepGreenSoft.withValues(alpha: 0.4),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kRepGreen.withValues(alpha: 0.28)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, size: 17, color: kRepGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.aiGreenNote,
                      style: st(12.5, FontWeight.w600, kRepGreen, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _llmLoadingBox() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 14),
          Text(
            'در حال تولید گزارش هوشمند...',
            textAlign: TextAlign.center,
            style: st(13, FontWeight.w700, kRepPurpleDeep),
          ),
          const SizedBox(height: 6),
          Text(
            'تحلیل دقیق دو پرونده زمان‌بر است؛ چند لحظه صبر کنید.',
            textAlign: TextAlign.center,
            style: st(11, FontWeight.w500, kRepSlate, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _llmErrorBox() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: kRepRedSoft,
                shape: BoxShape.circle,
                border: Border.all(color: kRepRed.withValues(alpha: 0.3)),
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 22,
                color: kRepRed,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              errorText?.trim().isNotEmpty == true
                  ? errorText!.trim()
                  : 'خطا در برقراری ارتباط با موتور هوشمند',
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: st(12.5, FontWeight.w700, kRepRed, height: 1.5),
            ),
            const SizedBox(height: 5),
            Text(
              'گزارش تحلیلی در دسترس نیست. لطفاً دوباره تلاش کنید.',
              textAlign: TextAlign.center,
              style: st(10.5, FontWeight.w500, kRepSlate, height: 1.5),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: Text(
                    'تلاش مجدد',
                    style: st(12, FontWeight.w700, kRepPurple),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _aiParagraph(String text) {
    return _AiMarkdownText(text: text, s: s);
  }
}

// ============================================================
// 🤖 رندر متن مارک‌داون‌مانند خروجی مدل زبانی (سبک چت‌بات)
//  - تیتر «## » → نوار عنوان رنگی با گرادیان
//  - «**متن**» → پررنگ با رنگ تاکیدی
//  - «- » فهرست نقطه‌ای | «۱. » فهرست عددی | «> » نقل‌قول | «--- » جداکننده
// ============================================================

class _AiMarkdownText extends StatelessWidget {
  const _AiMarkdownText({required this.text, this.s = 1.0});

  final String text;

  /// مقیاس واکنش‌گرا — سایز متن هم‌اندازه تب‌های اول/دوم یا کمی کوچک‌تر
  final double s;

  static const Color accent = kRepPurple;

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

  /// رنگ بخش بر اساس ایموجی ابتدای تیتر
  Color _sectionColor(String title) {
    if (title.contains('✅') || title.contains('🌿')) return kRepGreen;
    if (title.contains('⚠')) return kRepOrange;
    if (title.contains('💡')) return kRepBlue;
    if (title.contains('❤') || title.contains('💕') || title.contains('💖')) {
      return kRepPink;
    }
    return accent;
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
    final base = st(15 * s, FontWeight.w500, kRepInk, height: 1.8);
    final strong = base.copyWith(fontWeight: FontWeight.w800, color: accent);
    final lines = text.trim().split('\n');
    final children = <Widget>[];
    var orderedIndex = 0;

    for (final raw in lines) {
      final line = raw.trimRight();
      final trimmed = line.trim();

      // --- خط جداکننده ---
      if (RegExp(r'^-{3,}$').hasMatch(trimmed) ||
          RegExp(r'^\*{3,}$').hasMatch(trimmed)) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(height: 1, color: accent.withValues(alpha: 0.25)),
          ),
        );
        continue;
      }

      // --- تیتر ---
      final heading = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(trimmed);
      if (heading != null) {
        final hText = heading.group(2)?.trim() ?? '';
        final color = _sectionColor(hText);
        children.add(
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.16),
                  color.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border(right: BorderSide(color: color, width: 4)),
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(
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
                        st(15.5 * s, FontWeight.w800, kRepInk),
                        st(15.5 * s, FontWeight.w800, color),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // --- نقل‌قول ---
      if (trimmed.startsWith('>')) {
        final quoteText = trimmed.replaceFirst(RegExp(r'^>\s?'), '');
        if (quoteText.isNotEmpty) {
          children.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kRepPurpleSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  right: BorderSide(
                    color: accent.withValues(alpha: 0.6),
                    width: 3,
                  ),
                ),
              ),
              child: Text.rich(
                TextSpan(children: _spans(quoteText, base, strong)),
              ),
            ),
          );
        }
        continue;
      }

      // --- لیست عددی ---
      final numbered = RegExp(r'^\d+[\.\)]\s+(.*)$').firstMatch(trimmed);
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
                    style: st(11, FontWeight.w800, accent),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: _spans(itemText, base, strong)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // --- لیست نقطه‌ای ---
      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        final itemText = trimmed.replaceFirst(RegExp(r'^[-*]\s'), '');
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
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: _spans(itemText, base, strong)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      if (trimmed.isEmpty) {
        children.add(const SizedBox(height: 4));
        continue;
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text.rich(TextSpan(children: _spans(line, base, strong))),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

// ── نتیجه‌گیری نهایی ──
//
// متن و رنگ این باکس با «تمپلیت» بر اساس دو عامل تعیین می‌شود:
//   ۱) درصد تطابق ترکیبی (matchValue)
//   ۲) رد شدن خط قرمزهای دو طرف (redlinesPassed)

class _ConclusionTone {
  final Color color;
  final Color soft;
  final String title;
  final String body;
  const _ConclusionTone({
    required this.color,
    required this.soft,
    required this.title,
    required this.body,
  });
}

_ConclusionTone _conclusionTone(CompatibilityReportData data) {
  final double pct = data.matchValue.clamp(0, 100);
  final bool redlinesOk = data.redlinesPassed;

  if (!redlinesOk) {
    // خط قرمز رد نشده → هرگز سبز نمی‌شود
    final Color color = pct >= 75 ? kRepOrange : kRepRed;
    final Color soft = pct >= 75 ? kRepOrangeSoft : kRepRedSoft;
    return _ConclusionTone(
      color: color,
      soft: soft,
      title: pct >= 75
          ? 'این تطابق با وجود تناسب خوب، نیازمند رفع خط قرمزهاست.'
          : 'این تطابق توصیه نمی\u200Cشود؛ خط قرمزهای مهم رد نشده است.',
      body: pct >= 75
          ? 'اگرچه درصد تطابق ${faNum(pct.round().toString())}٪ و تناسب قابل قبولی بین '
                '${data.manName} و ${data.womanName} وجود دارد، اما خط قرمزهای یکی از '
                'طرفین نقض شده است. تا زمانی که این موارد حل‌وفصل نشوند، ادامه فرایند '
                'توصیه نمی\u200Cشود.'
          : 'درصد تطابق ${faNum(pct.round().toString())}٪ در سطح پایینی قرار دارد و در '
                'عین حال خط قرمزهای طرفین نقض شده است. این ترکیب برای ادامه مسیر مناسب '
                'ارزیابی نمی\u200Cشود و معرفی این دو توصیه نمی\u200Cشود.',
    );
  }

  if (pct >= 85) {
    return _ConclusionTone(
      color: kRepGreen,
      soft: kRepGreenSoft,
      title: 'این دو نفر برای ازدواج مناسب هستند.',
      body:
          'درصد تطابق ${faNum(pct.round().toString())}٪ در سطح بسیار خوبی قرار دارد و '
          'خط قرمزهای هر دو طرف رد شده است. همخوانی بالای معیارها بین ${data.manName} '
          'و ${data.womanName} نشان می\u200Cدهد ادامه فرایند آشنایی با اطمینان قابل '
          'انجام است.',
    );
  }
  if (pct >= 70) {
    return _ConclusionTone(
      color: kRepGreen,
      soft: kRepGreenSoft,
      title: 'این تطابق در وضعیت خوبی قرار دارد.',
      body:
          'درصد تطابق ${faNum(pct.round().toString())}٪ خوب ارزیابی می\u200Cشود و خط '
          'قرمزهای طرفین نیز رد شده است. ${data.manName} و ${data.womanName} می\u200Cتوانند '
          'با گفت‌وگوی بیشتر درباره موارد جزئی، مسیر آشنایی را ادامه دهند.',
    );
  }
  if (pct >= 55) {
    return _ConclusionTone(
      color: kRepOrange,
      soft: kRepOrangeSoft,
      title: 'این تطابق نیازمند بررسی بیشتر است.',
      body:
          'درصد تطابق ${faNum(pct.round().toString())}٪ متوسط است. هرچند خط قرمزهای '
          'طرفین نقض نشده، تفاوت\u200Cهای قابل توجهی در معیارها وجود دارد. پیش از تصمیم '
          'نهایی، گفت‌وگو و بررسی دقیق\u200Cتر توصیه می\u200Cشود.',
    );
  }
  return _ConclusionTone(
    color: kRepRed,
    soft: kRepRedSoft,
    title: 'این تطابق توصیه نمی\u200Cشود.',
    body:
        'درصد تطابق ${faNum(pct.round().toString())}٪ در سطح پایینی قرار دارد. با وجود '
        'رد نشدن خط قرمزها، همخوانی معیارهای ${data.manName} و ${data.womanName} برای '
        'ادامه فرایند کافی نیست.',
  );
}

class _ConclusionCard extends StatefulWidget {
  const _ConclusionCard({
    required this.data,
    this.customerAId,
    this.customerBId,
    this.targetCaseId,
  });

  final CompatibilityReportData data;
  final int? customerAId;
  final int? customerBId;

  /// پرونده‌ی متقاضیِ اصلی — پس از معرفی موفق به جزئیات همین پرونده برمی‌گردیم
  final int? targetCaseId;

  @override
  State<_ConclusionCard> createState() => _ConclusionCardState();
}

class _ConclusionCardState extends State<_ConclusionCard> {
  final AcquaintanceService _service = AcquaintanceService();
  bool _loading = true;
  bool _busy = false;
  Map<String, dynamic>? _status;

  CompatibilityReportData get data => widget.data;

  @override
  void initState() {
    super.initState();
    if (widget.customerAId != null && widget.customerBId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _service.pairStatus(
      customerAId: widget.customerAId!,
      customerBId: widget.customerBId!,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _status =
          result['success'] == true && result['data'] is Map<String, dynamic>
          ? result['data'] as Map<String, dynamic>
          : null;
    });
  }

  Map<String, dynamic>? get _request {
    final r = _status?['request'];
    return r is Map<String, dynamic> ? r : null;
  }

  String get _reqStatus => (_request?['status'] ?? '').toString();

  int? get _requestId => (_request?['id'] as num?)?.toInt();

  bool get _allClear => data.redlinesPassed && data.matchValue >= 70;

  Future<void> _sendRequest() async {
    // دیالوگ تأیید هم‌سبک با دیالوگ حذف نقش (DialogService)
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'ارسال درخواست معرفی',
      message:
          'آیا از ارسال درخواست معرفی بین این دو نفر اطمینان دارید؟\n'
          'پس از ارسال، این درخواست برای تصمیم‌گیری ارائه می‌شود.',
      confirmText: 'ارسال',
      cancelText: 'انصراف',
    );

    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    final result = await _service.pairSendRequest(
      customerAId: widget.customerAId!,
      customerBId: widget.customerBId!,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (result['success'] == true) {
      await DialogService().success(
        context: context,
        title: 'معرفی انجام شد',
        message: 'درخواست معرفی با موفقیت ارسال شد.',
      );
      if (!mounted) return;
      _exitToTargetCase();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ارسال درخواست معرفی',
      );
    }
  }

  Future<void> _decide({required bool approve}) async {
    final requestId = _requestId;
    if (requestId == null) return;

    final confirmed = await DialogService().confirmAction(
      context: context,
      title: approve ? 'تایید درخواست' : 'رد درخواست',
      message: approve
          ? 'با تایید این درخواست، پسر درخواست دختر را مشاهده خواهد کرد.\nادامه می‌دهید؟'
          : 'با رد این درخواست، درخواست دختر برای پسر ارسال نخواهد شد.\nادامه می‌دهید؟',
      confirmText: approve ? 'تایید' : 'رد',
      cancelText: 'انصراف',
      confirmColor: approve ? null : const Color(0xFFEF476F),
      icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
    );

    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    final result = approve
        ? await _service.staffMediatorApprove(requestId: requestId)
        : await _service.staffMediatorReject(requestId: requestId);
    if (!mounted) return;
    setState(() => _busy = false);

    if (result['success'] == true) {
      await DialogService().success(
        context: context,
        title: approve ? 'درخواست تایید شد' : 'درخواست رد شد',
        message: approve
            ? 'درخواست توسط واسط تایید شد و برای پسر ارسال می‌شود.'
            : 'درخواست رد شد و طرف مقابل دیگر آن را در جستجو نمی‌بیند.',
      );
      if (!mounted) return;
      _exitToTargetCase();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ثبت تصمیم واسط',
      );
    }
  }

  /// خروج از داشبورد و رفتن به جزئیات پرونده‌ی متقاضیِ جستجو
  void _exitToTargetCase() {
    // اولویت: پرونده‌ی پاس‌داده‌شده؛ در غیر این صورت پرونده‌ی متقاضی A از pair-status
    final int? caseId =
        widget.targetCaseId ?? (_status?['case_a_id'] as num?)?.toInt();
    if (caseId != null && caseId > 0) {
      context.go('/matchmaking/cases/$caseId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final _ConclusionTone tone = _conclusionTone(data);
    // اگر هیچ داده‌ی واقعی در دسترس نیست، به‌جای نتیجه‌گیری ساختگی حالت خالی نشان بده
    final bool noData =
        data.mainPercents.isEmpty && data.successPercent.isEmpty;
    return _Card(
      height: 360,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: noData ? const Color(0xFFF3F4FA) : tone.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  noData
                      ? Icons.inbox_outlined
                      : (data.redlinesPassed && data.matchValue >= 70
                            ? Icons.check_rounded
                            : Icons.flag_rounded),
                  size: 21,
                  color: noData ? kRepSlate : tone.color,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'نتیجه\u200Cگیری نهایی',
                  style: st(15.5, FontWeight.w700, kRepPurpleDeep),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: noData
                ? const _EmptyState(
                  message: 'داده‌ای برای نتیجه\u200Cگیری ثبت نشده است',
                  )
                : Column(
                    children: [
                      Center(
                        child: Text(
                          tone.title,
                          textAlign: TextAlign.center,
                          style: st(
                            18.5,
                            FontWeight.w800,
                            tone.color,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Text(
                            tone.body,
                            textAlign: TextAlign.center,
                            style: st(
                              13,
                              FontWeight.w500,
                              kRepSlate,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (!noData) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: tone.soft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tone.color.withValues(alpha: 0.25)),
              ),
              child: Center(
                child: Text(
                  data.successPercent,
                  style: st(14.5, FontWeight.w800, tone.color),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _introAction(),
          ],
        ],
      ),
    );
  }

  Widget _introAction() {
    if (_loading) {
      return const SizedBox(
        height: 34,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final String status = _reqStatus;

    // درخواست دختر → پسر: واسط باید تایید یا رد کند
    if (_request != null && status == 'mediator_pending') {
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : () => _decide(approve: true),
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text(
                  'تایید',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 36,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _decide(approve: false),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text(
                  'رد',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // تایید نهایی → طرفین در مرحله آشنایی هستند؛ دکمه‌ای نمایش داده نمی‌شود
    if (status == 'approved') return const SizedBox.shrink();

    if (!_allClear) return const SizedBox.shrink();

    if (_request == null) {
      return SizedBox(
        height: 38,
        child: ElevatedButton.icon(
          onPressed: _busy ? null : _sendRequest,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.favorite_rounded, size: 16),
          label: Text('معرفی', style: st(13, FontWeight.w700, Colors.white)),
        ),
      );
    }

    switch (status) {
      case 'pending':
        return _statusNote(
          'درخواست معرفی ارسال شده و در انتظار تصمیم دختر است.',
        );
      case 'mediator_approved':
        return _statusNote(
          'درخواست توسط واسط تایید شده و در انتظار پاسخ پسر است.',
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _statusNote(String text) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: kRepOrangeSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kRepOrange.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, size: 15, color: kRepOrange),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: st(12, FontWeight.w600, kRepOrange),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🔄 ساخت داده‌ی گزارش از پاسخ کامل تحلیل دو نفره
// ============================================================

CompatibilityReportData buildCompatibilityReportData(PairAnalysisResponse res) {
  final personA = res.personA;
  final personB = res.personB;

  // تعیین جنسیت از داده‌های بک‌اند (نه از ترتیب A/B)
  final bool aIsMale =
      personA.candidate.gender == 'male' ||
      (personA.candidate.gender != 'female' &&
          personB.candidate.gender == 'female');

  final man = aIsMale ? personA : personB;
  final woman = aIsMale ? personB : personA;

  final manName = man.candidate.fullName.isEmpty
      ? 'فرد اول'
      : man.candidate.fullName;
  final womanName = woman.candidate.fullName.isEmpty
      ? 'فرد دوم'
      : woman.candidate.fullName;

  final scores = res.scores;
  final double combined = scores.combined;
  final double similarity = scores.similarity;
  final double mutual = scores.mutual;
  final double womanToMan = aIsMale ? scores.bToA : scores.aToB;
  final double manToWoman = aIsMale ? scores.aToB : scores.bToA;

  final details = res.compatibilityDetails.isNotEmpty
      ? res.compatibilityDetails
      : res.aToBDetails;

  // درصدهای اصلی
  final mainPercents = <ReportRing>[
    ReportRing(
      label: 'شباهت کلی شخصیت‌ها',
      percent: _pct(similarity),
      fraction: (similarity / 100).clamp(0.0, 1.0),
      color: kRepGreen,
    ),
    ReportRing(
      label: '$womanName به $manName',
      percent: _pct(womanToMan),
      fraction: (womanToMan / 100).clamp(0.0, 1.0),
      color: kRepBlue,
    ),
    ReportRing(
      label: '$manName به $womanName',
      percent: _pct(manToWoman),
      fraction: (manToWoman / 100).clamp(0.0, 1.0),
      color: kRepPink,
    ),
    ReportRing(
      label: 'سازگاری ارتباطی',
      percent: _pct(mutual),
      fraction: (mutual / 100).clamp(0.0, 1.0),
      color: kRepPurple,
    ),
  ];

  // درصدهای تکمیلی — تا ۵ مورد از جزئیات تطابق واقعی (بدون داده‌ی نمونه)
  const extraColors = <Color>[
    kRepPurple,
    kRepGreen,
    kRepOrange,
    kRepBlue,
    kRepPink,
  ];
  final extraPercents = <ReportRing>[
    for (int i = 0; i < details.length && i < 5; i++)
      ReportRing(
        label: details[i].label,
        percent: _pct(details[i].score * 100),
        fraction: details[i].score.clamp(0.0, 1.0),
        color: extraColors[i % extraColors.length],
        size: 54,
        titleSize: 9,
      ),
  ];

  // ابعاد زندگی مشترک
  final dimensions = details
      .map(
        (d) => ReportDimensionRow(
          label: d.label,
          percent: _pct(d.score * 100),
          fraction: d.score.clamp(0.0, 1.0),
          icon: _dimIcon(d.label),
        ),
      )
      .toList();

  // نقاط قوت، موارد قابل توجه و نقاط ضعف بر اساس امتیاز
  final strengths = details
      .where((d) => d.score >= 0.8)
      .map((d) => d.label)
      .where((l) => l.trim().isNotEmpty)
      .toList();
  final notableItems = details
      .where((d) => d.score >= 0.6 && d.score < 0.8)
      .map((d) => d.label)
      .where((l) => l.trim().isNotEmpty)
      .toList();
  final weakPoints = details
      .where((d) => d.score < 0.6)
      .map((d) => d.label)
      .where((l) => l.trim().isNotEmpty)
      .toList();

  // هشدارها — از روان‌شناختی و تکمیلی
  final warnings = <String>[
    ...res.psych.selfA.map((w) => w.message),
    ...res.psych.selfB.map((w) => w.message),
    ...res.psych.cross.map((w) => w.message),
    ...res.extraWarnings.map((w) => w.message),
  ].where((m) => m.trim().isNotEmpty).toList();

  // خط قرمزها — از دلایل مشروح هر طرف
  final redlineRows = <ReportRedlineRow>[];
  void addRedline(Map<String, dynamic> r, {required bool manSide}) {
    final reason = (r['reason'] as String?)?.trim() ?? '';
    final ok = reason.isEmpty;
    final value = ok ? 'سازگار' : 'قرمز';
    redlineRows.add(
      ReportRedlineRow(
        topic: (r['title'] as String?) ?? ((r['key'] as String?) ?? '—'),
        manValue: manSide ? value : '—',
        womanValue: manSide ? '—' : value,
        status: ok ? 'سازگار' : 'ناسازگار',
        ok: ok,
      ),
    );
  }

  for (final r in res.redlines.aAnnotated) {
    addRedline(r, manSide: aIsMale);
  }
  for (final r in res.redlines.bAnnotated) {
    addRedline(r, manSide: !aIsMale);
  }

  // پاراگراف‌های هوش مصنوعی — فقط از خروجی واقعی سرور (بدون داده‌ی نمونه)
  final aiParagraphs = <String>[
    if (res.recommendation.trim().isNotEmpty) res.recommendation,
    if (res.reportText.trim().isNotEmpty) res.reportText,
  ];

  final bool good = res.redlines.passed && res.psychSummary.high == 0;

  // نکات مهم — فقط از داده‌ی واقعی
  final derivedTips = <ReportTip>[
    if (res.redlines.passed)
      const ReportTip(
        text: 'خط قرمز خاصی بین این دو نفر مشاهده نشد',
        icon: Icons.verified_outlined,
        color: kRepPurple,
      ),
    if (res.psychSummary.high == 0)
      const ReportTip(
        text: 'شرایط روان‌شناختی در وضعیت مطلوبی قرار دارد',
        icon: Icons.check_circle_outline,
        color: kRepGreen,
      ),
  ];

  return CompatibilityReportData(
    manName: manName,
    womanName: womanName,
    mainPercents: mainPercents,
    extraPercents: extraPercents,
    notableItems: notableItems,
    strengths: strengths,
    dimensions: dimensions,
    weakPoints: weakPoints,
    warnings: warnings,
    redlineRows: redlineRows,
    aiParagraphs: aiParagraphs,
    aiGreenNote: good
        ? 'شرایط کلی این تطابق مطلوب است؛ با مدیریت گفتگوها، آینده مناسبی پیش رو خواهد بود.'
        : 'تعدادی هشدار و خط قرمز شناسایی شده است؛ پیش از ادامه فرایند، این موارد را جدی بگیرید.',
    conclusionTitle: good
        ? 'این دو نفر برای ازدواج مناسب هستند.'
        : 'این تطابق نیاز به بررسی بیشتر دارد.',
    conclusionBody: res.recommendation.trim().isNotEmpty
        ? res.recommendation
        : 'بر اساس داده‌های ثبت‌شده و شاخص‌های تطابق، سازگاری کلی این دو نفر ارزیابی شده است؛ موارد باقی‌مانده با گفتگو قابل مدیریت است.',
    matchValue: combined,
    redlinesPassed: res.redlines.passed,
    successPercent: 'احتمال موفقیت زندگی مشترک: ${_pct(combined)}',
    tips: derivedTips,
    endMessage: good
        ? 'توصیه ما: با توجه به نتایج این تحلیل، در صورت تمایل می‌توانید با آگاهی بیشتر وارد مرحله بعد شوید.'
        : 'توصیه ما: پیش از هر تصمیم نهایی، موارد مطرح‌شده را با مشاور بررسی کنید.',
  );
}

// ============================================================
// 🔄 ساخت داده‌ی گزارش از SmartMatchDetails
// ============================================================

CompatibilityReportData buildCompatibilityReportFromDetails(
  SmartMatchDetails details,
) {
  final manName = details.man.name;
  final womanName = details.woman.name;

  double factorFraction(int index, double fallback) =>
      index < details.factors.length
      ? details.factors[index].fraction
      : fallback;
  String factorPercent(int index, double fallback) =>
      index < details.factors.length
      ? details.factors[index].percent
      : _pct(fallback * 100);

  const extraColors = <Color>[
    kRepPurple,
    kRepGreen,
    kRepOrange,
    kRepBlue,
    kRepPink,
  ];
  final extraPercents = <ReportRing>[
    for (int i = 3; i < details.factors.length && i < 8; i++)
      ReportRing(
        label: details.factors[i].name,
        percent: details.factors[i].percent,
        fraction: details.factors[i].fraction.clamp(0.0, 1.0),
        color: extraColors[(i - 3) % extraColors.length],
        size: 54,
        titleSize: 9,
      ),
  ];

  final dimensions = details.factors
      .map(
        (f) => ReportDimensionRow(
          label: f.name,
          percent: f.percent,
          fraction: f.fraction.clamp(0.0, 1.0),
          icon: _dimIcon(f.name),
        ),
      )
      .toList();

  final derivedNotable = details.rows
      .where((r) => r.percent < 0.85)
      .map((r) => r.title)
      .where((l) => l.trim().isNotEmpty)
      .toList();
  final derivedWeak = details.rows
      .where((r) => r.percent < 0.65)
      .map((r) => r.title)
      .where((l) => l.trim().isNotEmpty)
      .toList();

  final aiParagraphs = <String>[
    if (details.aiSummary.trim().isNotEmpty) details.aiSummary,
    if (details.reportText.trim().isNotEmpty) details.reportText,
  ];

  final derivedTips = details.aiTips
      .map(
        (t) => ReportTip(
          text: t,
          icon: Icons.tips_and_updates_outlined,
          color: kRepPurple,
        ),
      )
      .toList();

  final bool good = details.matchFraction >= 0.75;

  return CompatibilityReportData(
    manName: manName,
    womanName: womanName,
    mainPercents: [
      ReportRing(
        label: 'شباهت کلی شخصیت‌ها',
        percent: details.matchPercent,
        fraction: details.matchFraction.clamp(0.0, 1.0),
        color: kRepGreen,
      ),
      ReportRing(
        label: '$womanName به $manName',
        percent: factorPercent(0, details.matchFraction),
        fraction: factorFraction(0, details.matchFraction).clamp(0.0, 1.0),
        color: kRepBlue,
      ),
      ReportRing(
        label: '$manName به $womanName',
        percent: factorPercent(1, details.matchFraction),
        fraction: factorFraction(1, details.matchFraction).clamp(0.0, 1.0),
        color: kRepPink,
      ),
      ReportRing(
        label: 'سازگاری ارتباطی',
        percent: factorPercent(2, details.matchFraction),
        fraction: factorFraction(2, details.matchFraction).clamp(0.0, 1.0),
        color: kRepPurple,
      ),
    ],
    extraPercents: extraPercents,
    notableItems: derivedNotable,
    strengths: details.aiStrengths,
    dimensions: dimensions,
    weakPoints: derivedWeak,
    warnings: details.aiWarnings,
    redlineRows: const [],
    aiParagraphs: aiParagraphs,
    aiGreenNote: details.aiConclusion,
    conclusionTitle: good
        ? 'این دو نفر برای ازدواج مناسب هستند.'
        : 'این تطابق نیاز به بررسی بیشتر دارد.',
    conclusionBody: details.aiSummary,
    matchValue: details.matchFraction * 100,
    redlinesPassed: details.redlinesPassed,
    successPercent: 'احتمال موفقیت زندگی مشترک: ${details.matchPercent}',
    tips: derivedTips,
    endMessage:
        'توصیه ما: با توجه به نتایج این تحلیل، در صورت تمایل می‌توانید با آگاهی بیشتر وارد مرحله بعد شوید.',
  );
}
