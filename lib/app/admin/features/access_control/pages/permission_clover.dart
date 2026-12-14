// دکمه‌های دسترسی با برچسب واضح (مشاهده / افزودن / ویرایش / حذف)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

enum PermKey { view, add, edit, delete }

extension PermKeyX on PermKey {
  String get code => switch (this) {
        PermKey.view => 'view',
        PermKey.add => 'add',
        PermKey.edit => 'edit',
        PermKey.delete => 'delete',
      };

  String get label => switch (this) {
        PermKey.view => 'مشاهده',
        PermKey.add => 'افزودن',
        PermKey.edit => 'ویرایش',
        PermKey.delete => 'حذف',
      };

  IconData get icon => switch (this) {
        PermKey.view => Icons.visibility_rounded,
        PermKey.add => Icons.add_rounded,
        PermKey.edit => Icons.edit_rounded,
        PermKey.delete => Icons.delete_outline_rounded,
      };

  Color colorOf(BuildContext context) => switch (this) {
        PermKey.view => const Color(0xFF0D9488),
        PermKey.add => const Color(0xFF2563EB),
        PermKey.edit => const Color(0xFFD97706),
        PermKey.delete => const Color(0xFFE11D48),
      };
}

class PermissionFlags {
  const PermissionFlags({
    required this.view,
    required this.add,
    required this.edit,
    required this.delete,
  });

  final bool view;
  final bool add;
  final bool edit;
  final bool delete;

  bool operator [](PermKey k) => switch (k) {
        PermKey.view => view,
        PermKey.add => add,
        PermKey.edit => edit,
        PermKey.delete => delete,
      };

  int get granted {
    var n = 0;
    if (view) n++;
    if (add) n++;
    if (edit) n++;
    if (delete) n++;
    return n;
  }

  @override
  bool operator ==(Object other) =>
      other is PermissionFlags &&
      other.view == view &&
      other.add == add &&
      other.edit == edit &&
      other.delete == delete;

  @override
  int get hashCode => Object.hash(view, add, edit, delete);
}

/// شبکه ۲×۲ دکمه‌های برچسب‌دار — واضح برای کاربر تازه‌کار
class PermissionClover extends StatelessWidget {
  const PermissionClover({
    super.key,
    required this.flags,
    required this.onChanged,
    this.size = 148,
    this.readOnly = false,
    this.showLabels = true,
    this.large = false,
  });

  final PermissionFlags flags;
  final void Function(PermKey key, bool next) onChanged;
  final double size;
  final bool readOnly;
  final bool showLabels;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final keys = PermKey.values;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: _btn(context, keys[0])),
            const SizedBox(width: 8),
            Expanded(child: _btn(context, keys[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _btn(context, keys[2])),
            const SizedBox(width: 8),
            Expanded(child: _btn(context, keys[3])),
          ],
        ),
      ],
    );
  }

  Widget _btn(BuildContext context, PermKey key) {
    final active = flags[key];
    final color = key.colorOf(context);
    final h = large ? 52.0 : 44.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: readOnly
            ? null
            : () {
                HapticFeedback.selectionClick();
                onChanged(key, !active);
              },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: h,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: active
                ? color.withValues(alpha: 0.14)
                : context.scaffoldBackground.withValues(alpha: 0.85),
            border: Border.all(
              color: active ? color : context.outlineVariant,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                active ? Icons.check_circle_rounded : key.icon,
                size: large ? 18 : 16,
                color: active ? color : context.onSurfaceVariant,
              ),
              if (showLabels) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    key.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: large ? 13.5 : 12.5,
                      fontWeight: FontWeight.w800,
                      color: active ? color : context.onSurface,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
