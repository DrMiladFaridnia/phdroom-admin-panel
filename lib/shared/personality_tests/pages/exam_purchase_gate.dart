// lib/app/pages/personality_tests/exam_purchase_gate.dart
//
// مسیر مشترک خطای «ثبت نهایی» در چهار ویزارد آزمون. بک‌اند به‌جای پیام
// فارسیِ بی‌کد، کد ماشین‌خوان می‌فرستد (§37)؛ اگر همان کد گیتِ دسترسی بود
// (TEST_PURCHASE_REQUIRED — «ابتدا آزمون را بخر») دیالوگ مشترک گیت باز
// می‌شود و CTA‌اش کاربر را به همان صفحه‌ای می‌برد که آزمون به سبد اضافه
// می‌شود. بقیهٔ خطاها مثل قبل پیام درون‌ویزاردی می‌گیرند.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';

/// صفحه‌ای که دکمهٔ خرید هر آزمون در آن است (کاتالوگ «لیست آزمون‌ها»).
const String examCatalogRoute = '/personality-tests/exams';

/// صفحه‌ی دسترسی‌های خریداری‌شدهٔ کاربر («آزمون‌های من»).
const String examMyExamsRoute = '/personality-tests/my-exams';

/// مسیر ویزارد هر نوع آزمون؛ انواع بدون ویزارد (MMPI/MBTI/OTHER) null.
String? examWizardRoute(String examType) => const {
  'NEO': '/personality-tests/neo',
  'CATTELL': '/personality-tests/cattell',
  'PMC': '/personality-tests/pmc',
  'EPI': '/personality-tests/epi',
}[examType.toUpperCase()];

/// نتیجهٔ `submitTest` (نقشهٔ `{'error': …, 'error_code': …}`) را نشان می‌دهد.
Future<void> reportExamSubmitFailure(
  BuildContext context,
  Map<String, dynamic>? result, {
  required void Function(String message) setError,
  String fallbackMessage = 'خطا در ثبت آزمون',
}) async {
  final message = result?['error']?.toString().trim() ?? '';
  if (message.isEmpty) {
    setError(fallbackMessage);
    return;
  }
  final code = result?['error_code']?.toString() ?? '';
  if (!CommerceErrorHandler.isGateCode(code)) {
    setError(message);
    return;
  }
  await showSubscriptionGateDialog(
    context,
    errorCode: code,
    messageOverride: message,
    onMore: () => context.go(examCatalogRoute),
  );
}
