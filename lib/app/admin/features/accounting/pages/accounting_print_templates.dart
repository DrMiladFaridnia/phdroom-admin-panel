import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/file_download.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

/// قالب‌های چاپ حسابداری تابَن — سربرگ با نام و لوگوی مرکز.
class AccountingPrintTemplates {
  AccountingPrintTemplates._();

  static pw.Font? _regularCache;
  static pw.Font? _boldCache;

  static Future<(pw.Font, pw.Font)> _loadFonts() async {
    _regularCache ??= pw.Font.ttf(
      await rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf'),
    );
    _boldCache ??= pw.Font.ttf(
      await rootBundle.load('fonts/vazirmatn/IRANYekanX-Bold.ttf'),
    );
    return (_regularCache!, _boldCache!);
  }

  static String resolveLogoUrl(String logo) {
    final raw = logo.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('/')) {
      return '${AppConfig.apiBaseUrl}$raw';
    }
    return '${AppConfig.apiBaseUrl}/$raw';
  }

  static Future<Uint8List?> loadLogoBytes(String logo) async {
    final url = resolveLogoUrl(logo);
    if (url.isEmpty) return null;
    try {
      final res = await Dio().get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final data = res.data;
      if (data == null || data.isEmpty) return null;
      return Uint8List.fromList(data);
    } catch (_) {
      return null;
    }
  }

  static Future<void> savePdf(
    Uint8List bytes,
    String filename, {
    BuildContext? context,
  }) async {
    try {
      final saved = await FileDownload.saveBytes(
        bytes,
        filename,
        mimeType: 'application/pdf',
      );
      if (context != null && context.mounted) {
        if (saved != null) {
          ToastService().showSuccess(context, FileDownload.successMessage(saved));
        } else {
          ToastService().showError(context, 'ذخیره فایل ناموفق بود');
        }
      } else if (saved != null) {
        ToastService().showSuccessGlobal(FileDownload.successMessage(saved));
      } else {
        ToastService().showErrorGlobal('ذخیره فایل ناموفق بود');
      }
    } catch (e) {
      if (context != null && context.mounted) {
        ToastService().showError(context, 'ساخت PDF ناموفق بود');
      } else {
        ToastService().showErrorGlobal('ساخت PDF ناموفق بود: $e');
      }
    }
  }

  /// رسید پرداخت مراجع
  static Future<Uint8List> clientPaymentReceipt({
    required String centerName,
    String logoUrl = '',
    required String clientName,
    required String amountLabel,
    String trackingCode = '',
    String methodLabel = 'درگاه / نقد',
    String notes = '',
    DateTime? paidAt,
  }) async {
    final (regular, bold) = await _loadFonts();
    final logoBytes = await loadLogoBytes(logoUrl);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        textDirection: pw.TextDirection.rtl,
        build: (_) => _pageScaffold(
          regular: regular,
          bold: bold,
          centerName: centerName,
          logoBytes: logoBytes,
          title: 'رسید پرداخت مراجع',
          children: [
            _infoRow(regular, bold, 'نام مراجع', clientName),
            _infoRow(
              regular,
              bold,
              'تاریخ پرداخت',
              paidAt == null
                  ? DateHelper.toPersianDateShort(DateTime.now())
                  : DateHelper.toPersianDateTime(paidAt),
            ),
            _infoRow(regular, bold, 'مبلغ', amountLabel),
            _infoRow(regular, bold, 'روش پرداخت', methodLabel),
            if (trackingCode.trim().isNotEmpty)
              _infoRow(regular, bold, 'کد پیگیری', trackingCode),
            if (notes.trim().isNotEmpty) _infoRow(regular, bold, 'توضیحات', notes),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// گواهی حضور در جلسه
  static Future<Uint8List> sessionAttendanceCertificate({
    required String centerName,
    String logoUrl = '',
    required String clientName,
    required String counselorName,
    required String serviceLabel,
    String sessionDateLabel = '',
    String durationLabel = '',
    String notes = '',
  }) async {
    final (regular, bold) = await _loadFonts();
    final logoBytes = await loadLogoBytes(logoUrl);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        textDirection: pw.TextDirection.rtl,
        build: (_) => _pageScaffold(
          regular: regular,
          bold: bold,
          centerName: centerName,
          logoBytes: logoBytes,
          title: 'گواهی حضور در جلسه',
          children: [
            pw.Text(
              'بدین‌وسیله گواهی می‌شود که نام‌برده در جلسه مشاوره حضور داشته است.',
              style: pw.TextStyle(font: regular, fontSize: 12),
            ),
            pw.SizedBox(height: 12),
            _infoRow(regular, bold, 'نام مراجع', clientName),
            _infoRow(regular, bold, 'مشاور', counselorName),
            _infoRow(regular, bold, 'خدمت', serviceLabel),
            if (sessionDateLabel.trim().isNotEmpty)
              _infoRow(regular, bold, 'تاریخ جلسه', sessionDateLabel),
            if (durationLabel.trim().isNotEmpty)
              _infoRow(regular, bold, 'مدت', durationLabel),
            if (notes.trim().isNotEmpty) _infoRow(regular, bold, 'توضیحات', notes),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// برگه تسویه ماهانه مشاور
  static Future<Uint8List> monthlyCounselorSettlementSheet({
    required String centerName,
    String logoUrl = '',
    required String counselorName,
    required String periodLabel,
    required String counselorShareLabel,
    required String centerShareLabel,
    required String totalLabel,
    String commissionPercentLabel = '',
    String settlementStatus = '',
    String notes = '',
    List<(String, String)> sessionLines = const [],
    String deductionsLabel = '',
    String netPayableLabel = '',
  }) async {
    final (regular, bold) = await _loadFonts();
    final logoBytes = await loadLogoBytes(logoUrl);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        textDirection: pw.TextDirection.rtl,
        build: (_) => _pageScaffold(
          regular: regular,
          bold: bold,
          centerName: centerName,
          logoBytes: logoBytes,
          title: 'برگه تسویه ماهانه مشاور',
          children: [
            _infoRow(regular, bold, 'مشاور', counselorName),
            _infoRow(regular, bold, 'دوره', periodLabel),
            if (commissionPercentLabel.trim().isNotEmpty)
              _infoRow(regular, bold, 'درصد سهم مشاور', commissionPercentLabel),
            _infoRow(regular, bold, 'سهم مشاور', counselorShareLabel),
            _infoRow(regular, bold, 'سهم مرکز', centerShareLabel),
            _infoRow(regular, bold, 'جمع دوره', totalLabel),
            if (deductionsLabel.trim().isNotEmpty)
              _infoRow(regular, bold, 'کسورات', deductionsLabel),
            if (netPayableLabel.trim().isNotEmpty)
              _infoRow(regular, bold, 'خالص قابل پرداخت', netPayableLabel),
            if (settlementStatus.trim().isNotEmpty)
              _infoRow(regular, bold, 'وضعیت تسویه', settlementStatus),
            if (notes.trim().isNotEmpty) _infoRow(regular, bold, 'توضیحات', notes),
            if (sessionLines.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text(
                'جلسات دوره',
                style: pw.TextStyle(
                  font: bold,
                  fontSize: 13,
                  color: PdfColor.fromInt(0xFF1769E0),
                ),
              ),
              pw.SizedBox(height: 6),
              for (final (label, value) in sessionLines)
                _infoRow(regular, bold, label, value),
            ],
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// خلاصه گزارش مدیریتی برای چاپ
  static Future<Uint8List> managementReportSummary({
    required String centerName,
    String logoUrl = '',
    required String periodLabel,
    required List<(String, String)> kpis,
    List<(String, String)> seriesHighlights = const [],
  }) async {
    final (regular, bold) = await _loadFonts();
    final logoBytes = await loadLogoBytes(logoUrl);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        textDirection: pw.TextDirection.rtl,
        build: (_) => _pageScaffold(
          regular: regular,
          bold: bold,
          centerName: centerName,
          logoBytes: logoBytes,
          title: 'خلاصه گزارش‌های مدیریتی',
          children: [
            _infoRow(regular, bold, 'بازه', periodLabel),
            pw.SizedBox(height: 8),
            pw.Text(
              'شاخص‌ها',
              style: pw.TextStyle(
                font: bold,
                fontSize: 13,
                color: PdfColor.fromInt(0xFF1769E0),
              ),
            ),
            pw.SizedBox(height: 6),
            for (final (label, value) in kpis)
              _infoRow(regular, bold, label, value),
            if (seriesHighlights.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text(
                'نکات سری زمانی',
                style: pw.TextStyle(
                  font: bold,
                  fontSize: 13,
                  color: PdfColor.fromInt(0xFF1769E0),
                ),
              ),
              pw.SizedBox(height: 6),
              for (final (label, value) in seriesHighlights)
                _infoRow(regular, bold, label, value),
            ],
          ],
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _pageScaffold({
    required pw.Font regular,
    required pw.Font bold,
    required String centerName,
    required Uint8List? logoBytes,
    required String title,
    required List<pw.Widget> children,
  }) {
    final name = centerName.trim().isEmpty ? 'مرکز مشاوره' : centerName.trim();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoBytes != null)
              pw.Container(
                width: 54,
                height: 54,
                margin: const pw.EdgeInsets.only(left: 12),
                child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
              ),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    name,
                    style: pw.TextStyle(font: bold, fontSize: 16),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 14,
                      color: PdfColor.fromInt(0xFF1769E0),
                    ),
                  ),
                ],
              ),
            ),
            pw.Text(
              DateHelper.toPersianDateShort(DateTime.now()),
              style: pw.TextStyle(
                font: regular,
                fontSize: 10,
                color: PdfColor.fromInt(0xFF6B7C93),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Container(
          height: 1.2,
          color: PdfColor.fromInt(0xFFE2E8F0),
        ),
        pw.SizedBox(height: 16),
        ...children,
        pw.Spacer(),
        pw.Text(
          'صادر شده از پنل مدیریتی · ${CommerceFormat.dateTime(DateTime.now())}',
          style: pw.TextStyle(
            font: regular,
            fontSize: 9,
            color: PdfColor.fromInt(0xFF6B7C93),
          ),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }

  static pw.Widget _infoRow(
    pw.Font regular,
    pw.Font bold,
    String label,
    String value,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                font: regular,
                fontSize: 11,
                color: PdfColor.fromInt(0xFF6B7C93),
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value.trim().isEmpty ? '—' : value,
              style: pw.TextStyle(font: bold, fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}
