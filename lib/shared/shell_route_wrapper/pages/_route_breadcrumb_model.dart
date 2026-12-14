// lib/app/pages/shell_route_wrapper/models/_route_breadcrumb_model.dart

class RouteBreadcrumbModel {
  final String title;
  final String parentRoute;
  final String childRoute;
  final String? icon; // آیکون اختیاری برای نمایش در breadcrumb
  final bool isActive; // برای مشخص کردن آیتم فعلی
  final String? subtitle; // زیرعنوان اختیاری زیر عنوان صفحه

  const RouteBreadcrumbModel({
    required this.title,
    required this.parentRoute,
    required this.childRoute,
    this.icon,
    this.isActive = false,
    this.subtitle,
  });

  // متد برای کپی کردن با تغییرات
  RouteBreadcrumbModel copyWith({
    String? title,
    String? parentRoute,
    String? childRoute,
    String? icon,
    bool? isActive,
    String? subtitle,
  }) {
    return RouteBreadcrumbModel(
      title: title ?? this.title,
      parentRoute: parentRoute ?? this.parentRoute,
      childRoute: childRoute ?? this.childRoute,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      subtitle: subtitle ?? this.subtitle,
    );
  }

  // متد برای تبدیل به Map (برای ذخیره‌سازی یا ارسال)
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'parentRoute': parentRoute,
      'childRoute': childRoute,
      'icon': icon,
      'isActive': isActive,
      'subtitle': subtitle,
    };
  }

  // متد برای ساخت از Map
  factory RouteBreadcrumbModel.fromJson(Map<String, dynamic> json) {
    return RouteBreadcrumbModel(
      title: json['title'] as String,
      parentRoute: json['parentRoute'] as String,
      childRoute: json['childRoute'] as String,
      icon: json['icon'] as String?,
      isActive: json['isActive'] as bool? ?? false,
      subtitle: json['subtitle'] as String?,
    );
  }

  @override
  String toString() {
    return 'RouteBreadcrumbModel(title: $title, parentRoute: $parentRoute, childRoute: $childRoute)';
  }
}
