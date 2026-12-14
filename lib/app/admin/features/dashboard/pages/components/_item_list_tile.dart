// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/helpers/helpers.dart';

class ItemListTile extends StatelessWidget {
  const ItemListTile({
    super.key,
    this.imagePath,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.trailingColor,
    this.onTap,
  });
  final String? imagePath;
  final String title;
  final String subtitle;
  final String trailing;
  final Color? trailingColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    // Material شفاف: بیرون این ویجت پس‌زمینهٔ رنگی هست و جوهرِ کلیک وگرنه پنهان می‌ماند.
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          constraints: BoxConstraints.tight(const Size.square(40)),
          child: AnimageWidget(
            imagePath: imagePath,
            fit: BoxFit.cover,
            height: double.maxFinite,
            width: double.maxFinite,
          ),
        ),
        title: Text(
          title,
          style: _theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        // فیلد اختیاریِ خالی نمایش داده نمی‌شود (قاعدهٔ null داشبورد).
        subtitle: subtitle.isEmpty
            ? null
            : Text(
                subtitle,
                style: _theme.textTheme.bodySmall?.copyWith(
                  color: _theme.checkboxTheme.side?.color,
                  fontWeight: FontWeight.w500,
                ),
              ),
        trailing: trailing.isEmpty
            ? null
            : Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 6,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadiusDirectional.circular(4),
                  color: trailingColor?.withValues(alpha: 0.1),
                ),
                child: Text(
                  trailing,
                  style: _theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: trailingColor,
                  ),
                ),
              ),
      ),
    );
  }
}
