import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// Formats «منابع: گروه X ×۱» (and multi-group joins).
String formatResourceRequirementsBadge({
  required List<({int groupId, int quantity})> requirements,
  required Map<int, String> poolNames,
}) {
  if (requirements.isEmpty) return '';
  final parts = <String>[];
  for (final r in requirements) {
    if (r.groupId <= 0) continue;
    final name = poolNames[r.groupId]?.trim();
    final label = (name == null || name.isEmpty) ? 'گروه #${r.groupId}' : name;
    final qty = r.quantity < 1 ? 1 : r.quantity;
    parts.add('$label ×$qty');
  }
  if (parts.isEmpty) return '';
  return '${ResourcesStrings.resourcesBadgePrefix} ${parts.join('، ')}';
}

Widget resourceRequirementChip({
  required String label,
  bool warning = false,
}) {
  final text = label.trim().isNotEmpty
      ? label.trim()
      : (warning ? ResourcesStrings.needsResourceCompletion : '');
  if (text.isEmpty) return const SizedBox.shrink();
  final color = warning ? AdminTokens.orange : AdminTokens.blue;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Text(
      text,
      style: AdminText.ts(
        AdminText.caption,
        FontWeight.w700,
        color,
      ),
    ),
  );
}
