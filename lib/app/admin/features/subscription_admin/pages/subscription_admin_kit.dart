// lib/app/pages/customer/subscription_admin/subscription_admin_kit.dart
//
// 🧰 کیت مشترک Design System برای دو صفحه:
//   • «قابلیت‌های اشتراک» (SubscriptionFeaturesView)
//   • «اشتراک‌ها» (SubscriptionsAdminView)
//
// همهٔ اجزا از توکن‌های تم پروژه (AppThemeColors extension) تغذیه می‌شوند
// تا با هدر/سایدبار شل اصلی و دارک‌مود سازگار باشند.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// 🃏 کارت سفید استاندارد
// ============================================================

class SaCard extends StatelessWidget {
  const SaCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 11,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: context.outlineVariant),
        boxShadow: context.lightShadow,
      ),
      child: child,
    );
  }
}

// ============================================================
// 🏷 بج رنگی (نوع قابلیت / وضعیت)
// ============================================================

class SaBadge extends StatelessWidget {
  const SaBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bg,
  });

  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
        ),
      ),
    );
  }
}

// ============================================================
// ✅/❌ دایره Check و X
// ============================================================

class SaTrueFalseDot extends StatelessWidget {
  const SaTrueFalseDot({super.key, required this.ok});

  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ok ? context.success : context.errorContainer,
      ),
      child: Icon(
        ok ? Icons.check_rounded : Icons.close_rounded,
        size: 14,
        color: ok ? Colors.white : context.error,
      ),
    );
  }
}

// ============================================================
// 🔤 لیبل کوچک بالای فیلدهای فیلتر
// ============================================================

class SaFieldLabel extends StatelessWidget {
  const SaFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5, right: 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.onSurfaceVariant,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================
// 🔽 دراپ‌داون فیلتر (با لیبل)
// ============================================================

class SaFilterDropdown extends StatefulWidget {
  const SaFilterDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.width,
    this.height = 48,
    this.initialValue,
    this.value,
    this.leadingIcon,
    this.onChanged,
  });

  final String label;
  final List<String> items;
  final double width;
  final double height;
  final String? initialValue;

  /// حالت کنترل‌شونده؛ اگر null باشد کامپوننت داخلی مقدار را نگه می‌دارد.
  final String? value;
  final IconData? leadingIcon;
  final ValueChanged<String>? onChanged;

  @override
  State<SaFilterDropdown> createState() => _SaFilterDropdownState();
}

class _SaFilterDropdownState extends State<SaFilterDropdown> {
  late String _value =
      widget.value ?? widget.initialValue ?? widget.items.first;

  String get _current => widget.value ?? _value;

