// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/_components.dart
//
// چهار کامپوننتِ تمپلیت با دادهٔ hard-coded (TopVendorsTable،
// TopDeliveryManTable، LatestRegisteredUserTable، SalesOverviewChart) از این
// barrel بیرون‌اند: هیچ‌جا ساخته نمی‌شوند و رجیستری سرور رندرکنندهٔ واقعی‌شان
// است (`_widget_section.dart`). فایل‌ها برای منبع Reuse می‌مانند، ولی مسیر
// عمومی داشبورد نباید دادهٔ ساختگی را در دسترس بگذارد (بند «Mock Data حذف»).

export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_analytics_chart_card.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_hero_section.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_toolbar.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_earning_report_chart.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_item_list_tile.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_user_statistics_pi_chart.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_section.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';
export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/customer_dashboard_layout.dart';
