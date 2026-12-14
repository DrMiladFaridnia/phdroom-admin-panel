import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/shimer_placeholder/_shimmer_placeholder.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 220.0;
        return ShimmerPlaceholder(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: const Color(0xFFE4EEEA),
            borderRadius: BorderRadius.circular(TabanTheme.radius),
            border: Border.all(color: TabanTheme.border),
          ),
          colors: const [
            Color(0xFFE4EEEA),
            Color(0xFFF6FBFA),
            Color(0xFFE4EEEA),
          ],
        );
      },
    );
  }
}
