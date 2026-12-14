// lib/app/features/subscription/presentation/widgets/subscription_header.dart
//
// سرصفحه صفحه: عنوان، زیرعنوان و چیپ راهنما.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_guide.dart';

/// سرصفحه: تاج رنگی، عنوان، زیرعنوان و چیپ راهنما.
class SubscriptionHeader extends StatelessWidget {
  const SubscriptionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onToggleGuide,
    this.guideOpen = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onToggleGuide;
  final bool guideOpen;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.workspace_premium_rounded,
                key: const Key('headerCrown'),
                size: 26,
                color: SubColors.accent(context)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SubText.pageTitle(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SubText.pageSubtitle(context),
        ),
      ],
    );

    final chip = SubscriptionGuideChip(
      open: guideOpen,
      onPressed: onToggleGuide,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: heading),
        const SizedBox(width: 12),
        chip,
      ],
    );
  }
}
