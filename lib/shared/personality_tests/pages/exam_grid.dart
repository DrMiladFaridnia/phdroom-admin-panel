// lib/app/pages/customer/exam_grid.dart
//
// شبکهٔ کارت آزمون‌ها — مشترک بین «آزمون‌های من» و کاتالوگ «لیست آزمون‌ها».

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_card.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';

/// دو ستون در تبلت و ویندوز، یک ستون در گوشی (`ExamSizes.columns`)؛
/// کارت‌های هر ردیف هم‌ارتفاع‌اند. کاتالوگ خرید می‌تواند تعداد ستون را
/// خودش بدهد (`columns` — سه ستون روی میز).
class ExamGrid extends StatelessWidget {
  const ExamGrid({
    super.key,
    required this.exams,
    required this.onOpen,
    required this.onDetails,
    this.columns,
  });

  final List<Exam> exams;

  /// تعداد ستون؛ `null` یعنی قاعدهٔ عمومیِ `ExamSizes.columns`.
  final int? columns;

  /// دکمهٔ اصلی کارت؛ صفحه خودش تصمیم می‌گیرد «شروع» باشد یا «افزودن به سبد».
  final void Function(Exam exam) onOpen;
  final void Function(Exam exam) onDetails;

  @override
  Widget build(BuildContext context) {
    final columns = this.columns ?? ExamSizes.columns(context);
    return Column(
      children: [
        for (var start = 0; start < exams.length; start += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: ExamSizes.gridGap),
            // ردیف داخل scrollview قد نامحدود می‌گیرد و CrossAxisAlignment.stretch
            // روی قد نامحدود غیرمجاز است (استثنا در layout) → IntrinsicHeight
            // قد ردیف را از بلندمرتبه‌ترین کارت می‌سازد و ارتفاع‌ها یکسان می‌ماند.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, exam) in exams
                      .sublist(
                        start,
                        start + columns > exams.length
                            ? exams.length
                            : start + columns,
                      )
                      .indexed) ...[
                    if (index > 0) const SizedBox(width: ExamSizes.gridGap),
                    Expanded(
                      child: ExamCard(
                        exam: exam,
                        onOpen: () => onOpen(exam),
                        onDetails: () => onDetails(exam),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
