// lib/app/widgets/curved_footer_nav/curved_footer_host.dart
//
// هاست مشترک فوترهای curved شناور (ادمین / مشتری / مالی / آزمون / دوره).
// فوتر را روی بدنه با Stack می‌نشانیم — نه در `bottomNavigationBar` —
// تا Scaffold یک باند مستطیلی توپُر پشت کارت نکشد.

import 'package:flutter/material.dart';

/// اینسِت کیبورد، قبل از اینکه شل `viewInsets` را از درخت صفحه حذف کند.
/// فوتر با همین مقدار می‌فهمد کیبورد باز است و بالای آن نپرد.
class KeyboardOcclusion extends InheritedWidget {
  const KeyboardOcclusion({super.key, required this.inset, required super.child});

  final double inset;

  static double of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<KeyboardOcclusion>();
    if (scope != null) return scope.inset;
    return MediaQuery.viewInsetsOf(context).bottom;
  }

  @override
  bool updateShouldNotify(KeyboardOcclusion oldWidget) =>
      oldWidget.inset != inset;
}

/// Theme شفاف دور فوتر (canvas هم شفاف تا Material زیرین رنگ نزند).
Widget curvedFooterHost(BuildContext context, Widget footer) {
  final theme = Theme.of(context);
  return Theme(
    data: theme.copyWith(
      canvasColor: Colors.transparent,
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    ),
    child: footer,
  );
}

/// فوتر curved را کفِ صفحه روی [body] می‌چسباند (بدون slot اسکفولد).
Widget curvedFooterOverlay({
  required BuildContext context,
  required Widget body,
  required Widget footer,
}) {
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(child: body),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: curvedFooterHost(context, footer),
      ),
    ],
  );
}

/// اسکلت مشترک فوتر شناور (همهٔ فوترهای curved از اینجا می‌آیند):
/// - کارت با [gap]≈۰ درست بالای باند سیستم می‌نشیند — نه وسط دیوار سفید
/// - فقط باند کف ([gap]+safe) ماتِ تمام‌عرض است تا زیر لبهٔ کارت
///   محتوا پیدا نباشد؛ ارتفاع کارت را سفید نکن (فوتر را بالا می‌برد)
/// - lift بالای کارت شفاف می‌ماند برای منحنی حباب
class CurvedFooterShell extends StatelessWidget {
  const CurvedFooterShell({
    super.key,
    required this.lift,
    required this.cardHeight,
    required this.gap,
    required this.margin,
    required this.bottomSafe,
    required this.bottomFill,
    required this.child,
  });

  final double lift;
  final double cardHeight;
  final double gap;
  final double margin;
  final double bottomSafe;
  final Color bottomFill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double bottomBand = gap + bottomSafe;
    return SizedBox(
      height: lift + cardHeight + bottomBand,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            if (bottomBand > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: bottomBand,
                child: ColoredBox(color: bottomFill),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(margin, 0, margin, bottomBand),
              child: SizedBox(
                height: lift + cardHeight,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// آیکن فوتر: روی نوار [idleColor]؛ داخل حباب آبی [bubbleColor].
class HatefFooterBubbleIcon extends StatelessWidget {
  const HatefFooterBubbleIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.size,
    required this.idleColor,
    required this.bubbleColor,
  });

  final IconData icon;
  final String label;
  final double size;
  final Color idleColor;
  final Color bubbleColor;

  @override
  Widget build(BuildContext context) {
    final material = context.findAncestorWidgetOfExactType<Material>();
    final onBubble = material?.type == MaterialType.circle;
    final color = onBubble ? bubbleColor : idleColor;
    return IconTheme(
      data: IconThemeData(color: color, size: size, opacity: 1),
      child: Icon(icon, size: size, semanticLabel: label, color: color),
    );
  }
}
