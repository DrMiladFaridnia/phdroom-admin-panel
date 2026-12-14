// lib/app/pages/personality_tests/personality_test_result_view.dart

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart' as intl;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:smart_admin_app/shared/personality_tests/pages/pdf_file_save.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/personality_tests/services/exam/exam_admin_service.dart'
    show displayResultSummary, examTypeLabel;
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/_route_breadcrumb_model.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/route_breadcrumb/route_breadcrumb.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/cattell_interpretations.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/cattell_test_questions.dart'
    show cattellQuestionsRaw, cattellOptionsRaw;
import 'package:smart_admin_app/shared/personality_tests/pages/neo_test_questions.dart' show neoQuestionsRaw;
import 'package:smart_admin_app/shared/personality_tests/pages/pmc_test_questions.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/epi_test_questions.dart';

String _toPersian(dynamic input) {
  if (input == null) return '';
  final String text = input.toString();
  const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  String result = text;
  for (int i = 0; i < english.length; i++) {
    result = result.replaceAll(english[i], persian[i]);
  }
  return result;
}

class PersonalityTestResultView extends StatefulWidget {
  final Map<String, dynamic>? resultData;
  final int? resultId;
  final String testType; // 'NEO' or 'CATTELL'
  final bool isPopup;

  /// فقط تب پاسخ‌ها — بدون خلاصه/نمودار/تحلیل (درخواست مشتری پس از اتمام آزمون).
  final bool answersOnly;

  /// notifier وضعیت «در حال تولید PDF» — دیالوگ همین را به دکمهٔ فوتر کیت
  /// (AdminPrimaryButton) می‌دهد تا اسپینر با عملیات بدنه هم‌وضعیت بماند.
  final ValueNotifier<bool>? exportBusy;

  const PersonalityTestResultView({
    super.key,
    this.resultData,
    this.resultId,
    required this.testType,
    this.isPopup = false,
    this.answersOnly = false,
    this.exportBusy,
  });

  /// دیالوگ نمایش نتیجه — روی Shell مشترک کیت ادمین (KitModal روی دسکتاپ،
  /// شیت موبایل زیر ۱۱۰۰px)؛ هدر/فوتر و دکمه‌ها از کیت‌اند، دقیقاً مثل
  /// دیالوگ مشاهدهٔ تخفیف (showDiscountDetailsDialog).
  static void show(
    BuildContext context, {
    Map<String, dynamic>? resultData,
    int? resultId,
    required String testType,
    bool answersOnly = false,
  }) {
    final busy = ValueNotifier<bool>(false);
    final bodyKey = GlobalKey<PersonalityTestResultViewState>();
    // PMC خروجی PDF ندارد (نه نموداری برای کپچر، نه قالب صفحه‌بندی‌شده)؛
    // دکمهٔ بی‌کار در فوتر نمی‌نشیند.
    final canExport = !answersOnly && testType != 'PMC';

    showAdminDialog<void>(
      context,
      title: answersOnly
          ? 'پاسخ‌های آزمون ${examTypeLabel(testType)}'
          : 'گزارش تحلیلی آزمون ${examTypeLabel(testType)}',
      subtitle: answersOnly
          ? 'فقط پاسخ‌های ثبت‌شدهٔ شما'
          : 'تحلیل جامع و نتایج نهایی شاخص‌های روان‌شناختی',
      icon: answersOnly ? Icons.list_alt_rounded : Icons.analytics_rounded,
      width: answersOnly ? 720 : 1180,
      height: answersOnly ? 720 : 880,
      expandSheet: true,
      body: PersonalityTestResultView(
        key: bodyKey,
        resultData: resultData,
        resultId: resultId,
        testType: testType,
        isPopup: true,
        answersOnly: answersOnly,
        exportBusy: busy,
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        if (canExport) ...[
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: busy,
            label: 'دریافت خروجی PDF',
            icon: Icons.picture_as_pdf_rounded,
            onPressed: () => bodyKey.currentState?.exportToPdf(),
          ),
        ],
      ],
      // notifier پس از بسته شدن دیالوگ آزاد می‌شود؛ بدنه پیش از آن
      // unmount شده و دیگر روی آن نمی‌نویسد (همهٔ نوشتن‌ها با mounted).
    ).whenComplete(() => busy.dispose());
  }

  @override
  State<PersonalityTestResultView> createState() =>
      PersonalityTestResultViewState();
}

class PersonalityTestResultViewState extends State<PersonalityTestResultView> {
  Map<String, dynamic>? _result;
  bool _isLoading = false;
  String? _error;
  final ApiClient _apiClient = ApiClient();
  final GlobalKey _chartKey = GlobalKey();
  final GlobalKey<_ExamReportScaffoldState> _scaffoldKey =
      GlobalKey<_ExamReportScaffoldState>();
  String? _aiOverallSummary;

