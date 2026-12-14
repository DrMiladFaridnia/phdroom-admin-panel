// lib/app/pages/customer/exam_card.dart
//
// کارت یک آزمون: تصویر، عنوان، وضعیت و دو دکمه.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/app_sizes.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_labels.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_art.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_progress_bar.dart';

/// کارت یک آزمون: تصویر، عنوان، وضعیت و دو دکمه.
/// همان کارت هم کاتالوگ («لیست آزمون‌ها»، `ExamKind.store`) و هم فهرست
/// شخصی («آزمون‌های من») را می‌سازد؛ فقط برچسب و سطر وضعیت فرق می‌کند.
class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    required this.onOpen,
    required this.onDetails,
  });

  final Exam exam;
  final VoidCallback onOpen;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final status = exam.status;
    final isStore = exam.kind == ExamKind.store;
    final reportReady = status == ExamStatus.completed;

    // رنگ‌ها از تم داینامیک (همان قرارداد صفحهٔ اخبار) — وب و اپ یکی، پس
    // کارت‌ها روی بک‌گراند تم‌دارِ صفحه هم‌رنگِ خودِ تم‌اند.
    final accent = context.primary;
    final accentSoft = context.primary50;
    final altAccent = context.primary600;
    final altSoft = context.primary100;
    // متن/آیکون دکمهٔ اصلی: کاتالوگ «خرید» می‌گوید، فهرست شخصی «شروع».
    final primaryLabel = isStore
        ? exam.storeActionLabel
        : switch (status) {
            ExamStatus.ready => 'شروع آزمون',
            ExamStatus.inProgress => 'ادامه آزمون',
            ExamStatus.completed => 'مشاهده پاسخ‌ها',
          };
    final primaryIcon = isStore && !exam.purchased
        ? (exam.inCart
              ? Icons.shopping_cart_checkout
              : exam.isFreePurchase
              ? Icons.workspace_premium_outlined
              : exam.isSubscriptionPurchase
              ? Icons.card_membership
              : Icons.add_shopping_cart)
        : Icons.play_arrow_outlined;
    final secondaryLabel = isStore
        ? 'جزئیات'
        : reportReady
        ? 'دریافت گزارش'
        : 'جزئیات آزمون';
    // بک‌گراند تصویر کارت: در اپ از ملایم‌های تم، در وب گرادینت هر نوع
    // آزمون می‌ماند تا رنگ آزمون‌ها از هم متمایز بماند.
    final artGradient = appChromeModeOf(context)
        ? LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.bottomRight,
            colors: [context.primary100, context.primary300],
          )
        : exam.artGradient;
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(ExamSizes.cardRadius),
        border: Border.all(color: context.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(ExamSizes.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: ExamSizes.artHeight,
            child: ExamArt(
              illustration: exam.illustration,
              gradient: artGradient,
              badge: isStore
                  ? ExamArtBadge(
                      icon: exam.purchased
                          ? Icons.lock_open
                          : Icons.category_outlined,
                      label: exam.typeLabel.isEmpty
                          ? 'آزمون شخصیت'
                          : exam.typeLabel,
                      color: exam.purchased ? accent : altAccent,
                    )
                  : ExamArtBadge(
                      icon: status.icon,
                      label: status.label,
                      color: status.ink,
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  exam.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: ExamSizes.cardTitleSize,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
              ),
              if (exam.purchased) ...[
                const SizedBox(width: 8),
                _Chip(
                  label: isStore ? 'دسترسی فعال' : 'خریداری‌شده',
                  icon: Icons.check_circle,
                  color: accent,
                  soft: accentSoft,
                ),
              ] else if (exam.inCart) ...[
                const SizedBox(width: 8),
                _Chip(
                  label: 'در سبد',
                  icon: Icons.shopping_cart_checkout,
                  color: altAccent,
                  soft: altSoft,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            exam.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: ExamSizes.cardBodySize,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          if (isStore) _StoreStatusLine(exam: exam) else _StatusLine(exam: exam),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpen,
                  icon: Icon(primaryIcon, size: AppSizes.badgeIconSize),
                  // «افزودن به سبد» در نصف عرض کارتِ سه‌ستونه جا نمی‌شد؛
                  // FittedBox لازم باشد متن را همان‌جا کمی کوچک می‌کند
                  // (بدون بریدن) و گرنه اندازهٔ عادی.
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(primaryLabel, maxLines: 1),
                  ),
                  style: _buttonStyle(
                    background: accent,
                    foreground: context.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDetails,
                  icon: Icon(
                    reportReady ? Icons.download_outlined : Icons.info_outlined,
                    size: AppSizes.badgeIconSize,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(secondaryLabel, maxLines: 1),
                  ),
                  style: _buttonStyle(
                    background: context.cardBackground,
                    foreground: context.onSurface,
                    border: context.outlineVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// دو دکمهٔ کارت باید دقیقاً یک اندازه باشند: همان قد، همان padding،
  /// همان آیکن و همان تایپوگرافی (تا فقط یکی از دو متن کوچک نشود).
  static ButtonStyle _buttonStyle({
    required Color background,
    required Color foreground,
    Color? border,
  }) => FilledButton.styleFrom(
    backgroundColor: background,
    foregroundColor: foreground,
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    minimumSize: const Size(0, ExamSizes.buttonHeight),
    maximumSize: const Size(double.infinity, ExamSizes.buttonHeight),
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ExamSizes.buttonRadius),
      side: BorderSide(
        color: border ?? Colors.transparent,
        width: AppSizes.buttonBorderWidth,
      ),
    ),
  );
}

/// نشان کوچک کنار عنوان کارت (خریداری‌شده / دسترسی فعال / در سبد).
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: ExamSizes.chipHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(ExamSizes.chipHeight / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: ExamSizes.badgeIconSize, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: ExamSizes.chipTextSize,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// سطر وضعیت کارت کاتالوگ: مبلغ ( authoritative از سرور ) + تعداد سوال + پوشش اشتراک.
class _StoreStatusLine extends StatelessWidget {
  const _StoreStatusLine({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final accent = context.primary;
    final details = [
      if (exam.questionsLabel.isNotEmpty) exam.questionsLabel,
      if (exam.showsSubscriptionCoverage) 'با اشتراک شما',
    ];
    return Row(
      children: [
        Icon(
          exam.purchased ? Icons.lock_open : Icons.sell_outlined,
          size: 18,
          color: exam.purchased ? accent : context.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        // متن مبلغ/«بدون پرداخت مجدد» نباید سه‌نقطه بخورد: قبلاً
        // Flexible + Spacer + Flexible فضای باقی‌مانده را سه‌قسمت می‌کردند
        // و این متن کوتاه در یک‌سوم عرض، بریده می‌شد. حالا در قدِ
        // طبیعی‌اش (بدون انقبا) نشسته و انتهای جزئیات است که لازم باشد
        // خلاصه می‌شود.
        Text(
          exam.purchased ? 'بدون پرداخت مجدد' : exam.priceLabel,
          maxLines: 1,
          style: TextStyle(
            fontSize: ExamSizes.cardBodySize,
            fontWeight: FontWeight.w800,
            color: exam.purchased ? accent : context.onSurface,
          ),
        ),
        if (details.isNotEmpty) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              details.join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: ExamSizes.cardBodySize,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// سطر وضعیت کارت: نوار پیشرفت، راهنمای شروع، یا آماده بودن گزارش.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    if (exam.status == ExamStatus.inProgress) {
      return Row(
        children: [
          Expanded(child: ExamProgressBar(value: exam.progress)),
          const SizedBox(width: 12),
          Text(
            '${NumberHelper.faPercent(exam.progress)} تکمیل شده',
            style: TextStyle(
              fontSize: ExamSizes.cardBodySize,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
            ),
          ),
        ],
      );
    }

    final reportReady = exam.reportReady;
    return Row(
      children: [
        Icon(
          reportReady ? Icons.description_outlined : Icons.event_note_outlined,
          size: 18,
          color: reportReady ? context.primary : context.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          reportReady ? 'گزارش شما آماده است' : 'هنوز شروع نکرده‌اید',
          style: TextStyle(
            fontSize: ExamSizes.cardBodySize,
            fontWeight: reportReady ? FontWeight.w700 : FontWeight.w400,
            color: reportReady ? context.primary : context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
