// lib/app/pages/customer/exam_details_dialog.dart
//
// پاپ‌آپ «جزئیات آزمون» — شل DialogKit (دسکتاپ Modal / موبایل شیت)،
// تصویر، متادیتا و اکشن اصلی؛ بدون AlertDialog خام.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_art.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_store_tokens.dart';

Future<void> showExamDetailsDialog(
  BuildContext context, {
  required Exam exam,
  VoidCallback? onPrimary,
  String? primaryLabel,
}) {
  final label = primaryLabel ?? exam.storeActionLabel;
  return DialogKit.show<void>(
    context,
    (dialogContext) => KitModal(
      title: 'جزئیات آزمون',
      subtitle: exam.typeLabel.isNotEmpty ? exam.typeLabel : exam.examType,
      width: 560,
      height: 640,
      headerHeight: 100,
      onClose: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
      body: _ExamDetailsBody(exam: exam),
      footer: Row(
        children: [
          Expanded(
            child: KitSecondaryButton(
              label: 'بستن',
              onPressed: () =>
                  Navigator.of(dialogContext, rootNavigator: true).pop(),
            ),
          ),
          if (onPrimary != null) ...[
            const SizedBox(width: 12),
            Expanded(
              child: KitPrimaryButton(
                label: label,
                onPressed: () {
                  Navigator.of(dialogContext, rootNavigator: true).pop();
                  onPrimary();
                },
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ExamDetailsBody extends StatelessWidget {
  const _ExamDetailsBody({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final signal = examStoreSignal(context, exam.examType);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DialogKit.cardRadius),
            child: SizedBox(
              height: 168,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExamArt(
                    illustration: exam.illustration,
                    gradient: examStoreWash(context, exam),
                    rounded: false,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 4,
                    child: ColoredBox(color: signal),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            exam.title,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.35,
              color: context.onSurface,
            ),
          ),
          if (exam.subtitle.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              exam.subtitle,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 14,
                height: 1.7,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaChip(
                icon: Icons.payments_outlined,
                label: exam.priceLabel,
                color: context.primary,
              ),
              if (exam.questionsLabel.isNotEmpty)
                _MetaChip(
                  icon: Icons.quiz_outlined,
                  label: exam.questionsLabel,
                  color: signal,
                ),
              if (exam.showsSubscriptionCoverage)
                _MetaChip(
                  icon: Icons.card_membership_outlined,
                  label: 'پوشش اشتراک',
                  color: context.success,
                ),
              if (exam.purchased)
                _MetaChip(
                  icon: Icons.verified_outlined,
                  label: 'دسترسی فعال',
                  color: context.success,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.12),
          context.surfaceContainerLowest,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
