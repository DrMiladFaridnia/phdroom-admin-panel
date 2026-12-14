// lib/app/pages/customer/my_wallet_responsive_view.dart
//
// ویو wrapper صفحه «کیف پول من» — یک لینک مشترک برای هر دو پلتفرم:
// عرض >= ۱۱۰ → MyWalletDesktopView (طرح دسکتاپ تصویر مرجع)
// زیر آن    → MyWalletView (طرح موبایل/اندروید)
// الگو: intro_options_report_responsive_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/my_wallet_desktop_view/pages/my_wallet_desktop_view.dart';
import 'package:smart_admin_app/shared/my_wallet_view/pages/my_wallet_view.dart';

class MyWalletResponsiveView extends StatelessWidget {
  const MyWalletResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1100;
        if (isDesktop) {
          return const MyWalletDesktopView();
        }
        return const MyWalletView();
      },
    );
  }
}
