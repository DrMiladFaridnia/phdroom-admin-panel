// lib/app/pages/customer/exam.dart
//
// مدل آزمون — Counseling Dashboard Design
// یک مدل برای هر دو صفحه: «آزمون‌های من» (دسترسی خریداری‌شده) و کاتالوگ
// آزمون‌ها (قیمت/تصویر/دکمهٔ خرید). فیلدهای کاتالوگ اختیاری‌اند تا کارت‌های
// «آزمون‌های من» بدون تغییر بسازند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

/// وضعیت یک آزمون خریداری‌شده.
enum ExamStatus { ready, inProgress, completed }

/// ترتیب نمایش فهرست آزمون‌ها.
enum ExamSort { recent, progress }

/// نقش کارت: فهرست شخصی کاربر یا کاتالوگ عمومی آزمون‌ها.
enum ExamKind { owned, store }

/// یک آزمون شخصیت با وضعیت پیشرفت کاربر.
class Exam {
  const Exam({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.purchased,
    required this.progress,
    required this.reportReady,
    required this.lastActivityAt,
    required this.illustration,
    required this.artGradient,
    this.kind = ExamKind.owned,
    this.examType = '',
    this.typeLabel = '',
    this.price = 0,
    this.isFree = false,
    this.questionCount = 0,
    this.subscriptionCovered = false,
    this.inCart = false,
    this.resultId,
  });

  final String id;
  final String title;
  final String subtitle;
  final ExamStatus status;

  /// شناسهٔ آخرین نتیجهٔ تکمیل‌شده برای «مشاهده پاسخ‌ها».
  final int? resultId;

  /// در «آزمون‌های من» یعنی کاربر دسترسی دارد؛ در کاتالوگ یعنی همین
  /// آزمون را خریده و می‌تواند شروع کند.
  final bool purchased;

  /// fraction پیشرفت پاسخ‌دهی؛ از ۰ تا ۱.
  final double progress;
  final bool reportReady;
  final DateTime lastActivityAt;

  /// تصویر آزمون: مسیر رسانهٔ بک‌اند (`/media/…` یا http) برای کاتالوگ،
  /// یا مسیر asset برای کارت‌های قدیمی. وقتی چیزی نباشد طرح گرادیانی می‌ماند.
  final String illustration;

  /// پس‌زمینهٔ گرادیانی تا وقتی تصویر در دسترس نباشد کارت خالی نماند.
  final LinearGradient artGradient;

  final ExamKind kind;

  /// کد نوع آزمون (NEO/CATTELL/…) — مسیر ویزارد و رنگ از همین خوانده می‌شود.
  final String examType;

  /// برچسب فارسی نوع (همان `exam_type_display` سرور).
  final String typeLabel;

  /// مبلغ تومان؛ `isFree` بر آن اولویت دارد (قاعدهٔ دقیقاً مدل دوره).
  final int price;
  final bool isFree;
  final int questionCount;

  /// اشتراک زنجیرهٔ قیمت این آزمون را پوشش می‌دهد — سرور می‌گوید، نه کلاینت.
  final bool subscriptionCovered;

  /// فقط کاتالوگ: آیتم همین حالا در سبد خرید است (متن دکمه عوض می‌شود).
  final bool inCart;

  int get effectivePrice => isFree ? 0 : price;

  /// شناسهٔ عددی برای سبد خرید و ترتیب «جدیدترین» (کاتالوگ id رشته می‌دهد).
  int get numericId => int.tryParse(id) ?? 0;

  String get priceLabel => effectivePrice == 0
      ? 'رایگان'
      : '${NumberHelper.toPersianWithComma(effectivePrice)} تومان';

  String get questionsLabel => questionCount > 0
      ? '${NumberHelper.fa(questionCount)} سوال'
      : '';

  /// فقط مبلغ واقعیِ پوشش‌داده‌شده برچسب می‌گیرد.
  bool get showsSubscriptionCoverage => subscriptionCovered && price > 0;

  /// رایگان است؟ (فلگ یا قیمت صفر) → خرید بدون سبد خرید انجام می‌شود.
  bool get isFreePurchase => effectivePrice <= 0;

  /// پولی ولی زیر پوشش اشتراک → همان میان‌بر مستقیم، بدون سبد خرید.
  bool get isSubscriptionPurchase => showsSubscriptionCoverage;

  /// دکمهٔ اصلی کارت کاتالوگ: دسترسی فعال → شروع، در سبد → سبد، وگرنه خرید.
  /// برچسب‌ها کوتاه‌اند تا در کارتِ سه‌ستونه، دو دکمهٔ کنار هم بدون کوچک
  /// شدنِ متن (و پس هم‌اندازه) جا شوند.
  String get storeActionLabel {
    if (purchased) {
      if (status == ExamStatus.completed) return 'مشاهده نتیجه';
      if (status == ExamStatus.inProgress) return 'ادامه آزمون';
      return 'شروع آزمون';
    }
    if (inCart) return 'در سبد خرید';
    // رایگان/پوشش‌شده → سبد خرید و پرداخت لازم نیست؛ یک لمس = دریافت دسترسی
    if (isFreePurchase) return 'دریافت رایگان';
    if (isSubscriptionPurchase) return 'با اشتراک';
    return 'افزودن به سبد';
  }

  Exam copyWith({
    ExamStatus? status,
    double? progress,
    bool? purchased,
    bool? inCart,
    int? resultId,
  }) => Exam(
    id: id,
    title: title,
    subtitle: subtitle,
    status: status ?? this.status,
    purchased: purchased ?? this.purchased,
    progress: progress ?? this.progress,
    reportReady: reportReady,
    resultId: resultId ?? this.resultId,
    lastActivityAt: lastActivityAt,
    illustration: illustration,
    artGradient: artGradient,
    kind: kind,
    examType: examType,
    typeLabel: typeLabel,
    price: price,
    isFree: isFree,
    questionCount: questionCount,
    subscriptionCovered: subscriptionCovered,
    inCart: inCart ?? this.inCart,
  );
}
