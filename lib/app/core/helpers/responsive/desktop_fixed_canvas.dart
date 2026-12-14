// lib/app/core/helpers/responsive/desktop_fixed_canvas.dart

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart' show kDashboardMinWidth;

/// ============================================================
/// 🖥 بوم ثابتِ دسکتاپ
/// ============================================================

/// عرض مرجعِ چیدمان دسکتاپ (پیکسل منطقی).
const double kDesktopCanvasWidth = 1920;

/// زیر این عرضِ واقعی، بوم ثابت تحمیل نمی‌شود.
const double kDesktopCanvasMinRealWidth = kDashboardMinWidth;

/// صفحه‌های دسکتاپ را روی یک عرضِ ثابت قفل می‌کند.
///
/// روی **وب** Transform.scale عمداً خاموش است: مقیاس کل درخت روی CanvasKit
/// اسکرول/هاور را قفل می‌کند و حس «مرورگر باید بسته شود» می‌دهد.
/// روی دسکتاپ بومی، مقیاس فقط وقتی از ۱۹۲۰ فاصله دارد اعمال می‌شود.
class DesktopFixedCanvas extends StatelessWidget {
  const DesktopFixedCanvas({
    super.key,
    required this.child,
    this.designWidth = kDesktopCanvasWidth,
    this.minRealWidth = kDesktopCanvasMinRealWidth,
  });

  final Widget child;
  final double designWidth;
  final double minRealWidth;

  static const double _kIdentityEpsilon = 0.012;

  @override
  Widget build(BuildContext context) {
    // وب: بدون Transform — فقط فرزند. چیدمان ریسپانسیو/شل کافی است.
    if (kIsWeb) {
      return child;
    }

    return SizedBox.expand(
      child: LayoutBuilder(
        builder: (context, box) {
          double realWidth = box.maxWidth;
          double realHeight = box.maxHeight;
          if (!realWidth.isFinite || !realHeight.isFinite || realHeight <= 0) {
            final Size view = MediaQuery.sizeOf(context);
            if (!realWidth.isFinite) realWidth = view.width;
            if (!realHeight.isFinite || realHeight <= 0) {
              realHeight = view.height;
            }
          }

          final bool locked =
              realWidth.isFinite &&
              realHeight.isFinite &&
              realHeight > 0 &&
              realWidth >= minRealWidth;
          if (!locked) {
            return child;
          }

          final double ratio = realWidth / designWidth;
          final double logicalHeight = math.max(realHeight / ratio, 1.0);
          final Size canvasSize = Size(designWidth, logicalHeight);

          if ((ratio - 1.0).abs() < _kIdentityEpsilon) {
            return SizedBox(
              width: designWidth,
              height: realHeight,
              child: _CanvasMediaQuery(
                canvasSize: Size(designWidth, realHeight),
                child: child,
              ),
            );
          }

          return OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: canvasSize.width,
            maxWidth: canvasSize.width,
            minHeight: canvasSize.height,
            maxHeight: canvasSize.height,
            child: Transform.scale(
              scale: ratio,
              alignment: Alignment.topLeft,
              transformHitTests: true,
              filterQuality: FilterQuality.low,
              child: RepaintBoundary(
                child: SizedBox(
                  width: canvasSize.width,
                  height: canvasSize.height,
                  child: _CanvasMediaQuery(
                    canvasSize: canvasSize,
                    child: child,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CanvasMediaQuery extends StatelessWidget {
  const _CanvasMediaQuery({
    required this.canvasSize,
    required this.child,
  });

  final Size canvasSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(
        size: canvasSize,
        textScaler: TextScaler.noScaling,
      ),
      child: child,
    );
  }
}
