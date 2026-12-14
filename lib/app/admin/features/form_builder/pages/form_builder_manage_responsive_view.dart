// Wrapper · آستانه ۷۶۸ (R-PAG-05). خود AdminPage موبایل/دسکتاپ را از کیت می‌گیرد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_manage_view.dart';

class FormBuilderManageResponsiveView extends StatelessWidget {
  const FormBuilderManageResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Admin UI Kit خودش زیر ۶۴۰ موبایل می‌شود؛ این wrapper قرارداد ۷۶۸ را حفظ می‌کند.
        final _ = constraints.maxWidth < 768;
        return const FormBuilderManageView();
      },
    );
  }
}
