import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/care_plans/pages/my_homework_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/my_homework_view.dart';

class MyHomeworkResponsiveView extends StatelessWidget {
  const MyHomeworkResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return const MyHomeworkMobileView();
        }
        return const MyHomeworkView();
      },
    );
  }
}
