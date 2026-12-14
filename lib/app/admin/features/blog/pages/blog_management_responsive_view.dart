// lib/app/pages/blog/blog_management_responsive_view.dart
//
// Wrapper برای «مدیریت اخبار»:
// ساختار جدول/فیلتر/KPI/پیجینیشن و حالت موبایل (کارت) همگی از
// Admin UI Kit می‌آیند — AdminTableBox خودش در عرض <۶۴۰px کارت
// موبایل می‌سازد، بنابراین دیگر نسخهٔ مجزایی وجود ندارد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/blog/pages/blog_management_desktop_view.dart';

class BlogManagementResponsiveView extends StatelessWidget {
  const BlogManagementResponsiveView({super.key});

  @override
  Widget build(BuildContext context) {
    return const BlogManagementDesktopView();
  }
}
