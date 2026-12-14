// lib/core/widgets/dialog/components/dialog_button.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';

enum DialogButtonVariant {
  primary,
  secondary,
  outline,
  error,
  warning,
  success,
  info,
  text,
}

class DialogButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final DialogButtonVariant variant;
  final bool isLoading;
  final bool isDisabled;
  final bool isFullWidth;
  final double? width;
  final double? height;
  final IconData? icon;

  const DialogButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = DialogButtonVariant.primary,
    this.isLoading = false,
    this.isDisabled = false,
    this.isFullWidth = false,
    this.width,
    this.height,
    this.icon,
  });

  @override
  State<DialogButton> createState() => _DialogButtonState();
}

class _DialogButtonState extends State<DialogButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<AppThemeColors>()?.palette ??
        AppColorPalette.defaultPalette;

    final colors = _getColors(palette);
    final isEnabled =
        widget.onPressed != null && !widget.isDisabled && !widget.isLoading;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.isFullWidth ? double.infinity : widget.width,
          height: widget.height ?? 44,
          decoration: BoxDecoration(
            color: colors.backgroundColor,
            borderRadius: BorderRadius.circular(10),
            border: colors.border,
            boxShadow: _getShadow(colors, isEnabled),
          ),
          child: Center(
            child: widget.isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        colors.foregroundColor,
                      ),
                    ),
                  )
                : Row(
                    mainAxisSize: widget.isFullWidth
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(
                          widget.icon,
                          size: 18,
                          color: colors.foregroundColor,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          widget.text,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.foregroundColor,
                            letterSpacing: 0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  _ButtonColors _getColors(AppColorPalette palette) {
    final isEnabled =
        widget.onPressed != null && !widget.isDisabled && !widget.isLoading;

    switch (widget.variant) {
      case DialogButtonVariant.primary:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.primaryPressed
                    : _isHovered
                    ? palette.primaryHover
                    : palette.primary500)
              : palette.primaryDisabled,
          foregroundColor: palette.onPrimary,
          border: null,
        );

      case DialogButtonVariant.secondary:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.primaryContainerHover
                    : _isHovered
                    ? palette.primaryContainerHover
                    : palette.primaryContainer)
              : palette.surfaceContainerHigh,
          foregroundColor: isEnabled
              ? palette.primary500
              : palette.onSurfaceVariant,
          border: Border.all(color: palette.outlineVariant, width: 1),
        );

      case DialogButtonVariant.outline:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.primaryContainer
                    : _isHovered
                    ? palette.primaryContainer
                    : Colors.transparent)
              : Colors.transparent,
          foregroundColor: isEnabled
              ? palette.primary500
              : palette.onSurfaceVariant,
          border: Border.all(
            color: isEnabled
                ? (_isHovered ? palette.primary500 : palette.outline)
                : palette.outlineVariant,
            width: isEnabled ? (_isHovered ? 2 : 1.5) : 1,
          ),
        );

      case DialogButtonVariant.error:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.error.withOpacity(0.8)
                    : _isHovered
                    ? palette.error.withOpacity(0.9)
                    : palette.error)
              : palette.error.withOpacity(0.4),
          foregroundColor: palette.onError,
          border: null,
        );

      case DialogButtonVariant.warning:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.warning.withOpacity(0.8)
                    : _isHovered
                    ? palette.warning.withOpacity(0.9)
                    : palette.warning)
              : palette.warning.withOpacity(0.4),
          foregroundColor: palette.onWarning,
          border: null,
        );

      case DialogButtonVariant.success:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.success.withOpacity(0.8)
                    : _isHovered
                    ? palette.success.withOpacity(0.9)
                    : palette.success)
              : palette.success.withOpacity(0.4),
          foregroundColor: palette.onSuccess,
          border: null,
        );

      case DialogButtonVariant.info:
        return _ButtonColors(
          backgroundColor: isEnabled
              ? (_isPressed
                    ? palette.info.withOpacity(0.8)
                    : _isHovered
                    ? palette.info.withOpacity(0.9)
                    : palette.info)
              : palette.info.withOpacity(0.4),
          foregroundColor: palette.onInfo,
          border: null,
        );

      case DialogButtonVariant.text:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          foregroundColor: isEnabled
              ? palette.primary500
              : palette.onSurfaceVariant,
          border: null,
        );
    }
  }

  List<BoxShadow>? _getShadow(_ButtonColors colors, bool isEnabled) {
    if (!isEnabled || _isPressed) return null;
    if (_isHovered && widget.variant == DialogButtonVariant.primary) {
      return [
        BoxShadow(
          color: colors.backgroundColor.withOpacity(0.3),
          blurRadius: 12,
          spreadRadius: 2,
          offset: const Offset(0, 4),
        ),
      ];
    }
    return null;
  }
}

class _ButtonColors {
  final Color backgroundColor;
  final Color foregroundColor;
  final BoxBorder? border;

  _ButtonColors({
    required this.backgroundColor,
    required this.foregroundColor,
    this.border,
  });
}
