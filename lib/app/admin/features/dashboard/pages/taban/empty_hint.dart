import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    this.text = 'داده‌ای ثبت نشده',
    this.padding = const EdgeInsets.symmetric(vertical: 22),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, color: TabanTheme.muted, size: 22),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.muted),
          ),
        ],
      ),
    );
  }
}
