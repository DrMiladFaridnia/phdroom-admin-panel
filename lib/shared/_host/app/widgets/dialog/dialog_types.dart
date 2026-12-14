// lib/core/widgets/dialog/dialog_types.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

enum DialogType { info, success, error, warning, confirm, loading, custom }

extension DialogTypeExtension on DialogType {
  IconData get icon {
    switch (this) {
      case DialogType.info:
        return Icons.info_outline_rounded;
      case DialogType.success:
        return Icons.check_circle_outline_rounded;
      case DialogType.error:
        return Icons.error_outline_rounded;
      case DialogType.warning:
        return Icons.warning_amber_rounded;
      case DialogType.confirm:
        return Icons.help_outline_rounded;
      case DialogType.loading:
        return Icons.hourglass_empty_rounded;
      case DialogType.custom:
        return Icons.settings_outlined;
    }
  }

  Color getColor(BuildContext context) {
    final palette = Theme.of(context).extension<AppThemeColors>()?.palette;
    if (palette == null) return AcnooAppColors.kPrimary500;

    switch (this) {
      case DialogType.info:
        return palette.info;
      case DialogType.success:
        return palette.success;
      case DialogType.error:
        return palette.error;
      case DialogType.warning:
        return palette.warning;
      case DialogType.confirm:
        return palette.primary500;
      case DialogType.loading:
        return palette.primary500;
      case DialogType.custom:
        return palette.primary500;
    }
  }

  Color getContainerColor(BuildContext context) {
    final palette = Theme.of(context).extension<AppThemeColors>()?.palette;
    if (palette == null) return AcnooAppColors.kPrimary50;

    switch (this) {
      case DialogType.info:
        return palette.infoContainer;
      case DialogType.success:
        return palette.successContainer;
      case DialogType.error:
        return palette.errorContainer;
      case DialogType.warning:
        return palette.warningContainer;
      case DialogType.confirm:
        return palette.primaryContainer;
      case DialogType.loading:
        return palette.primaryContainer;
      case DialogType.custom:
        return palette.primaryContainer;
    }
  }
}
