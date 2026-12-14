import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

enum TabanSectionTone { live, clinical, finance }

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.tone,
  });

  final String index;
  final String title;
  final String subtitle;
  final TabanSectionTone tone;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (tone) {
      TabanSectionTone.live => ('زنده', TabanTheme.primary),
      TabanSectionTone.clinical => ('بالینی', TabanTheme.purple),
      TabanSectionTone.finance => ('مالی', TabanTheme.blue),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              faDigits(index),
              style: TextStyle(
                fontFamily: TabanTheme.font,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                height: 1,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.2
                  ..color = TabanTheme.mint.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TabanTheme.ts(
                      20,
                      FontWeight.w800,
                      TabanTheme.text,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TabanTheme.ts(12, FontWeight.w500, TabanTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(label, style: TabanTheme.ts(12, FontWeight.w700, color)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, thickness: 1, color: TabanTheme.border),
      ],
    );
  }
}
