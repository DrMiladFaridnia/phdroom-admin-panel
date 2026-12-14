// lib/app/pages/course/course_management_responsive_view.dart
//
// Wrapper برای «مدیریت دوره‌ها»:
// ساختار جدول/فیلتر/KPI/پیجینیشن و حالت موبایل (کارت) همگی از
// Admin UI Kit می‌آیند — AdminTableBox خودش در عرض <۶۴۰px کارت
// موبایل می‌سازد، بنابراین دیگر نسخهٔ مجزایی وجود ندارد.
//
// initialDialog: وقتی از منوی «دسته‌بندی دوره‌ها» (/course/categories)
// باز می‌شود، دیالوگ دسته‌بندی خودکار opened می‌شود.
// انواع دوره استاتیک‌اند و دیگر دیالوگ مدیریت نوع ندارند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_management_desktop_view.dart';

enum CourseManagementDialog { categories }

class CourseManagementResponsiveView extends StatelessWidget {
  const CourseManagementResponsiveView({super.key, this.initialDialog});

  final CourseManagementDialog? initialDialog;

  @override
  Widget build(BuildContext context) {
    return CourseManagementDesktopView(initialDialog: initialDialog);
  }
}
