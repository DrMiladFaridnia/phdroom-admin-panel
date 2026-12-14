// lib/core/widgets/dialog/dialog_components/dialog_loading.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class DialogLoading extends StatelessWidget {
  final String message;
  final bool barrierDismissible;

  const DialogLoading({
    super.key,
    required this.message,
    this.barrierDismissible = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<AppThemeColors>()?.palette ??
        AppColorPalette.defaultPalette;

    return WillPopScope(
      onWillPop: () async => barrierDismissible,
      child: _ResponsiveDialogWrapper(
        maxWidth: 360,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(palette.primary500),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: palette.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveDialogWrapper extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final double? maxHeight;
  final EdgeInsets padding;
  final bool useSafeArea;

  const _ResponsiveDialogWrapper({
    required this.child,
    this.maxWidth = 480,
    this.maxHeight,
    this.padding = const EdgeInsets.all(24),
    this.useSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1200;

    double dialogWidth = maxWidth;
    if (isMobile) {
      dialogWidth = screenSize.width - 32;
    } else if (isTablet) {
      dialogWidth = screenSize.width * 0.55;
      if (dialogWidth > maxWidth) dialogWidth = maxWidth;
    }

    final content = Container(
      width: dialogWidth,
      constraints: BoxConstraints(
        maxHeight: maxHeight ?? (screenSize.height * 0.75),
      ),
      child: child,
    );

    if (useSafeArea) {
      return SafeArea(child: Center(child: content));
    }

    return Center(child: content);
  }
}
