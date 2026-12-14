// lib/app/pages/customer/exam_store_tokens.dart
//
// قرارداد بصری کاتالوگ آزمون — هم‌خانوادهٔ hatef_home_view (_H / _Ty):
// فاصله، شعاع، تایپ و رنگ فقط از تم داینامیک + اندازه‌های ثابت قالب.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';

/// اندازه‌های مرجع — نزدیک به ریل دورهٔ صفحهٔ اصلی (نه صحنهٔ زغالی قبلی).
abstract final class ExamStoreH {
  static const double pagePad = 16; // AppSpacing.lg / _Pad خانه
  static const double sectionGap = 12; // AppSpacing.md
  static const double blockGap = 24; // AppSpacing.xl

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusPill = 999;
  static const double borderThin = 1;

  static const double buttonCompactH = 40;
  static const double searchH = 44;

  // گالری افقی دسکتاپ — کمی پهن‌تر از کارت دوره (۱۹۲) برای دو دکمه
  static const double specimenW = 224;
  static const double specimenH = 448;
  static const double specimenGap = 12;
  static const double specimenArtH = 132;

  // پوستر اپ
  static const double posterH = 420;
  static const double posterGap = 12;

  static const double indexSize = 22;
  static const double priceSize = 18;
  static const double stampPadH = 10;
  static const double stampPadV = 4;
}

/// تایپ هم‌سبک صفحهٔ اصلی (فونت خانوادهٔ تم، وزن‌های معقول).
abstract final class ExamStoreTy {
  static TextStyle titleLarge(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: c.onSurface,
      );

  static TextStyle titleMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: c.onSurface,
      );

  static TextStyle titleSmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: c.onSurface,
      );

  static TextStyle bodyMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: c.onSurfaceVariant,
      );

  static TextStyle bodySmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: c.onSurfaceVariant,
      );

  static TextStyle label(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: c.onSurface,
      );

  static TextStyle price(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: ExamStoreH.priceSize,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: c.onSurface,
      );

  static TextStyle eyebrow(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: 0.8,
        color: c.primary,
      );
}

/// رنگ سیگنال نوع آزمون از پالت لجر تم (نه رنگ هگز آزاد).
Color examStoreSignal(BuildContext context, String examType) {
  switch (examType.toUpperCase()) {
    case 'NEO':
      return context.ledgerMint;
    case 'CATTELL':
      return context.ledgerSky;
    case 'PMC':
      return context.ledgerCoral;
    case 'EPI':
      return context.ledgerIndigo;
    default:
      return context.primary;
  }
}

LinearGradient examStoreWash(BuildContext context, Exam exam) {
  final signal = examStoreSignal(context, exam.examType);
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.alphaBlend(signal.withValues(alpha: 0.18), context.mintTile),
      Color.alphaBlend(signal.withValues(alpha: 0.08), context.surfaceContainerLowest),
    ],
  );
}
