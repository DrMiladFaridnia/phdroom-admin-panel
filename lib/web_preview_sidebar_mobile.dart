// lib/web_preview_sidebar_mobile.dart
//
// پیش‌نمایش وبِ همان پنل اپ «منوی سایدبار موبایل» —
// نه نسخهٔ فشرده/ریسپانسیو دسکتاپ.
// استفاده:
//   flutter run -d chrome --target=lib/web_preview_sidebar_mobile.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/sidebar_menu/sidebar_mobile_drawer.dart';

void main() {
  runApp(const SidebarMobilePreview());
}

class SidebarMobilePreview extends StatelessWidget {
  const SidebarMobilePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => CenterSelectionProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => SidebarMenuProvider()),
      ],
      child: Consumer<DynamicThemeProvider>(
        builder: (context, themeProv, _) {
          return MaterialApp(
            title: 'منوی موبایل',
            debugShowCheckedModeBanner: false,
            theme: AcnooAppTheme.buildDynamicTheme(
              primaryColor: themeProv.primaryColor,
              isDark: themeProv.isDarkTheme,
            ),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: _PreviewShell(),
            ),
          );
        },
      ),
    );
  }
}

/// قاب باریک اپ تا همان `SidebarMobileDrawer` رسم شود.
class _PreviewShell extends StatelessWidget {
  const _PreviewShell();

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(size: const Size(390, 844)),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(
          child: Text(
            'همبرگر را بزنید',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16),
          ),
        ),
        floatingActionButton: Builder(
          builder: (ctx) => FloatingActionButton(
            onPressed: () => Scaffold.of(ctx).openDrawer(),
            child: const Icon(Icons.menu_rounded),
          ),
        ),
        drawer: SidebarMobileDrawer(
          onMenuTap: () {
            final state = context.findAncestorStateOfType<ScaffoldState>();
            state?.closeDrawer();
          },
        ),
      ),
    );
  }
}
