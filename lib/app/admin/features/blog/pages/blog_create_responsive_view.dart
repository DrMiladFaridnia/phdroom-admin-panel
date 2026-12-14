// lib/app/pages/blog/blog_create_responsive_view.dart
//
// Wrapper برای «ایجاد/ویرایش خبر»:
//   - عرض ≥ 1100px (دسکتاپ) → BlogCreateDesktopView
//   - عرض کمتر (موبایل)      → BlogCreateMobileView
//   - postId != null → حالت ویرایش

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/blog/pages/blog_create_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_create_mobile_view.dart';

class BlogCreateResponsiveView extends StatelessWidget {
  const BlogCreateResponsiveView({super.key, this.postId});

  /// شناسه پست در حالت ویرایش (null = ایجاد)
  final int? postId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // زیر 1100px طرح موبایل و بالای آن طرح دسکتاپ
        final isDesktop = constraints.maxWidth >= 1100;
        if (isDesktop) {
          return BlogCreateDesktopView(postId: postId);
        }
        return BlogCreateMobileView(postId: postId);
      },
    );
  }
}
