// lib/app/services/services/commerce/purchase_receipt_export.dart
//
// خروجی «رسید خرید» — مشترک نمای موبایل و دسکتاپ:
//  • چاپ/دانلود: PDF راست‌به‌چپ با فونت IRANYekanX (الگوی گزارش آزمون شخصیت)
//  • اشتراک تصویر: کاپچر RepaintBoundaryِ خودِ رسید → PNG → شیت اشتراک سیستم
//  • اشتراک متن: خلاصهٔ فارسی مفید (برند + خریدار + جزئیات) در شیت اشتراک
// هیچ مبلغی اینجا محاسبه نمی‌شود؛ همه از OrderModel سرور خوانده می‌شود.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/file_download.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/money_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

class PurchaseReceiptExport {
  PurchaseReceiptExport({
    required this.order,
    this.payment,
    this.trackingCode,
    this.appName,
    this.buyerDisplayName,
  });

  final OrderModel order;
  final PaymentStatusModel? payment;
  final String? trackingCode;

  /// نام برند نمایشی اپ (مثلاً جانا) — از BrandProvider.
  final String? appName;

  /// نام خریدار برای متن رسید؛ اگر خالی باشد از order.buyerName استفاده می‌شود.
  final String? buyerDisplayName;

  bool get isFailed =>
      order.status == 'CANCELLED' ||
      order.status == 'EXPIRED' ||
      payment?.isFailed == true;

  /// باگ ۳۶ — لغو/انقضا فقط وضعیت خود سفارش است.
  bool get orderClosed =>
      order.status == 'CANCELLED' || order.status == 'EXPIRED';

  /// پرداخت درگاه ناموفق است ولی سفارش هنوز باز (مثلاً AWAITING_PAYMENT).
  bool get gatewayFailedOpen =>
      !orderClosed && !order.isPaid && (payment?.isFailed == true);

  String get statusLabel => switch (order.status) {
        'PAID' => 'تکمیل شده',
        'PENDING' || 'AWAITING_PAYMENT' => 'در حال پرداخت',
        'CANCELLED' => 'لغو شده',
        'EXPIRED' => 'منقضی شده',
        'REFUNDED' => 'بازگشت وجه',
        'PARTIALLY_REFUNDED' => 'بازگشت جزئی وجه',
        'DRAFT' => 'پیش\u200cنویس',
        _ => order.status,
      };

  String get paymentMethodLabel => order.walletAmount > 0
      ? (order.payableAmount > order.walletAmount
          ? 'کیف پول + درگاه'
          : 'کیف پول')
      : 'درگاه بانکی';

  String get effectiveTrackingCode {
    final t = trackingCode ?? '';
    if (t.isNotEmpty) return t;
    final p = payment?.trackingCode ?? '';
    if (p.isNotEmpty) return p;
    return order.trackingCode;
  }

  String get _totalLabel => MoneyHelper.toman(
      order.paidAmount > 0 ? order.paidAmount : order.payableAmount);

  String get _dateLabel {
    final d = order.paidAt ?? order.createdAt;
    return d != null ? DateHelper.toPersianDateTime(d) : '—';
  }

  String get _brandName {
    final n = (appName ?? '').trim();
    return n.isNotEmpty ? n : AppConfig.appName;
  }

  String get _buyerLabel {
    final fromArg = (buyerDisplayName ?? '').trim();
    if (fromArg.isNotEmpty && fromArg != '—') return fromArg;
    final fromOrder = order.buyerName.trim();
    if (fromOrder.isNotEmpty && fromOrder != '—') return fromOrder;
    return '—';
  }

  // ---------------------------------------------------------------
  // 1) اشتراک متن — خلاصهٔ فارسی مفید برای پیام‌رسان‌ها
  // ---------------------------------------------------------------