  /// وضعیت خروجی PDF — در حالت دیالوگ همان notifier فوتر کیت است تا
  /// اسپینر دکمهٔ AdminPrimaryButton با عملیات بدنه هم‌وضعیت بماند.
  ValueNotifier<bool> get _exportBusy => widget.exportBusy ?? _ownBusy;
  final ValueNotifier<bool> _ownBusy = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    if (widget.resultData != null) {
      _result = widget.resultData;
    } else if (widget.resultId != null) {
      _fetchResult();
    }
  }

  @override
  void dispose() {
    // notifier مشترک متعلق به دیالوگ است و خودش آزاد می‌شود.
    if (widget.exportBusy == null) _ownBusy.dispose();
    super.dispose();
  }

  Future<void> _fetchResult() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final centerProvider = context.read<CenterProvider>();
      final response = await _apiClient.dio.get(
        '/api/personality-tests/results/${widget.resultId}/',
        queryParameters: {
          if (centerProvider.centerId != -1)
            'center_id': centerProvider.centerId,
          if (centerProvider.regionId != -1)
            'region_id': centerProvider.regionId,
        },
      );
      if (mounted) {
        setState(() {
          _result = response.data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'خطا در دریافت نتیجه: $e';
          _isLoading = false;
        });
      }
    }
  }

  static pw.Font? _cachedFont;
  static pw.Font? _cachedFontBold;

  /// نام کاربر برای نام فایل PDF (سرِ صفحهٔ جلد هم همین را نشان می‌دهد).
  String get _reportUserName =>
      _result?['customer_name'] ?? _result?['customer_username'] ?? 'نامشخص';

  /// خروجی PDF — فوتر کیت دیالوگ این متد را از بدنه صدا می‌زند.
  ///
  /// § همان الگوی گواهی/رسید (sharePdf): در وب مستقیماً فایل دانلود می‌شود؛
  /// layoutPdf فقط پیش‌نمایش چاپ باز می‌کرد که «لینک اشتباه» به نظر می‌رسید
  /// و چیزی دانلود نمی‌شد.
  Future<void> exportToPdf() async {
    if (!mounted || _exportBusy.value) return;
    _exportBusy.value = true;
    try {
      final bytes = await buildReportBytes();
      final filename = 'Report_${widget.testType}_${_reportUserName}.pdf';
      // دانلود مستقیم — نه شیت اشتراک‌گذاری.
      final saved = await FileDownload.saveBytes(
        bytes,
        filename,
        mimeType: 'application/pdf',
      );
      if (mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              FileDownload.successMessage(saved),
              style: const TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'ذخیره فایل در پوشه دانلودها ناموفق بود',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("PDF Export Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'خطا در تولید PDF: $e',
              style: const TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) _exportBusy.value = false;
    }
  }

  /// بایت‌های خام PDF — جدا از sharePdf تا در تست (بدون پلاگین چاپ) آزمودنی باشد.
  Future<Uint8List> buildReportBytes() async {
    // بلاک ساده — بدنهٔ قبلی داخل `try` بود و تورفتگی‌اش دست‌نخورده می‌ماند.
    {
      // ۰. نمودار در تب خودش است و TabBarView تب دور را نمی‌سازد؛ برای
      //    کپچر زنده اول تب نمودار را جلو می‌آوریم (بعد برمی‌گردد).
      final restoreIndex = _scaffoldKey.currentState?.revealChartsForCapture();
      if (restoreIndex != null) {
        await Future.delayed(const Duration(milliseconds: 400));
      }

      // ۱. بهینه‌سازی کپچر نمودار (رزولوشن بهینه برای سرعت بالا)
      final boundary =
          _chartKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      Uint8List? chartImage;
      if (boundary != null) {
        try {
          final image = await boundary.toImage(
            pixelRatio: 1.5,
          ); // کاهش برای سرعت بیشتر
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          chartImage = byteData?.buffer.asUint8List();
        } catch (e) {
          debugPrint("Chart Capture Error: $e");
        }
      }
      _scaffoldKey.currentState?.restoreTab(restoreIndex);

      // ۲. لود فونت‌ها فقط در صورتی که در کش نباشند
      if (_cachedFont == null) {
        final fontData = await rootBundle.load(
          "fonts/vazirmatn/IRANYekanX-Regular.ttf",
        );
        _cachedFont = pw.Font.ttf(fontData);
      }
      if (_cachedFontBold == null) {
        final fontBoldData = await rootBundle.load(
          "fonts/vazirmatn/IRANYekanX-Bold.ttf",
        );
        _cachedFontBold = pw.Font.ttf(fontBoldData);
      }

      final ttf = _cachedFont!;
      final ttfBold = _cachedFontBold!;

      final String userName =
          _result?['customer_name'] ??
          _result?['customer_username'] ??
          'نامشخص';
      final String moshaverName = _result?['moshaver_username'] ?? 'ندارد';

      // همان داده‌ای که در تب‌های گزارش دیده می‌شود — بدون قالب تصویری شکننده.
      final spec = _ExamReportSpec(widget.testType, _result ?? {});
      final aiInterps = spec.aiInterpretations;
      final interpreted = (_result?['is_interpreted'] == true);
      final statusLabel = interpreted ? 'تفسیرشده' : 'در حال انجام';
      final summaryText = displayResultSummary(
        _result?['result_summary']?.toString(),
        interpreted: interpreted,
      );
      final examName = (_result?['exam_name']?.toString().trim().isNotEmpty == true)
          ? _result!['exam_name'].toString().trim()
          : examTypeLabel(widget.testType);

      String _formatJalali(String? iso) {
        if (iso == null || iso.isEmpty) return 'نامشخص';
        try {
          final dt = DateTime.parse(iso);
          final j = Jalali.fromDateTime(dt);
          return '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}'
              .toPersianDigit();
        } catch (_) {
          return 'نامشخص';
        }
      }

      final testDateJalali = _formatJalali(_result?['test_date']?.toString());
      final reportDateJalali = _formatJalali(DateTime.now().toIso8601String());

      final factorsList = spec.factorEntries().map((entry) {
        final key = entry.key;
        final value = entry.value;
        final poles = spec.factorPoles(key, value);
        final polesText = (poles.$1.isNotEmpty || poles.$2.isNotEmpty)
            ? '${poles.$1} / ${poles.$2}'
            : '';
        final numeric = _ExamReportSpec.numericScore(widget.testType, value);
        return {
          'name': spec.factorTitle(key, value),
          'poles': polesText,
          'score': numeric == null
              ? null
              : (numeric % 1 == 0 ? numeric.round() : numeric),
          'level': value['level']?.toString().trim() ?? '',
          'static_description':
              value['description'] ??
              value['desc'] ??
              (widget.testType == 'CATTELL'
                  ? cattellInterpretations[key]?.description
                  : '') ??
              '',
          'ai_description': humanizeFactorCodes(
            sanitizeAiText(aiInterps[key]?.toString()),
            spec.factorLabels,
          ),
        };
      }).toList();

      PdfColor levelColor(String level) {
        if (level.contains('بالا')) return PdfColors.green700;
        if (level.contains('پایین')) return PdfColors.red700;
        if (level.contains('متوسط')) return PdfColors.blue700;
        return PdfColors.grey700;
      }

      final descriptions = <String, String>{
        'NEO':
            'پرسشنامه نئو پنج عامل بزرگ شخصیت را می‌سنجد و تصویری علمی از سبک رفتاری و هیجانی فرد ارائه می‌دهد.',
        'CATTELL':
            'آزمون ۱۶ عاملی کتل (16PF) مولفه‌های زیربنایی شخصیت را با نمرهٔ استن ارزیابی می‌کند.',
        'EPI':
            'پرسشنامه شاکله با انتخاب اجباری الف/ب تمایلات شخصیتی را آشکار می‌سازد؛ تفسیر نهایی با مشاور است.',
        'PMC':
            'پرسشنامه ارزیابی اولیه PMC ابعاد آمادگی و نگرش‌های مرتبط با مشاوره پیش از ازدواج را پوشش می‌دهد.',
      };

      final pdf = pw.Document(compress: false);
      final chartMemoImage =
          chartImage != null ? pw.MemoryImage(chartImage) : null;
      final overall = sanitizeAiText(
        _aiOverallSummary ?? _result?['interpretation']?.toString(),
      );

      pw.Widget infoChip(String label, String value) {
        return pw.Container(
          width: 118,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: PdfColors.blue100),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
            ],
          ),
        );
      }

      // صفحهٔ جلد — همان کارت‌های اطلاعاتی گزارش روی صفحه
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
          textDirection: pw.TextDirection.rtl,
          margin: const pw.EdgeInsets.all(28),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.all(22),
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.blue900,
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(14)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'گزارش تحلیلی آزمون',
                        style: pw.TextStyle(
                          fontSize: 11,
                          color: PdfColors.blue100,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        examName,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'آزمودنی: $userName',
                        style: const pw.TextStyle(
                          fontSize: 12,
                          color: PdfColors.blue50,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 18),
                pw.Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    infoChip('وضعیت', statusLabel),
                    infoChip('آزمودنی', userName),
                    infoChip('تاریخ آزمون', testDateJalali),
                    infoChip('تاریخ گزارش', reportDateJalali),
                    infoChip('مشاور', moshaverName),
                    infoChip('پاسخ‌ها', _toPersian(spec.answers.length)),
                  ],
                ),
                pw.SizedBox(height: 22),
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey50,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    border: pw.Border.all(color: PdfColors.grey300),
                  ),
                  child: pw.Text(
                    descriptions[widget.testType] ??
                        descriptions['NEO']!,
                    style: const pw.TextStyle(
                      fontSize: 11,
                      lineSpacing: 2.4,
                      color: PdfColors.grey800,
                    ),
                    textAlign: pw.TextAlign.justify,
                  ),
                ),
                if (summaryText.isNotEmpty) ...[
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'خلاصه نتیجه',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    summaryText,
                    style: const pw.TextStyle(fontSize: 11, lineSpacing: 2.2),
                  ),
                ],
                pw.Spacer(),
                pw.Divider(color: PdfColors.grey300),
                pw.SizedBox(height: 8),
                pw.Text(
                  'این گزارش بر پایهٔ پاسخ‌های ثبت‌شده و تحلیل موجود در سامانه تولید شده است.',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                  textAlign: pw.TextAlign.center,
                ),
              ],
            );
          },
        ),
      );

      // صفحات محتوا — نمودار و تحلیل عوامل
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
          textDirection: pw.TextDirection.rtl,
          margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 28),
          footer: (context) => pw.Container(
            alignment: pw.Alignment.centerLeft,
            margin: const pw.EdgeInsets.only(top: 12),
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            child: pw.Text(
              'گزارش تحلیلی $examName — صفحه ${context.pageNumber}'
                  .toPersianDigit(),
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey500),
            ),
          ),
          build: (context) {
            final widgets = <pw.Widget>[];

            if (chartMemoImage != null) {
              widgets.addAll([
                pw.Text(
                  'نمودار تحلیلی شاخص‌ها',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Container(
                  height: 230,
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                  ),
                  child: pw.Image(chartMemoImage, fit: pw.BoxFit.contain),
                ),
                pw.SizedBox(height: 22),
              ]);
            }

            if (factorsList.isNotEmpty) {
              widgets.add(
                pw.Text(
                  'تحلیل تفصیلی شاخص‌ها',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
              );
              widgets.add(pw.SizedBox(height: 12));
              for (final f in factorsList) {
                final level = f['level']?.toString() ?? '';
                final score = f['score'];
                widgets.add(
                  pw.Container(
                    width: double.infinity,
                    margin: const pw.EdgeInsets.only(bottom: 14),
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey50,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                      border: pw.Border.all(color: PdfColors.grey200),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                f['name']?.toString() ?? '',
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 12,
                                  color: PdfColors.blue900,
                                ),
                              ),
                            ),
                            if (score != null || level.isNotEmpty)
                              pw.Text(
                                [
                                  if (score != null) 'نمره: ${_toPersian(score)}',
                                  if (level.isNotEmpty) level,
                                ].join(' | '),
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: levelColor(level),
                                ),
                              ),
                          ],
                        ),
                        if ((f['poles']?.toString() ?? '').isNotEmpty)
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 4),
                            child: pw.Text(
                              'قطب‌ها: ${f['poles']}',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey600,
                              ),
                            ),
                          ),
                        if ((f['static_description']?.toString() ?? '').isNotEmpty) ...[
                          pw.SizedBox(height: 6),
                          pw.Text(
                            f['static_description'].toString(),
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey800,
                              lineSpacing: 2,
                            ),
                            textAlign: pw.TextAlign.justify,
                          ),
                        ],
                        if ((f['ai_description']?.toString() ?? '').isNotEmpty) ...[
                          pw.SizedBox(height: 6),
                          pw.Text(
                            'تحلیل هوشمند: ${f['ai_description']}',
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.blue800,
                              lineSpacing: 2,
                            ),
                            textAlign: pw.TextAlign.justify,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }
            }

            if (overall.isNotEmpty) {
              widgets.addAll([
                pw.SizedBox(height: 10),
                pw.Text(
                  'تفسیر و تحلیل جامع',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 10),
                ...parseAiReportSections(overall).expand((section) {
                  final paras = section.body
                      .split('\n')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList();
                  return <pw.Widget>[
                    if (!section.isUntitled)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 6),
                        child: pw.Text(
                          section.title,
                          style: pw.TextStyle(
                            font: ttfBold,
                            fontSize: 12,
                            color: PdfColors.blue900,
                          ),
                        ),
                      ),
                    for (final para in paras)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 10),
                        child: pw.Text(
                          para,
                          style: pw.TextStyle(
                            font: ttf,
                            fontSize: 11,
                            lineSpacing: 2.5,
                          ),
                          textAlign: pw.TextAlign.justify,
                        ),
                      ),
                  ];
                }),
              ]);
            }

            if (widgets.isEmpty) {
              widgets.add(
                pw.Center(
                  child: pw.Text(
                    'برای این نتیجه دادهٔ قابل چاپ ثبت نشده است.',
                    style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
                  ),
                ),
              );
            }
            return widgets;
          },
        ),
      );

      return await pdf.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final _palette = context.palette;

    // وضعیت‌های مشترک loading/خطا/خالی از کیت (§47). در حالت دیالوگ هدر و
    // فوتر را شل کیت (showAdminDialog) می‌سازد؛ این‌جا فقط محتوا جریان دارد.
    final content = CommerceFeedbackBody(
      loading: _isLoading,
      error: _error ?? '',
      onRetry: _fetchResult,
      isEmpty: _result == null,
      emptyText: 'نتیجه‌ای برای نمایش یافت نشد',
      child: _result == null
          ? const SizedBox.shrink()
          : _buildMainContent(context),
    );

    if (widget.isPopup) return content;

    return Scaffold(
      backgroundColor: _palette.scaffoldBackground,
      body: Column(
        children: [
          RouteBreadcrumbWidget(
            breadcrumbModel: RouteBreadcrumbModel(
              title: 'نتیجه آزمون ${examTypeLabel(widget.testType)}',
              parentRoute: 'آزمون‌های شخصیت',
              childRoute: 'گزارش تحلیلی جامع',
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    // نمایشگر گزارش مشترک هر چهار آزمون — یک ساختار تب‌دار؛ تفاوت داده‌ها
    // با مبدل `_ExamReportSpec` مدیریت می‌شود و تب‌های بی‌داده پنهان‌اند.
    // (PMC خروجی PDF ندارد — تب نمودار/تحلیل هم داده‌ای ندارد و حذف می‌شود.)
    return _ExamReportScaffold(
      key: _scaffoldKey,
      result: _result!,
      testType: widget.testType,
      chartKey: _chartKey,
      answersOnly: widget.answersOnly,
      onOverallLoaded: (summary) => _aiOverallSummary = summary,
    );
  }
}

/// تب‌های احتمالی نمایشگر گزارش.
enum ReportTabKind { summary, charts, analysis, responses }

/// مبدل دادهٔ هر آزمون → پیکربندی نمایشگر مشترک.
///
/// فقط آنچه واقعاً در داده هست تب می‌شود: نمودار نیازمند نمرهٔ عوامل
/// (`raw_scores`) است، تحلیل تفصیلی نیازمند تفسیر (عاملی یا کلی) و
/// پاسخ‌ها نیازمند `answers_dict`. نام و تعداد عوامل هرگز ساخته نمی‌شود؛
/// از کلیدهای همان نتیجه خوانده می‌شود.
class _ExamReportSpec {
  final String testType;
  final Map<String, dynamic> result;
  final bool answersOnly;

  _ExamReportSpec(this.testType, this.result, {this.answersOnly = false});

  Map<String, dynamic> get rawScores {
    final raw = result['raw_scores'];
    return raw is Map ? Map<String, dynamic>.from(raw) : {};
  }

  Map<String, dynamic> get answers {
    final raw = result['answers_dict'];
    if (raw is! Map) return {};
    // کلیدهای داخلی UI (_ui و مشابه) جزو پاسخ‌های آزمون نیستند.
    return {
      for (final e in raw.entries)
        if (!e.key.toString().startsWith('_')) e.key.toString(): e.value,
    };
  }

  Map<String, dynamic> get aiInterpretations {
    final raw = result['ai_interpretations'];
    return raw is Map ? Map<String, dynamic>.from(raw) : {};
  }

  /// برچسب‌های فارسی شاخص‌ها، همان‌که رجستری بک‌اند (`factors.py`) داده است.
  /// تنها منبع نام‌ها این است؛ فرانت نامی از خود در نمی‌آورد.
  Map<String, dynamic> get factorLabels {
    final raw = result['factor_labels'];
    return raw is Map ? Map<String, dynamic>.from(raw) : {};
  }

  String _labelOf(String key, String field) {
    final label = factorLabels[key];
    if (label is Map) return label[field]?.toString().trim() ?? '';
    return '';
  }

  /// لنگه‌های بالای مقیاس/پایین آن برای یک شاخص (محورهای نمودار).
  (String, String) factorPoles(String key, Map<String, dynamic> value) {
    final serverHigh = _labelOf(key, 'high');
    final serverLow = _labelOf(key, 'low');
    if (serverHigh.isNotEmpty || serverLow.isNotEmpty) {
      return (serverHigh, serverLow);
    }
    final pairs = _ResultLineChartState.cattellFactorPairs[key];
    if (pairs != null) return (pairs['high'] ?? '', pairs['low'] ?? '');
    final stored = value['name']?.toString().trim() ?? '';
    return (stored == key ? '' : stored, '');
  }

  /// نئو و کتل نمرهٔ عاملی دارند؛ شاکله و PMC نه.
  bool get hasFactorScores =>
      (testType == 'NEO' || testType == 'CATTELL') && rawScores.isNotEmpty;

  bool get hasResponses => answers.isNotEmpty;

  /// تحلیل تفصیلی برای هر چهار آزمون — حتی اگر هنوز پاسخ‌نامه نیامده باشد
  /// تا مسیر تولید AI بتواند اجرا شود (باکس فقط بعد از پاسخ دیده می‌شود).
  bool get hasAnalysis {
    if (hasFactorScores) return true;
    final interp = sanitizeAiText(result['interpretation']?.toString());
    if (interp.isNotEmpty) return true;
    final overall = aiInterpretations['overall'];
    if (sanitizeAiText(overall?.toString()).isNotEmpty) return true;
    return testType == 'NEO' ||
        testType == 'CATTELL' ||
        testType == 'EPI' ||
        testType == 'PMC';
  }

  List<ReportTabKind> get tabs {
    if (answersOnly) {
      return hasResponses
          ? const [ReportTabKind.responses]
          : const [ReportTabKind.summary];
    }
    return [
      ReportTabKind.summary,
      if (hasFactorScores) ReportTabKind.charts,
      if (hasAnalysis) ReportTabKind.analysis,
      if (hasResponses) ReportTabKind.responses,
    ];
  }

  static const Map<ReportTabKind, (String, IconData)> _tabMeta = {
    ReportTabKind.summary: ('خلاصه نتیجه', Icons.article_outlined),
    ReportTabKind.charts: ('نمودارها', Icons.bar_chart_rounded),
    ReportTabKind.analysis: ('تحلیل تفصیلی', Icons.description_outlined),
    ReportTabKind.responses: ('پاسخ‌ها', Icons.list_alt_rounded),
  };

  (String, IconData) tabMeta(ReportTabKind kind) => _tabMeta[kind]!;

  /// نمرهٔ عددی یک عامل — برای نمودار و برچسب.
  /// کتل قدیمی‌ها فقط `answer` دارند؛ ویزارد جدید `sten` می‌نویسد.
  static double? numericScore(String testType, Map<String, dynamic> value) {
    num? raw;
    if (testType == 'NEO') {
      raw = value['t'] as num? ?? value['answer'] as num? ?? value['score'] as num?;
    } else if (testType == 'CATTELL') {
      raw = value['sten'] as num? ?? value['answer'] as num? ?? value['score'] as num?;
    } else {
      raw = value['answer'] as num? ?? value['score'] as num? ?? value['t'] as num?;
    }
    if (raw != null) return raw.toDouble();
    return double.tryParse(
      (value['sten'] ?? value['t'] ?? value['answer'] ?? value['score'] ?? '')
          .toString(),
    );
  }

  /// برچسب نمرهٔ یک عامل — فقط آنچه در داده وجود دارد.
  String? factorScoreText(Map<String, dynamic> value) {
    final score = numericScore(testType, value);
    if (score == null) return null;
    if (testType == 'NEO') {
      return '${_toPersian(score.round())} / ۱۰۰';
    }
    if (testType == 'CATTELL') {
      return _toPersian(score.toStringAsFixed(score % 1 == 0 ? 0 : 1));
    }
    return _toPersian(score.round());
  }

  String factorLevel(Map<String, dynamic> value) =>
      value['level']?.toString().trim() ?? '';

  /// فهرست عوامل به ترتیب واقعی داده (کتل الفبایی مرتب می‌شود).
  List<MapEntry<String, Map<String, dynamic>>> factorEntries() {
    final keys = rawScores.keys.toList();
    if (testType == 'CATTELL') keys.sort();
    return [
      for (final key in keys)
        if (rawScores[key] is Map)
          MapEntry(key, Map<String, dynamic>.from(rawScores[key] as Map)),
    ];
  }

  /// نام نمایشی یک شاخص — فقط فارسی و فقط از داده.
  ///
  /// ترتیب: برچسبِ رجستریِ سرور ← `name` ذخیره‌شده (به شرطی که تکرارِ همان
  /// کدِ خام نباشد) ← لنگهٔ بالای مقیاس. اگر هیچ‌کدام نبود رشتهٔ خالی
  /// برمی‌گردد تا کاربر حرفِ انگلیسیِ بی‌معنی («A»، «Q4») نبیند و فرانت هم
  /// نامی نسازد؛ نمایش‌دهنده برای آن برچسبِ بی‌طرف می‌گذارد.
  String factorDisplayName(String key, Map<String, dynamic> value) {
    final server = _labelOf(key, 'name');
    if (server.isNotEmpty) return server;
    final stored = value['name']?.toString().trim() ?? '';
    if (stored.isNotEmpty && stored != key && !_isRawCode(stored))
      return stored;
    final poles = factorPoles(key, value);
    if (poles.$1.isNotEmpty && !_isRawCode(poles.$1)) return poles.$1;
    return '';
  }

  /// نمایش نامِ ناشناخته — نه ساختن نام، نه نشان دادن کدِ لاتین.
  static const String unnamedFactor = 'شاخص بدون تعریف';

  String factorTitle(String key, Map<String, dynamic> value) {
    final name = factorDisplayName(key, value);
    return name.isEmpty ? unnamedFactor : name;
  }

  /// آیا این رشته فقط یک کدِ روان‌سنجی است؟ («A»، «Q1»، «Neuroticism»)
  static bool _isRawCode(String text) =>
      RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(text.trim());
}

/// وقتی شیت موبایل خودش اسکرول می‌کند، تب‌ها نباید NestedScroll داشته باشند.
class _ReportTabScrollScope extends InheritedWidget {
  final bool parentScrolls;

  const _ReportTabScrollScope({
    required this.parentScrolls,
    required super.child,
  });

  static bool of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_ReportTabScrollScope>()
            ?.parentScrolls ??
        false;
  }

  @override
  bool updateShouldNotify(_ReportTabScrollScope old) =>
      parentScrolls != old.parentScrolls;
}

/// اسکرول تب گزارش — اگر والد اسکرول می‌کند فقط محتوا، وگرنه SingleChildScrollView.
Widget _reportTabScroll({
  required BuildContext context,
  required Widget child,
  EdgeInsetsGeometry? padding,
}) {
  final pad = padding ?? const EdgeInsets.only(bottom: 8);
  if (_ReportTabScrollScope.of(context)) {
    return Padding(padding: pad, child: child);
  }
  return SingleChildScrollView(padding: pad, child: child);
}

/// نمایشگر مشترک گزارش آزمونها — سربرگ اطلاعات ثابت، ردیف تب‌ها (فقط با
/// دادهٔ واقعی)، محتوای اسکرول‌شونده و فوتر/دکمه‌ها از شل کیت (showAdminDialog).
class _ExamReportScaffold extends StatefulWidget {
  final Map<String, dynamic> result;
  final String testType;
  final GlobalKey chartKey;
  final bool answersOnly;
  final void Function(String summary)? onOverallLoaded;

  const _ExamReportScaffold({
    super.key,
    required this.result,
    required this.testType,
    required this.chartKey,
    this.answersOnly = false,
    this.onOverallLoaded,
  });

  @override
  State<_ExamReportScaffold> createState() => _ExamReportScaffoldState();
}

class _ExamReportScaffoldState extends State<_ExamReportScaffold>
    with TickerProviderStateMixin {
  late final _ExamReportSpec _spec = _ExamReportSpec(
    widget.testType,
    widget.result,
    answersOnly: widget.answersOnly,
  );
  late final List<ReportTabKind> _tabs = _spec.tabs;
  late final TabController _tabsController = TabController(
    length: _tabs.length,
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    // روی موبایل TabBarView نداریم؛ با عوض شدن تب، بدنهٔ Intrinsic باید
    // دوباره ساخته شود تا اسکرولِ یکپارچهٔ شیت درست بماند.
    _tabsController.addListener(_onTabTick);
  }

  void _onTabTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabsController.removeListener(_onTabTick);
    _tabsController.dispose();
    super.dispose();
  }

  /// خروجی PDF نمودار را از RepaintBoundary زنده کپچر می‌کند؛ تب‌های دور
  /// در TabBarView ساخته نشده‌اند، پس پیش از کپچر تب نمودار را جلو می‌آوریم.
  int? get _chartsIndex {
    final i = _tabs.indexOf(ReportTabKind.charts);
    return i < 0 ? null : i;
  }

  /// برمی‌گرداند ایندکس قبلی تا پس از کپچر بازگردانده شود (null = بی‌تب نمودار).
  int? revealChartsForCapture() {
    final target = _chartsIndex;
    if (target == null || _tabsController.index == target) return null;
    final previous = _tabsController.index;
    _tabsController.index = target;
    return previous;
  }

  void restoreTab(int? index) {
    if (index != null && mounted) _tabsController.index = index;
  }

  Widget _bodyFor(ReportTabKind kind) {
    switch (kind) {
      case ReportTabKind.summary:
        return _SummaryTabBody(
          spec: _spec,
          onOverallLoaded: widget.onOverallLoaded,
        );
      case ReportTabKind.charts:
        return _ChartsTabBody(spec: _spec, chartKey: widget.chartKey);
      case ReportTabKind.analysis:
        return _DetailedAnalysisTab(spec: _spec);
      case ReportTabKind.responses:
        return _ResponsesTabBody(spec: _spec);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // بدنهٔ هر تب در TabBarView ساخته می‌شود و با تعویض تب رفتنِ اسکرول/
    // تحلیل پیش نمی‌آید؛ برای کپچر PDF هم تب نمودار جلو آورده می‌شود.
    //
    // شیتِ موبایل روی گوشیِ کوتاه ارتفاعِ کمی باقی می‌گذارد؛ اگر هدرِ
    // چهارکارتی همان‌جا بماند، بدنهٔ تب تا چند پیکسل فضا می‌گیرد و
    // RenderFlex از پایین می‌ترکد → هدر چیپی می‌شود.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, box) {
          final mobileShell = !DialogKit.isDesktopShell(context);
          final header = _ReportHeaderCards(
            spec: _spec,
            compact: mobileShell && box.maxHeight < 620,
          );
          final strip = Container(
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.outlineVariant),
            ),
            padding: const EdgeInsets.all(4),
            // روی موبایل چهار تبِ مساوی هرکدام ~۵۰px می‌شود و متنِ «تحلیل
            // تفصیلی» بیرون می‌زد (RenderFlex horizontal overflow). تب‌ها
            // عرضِ محتوای خودشان را می‌گیرند و نوار افقی اسکرول می‌شود.
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 560;
                return TabBar(
                  controller: _tabsController,
                  dividerColor: Colors.transparent,
                  isScrollable: narrow,
                  tabAlignment: narrow ? TabAlignment.start : TabAlignment.fill,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: palette.onSurfaceVariant,
                  labelStyle: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  indicator: BoxDecoration(
                    color: palette.primary500,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  tabs: [
                    for (final kind in _tabs)
                      Tab(
                        height: 40,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_spec.tabMeta(kind).$2, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _spec.tabMeta(kind).$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          );
          const gap = SizedBox(height: 14);
          // موبایل: کل گزارش (هدر+تب+محتوا) یک اسکرول واحد — بدون
          // Expanded/TabBarView که بخشی را ثابت و محتوا را کلیپ کند.
          // شیت ادمین خودش هم اسکرول می‌کند؛ پس اینجا فقط Column Intrinsic.
          if (mobileShell) {
            final active = _tabs[_tabsController.index.clamp(0, _tabs.length - 1)];
            return _ReportTabScrollScope(
              parentScrolls: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  gap,
                  strip,
                  gap,
                  KeyedSubtree(
                    key: ValueKey<ReportTabKind>(active),
                    child: _bodyFor(active),
                  ),
                ],
              ),
            );
          }
          final pages = TabBarView(
            controller: _tabsController,
            children: [for (final kind in _tabs) _bodyFor(kind)],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              gap,
              strip,
              gap,
              Expanded(child: pages),
            ],
          );
        },
      ),
    );
  }
}

