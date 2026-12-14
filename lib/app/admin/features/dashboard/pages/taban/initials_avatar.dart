import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    this.initials = '',
    this.name = '',
    this.color,
    this.size = 36,
  });

  final String initials;
  final String name;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? TabanTheme.primary;
    final trimmed = name.trim();
    final fallback = trimmed.isEmpty
        ? '؟'
        : String.fromCharCode(trimmed.runes.first);
    final text = initials.trim().isNotEmpty ? initials.trim() : fallback;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Text(
        text,
        style: TabanTheme.ts(size * 0.32, FontWeight.w800, tone),
      ),
    );
  }
}
