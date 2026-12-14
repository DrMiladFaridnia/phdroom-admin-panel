// lib/app/pages/blog/static/static_content_management_view.dart
//
// 🧱 صفحهٔ مستقل «محتوای ثابت» — پیش‌تر یک تب داخل «مدیریت اخبار» بود.
//
// خودِ پنل (چیپ صفحه‌ها + فیلتر + جدول بخش‌ها + دیالوگ ویرایش) همان
// StaticSectionsPanel است که از Admin UI Kit ارث می‌برد؛ این فایل فقط
// اسکلت صفحه (AdminPage) و گیت دسترسی را نگه می‌دارد.
//
// ✅ دسترسی: مشاهده از منوی تازهٔ /blog/static-content (رجیستری menus.Menu)
//    خوانده می‌شود. ذخیرهٔ محتوا روی همان endpointهای /api/blog/posts/
//    می‌نشیند (قانون #۵۵: جدول جدید نیست)، پس آن endpointها هر دو منو را
//    کاندید دارند و مجوز ویرایش از هر کدام برقرار باشد کار می‌کند.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_sections_panel.dart';

class StaticContentManagementView extends StatefulWidget {
  const StaticContentManagementView({super.key, this.service});

  /// سرویس قابل‌تزریق (تست‌ها)؛ در حالت عادی همان BlogService پیش‌فرض.
  final BlogService? service;

  /// url منو در رجیستری منوها — همان مسیری که سایدبار می‌زند.
  static const String menuUrl = '/blog/static-content';

  @override
  State<StaticContentManagementView> createState() =>
      _StaticContentManagementViewState();
}

class _StaticContentManagementViewState
    extends State<StaticContentManagementView> {
  late PermissionCacheProvider _permissionProvider;

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView(StaticContentManagementView.menuUrl);
  }

  /// سطح نوشتن: مجوز منوی تازه یا مجوز ویرایش اخبار — بک‌اند هر دو را روی
  /// همان endpointهای بلاگ می‌پذیرد (صفحهٔ اخبار و این صفحه یک جدول مشترک
  /// دارند)، پس هر کدام True باشد ذخیره مجاز است.
  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit(StaticContentManagementView.menuUrl) ||
        _permissionProvider.canEdit('/blog/management');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
    if (!_permissionProvider.isLoaded) {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      _permissionProvider.loadPermissions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_permissionProvider.isLoaded) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    if (!_canView) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: 64,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AdminPage(
      child: StaticSectionsPanel(
        key: const ValueKey('static-panel'),
        canEdit: _canEdit,
        service: widget.service,
      ),
    );
  }
}
