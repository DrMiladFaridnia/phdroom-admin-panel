// فاصلهٔ پایانی اسکرول برای فوتر curved شناور.
// ویوپورت تا کف می‌ماند (حاشیهٔ شفاف فوتر محتوا را نشان می‌دهد)؛
// فقط انتهای اسکرول به‌اندازهٔ inset خالی می‌شود — بدون باند خاکستری.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';

/// اینسِت پایین از MediaQuery (شابلون/شل قبل از اسکرول inject می‌کنند).
double hatefFooterScrollInsetOf(BuildContext context) {
  return MediaQuery.paddingOf(context).bottom;
}

/// فاصلهٔ اسکرول برای فوتر ادمین — حتی اگر شل MediaQuery را نرسانده باشد
/// (Scaffold تو‌در‌تو) حداقل ارتفاع کارت+safe را برمی‌گرداند.
double hatefAdminFooterScrollPad(BuildContext context) {
  final view = MediaQuery.viewPaddingOf(context).bottom;
  final pad = MediaQuery.paddingOf(context).bottom;
  final minClearance = AdminFooterNav.bodyClearance + view + 16;
  if (!_adminFooterRoute(context)) {
    return pad;
  }
  return pad >= minClearance ? pad : minClearance;
}

bool _adminFooterRoute(BuildContext context) {
  if (!appChromeModeOf(context)) return false;
  try {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if ((auth.userType == 'customer')) return false;
    return adminFooterShowsOnPath(GoRouterState.of(context).matchedLocation);
  } on Object {
    return false;
  }
}

/// اسلایور پایانی برای CustomScrollView.
class HatefFooterSliverInset extends StatelessWidget {
  const HatefFooterSliverInset({super.key});

  @override
  Widget build(BuildContext context) {
    final h = hatefFooterScrollInsetOf(context);
    if (h <= 0) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverToBoxAdapter(child: SizedBox(height: h));
  }
}

/// اگر [child] (یا پوسته‌های رایج) اسکرول باشد، فاصلهٔ پایین را داخل
/// همان اسکرول تزریق می‌کند — نه با کوتاه‌کردن ویوپورت.
Widget hatefInjectFooterScrollInset(Widget child, double inset) {
  if (inset <= 0) return child;

  if (child is CustomScrollView) {
    return CustomScrollView(
      key: child.key,
      scrollDirection: child.scrollDirection,
      reverse: child.reverse,
      controller: child.controller,
      primary: child.primary,
      physics: child.physics,
      scrollBehavior: child.scrollBehavior,
      shrinkWrap: child.shrinkWrap,
      center: child.center,
      anchor: child.anchor,
      semanticChildCount: child.semanticChildCount,
      dragStartBehavior: child.dragStartBehavior,
      keyboardDismissBehavior: child.keyboardDismissBehavior,
      restorationId: child.restorationId,
      clipBehavior: child.clipBehavior,
      slivers: [
        ...child.slivers,
        SliverToBoxAdapter(child: SizedBox(height: inset)),
      ],
    );
  }

  if (child is SingleChildScrollView) {
    final EdgeInsets old =
        child.padding?.resolve(TextDirection.rtl) ?? EdgeInsets.zero;
    return SingleChildScrollView(
      key: child.key,
      scrollDirection: child.scrollDirection,
      reverse: child.reverse,
      padding: old.copyWith(bottom: old.bottom + inset),
      primary: child.primary,
      physics: child.physics,
      controller: child.controller,
      dragStartBehavior: child.dragStartBehavior,
      clipBehavior: child.clipBehavior,
      restorationId: child.restorationId,
      keyboardDismissBehavior: child.keyboardDismissBehavior,
      child: child.child,
    );
  }

  if (child is DefaultTextStyle) {
    return DefaultTextStyle(
      key: child.key,
      style: child.style,
      textAlign: child.textAlign,
      softWrap: child.softWrap,
      overflow: child.overflow,
      maxLines: child.maxLines,
      textWidthBasis: child.textWidthBasis,
      textHeightBehavior: child.textHeightBehavior,
      child: hatefInjectFooterScrollInset(child.child, inset),
    );
  }

  if (child is RefreshIndicator) {
    return RefreshIndicator(
      key: child.key,
      onRefresh: child.onRefresh,
      color: child.color,
      backgroundColor: child.backgroundColor,
      displacement: child.displacement,
      strokeWidth: child.strokeWidth,
      edgeOffset: child.edgeOffset,
      child: hatefInjectFooterScrollInset(child.child, inset),
    );
  }

  if (child is Center && child.child != null) {
    return Center(
      key: child.key,
      widthFactor: child.widthFactor,
      heightFactor: child.heightFactor,
      child: hatefInjectFooterScrollInset(child.child!, inset),
    );
  }

  if (child is Padding && child.child != null) {
    return Padding(
      key: child.key,
      padding: child.padding,
      child: hatefInjectFooterScrollInset(child.child!, inset),
    );
  }

  if (child is ColoredBox && child.child != null) {
    return ColoredBox(
      key: child.key,
      color: child.color,
      child: hatefInjectFooterScrollInset(child.child!, inset),
    );
  }

  if (child is SizedBox && child.child != null) {
    return SizedBox(
      key: child.key,
      width: child.width,
      height: child.height,
      child: hatefInjectFooterScrollInset(child.child!, inset),
    );
  }

  if (child is ConstrainedBox && child.child != null) {
    return ConstrainedBox(
      key: child.key,
      constraints: child.constraints,
      child: hatefInjectFooterScrollInset(child.child!, inset),
    );
  }

  // LayoutBuilder (مثل سفارش‌های من) — بدون این، CustomScrollView تو‌در‌تو
  // اینسِت نمی‌گیرد و کارت‌ها زیر فوتر می‌روند.
  if (child is LayoutBuilder) {
    return LayoutBuilder(
      key: child.key,
      builder: (context, constraints) {
        return hatefInjectFooterScrollInset(
          child.builder(context, constraints),
          inset,
        );
      },
    );
  }

  if (child is Column) {
    return Column(
      key: child.key,
      mainAxisAlignment: child.mainAxisAlignment,
      mainAxisSize: child.mainAxisSize,
      crossAxisAlignment: child.crossAxisAlignment,
      textDirection: child.textDirection,
      verticalDirection: child.verticalDirection,
      textBaseline: child.textBaseline,
      children: [
        for (final c in child.children)
          if (c is Expanded)
            Expanded(
              flex: c.flex,
              child: hatefInjectFooterScrollInset(c.child, inset),
            )
          else if (c is Flexible)
            Flexible(
              flex: c.flex,
              fit: c.fit,
              child: hatefInjectFooterScrollInset(c.child, inset),
            )
          else
            c,
      ],
    );
  }

  return child;
}