  @override
  void didUpdateWidget(covariant SaFilterDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != null && widget.value != _value) {
      _value = widget.value!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaFieldLabel(widget.label),
          Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: context.outlineVariant),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _current,
                isExpanded: true,
                isDense: true,
                borderRadius: BorderRadius.circular(12),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: context.onSurfaceVariant,
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.onSurface,
                ),
                dropdownColor: context.cardBackground,
                selectedItemBuilder: (context) => widget.items
                    .map(
                      (e) => Row(
                        children: [
                          if (widget.leadingIcon != null) ...[
                            Icon(
                              widget.leadingIcon,
                              size: 15,
                              color: context.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(e, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    )
                    .toList(),
                items: widget.items
                    .map(
                      (e) => DropdownMenuItem<String>(
                        value: e,
                        child: Text(e, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _value = v);
                  widget.onChanged?.call(v);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🔎 اینپوت جستجو (با لیبل و آیکون)
// ============================================================

class SaSearchField extends StatelessWidget {
  const SaSearchField({
    super.key,
    required this.label,
    required this.hint,
    this.width,
    this.height = 48,
    this.controller,
    this.onChanged,
    this.suffixIcon,
  });

  final String label;
  final String hint;
  final double? width;
  final double height;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaFieldLabel(label),
          SizedBox(
            height: height,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: context.onSurface,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: context.onSurfaceVariant.withValues(alpha: 0.85),
                ),
                prefixIcon: suffixIcon == null
                    ? Icon(
                        Icons.search_rounded,
                        size: 19,
                        color: context.onSurfaceVariant,
                      )
                    : null,
                suffixIcon: suffixIcon,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                filled: true,
                fillColor: context.cardBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: BorderSide(color: context.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: BorderSide(color: context.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: BorderSide(color: context.primary500, width: 1.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🔘 دکمه اصلی آبی
// ============================================================

class SaPrimaryButton extends StatelessWidget {
  const SaPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    this.width,
    this.height = 50,
    this.fontSize = 15,
    this.onPressed,
  });

  final String label;
  final IconData icon;
  final double? width;
  final double height;
  final double fontSize;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final button = ElevatedButton.icon(
      onPressed: onPressed ?? () {},
      icon: Icon(icon, size: 20, color: context.onPrimary),
      label: Text(
        label,
        style: TextStyle(
          color: context.onPrimary,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      iconAlignment: IconAlignment.start,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.primary500,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
    );
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        borderRadius: BorderRadius.circular(8),
        elevation: 5,
        color: Colors.transparent,
        shadowColor: context.primary500.withValues(alpha: 0.15),
        child: button,
      ),
    );
  }
}

// ============================================================
// 🔘 دکمه دوم (سفید/خاکستری)
// ============================================================

class SaSecondaryButton extends StatelessWidget {
  const SaSecondaryButton({
    super.key,
    required this.label,
    required this.icon,
    this.width,
    this.height = 43,
    this.fontSize = 12.5,
    this.onPressed,
  });

  final String label;
  final IconData icon;
  final double? width;
  final double height;
  final double fontSize;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed ?? () {},
      icon: Icon(icon, size: 17, color: context.onSurfaceVariant),
      label: Text(
        label,
        style: TextStyle(
          color: context.onSurface,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      iconAlignment: IconAlignment.start,
      style: OutlinedButton.styleFrom(
        backgroundColor: context.cardBackground,
        side: BorderSide(color: context.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      // ارتفاع ثابت
    ).letHeight(height, width);
  }
}

extension _HeightFix on Widget {
  Widget letHeight(double height, double? width) =>
      SizedBox(height: height, width: width, child: this);
}

// ============================================================
// 📄 صفحه‌بندی (چیب‌های عددی)
// ============================================================

class SaPagination extends StatelessWidget {
  const SaPagination({
    super.key,
    required this.page,
    required this.pages,
    required this.onChange,
  });

  final int page;
  final int pages;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final tokens = <Object>[];
    if (pages <= 5) {
      tokens.addAll(List.generate(pages, (i) => i + 1));
    } else {
      tokens.addAll([1, 2, 3, 4, 5, '…', pages]);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PageChip(
          icon: Icons.chevron_right_rounded,
          onTap: page > 1 ? () => onChange(page - 1) : null,
        ),
        const SizedBox(width: 6),
        for (final t in tokens) ...[
          if (t is int)
            _PageChip(
              label: _fa(t),
              active: t == page,
              onTap: t != page ? () => onChange(t) : null,
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '…',
                style: TextStyle(color: context.onSurfaceVariant),
              ),
            ),
          const SizedBox(width: 6),
        ],
        _PageChip(
          icon: Icons.chevron_left_rounded,
          onTap: page < pages ? () => onChange(page + 1) : null,
        ),
      ],
    );
  }

  static String _fa(int n) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }
}

class _PageChip extends StatelessWidget {
  const _PageChip({this.label, this.icon, this.active = false, this.onTap});

  final String? label;
  final IconData? icon;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? context.primary500 : context.cardBackground,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? context.primary500 : context.outlineVariant,
          ),
        ),
        child: icon != null
            ? Icon(
                icon,
                size: 19,
                color: onTap == null
                    ? context.onSurfaceVariant.withValues(alpha: 0.4)
                    : context.onSurfaceVariant,
              )
            : Text(
                label ?? '',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : context.onSurface,
                ),
              ),
      ),
    );
  }
}

// ============================================================
// 🎨 رنگ نیم‌ستونه
// ============================================================

/// رنگ «ماژول» ردیف جدول قابلیت‌ها
({Color color, Color bg}) moduleTint(BuildContext context, String tone) {
  switch (tone) {
    case 'pink':
      return (color: context.pink, bg: context.pinkContainer);
    case 'green':
      return (color: context.success, bg: context.successContainer);
    case 'orange':
      return (color: context.orangeColor, bg: context.orangeContainer);
    case 'purple':
      return (color: context.purpleColor, bg: context.purpleContainer);
    case 'red':
      return (color: context.error, bg: context.errorContainer);
    case 'gray':
      return (color: context.silver, bg: context.surfaceContainerHigh);
    default:
      return (color: context.primary500, bg: context.primary50);
  }
}

/// آیکون مربعی کوچک ماژول
class SaModuleIcon extends StatelessWidget {
  const SaModuleIcon({super.key, required this.icon, required this.tone});

  final IconData icon;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final t = moduleTint(context, tone);
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: t.bg.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon, size: 15, color: t.color),
    );
  }
}