  String get receiptText {
    final b = StringBuffer()
      ..writeln('رسید خرید از اپلیکیشن $_brandName')
      ..writeln()
      ..writeln('خریدار: $_buyerLabel')
      ..writeln('شماره سفارش: ${order.orderNumber}')
      ..writeln('وضعیت: $statusLabel')
      ..writeln('تاریخ پرداخت: $_dateLabel')
      ..writeln('روش پرداخت: $paymentMethodLabel');
    final tc = effectiveTrackingCode;
    if (tc.isNotEmpty) b.writeln('کد پیگیری: $tc');
    b
      ..writeln()
      ..writeln('اقلام خریداری‌شده:');
    for (final item in order.items) {
      final title =
          item.title.trim().isNotEmpty ? item.title.trim() : item.typeLabel;
      b.writeln(
        '• $title (${item.typeLabel}) — تعداد ${item.quantity.toPersian} — '
        '${MoneyHelper.toman(item.finalPrice)}',
      );
    }
    b
      ..writeln()
      ..writeln('جمع اقلام: ${MoneyHelper.toman(order.subtotal)}');
    if (order.discountAmount > 0) {
      b.writeln('تخفیف: ${MoneyHelper.toman(order.discountAmount)}');
    }
    if (order.walletAmount > 0) {
      b.writeln('کسر از کیف پول: ${MoneyHelper.toman(order.walletAmount)}');
    }
    b
      ..writeln('مبلغ کل: $_totalLabel')
      ..writeln()
      ..writeln('از خرید شما در $_brandName سپاسگزاریم');
    return b.toString().trimRight();
  }

