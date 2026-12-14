// lib/core/widgets/dialog/dialog_components/dialog_actions.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_button.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';

class DialogActions extends StatelessWidget {
  final DialogConfig config;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const DialogActions({
    super.key,
    required this.config,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // اگر تک دکمه باشد
    if (config.isSingleButton) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: DialogButton(
          text: config.buttonText ?? 'متوجه شدم',
          onPressed: onConfirm,
          variant: config.type == DialogType.error
              ? DialogButtonVariant.error
              : config.type == DialogType.warning
              ? DialogButtonVariant.warning
              : DialogButtonVariant.primary,
          isFullWidth: true,
        ),
      );
    }

    // دکمه‌های تایید و انصراف
    final confirmText = config.confirmText ?? 'تایید';
    final cancelText = config.cancelText ?? 'انصراف';

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          // دکمه انصراف
          Expanded(
            child: DialogButton(
              text: cancelText,
              onPressed: onCancel,
              variant: DialogButtonVariant.outline,
            ),
          ),
          const SizedBox(width: 10),

          // دکمه تایید
          Expanded(
            child: DialogButton(
              text: confirmText,
              onPressed: onConfirm,
              variant: config.isDestructive
                  ? DialogButtonVariant.error
                  : config.isPrimary
                  ? DialogButtonVariant.primary
                  : DialogButtonVariant.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
