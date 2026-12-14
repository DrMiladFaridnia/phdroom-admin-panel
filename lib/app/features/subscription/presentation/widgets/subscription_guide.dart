// lib/app/features/subscription/presentation/widgets/subscription_guide.dart
//
// چیپ و پنل «راهنمای اشتراک» — وضعیت باز/بسته نزد صفحه نگه داشته می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_primitives.dart';

/// چیپ راهنما در سرصفحه.
class SubscriptionGuideChip extends StatelessWidget {
  const SubscriptionGuideChip({
    super.key,
    required this.open,
    this.onPressed,
  });

  final bool open;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = SubColors.accent(context);
    final idle = SubColors.muted(context);
    final color = open ? accent : idle;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: open ? accent : SubColors.divider(context)),
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SubSizes.buttonRadius),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            open ? Icons.help_rounded : Icons.help_outline_rounded,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            'راهنمای اشتراک',
            style: subTs(12.5, FontWeight.w600, color),
          ),
        ],
      ),
    );
  }
}

/// پنل راهنما؛ فقط وقتی باز است نمایش داده می‌شود.
class SubscriptionGuidePanel extends StatelessWidget {
  const SubscriptionGuidePanel({super.key, this.notes = kSubGuideNotes});

  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final accent = SubColors.accent(context);
    return SubCard(
      color: accent.withValues(alpha: .07),
      border: Border.all(color: accent.withValues(alpha: .22)),
      shadow: false,
      padding: const EdgeInsets.all(SubSizes.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('راهنمای اشتراک', style: SubText.cardTitle(context)),
          const SizedBox(height: 8),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Icon(Icons.circle, size: 6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(note, style: SubText.guide(context))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

const List<String> kSubGuideNotes = [
  'هر زمان پلن خود را عوض کنید، هزینه‌ی روزهای باقی‌مانده به پلن جدید منتقل می‌شود.',
  'امکانات پلن جدید بلافاصله پس از پرداخت فعال می‌شود.',
  'لغو اشتراک، دسترسی تا پایان دوره‌ی پرداختی را حفظ می‌کند.',
];
