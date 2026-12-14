import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/accounting/pages/invoices_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/invoices_view.dart';

class InvoicesResponsiveView extends StatelessWidget {
  const InvoicesResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const InvoicesMobileView();
        }
        return const InvoicesView();
      },
    );
  }
}