/// ردیف کارت‌های ثابت بالای گزارش — وضعیت / آزمودنی / آزمون / تاریخ.
///
/// `compact` برای شیتِ موبایل است: همان چهار داده به‌صورت چیپِ یک‌خطی، تا
/// جایی که گوشیِ کوتاه (۵۶۸px) برای بدنهٔ تب‌ها می‌ماند بلعیده نشود.
class _ReportHeaderCards extends StatelessWidget {
  final _ExamReportSpec spec;
  final bool compact;
  const _ReportHeaderCards({required this.spec, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final result = spec.result;
    final interpreted = result['is_interpreted'] == true;
    final completed =
        !interpreted &&
        (result['status']?.toString() ?? '').toUpperCase() == 'COMPLETED';
    final customer = result['customer_username']?.toString().trim() ?? '';
    final examName = result['exam_name']?.toString().trim() ?? '';
    final dt = DateTime.tryParse(result['test_date']?.toString() ?? '');

    final statusLabel = interpreted
        ? 'تفسیرشده'
        : completed
        ? 'تکمیل شده'
        : 'در انتظار تفسیر';
    final statusColor = (interpreted || completed)
        ? palette.success
        : palette.orange;

    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: statusLabel,
        icon: (interpreted || completed)
            ? Icons.check_circle_outline_rounded
            : Icons.pending_outlined,
        tint: (interpreted || completed)
            ? palette.successContainer
            : palette.orangeContainer,
        iconBg: statusColor.withValues(alpha: 0.16),
        iconColor: statusColor,
        dot: statusColor,
      ),
      KitSummaryItem(
        label: 'آزمودنی',
        value: customer.isEmpty ? 'اطلاعات ثبت نشده' : customer,
        icon: Icons.person_outline_rounded,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
      ),
      KitSummaryItem(
        label: 'نوع آزمون',
        value: examName.isEmpty ? examTypeLabel(spec.testType) : examName,
        icon: Icons.quiz_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'تاریخ آزمون',
        value: dt == null ? '—' : DateHelper.toPersianDateShort(dt.toLocal()),
        icon: Icons.event_outlined,
        tint: palette.warningContainer,
        iconBg: palette.warning.withValues(alpha: 0.16),
        iconColor: palette.warning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (compact) {
          // چیپِ یک‌خطی: همان اطلاعات، ارتفاعِ کارت‌ها نه. متن بلند
          // سه‌نقطه می‌خورد و به همین دلیل هیچ‌وقت از عرض رد نمی‌شود.
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in items)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: item.tint,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.outlineVariant),
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          WidgetSpan(
                            child: Icon(
                              item.icon,
                              size: 14,
                              color: item.iconColor,
                            ),
                          ),
                          TextSpan(
                            text: ' ${item.label}: ',
                            style: TextStyle(
                              color: palette.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: item.value,
                            style: TextStyle(
                              color: palette.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          );
        }
        if (constraints.maxWidth >= 680) {
          return Row(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                Expanded(child: KitSummaryCard(item: items[i])),
                if (i < items.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }
        final double half = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: half,
                child: KitSummaryCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

/// بدنهٔ تب «خلاصه نتیجه» — فقط فیلدهای واقعی همان آزمون.
class _SummaryTabBody extends StatelessWidget {
  final _ExamReportSpec spec;
  final void Function(String summary)? onOverallLoaded;

  const _SummaryTabBody({required this.spec, this.onOverallLoaded});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final result = spec.result;
    final testType = spec.testType;

    final moshaver = result['moshaver_username']?.toString().trim() ?? '';
    final summary = displayResultSummary(
      result['result_summary']?.toString(),
      interpreted: result['is_interpreted'] == true,
    );
    final answeredCount = spec.answers.length;

    final details = <(String, String)>[
      ('نوع آزمون', examTypeLabel(testType)),
      ('پاسخ‌های ثبت‌شده', DialogKit.fa(answeredCount)),
      ('مشاور', moshaver.isEmpty ? 'اطلاعات ثبت نشده' : moshaver),
      if (summary.isNotEmpty) ('خلاصهٔ نتیجه', summary),
    ];

    final children = <Widget>[
      KitSectionCard(
        icon: Icons.badge_outlined,
        title: 'مشخصات نتیجه',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < details.length; i++)
                KitDetailRow(
                  label: details[i].$1,
                  value: KitValueText(details[i].$2, maxLines: 2),
                  last: i == details.length - 1,
                ),
            ],
          ),
        ),
      ),
    ];

    // شمارش گزینه‌های شاکله — تنها «امتیاز» واقعی همین آزمون.
    if (testType == 'EPI') {
      final counts = <String, int>{'الف': 0, 'ب': 0};
      for (final q in epiQuestions) {
        final sel = spec.answers[q.id.toString()]?.toString() ?? '';
        if (counts.containsKey(sel)) counts[sel] = counts[sel]! + 1;
      }
      children.add(const SizedBox(height: 16));
      children.add(
        KitSectionCard(
          icon: Icons.pie_chart_outline_rounded,
          title: 'توزیع پاسخ‌ها',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryStatTile(
                    label: 'گزینه الف',
                    value: DialogKit.fa(counts['الف'] ?? 0),
                    total: DialogKit.fa(epiQuestions.length),
                    accent: palette.info,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryStatTile(
                    label: 'گزینه ب',
                    value: DialogKit.fa(counts['ب'] ?? 0),
                    total: DialogKit.fa(epiQuestions.length),
                    accent: palette.warning,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // مشخصات جمعیت‌شناختی — فقط ردیف‌هایی که واقعاً پاسخ دارند.
      final demographics = <(String, String)>[
        if ((spec.answers['gender']?.toString() ?? '').isNotEmpty)
          ('جنسیت', spec.answers['gender'].toString()),
        if ((spec.answers['marital_status']?.toString() ?? '').isNotEmpty)
          ('وضعیت تاهل', spec.answers['marital_status'].toString()),
        if (spec.answers['age'] != null)
          ('سن', '${DialogKit.fa(spec.answers['age'])} سال'),
        if ((spec.answers['education']?.toString() ?? '').isNotEmpty)
          ('تحصیلات', spec.answers['education'].toString()),
      ];
      if (demographics.isNotEmpty) {
        children.add(const SizedBox(height: 16));
        children.add(
          KitSectionCard(
            icon: Icons.person_outline_rounded,
            title: 'مشخصات',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < demographics.length; i++)
                    KitDetailRow(
                      label: demographics[i].$1,
                      value: KitValueText(demographics[i].$2),
                      last: i == demographics.length - 1,
                    ),
                ],
              ),
            ),
          ),
        );
      }
    }

    // نمای کلی عوامل — فقط نام/امتیاز/سطحی که در داده همان آزمون هست.
    if (spec.hasFactorScores) {
      children.add(const SizedBox(height: 16));
      children.add(
        KitSectionCard(
          icon: Icons.dashboard_outlined,
          title: 'نمای کلی شاخص‌ها',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900
                    ? 3
                    : constraints.maxWidth >= 560
                    ? 2
                    : 1;
                final entries = spec.factorEntries();
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final e in entries)
                      SizedBox(
                        width: width,
                        child: _FactorSummaryTile(
                          title: spec.factorTitle(e.key, e.value),
                          score: spec.factorScoreText(e.value),
                          level: spec.factorLevel(e.value),
                          description:
                              e.value['description']?.toString().trim() ??
                              (testType == 'CATTELL'
                                  ? cattellInterpretations[e.key]
                                            ?.description ??
                                        ''
                                  : ''),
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

    // تحلیل جامع هوشمند — فقط وقتی متن معتبر از API آمده باشد دیده می‌شود.
    if (testType == 'NEO' ||
        testType == 'CATTELL' ||
        testType == 'EPI' ||
        testType == 'PMC') {
      children.add(const SizedBox(height: 16));
      children.add(
        _AIOverallSummary(
          result: result,
          testType: testType,
          onLoaded: onOverallLoaded,
        ),
      );
    }

    return _reportTabScroll(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// یک کاشی آماری ساده در تب خلاصه (برای شمارش گزینه‌های شاکله).
class _SummaryStatTile extends StatelessWidget {
  final String label;
  final String value;
  final String total;
  final Color accent;
  const _SummaryStatTile({
    required this.label,
    required this.value,
    required this.total,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontFamily: 'Vazirmatn'),
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                TextSpan(
                  text: ' از $total',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.onSurfaceVariant,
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

/// کاشی نمای کلی یک شاخص — نام، امتیاز/سطح (فقط اگر در داده باشد) و توضیح.
class _FactorSummaryTile extends StatelessWidget {
  final String title;
  final String? score;
  final String level;
  final String description;
  const _FactorSummaryTile({
    required this.title,
    required this.score,
    required this.level,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final levelColor = _reportLevelColor(level);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
              if (level.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: levelColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    level,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: levelColor,
                    ),
                  ),
                ),
            ],
          ),
          if (score != null) ...[
            const SizedBox(height: 8),
            Text(
              score!,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: palette.primary600,
              ),
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.7,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بدنهٔ تب «نمودارها» — نمودار خطی + رادارِ شاخص‌ها، هر دو داخل کارت کیت.
class _ChartsTabBody extends StatelessWidget {
  final _ExamReportSpec spec;
  final GlobalKey chartKey;
  const _ChartsTabBody({required this.spec, required this.chartKey});

  @override
  Widget build(BuildContext context) {
    return _reportTabScroll(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitSectionCard(
            icon: Icons.show_chart_rounded,
            title: 'نمودار تحلیلی شاخص‌ها',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: SizedBox(
                height: 450,
                child: RepaintBoundary(
                  key: chartKey,
                  child: _ResultLineChart(
                    result: spec.result,
                    testType: spec.testType,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          KitSectionCard(
            icon: Icons.blur_circular_rounded,
            title: spec.testType == 'NEO'
                ? 'تصویر کلی ابعاد پنج‌گانه شخصیت'
                : 'تصویر کلی شاخص‌ها',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: _ResultRadarChart(spec: spec),
            ),
          ),
        ],
      ),
    );
  }
}

/// رادار شاخص‌ها — همان «تصویر کلی» که در طرح مرجع (`neo-results.html`) بود.
///
/// خط دوم «میانهٔ مقیاس» است: از تعریفِ خودِ مقیاس حساب می‌شود (T=۵۰ در نئو،
/// sten=۵٫۵ در کتل) و برچسبش همین است؛ ادعای «میانگین جمعیت» یا داده‌ای که
/// در نتیجه نیست ساخته نمی‌شود.
class _ResultRadarChart extends StatelessWidget {
  final _ExamReportSpec spec;
  const _ResultRadarChart({required this.spec});

  /// (بیشینهٔ مقیاس، میانهٔ آن) — فقط نئو و کتل به اینجا می‌رسند.
  (double, double) get _scale =>
      spec.testType == 'NEO' ? (100.0, 50.0) : (10.0, 5.5);

  static double? _scoreOf(String testType, Map<String, dynamic> value) =>
      _ExamReportSpec.numericScore(testType, value);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final entries = spec.factorEntries();
    final (maxValue, midpoint) = _scale;

    final values = <double>[];
    final labels = <String>[];
    for (final e in entries) {
      // شاخصِ بی‌نمره روی صفرِ مقیاس می‌نشیند؛ عددی برایش نمی‌سازیم.
      final score = _scoreOf(spec.testType, e.value);
      values.add(((score ?? 0.0) / maxValue * 100).clamp(0.0, 100.0));
      labels.add(spec.factorTitle(e.key, e.value));
    }

    if (values.length < 3) {
      return const KitNotice(
        title: 'رادار نیازمند سه شاخص است',
        message: 'این نتیجه کمتر از سه شاخصِ عددی دارد، پس رادار رسم نمی‌شود.',
        icon: Icons.pie_chart_outline_rounded,
      );
    }

    final youColor = palette.primary500;
    final refColor = palette.onSurfaceVariant;
    final refPercent = midpoint / maxValue * 100;

    return Column(
      children: [
        SizedBox(
          height: 330,
          child: RadarChart(
            RadarChartData(
              radarShape: RadarShape.polygon,
              radarBackgroundColor: Colors.transparent,
              borderData: FlBorderData(show: false),
              radarBorderData: BorderSide(
                color: palette.outlineVariant,
                width: 1,
              ),
              tickCount: 4,
              ticksTextStyle: const TextStyle(
                color: Colors.transparent,
                fontSize: 1,
              ),
              tickBorderData: const BorderSide(color: Colors.transparent),
              gridBorderData: BorderSide(
                color: palette.outlineVariant,
                width: 1,
              ),
              // زاویهٔ صفر نگه می‌دارد تا برچسب‌ها عمودی نچرخند.
              getTitle: (index, angle) => RadarChartTitle(
                text: labels[index],
                angle: 0,
              ),
              titleTextStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                color: palette.onSurface,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
              ),
              titlePositionPercentageOffset: 0.18,
              dataSets: [
                RadarDataSet(
                  fillColor: youColor.withValues(alpha: 0.22),
                  borderColor: youColor,
                  borderWidth: 2.4,
                  entryRadius: 3,
                  dataEntries: [for (final v in values) RadarEntry(value: v)],
                ),
                RadarDataSet(
                  fillColor: Colors.transparent,
                  borderColor: refColor.withValues(alpha: 0.55),
                  borderWidth: 1.2,
                  entryRadius: 0,
                  dataEntries: [
                    for (final _ in values) RadarEntry(value: refPercent),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            _RadarLegend(color: youColor, text: 'شاخص شما'),
            _RadarLegend(
              color: refColor,
              text: spec.testType == 'NEO'
                  ? 'میانهٔ مقیاس (T = ۵۰)'
                  : 'میانهٔ مقیاس (استن ۵٫۵)',
            ),
          ],
        ),
      ],
    );
  }
}

class _RadarLegend extends StatelessWidget {
  final Color color;
  final String text;
  const _RadarLegend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.35),
            border: Border.all(color: color, width: 1.6),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11.5,
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// بدنهٔ تب «پاسخ‌ها» — صورت‌جلسهٔ واقعی پاسخ‌های ثبت‌شده.
class _ResponsesTabBody extends StatelessWidget {
  final _ExamReportSpec spec;
  const _ResponsesTabBody({required this.spec});

  static const List<String> _neoLikert = [
    'مخالف شدید',
    'مخالف',
    'بی‌نظر',
    'موافق',
    'موافق شدید',
  ];

  @override
  Widget build(BuildContext context) {
    final testType = spec.testType;
    if (testType == 'PMC') {
      return _PmcPaginatedResultView(result: spec.result, showHeader: false);
    }
    if (testType == 'EPI') {
      return _EpiResponsesList(answers: spec.answers);
    }
    return _LikertResponsesList(
      testType: testType,
      answers: spec.answers,
      likert: _neoLikert,
    );
  }
}

/// پاسخ‌های لیكرت (نئو/کتل) — متن سوال از بانک سوال کلاینت، گزینهٔ انتخابی
/// از پاسخ ذخیره‌شده؛ سوالات بی‌پاسخ نمایش داده نمی‌شوند.
class _LikertResponsesList extends StatelessWidget {
  final String testType;
  final Map<String, dynamic> answers;
  final List<String> likert;
  const _LikertResponsesList({
    required this.testType,
    required this.answers,
    required this.likert,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bank = testType == 'NEO' ? neoQuestionsRaw : cattellQuestionsRaw;
    final ids = answers.keys.where((k) => int.tryParse(k) != null).toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    if (ids.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: KitNotice(
          title: 'پاسخی ثبت نشده است',
          message: 'این نتیجه پاسخی برای نمایش ندارد.',
          icon: Icons.inbox_outlined,
        ),
      );
    }

    return _reportTabScroll(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitSectionCard(
            icon: Icons.list_alt_rounded,
            title: 'پاسخ‌نامه (${DialogKit.fa(ids.length)})',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                children: [
                  for (int i = 0; i < ids.length; i++) ...[
                    _ResponseRow(
                      index: int.parse(ids[i]),
                      question: _questionText(bank, int.parse(ids[i])),
                      answer: _answerLabel(
                        testType,
                        likert,
                        int.parse(ids[i]),
                        answers[ids[i]],
                      ),
                    ),
                    if (i != ids.length - 1)
                      Divider(height: 18, color: palette.divider),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _questionText(List<String> bank, int id) {
    if (id < 1 || id > bank.length) return 'سوال ${DialogKit.fa(id)}';
    return bank[id - 1];
  }

  String _answerLabel(
    String testType,
    List<String> likert,
    int id,
    dynamic raw,
  ) {
    final idx = int.tryParse(raw?.toString() ?? '');
    if (idx == null) return 'اطلاعات ثبت نشده';
    if (testType == 'NEO') {
      return idx >= 0 && idx < likert.length ? likert[idx] : '—';
    }
    // کتل: گزینه‌ها سوال‌به‌سوال متفاوت‌اند.
    if (id - 1 >= cattellOptionsRaw.length) return '—';
    final opts = cattellOptionsRaw[id - 1];
    return idx >= 0 && idx < opts.length ? opts[idx] : '—';
  }
}

class _ResponseRow extends StatelessWidget {
  final int index;
  final String question;
  final String answer;
  const _ResponseRow({
    required this.index,
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.info.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            DialogKit.fa(index),
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: palette.info,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13.5,
                  height: 1.7,
                  color: palette.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: palette.primary600,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      answer,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: palette.primary700,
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

/// پاسخ‌نامهٔ شاکله — هر سوال با دو گزینه و علامت‌دار روی گزینهٔ انتخابی.
class _EpiResponsesList extends StatelessWidget {
  final Map<String, dynamic> answers;
  const _EpiResponsesList({required this.answers});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final answered = epiQuestions
        .where((q) => (answers[q.id.toString()] ?? '').toString().isNotEmpty)
        .toList();

    return _reportTabScroll(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitSectionCard(
            icon: Icons.list_alt_rounded,
            title:
                'پاسخ‌نامه (${DialogKit.fa(answered.length)} از '
                '${DialogKit.fa(epiQuestions.length)})',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                children: [
                  for (int i = 0; i < answered.length; i++) ...[
                    _EpiResponseRow(
                      question: answered[i],
                      selected:
                          answers[answered[i].id.toString()]?.toString() ?? '',
                    ),
                    if (i != answered.length - 1)
                      Divider(height: 18, color: palette.divider),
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

class _EpiResponseRow extends StatelessWidget {
  final EpiQuestion question;
  final String selected;
  const _EpiResponseRow({required this.question, required this.selected});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.info.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            DialogKit.fa(question.id),
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: palette.info,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EpiOptionPill(
                text: 'الف) ${question.optionA}',
                selected: selected == 'الف',
              ),
              const SizedBox(height: 6),
              _EpiOptionPill(
                text: 'ب) ${question.optionB}',
                selected: selected == 'ب',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EpiOptionPill extends StatelessWidget {
  final String text;
  final bool selected;
  const _EpiOptionPill({required this.text, required this.selected});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: selected
            ? palette.primary500.withValues(alpha: 0.08)
            : palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: selected
              ? palette.primary500.withValues(alpha: 0.45)
              : palette.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 16,
            color: selected ? palette.primary600 : palette.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                height: 1.6,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? palette.primary700 : palette.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// رنگ سطح (بالا/متوسط/پایین) — همان قرارداد قبلی گزارش.
Color _reportLevelColor(String level) {
  if (level.contains('بالا')) return const Color(0xFF16A34A);
  if (level.contains('پایین')) return const Color(0xFFDC2626);
  if (level.contains('متوسط')) return const Color(0xFF2563EB);
  return const Color(0xFF64748B);
}

class _ResultLineChart extends StatefulWidget {
  final Map<String, dynamic> result;
  final String testType;
  const _ResultLineChart({required this.result, required this.testType});

  @override
  State<_ResultLineChart> createState() => _ResultLineChartState();
}

class _ResultLineChartState extends State<_ResultLineChart> {
  int? _touchedIndex;

  static const Map<String, Map<String, String>> cattellFactorPairs = {
    'A': {'high': 'مردم‌آمیزی', 'low': 'مردم‌گریزی'},
    'B': {'high': 'استدلال انتزاعی', 'low': 'استدلال عینی'},
    'C': {'high': 'پایداری هیجانی', 'low': 'ناپایداری هیجانی'},
    'E': {'high': 'سلطه‌گری', 'low': 'سلطه‌پذیری'},
    'F': {'high': 'سرزندگی', 'low': 'دل‌مردگی'},
    'G': {'high': 'باوجدان', 'low': 'مصلحت‌گرا'},
    'H': {'high': 'جسور', 'low': 'ترسو'},
    'I': {'high': 'حساس، نرم‌خو', 'low': 'غیرحساس، یکدنده'},
    'L': {'high': 'بدگمان', 'low': 'خوش‌باور'},
    'M': {'high': 'خیال‌پرداز', 'low': 'اهل عمل'},
    'N': {'high': 'حسابگر', 'low': 'خودافشاگر'},
    'O': {'high': 'بی‌اعتمادی اضطرابی', 'low': 'اعتماد توام با آرامش'},
    'Q1': {'high': 'تجربه‌گرا', 'low': 'محافظه‌کار'},
    'Q2': {'high': 'خودکفا', 'low': 'متکی به دیگران'},
    'Q3': {'high': 'کمال‌گرا', 'low': 'سهل‌انگار'},
    'Q4': {'high': 'مضطرب', 'low': 'آرام'},
  };

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 700;

    final spec = _ExamReportSpec(widget.testType, widget.result);
    List<FlSpot> spots = [];

    /// محور افقی: `names` نام فارسی شاخص (زیر نمودار) و `poles` لنگه‌های
    /// مقیاساند (بالا برای تیتر، پایین در tooltip) — هیچ‌کدام کدِ لاتین نیست.
    Map<int, String> names = {};
    Map<int, (String, String)> poles = {};

    final rawScores =
        widget.result['raw_scores'] as Map<String, dynamic>? ?? {};

    final keys = widget.testType == 'NEO'
        ? rawScores.keys.toList()
        : (rawScores.keys.toList()..sort());
    for (final key in keys) {
      final value = rawScores[key];
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        final score =
            _ExamReportSpec.numericScore(widget.testType, map) ?? 0.0;
        final index = spots.length;
        spots.add(FlSpot(index.toDouble(), score));
        names[index] = spec.factorTitle(key, map);
        poles[index] = spec.factorPoles(key, map);
      }
    }

    if (spots.isEmpty)
      return const Center(
        child: Text(
          'دیتای نمودار موجود نیست',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
      );

    final lineColor = const Color(0xff0098DA);
    final chartWidthEstimate = isMobile
        ? (widget.testType == 'CATTELL' ? 800.0 : screenWidth - 60)
        : (screenWidth * 0.8);
    final gridWidth = isMobile ? 20.0 : 30.0;
    final halfWidthX = (gridWidth / 2) * (spots.length / chartWidthEstimate);

    Widget chart = Padding(
      padding: const EdgeInsets.only(left: 40, right: 12),
      child: LineChart(
        LineChartData(
          minX: -0.5,
          maxX: (spots.length - 1).toDouble() + 0.1,
          minY: 0,
          maxY: widget.testType == 'NEO' ? 100 : 12,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: true,
            drawHorizontalLine: true,
            horizontalInterval: widget.testType == 'NEO' ? 20 : 2,
            verticalInterval: 1,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.grey.withOpacity(0.1), strokeWidth: 1),
            getDrawingVerticalLine: (value) => FlLine(
              color: Colors.grey.withOpacity(0.05),
              strokeWidth: gridWidth,
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              left: BorderSide(color: Colors.grey.shade400, width: 1.5),
              bottom: BorderSide(color: Colors.grey.shade400, width: 1.5),
            ),
          ),
          lineTouchData: LineTouchData(
            handleBuiltInTouches: true,
            touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
              if (!event.isInterestedForInteractions ||
                  response == null ||
                  response.lineBarSpots == null) {
                setState(() {
                  _touchedIndex = null;
                });
                return;
              }
              setState(() {
                final mainBarSpot = response.lineBarSpots!.firstWhere(
                  (s) => s.barIndex == 0,
                  orElse: () => response.lineBarSpots!.first,
                );
                _touchedIndex = mainBarSpot.spotIndex;
              });
            },
            getTouchedSpotIndicator:
                (LineChartBarData barData, List<int> spotIndexes) {
                  return spotIndexes.map((index) {
                    return TouchedSpotIndicatorData(
                      const FlLine(color: Colors.transparent),
                      const FlDotData(show: false),
                    );
                  }).toList();
                },
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (touchedSpot) => Colors.white,
              tooltipBorder: BorderSide(color: Colors.grey.withOpacity(0.1)),
              getTooltipItems: (touchedSpots) {
                final mainSpot = touchedSpots.firstWhere(
                  (s) => s.barIndex == 0,
                  orElse: () => touchedSpots.first,
                );
                final index = mainSpot.x.toInt();
                final factorName = names[index] ?? '';
                final pole = poles[index] ?? ('', '');
                final polesText = [
                  pole.$1,
                  pole.$2,
                ].where((s) => s.isNotEmpty).join(' / ');
                final displayTitle = polesText.isEmpty
                    ? factorName
                    : '$factorName\n$polesText';

                final scoreLabel = widget.testType == 'PMC' ? 'پاسخ' : 'نمره';

                return [
                  LineTooltipItem(
                    "$displayTitle\n",
                    const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                      fontSize: 10,
                    ),
                    children: [
                      TextSpan(
                        text: "● ",
                        style: TextStyle(color: lineColor, fontSize: 10),
                      ),
                      TextSpan(
                        text: "$scoreLabel: ${_toPersian(mainSpot.y.round())}",
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ];
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.35,
              barWidth: 5,
              color: lineColor,
              isStrokeCapRound: true,
              shadow: Shadow(
                color: lineColor.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 6,
                    color: Colors.white,
                    strokeWidth: 4,
                    strokeColor: lineColor,
                  );
                },
              ),
              belowBarData: BarAreaData(show: false),
            ),
            ...List.generate(spots.length, (index) {
              final isTouched = _touchedIndex == index;
              final spot = spots[index];
              return LineChartBarData(
                spots: [
                  FlSpot(spot.x - halfWidthX, isTouched ? spot.y : 0),
                  FlSpot(spot.x + halfWidthX, isTouched ? spot.y : 0),
                ],
                isCurved: false,
                barWidth: 0,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    colors: [
                      lineColor.withOpacity(isTouched ? 0.6 : 0),
                      Colors.white.withOpacity(0),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              );
            }),
          ],
          titlesData: FlTitlesData(
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: widget.testType == 'CATTELL',
                interval: 1,
                reservedSize: 80,
                getTitlesWidget: (value, meta) {
                  final int index = value.round();
                  if (index < 0 ||
                      index >= spots.length ||
                      (value - index).abs() > 0.01) {
                    return const SizedBox.shrink();
                  }
                  // لنگهٔ بالای مقیاس؛ اگر رجستری نشناسد خالی می‌ماند.
                  final polePair = poles[index];
                  final title = polePair == null ? '' : polePair.$1;
                  if (title.isEmpty) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    space: 10,
                    child: Transform.rotate(
                      angle: -1.5708,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: isMobile ? 9 : 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                interval: widget.testType == 'NEO' ? 20 : 2,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    _toPersian(value.toInt()),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 11,
                      fontFamily: 'Vazirmatn',
                    ),
                  ),
                ),
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 80,
                getTitlesWidget: (value, meta) {
                  final int index = value.round();
                  if (index < 0 ||
                      index >= spots.length ||
                      (value - index).abs() > 0.01) {
                    return const SizedBox.shrink();
                  }
                  // محور پایین هویت شاخص است: نام فارسی‌اش، نه کدِ روان‌سنجی.
                  final title = names[index] ?? '';
                  if (title.isEmpty) return const SizedBox.shrink();
                  bool isCattell = widget.testType == 'CATTELL';
                  return SideTitleWidget(
                    meta: meta,
                    space: 37,
                    child: Transform.rotate(
                      angle: isCattell ? -1.5708 : (isMobile ? -0.8 : 0),
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontSize: isMobile ? 9 : 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    if (isMobile && widget.testType == 'CATTELL') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: 800, child: chart),
      );
    }

    return chart;
  }
}

/// تب «تحلیل تفصیلی» — ستون اصلیِ تحلیل + فهرست بخشهای کناری (مرجع: تصویر).
///
/// ساختار مشترک برای هر چهار آزمون؛ فقط آنچه در دادهٔ همان آزمون واقعی است
/// نمایش داده می‌شود (نمره/سطح فقط برای نئو و کتل، متن تفسیر از AI یا
/// تفسیر ثبت‌شده). فهرست بخشها با انتخاب، همان بخش را جلو می‌آورد و عنوان
/// فعال مشخص می‌شود؛ در عرض کم به نوار انتخابگر تبدیل می‌شود.
class _DetailedAnalysisTab extends StatefulWidget {
  final _ExamReportSpec spec;
  const _DetailedAnalysisTab({required this.spec});

  @override
  State<_DetailedAnalysisTab> createState() => _DetailedAnalysisTabState();
}

class _AnalysisSection {
  final String title;
  final IconData icon;
  final Widget body;
  final GlobalKey navKey;

  /// بخش «جمع‌بندی کلی»ٔ نئو/کتل متن AI را در خودش دارد؛ عنوان‌های داخل
  /// `[...]` آن متن، بخش‌های مستقلِ فهرست مطالباند.
  final bool isAiSummary;

  _AnalysisSection(
    this.title,
    this.icon,
    this.body, {
    this.isAiSummary = false,
    GlobalKey? navKey,
  }) : navKey = navKey ?? GlobalKey(debugLabel: 'analysis-section');
}

/// یک بخشِ فهرست مطالب — عنوان، آیکون و کلیدِ بخش در بدنهٔ اسکرول‌شونده.
typedef _TocEntry = ({GlobalKey navKey, IconData icon, String title});

class _DetailedAnalysisTabState extends State<_DetailedAnalysisTab> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  late final List<_AnalysisSection> _sections;
  List<_TocEntry> _toc = const [];
  List<({GlobalKey navKey, String title})> _aiItems = const [];
  String _aiSignature = '';
  int _active = 0;

  @override
  void initState() {
    super.initState();
    _sections = _buildSections();
    _toc = _buildToc();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  List<_AnalysisSection> _buildSections() {
    final spec = widget.spec;
    final sections = <_AnalysisSection>[];

    // ۱. جمع‌بندی کلی — برای هر چهار آزمون از مسیر AI (کش یا تولید).
    // باکس فقط وقتی متن معتبر آمده باشد دیده می‌شود.
    sections.add(
      _AnalysisSection(
        'جمع‌بندی کلی',
        Icons.auto_awesome_outlined,
        _AIOverallSummary(
          result: spec.result,
          testType: spec.testType,
          onLoaded: null,
          onSectionsChanged: _onAiSections,
        ),
        isAiSummary: true,
      ),
    );

    // ۲. یک بخش برای هر عامل واقعی (نئو/کتل).
    if (spec.hasFactorScores) {
      for (final e in spec.factorEntries()) {
        final name = spec.factorTitle(e.key, e.value);
        final score = spec.factorScoreText(e.value);
        final level = spec.factorLevel(e.value);
        sections.add(
          _AnalysisSection(
            name,
            Icons.psychology_outlined,
            _FactorAnalysisCard(
              spec: spec,
              factorKey: e.key,
              title: name,
              score: score,
              level: level,
            ),
          ),
        );
      }
    }
    return sections;
  }

  /// فهرست مطالب = بخش‌های ثابت + عنوان‌های `[...]` که تحلیل جامع گزارش داد.
  List<_TocEntry> _buildToc() {
    final entries = <_TocEntry>[];
    for (final section in _sections) {
      entries.add((
        navKey: section.navKey,
        icon: section.icon,
        title: section.title,
      ));
      if (!section.isAiSummary) continue;
      for (final item in _aiItems) {
        entries.add((
          navKey: item.navKey,
          icon: Icons.psychology_outlined,
          title: item.title,
        ));
      }
    }
    return entries;
  }

  /// بخش‌های خوانده‌شده از متن AI به فهرست مطالب اضافه می‌شوند.
  ///
  /// ` _sections` بازسازی نمی‌شود: کلیدها و state کارت‌ها (و همان متن
  /// یک‌بار-تولید‌شده) باید سرِ جایشان بمانند، وگرنه هر گزارش دوباره
  /// درخواست AI می‌زد.
  void _onAiSections(List<({GlobalKey navKey, String title})> items) {
    if (!mounted) return;
    final signature = items.map((e) => e.title).join('|');
    if (signature == _aiSignature) return;
    setState(() {
      _aiItems = items;
      _aiSignature = signature;
      _toc = _buildToc();
      if (_active >= _toc.length) _active = _toc.length - 1;
    });
  }

  void _onScroll() {
    final active = _computeActive();
    if (active != _active) setState(() => _active = active);
  }

  /// آخرین بخشی که سرش از بالای ناحیهٔ دید رد شده، فعال است.
  int _computeActive() {
    final viewportCtx = _viewportKey.currentContext;
    if (viewportCtx == null) return _active;
    final vBox = viewportCtx.findRenderObject() as RenderBox?;
    if (vBox == null) return _active;
    final topY = vBox.localToGlobal(Offset.zero).dy;

    int best = 0;
    for (int i = 0; i < _toc.length; i++) {
      final ctx = _toc[i].navKey.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y <= topY + 24) best = i;
    }
    return best;
  }

  void _goTo(int index) {
    setState(() => _active = index);
    final ctx = _toc[index].navKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.02,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _content()),
              const SizedBox(width: 16),
              SizedBox(width: 244, child: _sideIndex()),
            ],
          );
        }
        return Column(
          children: [
            _sectionSelector(),
            const SizedBox(height: 12),
            Expanded(child: _content()),
          ],
        );
      },
    );
  }

  Widget _content() {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < _sections.length; i++) ...[
          KeyedSubtree(key: _sections[i].navKey, child: _sections[i].body),
          if (i != _sections.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
    // موبایل: اسکرول با شیت والد؛ دسکتاپ: اسکرول داخلی + TOC.
    if (_ReportTabScrollScope.of(context)) {
      return Padding(
        key: _viewportKey,
        padding: const EdgeInsets.only(bottom: 8),
        child: column,
      );
    }
    return SingleChildScrollView(
      key: _viewportKey,
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 8),
      child: column,
    );
  }

  Widget _sideIndex() {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Icon(
                  Icons.list_alt_rounded,
                  size: 18,
                  color: palette.primary600,
                ),
                const SizedBox(width: 8),
                Text(
                  'فهرست مطالب',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.outlineVariant),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: _toc.length,
              itemBuilder: (context, i) => _indexTile(i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _indexTile(int i) {
    final palette = context.palette;
    final active = i == _active;
    return InkWell(
      onTap: () => _goTo(i),
      child: Container(
        decoration: BoxDecoration(
          color: active ? palette.primary500.withValues(alpha: 0.10) : null,
          border: Border(
            right: BorderSide(
              color: active ? palette.primary500 : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(
              _toc[i].icon,
              size: 16,
              color: active ? palette.primary600 : palette.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _toc[i].title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  height: 1.5,
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                  color: active ? palette.primary700 : palette.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// فهرست جمع‌شونده برای عرض‌های باریک — نوار افقی انتخابگر بخش.
  Widget _sectionSelector() {
    final palette = context.palette;
    return SizedBox(
      height: 42,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _toc.length,
        itemBuilder: (context, i) {
          final active = i == _active;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: ChoiceChip(
              selected: active,
              onSelected: (_) => _goTo(i),
              label: Text(_toc[i].title),
              labelStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                color: active ? Colors.white : palette.onSurfaceVariant,
              ),
              selectedColor: palette.primary500,
              backgroundColor: palette.surfaceContainerLow,
              showCheckmark: false,
            ),
          );
        },
      ),
    );
  }
}

/// کارت یک عامل در تحلیل تفصیلی — عنوان، امتیاز/سطح (فقط اگر در داده باشد)
/// و متن تفسیر هوش مصنوعی همان عامل.
class _FactorAnalysisCard extends StatelessWidget {
  final _ExamReportSpec spec;
  final String factorKey;
  final String title;
  final String? score;
  final String level;
  const _FactorAnalysisCard({
    required this.spec,
    required this.factorKey,
    required this.title,
    required this.score,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final levelColor = _reportLevelColor(level);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Icon(
                  Icons.psychology_outlined,
                  size: 20,
                  color: palette.primary600,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                if (score != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.primary500.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      score!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: palette.primary700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (level.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: levelColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'سطح: $level',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: levelColor,
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 4),
          _AIFactorDescription(
            testType: spec.testType,
            factor: {'key': factorKey, 'name': title},
          ),
        ],
      ),
    );
  }
}

/// کارت سادهٔ متنی برای بخشهایی که فقط تیتر و متن دارند (مثل جمع‌بندی شاکله).
class _AnalysisTextCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? body;
  const _AnalysisTextCard({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: palette.primary600),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child:
                body ??
                Text(
                  'اطلاعات ثبت نشده',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: palette.onSurfaceVariant,
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _AIFactorDescription extends StatefulWidget {
  final String testType;
  final Map<String, dynamic> factor;
  const _AIFactorDescription({required this.testType, required this.factor});

  @override
  State<_AIFactorDescription> createState() => _AIFactorDescriptionState();
}

/// پاکسازی متن LLM — نقل‌قول سه‌تایی، حصار کد و محتوای پوچ را حذف می‌کند.
String sanitizeAiText(String? raw) {
  if (raw == null) return '';
  var clean = raw.trim();
  if (clean.isEmpty) return '';

  if (clean.startsWith('```')) {
    final parts = clean.split('```');
    if (parts.length >= 2) {
      var chunk = parts[1];
      final nl = chunk.indexOf('\n');
      if (nl >= 0) {
        final lang = chunk.substring(0, nl).trim().toLowerCase();
        if (lang.isEmpty ||
            lang == 'json' ||
            lang == 'text' ||
            lang == 'markdown' ||
            lang == 'md') {
          chunk = chunk.substring(nl + 1);
        }
      }
      clean = chunk.trim();
    }
  }

  for (final fence in ['"""', "'''"]) {
    if (clean.startsWith(fence) &&
        clean.endsWith(fence) &&
        clean.length >= fence.length * 2) {
      clean = clean.substring(fence.length, clean.length - fence.length).trim();
      break;
    }
    if (clean.startsWith(fence)) {
      clean = clean.substring(fence.length).trim();
    }
    if (clean.endsWith(fence)) {
      clean = clean.substring(0, clean.length - fence.length).trim();
    }
  }

  const junk = {
    '"""',
    "'''",
    '""',
    "''",
    '"',
    "'",
    '```',
    '`',
    'null',
    'none',
    'undefined',
    '{}',
    '[]',
  };
  if (junk.contains(clean.toLowerCase())) return '';
  final withoutQuotes = clean
      .replaceAll('"', '')
      .replaceAll("'", '')
      .replaceAll('`', '')
      .trim();
  if (withoutQuotes.isEmpty) return '';
  return clean.trim();
}

/// متن گزارش از پاکت پاسخ سرور — همان ساختار {choices:[{message:{content}}]}.
String _aiReportContent(Map<String, dynamic>? dataMap) {
  final choices = dataMap?['choices'];
  if (choices is List && choices.isNotEmpty) {
    final first = choices.first;
    if (first is Map) {
      final message = first['message'];
      if (message is Map && message['content'] != null) {
        return sanitizeAiText(message['content'].toString());
      }
    }
  }
  // بعضی پاسخ‌ها content را در ریشه می‌گذارند.
  final direct = dataMap?['content'] ?? dataMap?['interpretation'];
  if (direct != null) return sanitizeAiText(direct.toString());
  return '';
}

/// درخواست گزارش هوش مصنوعی — «یک‌بار تولید، همیشه همان متن».
///
/// کلاینت دیگر متن درخواست (prompt) نمی‌فرستد — سرور آن را از خودِ نتیجه
/// می‌سازد — و اگر سرور GENERATING بگوید فقط وضعیت را دنبال می‌کند؛ در آن
/// حالت بک‌اند هیچ درخواست تکراری به مدل هوش مصنوعی نمی‌زند.
///
/// دامنه هم ارسال می‌شود: بک‌اند گزارش را فقط برای مالک نتیجه یا کارمندِ
/// همان مرکز/منطقه می‌سازد (ادعا با نقش‌هایش اعتبارسنجی می‌شود)، پس پنل
/// باید center_id/region_id نشست جاری را بفرستد تا نتیجهٔ مرکزِ دیگر ۴۰۴
/// نگیرد. برای متقاضی این مقادیر -1 می‌ماند و مالکیت کافی است.
Future<({String state, String content})> _requestAiReport({
  required dynamic resultId,
  String factorKey = '',
  bool isOverall = false,
  int maxPolls = 40,
  int? centerId,
  int? regionId,
}) async {
  int polls = maxPolls;
  while (true) {
    final response = await ApiClient().dio.post(
      '/api/personality-tests/ai/analyze/',
      data: {
        'result_id': resultId,
        if (isOverall) 'is_overall': true else 'factor_key': factorKey,
        if (centerId != null && centerId != -1) 'center_id': centerId,
        if (regionId != null && regionId != -1) 'region_id': regionId,
      },
    );

    final responseData = response.data;
    Map<String, dynamic> dataMap = const {};
    if (responseData is Map) {
      // ResponseInterceptor پاکت را باز کرده باشد خودِ داده است، وگرنه data.
      final inner = responseData['success'] == true
          ? responseData['data']
          : responseData;
      if (inner is Map) dataMap = Map<String, dynamic>.from(inner);
    }

    final state = (dataMap['state'] ?? 'DONE').toString();
    final content = _aiReportContent(dataMap);
    // در حال تولید → صبر و خواندن دوبارهٔ وضعیت (نه تولید مجدد).
    // مهلت حدود ۲ دقیقه — هم‌تراز GENERATING_STALE سمت سرور.
    if (state == 'GENERATING' && content.isEmpty && polls > 0) {
      polls--;
      await Future.delayed(const Duration(seconds: 3));
      continue;
    }
    return (state: state, content: content);
  }
}

class _AIFactorDescriptionState extends State<_AIFactorDescription> {
  String? _displayText;
  bool _fetchStarted = false;

  @override
  void initState() {
    super.initState();
    _fetchAIAnalysis();
  }

  Future<void> _fetchAIAnalysis() async {
    if (widget.testType == 'PMC' || widget.testType == 'EPI') return;
    if (_fetchStarted) return;
    _fetchStarted = true;

    final factorKey = widget.factor['key'].toString();
    final resultId =
        (context
            .findAncestorStateOfType<PersonalityTestResultViewState>()
            ?._result?['id']) ??
        (context
            .findAncestorWidgetOfExactType<PersonalityTestResultView>()
            ?.resultId);

    final resultData = context
        .findAncestorStateOfType<PersonalityTestResultViewState>()
        ?._result;
    final labels = _factorLabelsFrom(resultData);
    if (resultData != null && resultData['ai_interpretations'] is Map) {
      final saved = sanitizeAiText(
        resultData['ai_interpretations'][factorKey]?.toString(),
      );
      if (saved.isNotEmpty) {
        if (mounted) {
          setState(() {
            _displayText = humanizeFactorCodes(saved, labels);
          });
        }
        return;
      }
    }

    try {
      final scope = context.read<CenterProvider>();
      final report = await _requestAiReport(
        resultId: resultId,
        factorKey: factorKey,
        centerId: scope.centerId,
        regionId: scope.regionId,
      );

      final content = sanitizeAiText(report.content);
      if (content.isNotEmpty) {
        if (mounted) {
          setState(() {
            _displayText = humanizeFactorCodes(content, labels);
          });
        }
        return;
      }

      // هنوز آماده نیست — باکس نشان داده نمی‌شود؛ بعداً دوباره می‌خوانیم.
      if (report.state == 'GENERATING' && mounted) {
        _fetchStarted = false;
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) _fetchAIAnalysis();
        });
      }
    } catch (e) {
      debugPrint("AI Detailed Error: $e");
      final failure = CommerceErrorHandler.aiRetryFor(e);
      if (failure.retry && mounted) {
        _fetchStarted = false;
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) _fetchAIAnalysis();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = sanitizeAiText(_displayText);
    // فقط وقتی پاسخ واقعی آمده باشد باکس LLM دیده می‌شود.
    if (text.isEmpty) return const SizedBox.shrink();

    final palette = context.palette;
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 22, color: palette.divider),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              height: 1.7,
              fontSize: isMobile ? 13 : 14,
              color: Colors.black.withOpacity(0.8),
              fontWeight: FontWeight.w400,
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

/// یک بخش از متن گزارش هوش مصنوعی.
///
/// عنوان‌ها را بک‌اند با نشانگر `[عنوان]` از مدل می‌گیرد (`ai_utils`
/// `_STYLE_RULE`); این‌جا آن نشانگر دیگر متن خام نیست، بلکه مرزِ یک بخش
/// مستقلِ کارت‌مانند است (و کلیدش برای پرش در فهرست مطالب).
class AiReportSection {
  final String title;
  final String body;
  final GlobalKey navKey;

  AiReportSection({required this.title, required this.body})
    : navKey = GlobalKey(debugLabel: 'ai-report-section');

  bool get isUntitled => title.isEmpty;
}

/// برچسب‌های رجستری از پاسخِ سرور (`factor_labels`) — هر جایی که متنِ AI
/// بدونِ `_ExamReportSpec` در دست است.
Map<String, dynamic> _factorLabelsFrom(Map<String, dynamic>? result) {
  final raw = result?['factor_labels'];
  return raw is Map ? Map<String, dynamic>.from(raw) : const {};
}

/// تحلیل‌های قدیمی شاخص را با کدِ لاتین می‌بردند: «(B=8)»، «(Q1: 2)».
///
/// کد با همان برچسبِ رجستری جایگزین می‌شود؛ نامی ساخته نمی‌شود — کلیدی که
/// بک‌اند در `factor_labels` ندارد دست‌نخورده می‌ماند تا معلوم باشد داده
/// واقعاً ناقص است (پرامپت جدید از خودِ مدل می‌خواهد فارسی بنویسد).
String humanizeFactorCodes(String text, Map<String, dynamic> labels) {
  if (text.isEmpty || labels.isEmpty) return text;
  return text.replaceAllMapped(
    RegExp(r'\(\s*([A-Za-z][A-Za-z]?\d?)\s*[:=]\s*([^)]*?)\s*\)'),
    (match) {
      final label = labels[match.group(1)!];
      final name = label is Map ? (label['name']?.toString().trim() ?? '') : '';
      if (name.isEmpty) return match.group(0)!;
      final value = match.group(2)!;
      return '($name${value.isEmpty ? '' : ': $value'})';
    },
  );
}

/// متن گزارش را به بخش‌های «عنوان + بدنه» تقسیم می‌کند.
///
/// عنوان دو شکل می‌تواند داشته باشد: `[عنوان]` (قالبِ پرامپت) یا خطِ
/// مستقلِ `**عنوان**` (عادتِ مارک‌داونِ مدل). محتوایی ساخته نمی‌شود؛
/// فقط جداسازیِ همان متنی است که سرور ذخیره کرده.
///
/// بدنهٔ پیش از اولین عنوان (یا متنی که هیچ عنوانی ندارد) با عنوان خالی
/// می‌آید تا نمایش‌دهنده همان را زیر کارت «تحلیل جامع هوشمند» بگذارد.
List<AiReportSection> parseAiReportSections(String text) {
  final source = text.replaceAll('\r\n', '\n').trim();
  if (source.isEmpty) return const [];

  final marker = RegExp(
    r'\[[^\[\]\n]{2,140}\]|^[ \t]*\*\*[^\n*]{2,140}\*\*[ \t]*$',
    multiLine: true,
  );
  final matches = marker.allMatches(source).toList();

  String cleanTitle(String raw) {
    var title = raw.replaceAll('[', '').replaceAll(']', '');
    title = title.replaceAll('*', '').replaceAll('_', '');
    // «۱. » / «2- » / «۳) » — شماره‌گذاری پرامپت جزو عنوان نیست
    title = title.replaceAll(RegExp(r'^\s*[۰-۹0-9]+\s*[.)\-–:]\s*'), '');
    return title.trim();
  }

  final sections = <AiReportSection>[];
  void add(String title, String chunk) {
    var body = chunk.trim();
    // markdownِ ضخامت که مدل گاه می‌فرستد در متن فارسی خوانا نیست
    body = body.replaceAll('**', '').trim();
    if (body.isEmpty) return;
    sections.add(AiReportSection(title: title, body: body));
  }

  if (matches.isEmpty) {
    add('', source);
    return sections;
  }

  var cursor = 0;
  String pendingTitle = '';
  for (final match in matches) {
    add(pendingTitle, source.substring(cursor, match.start));
    pendingTitle = cleanTitle(match.group(0)!);
    cursor = match.end;
  }
  add(pendingTitle, source.substring(cursor));
  return sections;
}

class _AIOverallSummary extends StatefulWidget {
  final Map<String, dynamic> result;
  final String testType;
  final Function(String)? onLoaded;

  /// عنوان‌های بخش‌های `[...]` — برای اینکه فهرست مطالب همان‌ها را هم داشته باشد.
  final void Function(List<({GlobalKey navKey, String title})>)?
  onSectionsChanged;

  const _AIOverallSummary({
    required this.result,
    required this.testType,
    this.onLoaded,
    this.onSectionsChanged,
  });

  @override
  State<_AIOverallSummary> createState() => _AIOverallSummaryState();
}

class _AIOverallSummaryState extends State<_AIOverallSummary> {
  String? _summary;
  List<AiReportSection> _reportSections = const [];
  bool _fetchStarted = false;

  @override
  void initState() {
    super.initState();
    _fetchOverallSummary();
  }

  /// متن گزارش ← بخش‌های کارتی. یک‌بار هنگام نشستنِ متن، نه هر build.
  void _applySummary(String text) {
    final cleaned = sanitizeAiText(text);
    if (cleaned.isEmpty) {
      if (mounted) {
        setState(() {
          _summary = null;
          _reportSections = const [];
        });
      }
      return;
    }
    final clean = humanizeFactorCodes(
      cleaned,
      _factorLabelsFrom(widget.result),
    );
    setState(() {
      _summary = clean;
      _reportSections = parseAiReportSections(clean);
    });
    _publishSections();
  }

  /// عنوان‌های بخش را به فهرست مطالبِ والد می‌رساند (بعد از فریم، تا
  /// setState وسط ساختِ درخت نباشد).
  void _publishSections() {
    final cb = widget.onSectionsChanged;
    if (cb == null) return;
    final items = [
      for (final section in _reportSections)
        if (!section.isUntitled) (navKey: section.navKey, title: section.title),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cb(items);
    });
  }

  Future<void> _fetchOverallSummary() async {
    if (!mounted || _fetchStarted) return;
    _fetchStarted = true;

    // گزارش ذخیره‌شدهٔ معتبر — اگر فقط """ یا پوچ باشد، تولید تازه می‌شود.
    final savedInterpretation = sanitizeAiText(
      widget.result['interpretation']?.toString(),
    );
    final savedOverall = widget.result['ai_interpretations'] is Map
        ? sanitizeAiText(
            widget.result['ai_interpretations']['overall']?.toString(),
          )
        : '';
    final stored =
        savedInterpretation.isNotEmpty ? savedInterpretation : savedOverall;
    if (stored.isNotEmpty) {
      _applySummary(stored);
      if (widget.onLoaded != null && (_summary?.isNotEmpty ?? false)) {
        widget.onLoaded!(_summary!);
      }
      return;
    }

    try {
      final scope = context.read<CenterProvider>();
      final report = await _requestAiReport(
        resultId: widget.result['id'],
        isOverall: true,
        centerId: scope.centerId,
        regionId: scope.regionId,
      );

      final content = sanitizeAiText(report.content);
      if (content.isNotEmpty) {
        _applySummary(content);
        if (widget.onLoaded != null) widget.onLoaded!(content);
        return;
      }

      // تولید در جریان است — باکس نشان داده نمی‌شود؛ کمی بعد دوباره می‌خوانیم.
      if (report.state == 'GENERATING' && mounted) {
        _fetchStarted = false;
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) _fetchOverallSummary();
        });
      }
    } catch (e) {
      debugPrint("Overall Summary Detailed Error: $e");
      final failure = CommerceErrorHandler.aiRetryFor(e);
      if (failure.retry && mounted) {
        _fetchStarted = false;
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) _fetchOverallSummary();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final summary = sanitizeAiText(_summary);

    // تا پاسخ معتبر از API نیاید باکس LLM اصلاً دیده نمی‌شود.
    if (summary.isEmpty) return const SizedBox.shrink();

    final sections = _reportSections.isEmpty
        ? [AiReportSection(title: '', body: summary)]
        : _reportSections;
    if (sections.every((s) => s.isUntitled)) {
      return KitSectionCard(
        icon: Icons.auto_awesome_outlined,
        title: 'تحلیل جامع هوشمند',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: _aiSummaryText(sections.first.body, palette),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < sections.length; i++) ...[
          _AnalysisTextCard(
            key: sections[i].navKey,
            title: sections[i].isUntitled
                ? 'تحلیل جامع هوشمند'
                : sections[i].title,
            icon: sections[i].isUntitled
                ? Icons.auto_awesome_outlined
                : Icons.psychology_outlined,
            body: _aiSummaryText(sections[i].body, palette),
          ),
          if (i != sections.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }

  static Widget _aiSummaryText(String text, AppColorPalette palette) => Text(
    text,
    style: TextStyle(
      fontFamily: DialogKit.font,
      height: 1.8,
      fontSize: 14,
      color: palette.onSurfaceVariant,
    ),
    textAlign: TextAlign.justify,
    textDirection: TextDirection.rtl,
  );
}

class _PmcPaginatedResultView extends StatefulWidget {
  final Map<String, dynamic> result;
  final bool showHeader;
  const _PmcPaginatedResultView({required this.result, this.showHeader = true});

  @override
  State<_PmcPaginatedResultView> createState() =>
      _PmcPaginatedResultViewState();
}

class _PmcPaginatedResultViewState extends State<_PmcPaginatedResultView> {
  int _currentSectionIndex = 0;
  final ScrollController _scrollController = ScrollController();
  late final Map<String, dynamic> _answers;

  @override
  void initState() {
    super.initState();
    final raw = widget.result['raw_scores'] as Map<String, dynamic>? ?? {};
    _answers = {};
    raw.forEach((key, value) {
      if (value is Map) {
        _answers[key] = value['answer'] ?? value['score'];
      } else {
        _answers[key] = value;
      }
    });
    if (_answers.isEmpty && widget.result['answers_dict'] != null) {
      _answers.addAll(Map<String, dynamic>.from(widget.result['answers_dict']));
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = pmcStates[_currentSectionIndex];
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.palette;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          // 1. اطلاعات مراجع و مشاور (کارت‌های خلاصهٔ کیت)
          if (widget.showHeader) ...[
            _buildCompactHeader(),
            const SizedBox(height: 16),
          ],

          // 2. انتخاب‌گر استیت‌ها (Tabs)
          _buildStateTabs(colorScheme),

          // 3. خروجی چت — پنل با توکن‌های پالت، بدون رنگ ثابت
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: palette.dialogBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildResultChat(section),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactHeader() {
    String responseTime = 'نامشخص';
    if (widget.result['created_at'] != null &&
        widget.result['updated_at'] != null) {
      try {
        final start = DateTime.parse(widget.result['created_at'].toString());
        final end = DateTime.parse(widget.result['updated_at'].toString());
        final diff = end.difference(start);
        if (diff.inHours > 0) {
          responseTime = '${diff.inHours} ساعت و ${diff.inMinutes % 60} دقیقه'
              .toPersianDigit();
        } else if (diff.inMinutes > 0) {
          responseTime = '${diff.inMinutes} دقیقه'.toPersianDigit();
        } else {
          responseTime = '${diff.inSeconds} ثانیه'.toPersianDigit();
        }
      } catch (e) {
        debugPrint("Duration calculation error: $e");
      }
    }

    final String userName =
        widget.result['customer_name'] ??
        widget.result['customer_username'] ??
        'نامشخص';
    final String moshaverName = widget.result['moshaver_username'] ?? 'ندارد';

    // سه کارت خلاصهٔ کیت (KitSummaryCard) — همان الگوی بقیهٔ نتیجه‌ها.
    final palette = context.palette;
    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'نام مراجع',
        value: userName,
        icon: Icons.person_outline_rounded,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
      ),
      KitSummaryItem(
        label: 'مشاور',
        value: moshaverName,
        icon: Icons.support_agent_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'مدت زمان پاسخ',
        value: responseTime,
        icon: Icons.timer_outlined,
        tint: palette.warningContainer,
        iconBg: palette.warning.withValues(alpha: 0.16),
        iconColor: palette.warning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 680) {
          return Row(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                Expanded(child: KitSummaryCard(item: items[i])),
                if (i < items.length - 1) const SizedBox(width: 14),
              ],
            ],
          );
        }
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final item in items)
              SizedBox(
                width: (constraints.maxWidth - 14) / 2,
                child: KitSummaryCard(item: item),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStateTabs(ColorScheme colorScheme) {
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: pmcStates.length,
        itemBuilder: (context, index) {
          final isActive = _currentSectionIndex == index;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: InkWell(
              onTap: () {
                setState(() => _currentSectionIndex = index);
                _scrollController.jumpTo(0);
              },
              borderRadius: BorderRadius.circular(25),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? LinearGradient(
                          colors: [
                            colorScheme.primary,
                            colorScheme.primary.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isActive ? null : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: colorScheme.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  pmcStates[index].title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive ? Colors.white : Colors.grey.shade700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResultChat(PmcState section) {
    final questions = section.questions;
    final colorScheme = Theme.of(context).colorScheme;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(20),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final q = questions[index];
        final answer = _answers[q.id];

        // ۱. هندلینگ اختصاصی سوالات ماتریسی (مثل سوابق خانواده) برای تفکیک ردیف‌ها
        if (q.type == PmcInputType.matrix &&
            q.matrixConfig != null &&
            answer is Map) {
          final rows = q.matrixConfig!['rows']!;
          final cols = q.matrixConfig!['cols']!;

          return Column(
            children: rows.map((row) {
              final List<String> rowDetails = [];
              for (var col in cols) {
                final val = answer['${row}_$col'];
                // فقط مواردی که پاسخ داده شده یا "بلی" هستند را برای خلوت شدن نمایش می‌دهیم
                if (val != null &&
                    val.toString() != 'خیر' &&
                    val.toString().isNotEmpty) {
                  rowDetails.add('$col ($val)');
                }
              }

              // اگر هیچ مورد مثبتی در این ردیف نبود، نمایش نمی‌دهیم یا می‌گوییم موردی ندارد
              if (rowDetails.isEmpty) return const SizedBox.shrink();

              return Column(
                children: [
                  _buildChatBubble(
                    text: 'آیا سابقه «$row» در اعضای خانواده شما وجود دارد؟',
                    isBot: true,
                    colorScheme: colorScheme,
                  ),
                  _buildChatBubble(
                    text: rowDetails.join('، ').toPersianDigit(),
                    isBot: false,
                    colorScheme: colorScheme,
                  ),
                  const SizedBox(height: 12),
                ],
              );
            }).toList(),
          );
        }

        // ۲. هندلینگ جداول پویا (Dynamic Table) مثل مشخصات فرزندان یا خواهر/برادر
        if (q.type == PmcInputType.dynamicTable && answer is List) {
          return Column(
            children: [
              _buildChatBubble(
                text: q.text,
                isBot: true,
                colorScheme: colorScheme,
              ),
              ...answer.asMap().entries.map((entry) {
                final idx = entry.key;
                final rowData = entry.value as Map;
                final rowContent = rowData.entries
                    .map((e) => '${e.key}: ${e.value}')
                    .join(' | ');
                return _buildChatBubble(
                  text: 'مورد ${(idx + 1).toPersian}: $rowContent'
                      .toPersianDigit(),
                  isBot: false,
                  colorScheme: colorScheme,
                );
              }),
              const SizedBox(height: 12),
            ],
          );
        }

        // ۳. اگر سوال گروهی است، زیرسوالات را استخراج می‌کنیم
        if (q.type == PmcInputType.group && q.subQuestions != null) {
          return Column(
            children: [
              _buildChatBubble(
                text: q.text,
                isBot: true,
                colorScheme: colorScheme,
              ),
              ...q.subQuestions!.map((sub) {
                final subAns = _answers[sub.id];
                if (subAns == null) return const SizedBox.shrink();
                return Column(
                  children: [
                    _buildChatBubble(
                      text: sub.text,
                      isBot: true,
                      colorScheme: colorScheme,
                      isSubQuestion: true,
                    ),
                    _buildChatBubble(
                      text: _formatAnswer(sub, subAns),
                      isBot: false,
                      colorScheme: colorScheme,
                    ),
                  ],
                );
              }),
            ],
          );
        }

        if (answer == null) return const SizedBox.shrink();

        return Column(
          children: [
            _buildChatBubble(
              text: q.text,
              isBot: true,
              colorScheme: colorScheme,
            ),
            _buildChatBubble(
              text: _formatAnswer(q, answer),
              isBot: false,
              colorScheme: colorScheme,
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }

  String _formatAnswer(PmcQuestion q, dynamic answer) {
    String text = '';
    if (answer is List) {
      text = answer.join('، ');
    } else if (answer is Map) {
      text = answer.entries.map((e) => '${e.key}: ${e.value}').join(' | ');
    } else {
      text = answer.toString();
    }
    return text.toPersianDigit();
  }

  Widget _buildChatBubble({
    required String text,
    required bool isBot,
    required ColorScheme colorScheme,
    bool isSubQuestion = false,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        bottom: 12,
        // سوالات (Bot) در سمت راست - پاسخ‌ها (User) در سمت چپ با فاصله از راست
        right: isBot ? 0 : 50,
        left: isBot ? 50 : 0,
      ),
      child: Row(
        // در RTL: Start = راست ، End = چپ
        mainAxisAlignment: isBot
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // حذف آیکون بات برای سوالات سیستم
          if (!isBot)
            _buildAvatar(
              Icons.person_rounded,
              colorScheme.primary.withOpacity(0.15),
              colorScheme.primary,
            ),
          if (!isBot) const SizedBox(width: 8),

          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isBot
                    ? (isDark
                          ? Colors.grey.shade900
                          : const Color(0xFFF1F5F9)) // رنگ خنثی برای سوالات
                    : (isDark
                          ? colorScheme.primary.withOpacity(0.2)
                          : const Color(
                              0xFFE0F2FE,
                            )), // رنگ ملایم آبی برای پاسخ‌ها
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isBot
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: isBot
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
                border: Border.all(
                  color: isBot
                      ? (isDark ? Colors.white10 : Colors.grey.shade200)
                      : colorScheme.primary.withOpacity(0.2),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: isSubQuestion ? 12 : 14,
                      fontWeight: isBot ? FontWeight.w500 : FontWeight.bold,
                      color: isBot
                          ? (isDark ? Colors.white70 : Colors.blueGrey.shade800)
                          : (isDark ? Colors.white : const Color(0xFF0369A1)),
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (isBot) const SizedBox(width: 8),
          // برای سوالات آیکون نمی‌گذاریم
        ],
      ),
    );
  }

  Widget _buildAvatar(IconData icon, Color bg, Color iconColor) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 18, color: iconColor),
    );
  }
}
