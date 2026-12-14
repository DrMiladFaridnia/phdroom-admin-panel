import 'package:flutter/widgets.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

T responsiveValue<T>(
  BuildContext context, {
  T? xs,
  T? sm,
  T? md,
  T? lg,
  T? xl,
}) {
  final breakpointData = rf.ResponsiveBreakpoints.of(context);

  if (xl != null && breakpointData.largerThan('lg')) return xl;
  if (lg != null && breakpointData.largerThan('md')) return lg;
  if (md != null && breakpointData.largerThan('sm')) return md;
  if (sm != null && breakpointData.largerThan('xs')) return sm;

  return (xs ?? sm ?? md ?? lg ?? xl) as T;
}
