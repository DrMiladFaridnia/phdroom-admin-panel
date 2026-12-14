// lib/app/pages/auth/fallback_login_view.dart
//
// مسیر عمیق /fallback-login — همان شل + کارت فرم جایگزین.
// از صفحهٔ ورود اصلی ترجیحاً بدون روت، فقط محتوای باکس عوض می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/authentication/pages/fallback_login_form_card.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';

class FallbackLoginView extends StatelessWidget {
  final String initialPhone;
  const FallbackLoginView({super.key, this.initialPhone = ''});

  @override
  Widget build(BuildContext context) {
    return LoginPageShell(
      card: FallbackLoginFormCard(initialPhone: initialPhone),
    );
  }
}
