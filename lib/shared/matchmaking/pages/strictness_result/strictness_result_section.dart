// lib/app/pages/customer/strictness_result/strictness_result_section.dart
//
// 📌 صفحه / بخش «میزان سخت‌گیری» — روتر موبایل/دسکتاپ + آرگومان‌ها

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_mobile_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_view.dart';

class StrictnessResultArgs {
  final int customerId;
  final String customerName;

  const StrictnessResultArgs({
    required this.customerId,
    this.customerName = '',
  });
}

class StrictnessResultPage extends StatelessWidget {
  const StrictnessResultPage({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  final int customerId;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 768) {
            final footerPad = hatefAdminFooterScrollPad(context);
            return Scaffold(
              backgroundColor: context.palette.scaffoldBackground,
              body: SafeArea(
                top: false,
                bottom: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    constraints.maxWidth >= 576 ? 0 : 14,
                    14,
                    20 + footerPad,
                  ),
                  child: StrictnessResultMobileView(
                    embeddedCustomerId: customerId,
                    embeddedCustomerName: customerName,
                    onClose: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/customer-dashboard');
                      }
                    },
                  ),
                ),
              ),
            );
          }
          return StrictnessResultView(
            customerId: customerId,
            customerName: customerName,
          );
        },
      ),
    );
  }
}

/// نسخهٔ embeddable — همان UI مدرن دسکتاپ/موبایل
class StrictnessResultSection extends StatelessWidget {
  const StrictnessResultSection({
    super.key,
    required this.customerId,
    required this.customerName,
    required this.onClose,
  });

  final int customerId;
  final String customerName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 768) {
            return StrictnessResultMobileView(
              embeddedCustomerId: customerId,
              embeddedCustomerName: customerName,
              onClose: onClose,
            );
          }
          return StrictnessResultView(
            customerId: customerId,
            customerName: customerName,
          );
        },
      ),
    );
  }
}