  /// باز کردن شیت اشتراک سیستم با متن رسید (و کپی برای paste سریع).
  Future<void> shareText() async {
    final text = receiptText;
    await Clipboard.setData(ClipboardData(text: text));
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'رسید خرید از اپلیکیشن $_brandName',
          title: 'رسید خرید از اپلیکیشن $_brandName',
        ),
      );
    } catch (_) {
      ToastService().showSuccessGlobal(
        'متن رسید کپی شد — می‌توانید در گفت‌وگو بچسبانید',
      );
    }
  }

  @Deprecated('از shareText استفاده کنید')
  Future<void> copyText() => shareText();

  // ---------------------------------------------------------------
  // 2) چاپ / دانلود PDF
  // ---------------------------------------------------------------

  Future<void> printPdf(Color accent) async {
    try {
      final bytes = await pdfBytes(accent);
      final saved = await FileDownload.saveBytes(
        bytes,
        'receipt-${order.orderNumber}.pdf',
        mimeType: 'application/pdf',
      );
      if (saved != null) {
        ToastService().showSuccessGlobal(FileDownload.successMessage(saved));
      } else {
        ToastService().showErrorGlobal(
          'ذخیره رسید در پوشه دانلودها ناموفق بود',
        );
      }
    } catch (e) {
      ToastService().showErrorGlobal('ساخت فایل رسید ناموفق بود: $e');
    }
  }

  Future<Uint8List> pdfBytes(Color accent) async {
    final (regular, bold) = await _loadFonts();
    final accentPdf =
        PdfColor.fromInt(0xFF000000 | (accent.toARGB32() & 0xFFFFFF));
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        textDirection: pw.TextDirection.rtl,
        build: (_) => _buildPdfReceipt(accentPdf, regular, bold),
      ),
    );
    return doc.save();
  }

  static pw.Font? _regularCache;
  static pw.Font? _boldCache;

  Future<(pw.Font, pw.Font)> _loadFonts() async {
    _regularCache ??=
        pw.Font.ttf(await rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf'));
    _boldCache ??=
        pw.Font.ttf(await rootBundle.load('fonts/vazirmatn/IRANYekanX-Bold.ttf'));
    return (_regularCache!, _boldCache!);
  }

  pw.Widget _buildPdfReceipt(PdfColor accent, pw.Font regular, pw.Font bold) {
    pw.TextStyle ts(double size, {bool strong = false, PdfColor? color}) =>
        pw.TextStyle(
          font: strong ? bold : regular,
          fontSize: size,
          fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? PdfColor(0.13, 0.15, 0.22),
        );

    pw.Widget sectionTitle(String title) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 8),
          padding: const pw.EdgeInsets.only(bottom: 4),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1)),
          ),
          child: pw.Text(title, style: ts(13, strong: true, color: accent)),
        );

    pw.Widget infoRow(String label, String value) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            children: [
              pw.Expanded(child: pw.Text(label, style: ts(11))),
              pw.Text(value, style: ts(11, strong: true)),
            ],
          ),
        );

    pw.Widget moneyRow(String label, String value, {PdfColor? color}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            children: [
              pw.Expanded(child: pw.Text(label, style: ts(11))),
              pw.Text(value, style: ts(11.5, strong: true, color: color)),
            ],
          ),
        );

    final tc = effectiveTrackingCode;
    final payableGateway =
        (order.payableAmount - order.walletAmount).clamp(0, 1 << 40);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('رسید خرید', style: ts(20, strong: true)),
            pw.Text(statusLabel, style: ts(12, strong: true, color: accent)),
          ],
        ),
        pw.SizedBox(height: 14),
        sectionTitle('اطلاعات سفارش'),
        infoRow('شماره سفارش', order.orderNumber),
        infoRow('تاریخ', _dateLabel),
        infoRow('روش پرداخت', paymentMethodLabel),
        if (tc.isNotEmpty) infoRow('کد پیگیری', tc),
        pw.SizedBox(height: 12),
        sectionTitle('اقلام خریداری\u200cشده'),
        for (final item in order.items)
          infoRow(
            '${item.title} (تعداد ${item.quantity.toPersian})',
            MoneyHelper.toman(item.finalPrice),
          ),
        pw.SizedBox(height: 12),
        sectionTitle('خلاصه مالی'),
        moneyRow('جمع اقلام', MoneyHelper.toman(order.subtotal)),
        if (order.discountAmount > 0)
          moneyRow('تخفیف', MoneyHelper.toman(order.discountAmount),
              color: PdfColors.red700),
        if (order.taxAmount > 0)
          moneyRow('مالیات', MoneyHelper.toman(order.taxAmount)),
        if (order.feeAmount > 0)
          moneyRow('کارمزد', MoneyHelper.toman(order.feeAmount)),
        if (order.walletAmount > 0)
          moneyRow('کسر از کیف پول', MoneyHelper.toman(order.walletAmount)),
        moneyRow('پرداخت درگاه', MoneyHelper.toman(payableGateway)),
        pw.SizedBox(height: 10),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: pw.BoxDecoration(
            color: accent.withAlpha(0.12),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(child: pw.Text('مبلغ کل', style: ts(13, strong: true))),
              pw.Text(_totalLabel, style: ts(14, strong: true, color: accent)),
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          'از همراهی شما سپاسگزاریم',
          style: ts(10, color: PdfColor(0.42, 0.45, 0.53)),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------
  // 3) اشتراک تصویر فاکتور — کاپچر RepaintBoundary → PNG → شیت سیستم
  // ---------------------------------------------------------------

  static Future<Uint8List?> capturePng(GlobalKey boundaryKey) async {
    final renderObject =
        boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    final image = await renderObject.toImage(pixelRatio: 2);
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  /// باز کردن شیت اشتراک سیستم (واتساپ، تلگرام، …) با تصویر PNG رسید.
  static Future<void> sharePng(
    Uint8List pngBytes, {
    required String filename,
    String? shareCaption,
  }) async {
    final name =
        filename.toLowerCase().endsWith('.png') ? filename : '$filename.png';
    final caption = (shareCaption ?? '').trim();
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              pngBytes,
              mimeType: 'image/png',
              name: name,
            ),
          ],
          text: caption.isEmpty ? null : caption,
          subject: caption.isEmpty ? 'رسید خرید' : caption,
          title: caption.isEmpty ? 'رسید خرید' : caption,
        ),
      );
      return;
    } catch (_) {
      // روی بعضی بسترها (مثلاً وب بدون Web Share) به دانلود PNG می‌افتیم.
    }
    final saved = await FileDownload.saveBytes(
      pngBytes,
      name,
      mimeType: 'image/png',
    );
    if (saved != null) {
      ToastService().showSuccessGlobal(FileDownload.successMessage(saved));
    } else {
      ToastService().showErrorGlobal(
        'امکان باز کردن اشتراک‌گذاری تصویر نیست',
      );
    }
  }
}
