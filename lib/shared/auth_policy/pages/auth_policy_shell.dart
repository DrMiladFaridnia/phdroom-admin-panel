import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/auth_policy/pages/taban_auth_style.dart';

/// شل لاگین MFA تابان — فایل/استایل جدا از `LoginPageShell` جانا.
class AuthPolicyShell extends StatelessWidget {
  const AuthPolicyShell({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= TabanAuthStyle.desktopBreakpoint;
    final maxW = isDesktop
        ? TabanAuthStyle.maxFormWidthDesktop
        : TabanAuthStyle.maxFormWidthMobile;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: TabanAuthStyle.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 20,
                vertical: isDesktop ? 48 : 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: TabanAuthStyle.surface,
                    borderRadius:
                        BorderRadius.circular(TabanAuthStyle.cardRadius),
                    border: Border.all(color: TabanAuthStyle.border),
                    boxShadow: [
                      BoxShadow(
                        color: TabanAuthStyle.primary.withValues(alpha: 0.06),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 28 : 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'تابان',
                          textAlign: TextAlign.center,
                          style: TabanAuthStyle.brandMark(context),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 72),
                          decoration: BoxDecoration(
                            color: TabanAuthStyle.accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TabanAuthStyle.title(context),
                        ),
                        const SizedBox(height: 20),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
