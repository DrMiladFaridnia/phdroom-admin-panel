// lib/app/pages/authentication/widgets/login_mode_tabs.dart
//
// نوار دوگانهٔ «ورود / ثبت‌نام». حالت پیش‌فرض (embedded) داخل کارت سفید
// فرم است؛ حالت onImage برای قرارگیری روی تصویر پس‌زمینه (شیشه‌ای) مانده.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

/// حالت جریان صفحهٔ احراز هویت
enum AuthFlow { login, signup }

class LoginModeTabs extends StatelessWidget {
  const LoginModeTabs({
    super.key,
    required this.selected,
    required this.onSelected,
    this.embedded = true,
  });

  final AuthFlow selected;
  final ValueChanged<AuthFlow> onSelected;

  /// true = داخل کارت سفید | false = روی تصویر (شیشه‌ای)
  final bool embedded;

  static const _labels = {
    AuthFlow.login: ('ورود', Icons.login_rounded),
    AuthFlow.signup: ('ثبت‌نام', Icons.person_add_alt_1_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        key: const Key('authModeTabs'),
        constraints: const BoxConstraints(maxWidth: LoginSizes.cardWidth),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: embedded
              ? theme.fieldFill
              : theme.onPrimary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(LoginSizes.boxRadius + 6),
          border: Border.all(
            color: embedded
                ? theme.fieldBorder
                : theme.onPrimary.withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          children: [
            for (final flow in AuthFlow.values)
              Expanded(child: _tab(context, flow)),
          ],
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, AuthFlow flow) {
    final theme = LoginTheme.of(context);
    final active = flow == selected;
    final (label, icon) = _labels[flow]!;
    final idleColor = embedded ? theme.muted : theme.onPrimary;
    final activeFg = embedded ? theme.onPrimary : theme.primary;
    final activeBg = embedded ? theme.primary : theme.card;

    return Material(
      key: Key('authTab_${flow.name}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onSelected(flow),
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius + 2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 44,
          decoration: BoxDecoration(
            color: active ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(LoginSizes.boxRadius + 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: active ? activeFg : idleColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? activeFg : idleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
