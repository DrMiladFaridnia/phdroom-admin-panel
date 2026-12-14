// lib/app/pages/customer/certificate_designer_responsive_view.dart
//
// ویو wrapper برای صفحهٔ «ویرایشگر قالب گواهینامه» — در حالت موبایل
// CertificateDesignerMobileView و در حالت دسکتاپ CertificateDesignerView
// نمایش داده می‌شود. انتخاب بر اساس عرض صفحه انجام می‌شود تا وقتی کاربر
// با کامپیوتر است به‌صورت خودکار حالت دسکتاپ دیده شود و در گوشی حالت
// موبایل. هر دو نسخه به همان templateId متصل‌اند (دیتای واقعی).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_mobile_view.dart';

class CertificateDesignerResponsiveView extends StatelessWidget {
  const CertificateDesignerResponsiveView({super.key, this.templateId});

  /// قالبی که از صفحه لیست/ویرایش باز شده — برای بارگذاری Layout از API
  final int? templateId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // دسکتاپ/تبلت پهن → نسخه دسکتاپ (خودش داخلش responsive است:
        // زیر ۱۱۸۰px پنل را جمع می‌کند؛ ولی تولبارِ بالای ویرایشگر تا
        // ۱۰۲۴px جا نمی‌شود، بنابراین زیر ۱۰۲۴ نسخهٔ موبایل نمایش داده می‌شود)
        final isDesktop = constraints.maxWidth >= 1024;
        if (isDesktop) {
          return CertificateDesignerView(templateId: templateId);
        }
        return CertificateDesignerMobileView(templateId: templateId);
      },
    );
  }
}
