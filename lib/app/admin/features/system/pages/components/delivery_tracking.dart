// lib/app/pages/system/components/delivery_tracking.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class DeliveryTracking extends StatelessWidget {
  const DeliveryTracking({
    super.key,
    required this.senderName,
    required this.senderAddress,
    required this.receiverName,
    required this.receiverAddress,
  });

  final String senderName, senderAddress, receiverName, receiverAddress;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);

    return Column(
      children: [
        _buildTimelineItem(
          theme: _theme,
          title: 'فرستنده',
          name: senderName,
          address: senderAddress,
          color: const Color(0xff007AFF),
          isFirst: true,
        ),
        const SizedBox(height: 8),
        _buildTimelineItem(
          theme: _theme,
          title: 'گیرنده',
          name: receiverName,
          address: receiverAddress,
          color: Colors.green,
          isFirst: false,
        ),
      ],
    );
  }

  Widget _buildTimelineItem({
    required ThemeData theme,
    required String title,
    required String name,
    required String address,
    required Color color,
    required bool isFirst,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withOpacity(0.3), width: 2),
                ),
              ),
              if (!isFirst) ...[
                Container(
                  width: 2,
                  height: 20,
                  color: theme.colorScheme.outline.withOpacity(0.3),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontSize: 13,
                ),
              ),
              Text(
                name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              Text(
                address,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onTertiary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}
