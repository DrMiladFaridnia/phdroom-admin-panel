// lib/app/pages/customer/exam_progress_bar.dart
//
// نوار پیشرفت آزمون - Counseling Dashboard Design

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';

class ExamProgressBar extends StatelessWidget {
  const ExamProgressBar({
    super.key,
    required this.value,
    this.trackColor = ExamColors.progressTrack,
    this.barColor = ExamColors.green,
    this.height = ExamSizes.progressHeight,
  });

  final double value;
  final Color trackColor;
  final Color barColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        backgroundColor: trackColor,
        valueColor: AlwaysStoppedAnimation<Color>(barColor),
        minHeight: height,
      ),
    );
  }
}
