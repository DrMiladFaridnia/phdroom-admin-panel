// lib/core/widgets/dialog/dialog_components/dialog_content.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class DialogContent extends StatelessWidget {
  final String? message;
  final Widget? customContent;
  final DialogType type;

  const DialogContent({
    super.key,
    this.message,
    this.customContent,
    this.type = DialogType.confirm,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (customContent != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: customContent,
      );
    }

    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message!,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: palette.onSurfaceVariant,
          height: 1.6,
        ),
        textAlign: TextAlign.right,
      ),
    );
  }
}
