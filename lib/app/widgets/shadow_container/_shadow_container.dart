// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

class ShadowContainer extends StatelessWidget {
  const ShadowContainer({
    super.key,
    this.headerText,
    this.richHeaderText,
    this.showHeader = true,
    this.customHeader,
    this.decoration,
    this.headerDecoration,
    this.headerBackgroundColor,
    this.child,
    this.leading,
    this.trailing,
    this.clipBehavior,
    this.contentPadding = const EdgeInsetsDirectional.all(16),
    this.margin,
    this.trailingConstraints,
  });

  final String? headerText;
  final TextSpan? richHeaderText;

  final bool showHeader;
  final Widget? customHeader;
  final BoxDecoration? decoration;
  final BoxDecoration? headerDecoration;
  final Color? headerBackgroundColor;
  final Widget? child;
  final Widget? leading;
  final Widget? trailing;
  final Clip? clipBehavior;
  final EdgeInsetsGeometry contentPadding;
  final EdgeInsetsGeometry? margin;

  /// سقف عرض سرِ کارت. بدون آن، trailing در Row هدر عرض بی‌نهایت می‌گیرد و
  /// سرریز افقی می‌سازد.
  final BoxConstraints? trailingConstraints;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    return Container(
      clipBehavior: clipBehavior ?? Clip.antiAlias,
      margin: margin,
      decoration: decoration ??
          BoxDecoration(
            color: _theme.colorScheme.primaryContainer,
            borderRadius: BorderRadiusDirectional.circular(12),
          ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader)
            customHeader ??
                DialogHeader(
                  headerTitle: headerText,
                  richHeaderText: richHeaderText,
                  showCloseButton: false,
                  leading: leading,
                  trailing: trailing,
                  trailingConstraints: trailingConstraints,
                  decoration: (headerDecoration ?? BoxDecoration()).copyWith(
                    color: headerBackgroundColor ??
                        _theme.colorScheme.primaryContainer,
                  ),
                ),
          if (child != null)
            Flexible(
              child: Padding(
                padding: contentPadding,
                child: child!,
              ),
            )
        ],
      ),
    );
  }
}
