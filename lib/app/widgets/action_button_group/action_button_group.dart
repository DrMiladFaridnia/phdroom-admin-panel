// lib/app/widgets/action_button_group.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// 📌 ACTION BUTTON GROUP - دکمه‌های عملیات Premium
// ============================================================

/// ویجت گروه دکمه‌های عملیات با طراحی مدرن
/// شبیه به Vercel, GitHub, Linear, Notion
class ActionButtonGroup extends StatelessWidget {
  final List<ActionButtonItem> items;
  final double spacing;
  final double borderRadius;
  final double buttonHeight;
  final EdgeInsets padding;

  const ActionButtonGroup({
    super.key,
    required this.items,
    this.spacing = 0,
    this.borderRadius = 8,
    this.buttonHeight = 34,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
            : theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(borderRadius + 2),
        border: Border.all(
          color: isDark
              ? theme.colorScheme.outlineVariant
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isFirst = index == 0;
          final isLast = index == items.length - 1;

          return _ActionButton(
            item: item,
            isFirst: isFirst,
            isLast: isLast,
            borderRadius: borderRadius,
            buttonHeight: buttonHeight,
            padding: padding,
          );
        }).toList(),
      ),
    );
  }
}

// ============================================================
// 📌 آیتم دکمه عملیات
// ============================================================

class ActionButtonItem {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isDestructive;
  final double fontSize;
  final double iconSize;

  const ActionButtonItem({
    required this.label,
    required this.icon,
    required this.color,
    this.onPressed,
    this.isLoading = false,
    this.isDestructive = false,
    this.fontSize = 12,
    this.iconSize = 16,
  });
}

// ============================================================
// 📌 دکمه داخلی Action Button
// ============================================================

class _ActionButton extends StatefulWidget {
  final ActionButtonItem item;
  final bool isFirst;
  final bool isLast;
  final double borderRadius;
  final double buttonHeight;
  final EdgeInsets padding;

  const _ActionButton({
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.borderRadius,
    required this.buttonHeight,
    required this.padding,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEnabled = widget.item.onPressed != null && !widget.item.isLoading;

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: Container(
        height: widget.buttonHeight,
        decoration: BoxDecoration(
          border: Border(
            left: (!widget.isFirst)
                ? BorderSide(color: _getBorderColor(theme), width: 0.5)
                : BorderSide.none,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isEnabled ? widget.item.onPressed : null,
            borderRadius: _getBorderRadius(),
            splashColor: widget.item.color.withValues(alpha: 0.15),
            highlightColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: _getBackgroundColor(theme),
                borderRadius: _getBorderRadius(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.item.isLoading)
                    SizedBox(
                      width: widget.item.iconSize,
                      height: widget.item.iconSize,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getIconColor(theme),
                        ),
                      ),
                    )
                  else
                    Icon(
                      widget.item.icon,
                      size: widget.item.iconSize,
                      color: _getIconColor(theme),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    widget.item.label,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: widget.item.fontSize,
                      fontWeight: FontWeight.w600,
                      color: _getTextColor(theme),
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  BorderRadius _getBorderRadius() {
    if (widget.isFirst && widget.isLast) {
      return BorderRadius.circular(widget.borderRadius);
    }
    if (widget.isFirst) {
      return BorderRadius.only(
        topRight: Radius.circular(widget.borderRadius),
        bottomRight: Radius.circular(widget.borderRadius),
      );
    }
    if (widget.isLast) {
      return BorderRadius.only(
        topLeft: Radius.circular(widget.borderRadius),
        bottomLeft: Radius.circular(widget.borderRadius),
      );
    }
    return BorderRadius.zero;
  }

  Color _getBackgroundColor(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    if (!_isHovering) return Colors.transparent;

    if (widget.item.isDestructive) {
      return widget.item.color.withValues(alpha: isDark ? 0.15 : 0.10);
    }

    return widget.item.color.withValues(alpha: isDark ? 0.12 : 0.08);
  }

  Color _getBorderColor(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return isDark
        ? theme.colorScheme.outlineVariant
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.5);
  }

  Color _getIconColor(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    if (!_isHovering) {
      return isDark
          ? theme.colorScheme.onSurfaceVariant
          : theme.colorScheme.onSurfaceVariant;
    }

    if (widget.item.isDestructive) {
      return widget.item.color;
    }

    return widget.item.color;
  }

  Color _getTextColor(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    if (!_isHovering) {
      return isDark
          ? theme.colorScheme.onSurfaceVariant
          : theme.colorScheme.onSurfaceVariant;
    }

    if (widget.item.isDestructive) {
      return widget.item.color;
    }

    return widget.item.color;
  }
}

// ============================================================
// 📌 Extensions برای ساخت راحت‌تر ActionButtonItem
// ============================================================

extension ActionButtonExtensions on BuildContext {
  ActionButtonItem editAction({
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return ActionButtonItem(
      label: 'ویرایش',
      icon: Icons.edit_rounded,
      color: viewColor,
      onPressed: onPressed,
      isLoading: isLoading,
    );
  }

  ActionButtonItem deleteAction({
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return ActionButtonItem(
      label: 'حذف',
      icon: Icons.delete_rounded,
      color: error,
      onPressed: onPressed,
      isLoading: isLoading,
      isDestructive: true,
    );
  }

  ActionButtonItem viewAction({
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return ActionButtonItem(
      label: 'مشاهده',
      icon: Icons.visibility_rounded,
      color: info,
      onPressed: onPressed,
      isLoading: isLoading,
    );
  }

  ActionButtonItem customAction({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    bool isLoading = false,
    bool isDestructive = false,
  }) {
    return ActionButtonItem(
      label: label,
      icon: icon,
      color: color,
      onPressed: onPressed,
      isLoading: isLoading,
      isDestructive: isDestructive,
    );
  }
}
