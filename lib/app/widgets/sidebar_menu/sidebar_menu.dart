// lib/app/widgets/sidebar_menu/sidebar_menu.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';

class SidebarMenu extends StatefulWidget {
  const SidebarMenu({super.key, required this.onMenuTap});

  final VoidCallback onMenuTap;

  @override
  State<SidebarMenu> createState() => _SidebarMenuState();
}

class _SidebarMenuState extends State<SidebarMenu> {
  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  void _loadMenus() {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      customerScope: (authProvider.userType == 'customer'),
    );
  }

  // ==================== کادر آبی بالای سایدبار ====================
  String _resolveLabel(List<SidebarGroup> menus) {
    if (menus.isEmpty) return '';
    final group = menus.first;
    if (group.type == 'global') return group.name ?? 'مدیریت کل';
    if (group.type == 'region') return group.name ?? 'موسسه';
    if (group.type == 'center') {
      return (group.center?['name'] as String?) ?? 'مرکز';
    }
    return '';
  }

  String? _resolveLogoUrl(List<SidebarGroup> menus) {
    if (menus.isEmpty) return null;
    final group = menus.first;
    if (group.type == 'region' &&
        group.logo != null &&
        group.logo!.isNotEmpty) {
      return '${AppConfig.apiBaseUrl}${group.logo}';
    }
    if (group.type == 'center') {
      final logo = group.center?['logo_url'] as String?;
      if (logo != null && logo.isNotEmpty) {
        return '${AppConfig.apiBaseUrl}$logo';
      }
    }
    return null;
  }

  Widget _buildHeader(List<SidebarGroup> menus) {
    final label = _resolveLabel(menus);
    if (label.isEmpty) return const SizedBox.shrink();

    final logoUrl = _resolveLogoUrl(menus);
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primaryColor.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (logoUrl != null)
              ClipOval(
                child: Image.network(
                  logoUrl,
                  width: 18,
                  height: 18,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.location_on_rounded,
                    size: 16,
                    color: primaryColor,
                  ),
                ),
              )
            else
              Icon(Icons.location_on_rounded, size: 16, color: primaryColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: primaryColor,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sidebarProvider = Provider.of<SidebarMenuProvider>(context);
    final menus = sidebarProvider.menus;
    final isLoading = sidebarProvider.isLoading;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (menus.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 48,
              color: theme.colorScheme.onTertiary.withOpacity(0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'هیچ منویی در دسترس نیست',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onTertiary,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // کادر آبی — اسم مرکز / منطقه / مدیریت کل
          _buildHeader(menus),

          // منوها — برای هر گروه مستقیم و flat
          ...menus.map((group) => _buildGroup(group)),
        ],
      ),
    );
  }

  // ==================== ساخت گروه ====================
  Widget _buildGroup(SidebarGroup group) {
    if (group.type == 'global') return _buildGlobalGroup(group);
    if (group.type == 'region') return _buildRegionGroup(group);
    if (group.type == 'center') return _buildCenterGroup(group);
    return const SizedBox.shrink();
  }

  // ==================== مدیریت کل — منوها مستقیم ====================
  Widget _buildGlobalGroup(SidebarGroup group) {
    final menu = group.menu ?? [];
    if (menu.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: menu.map((node) => _buildMenuNode(node)).toList(),
    );
  }

  // ==================== منطقه — منوهای ادمین + مراکز زیرمجموعه ====================
  Widget _buildRegionGroup(SidebarGroup group) {
    final adminMenu = group.adminMenu ?? [];
    final centers = group.centers ?? [];
    if (adminMenu.isEmpty && centers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...adminMenu.map((node) => _buildMenuNode(node)),
        ...centers.map((center) => _buildCenterUnderRegion(center)),
      ],
    );
  }

  // ==================== مرکز — منوها مستقیم ====================
  Widget _buildCenterGroup(SidebarGroup group) {
    final menu = group.menu ?? [];
    if (menu.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: menu.map((node) => _buildMenuNode(node)).toList(),
    );
  }

  // ==================== مراکز زیرمجموعه منطقه ====================
  // وقتی کاربر روی منطقه هست و چند مرکز زیرشه،
  // هر مرکز یه label کوچک داره و منوهاش مستقیم زیرش میان
  Widget _buildCenterUnderRegion(SidebarCenter centerData) {
    final visibleMenu = centerData.menu
        .where((n) => n.isActive && (n.allowed || n.hasChildren))
        .toList();
    if (visibleMenu.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: Row(
            children: [
              if (centerData.logo != null && centerData.logo!.isNotEmpty)
                ClipOval(
                  child: Image.network(
                    '${AppConfig.apiBaseUrl}${centerData.logo}',
                    width: 14,
                    height: 14,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.storefront_rounded, size: 14),
                  ),
                )
              else
                const Icon(Icons.storefront_rounded, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  centerData.name,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade400,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        ...visibleMenu.map((node) => _buildMenuNode(node)),
      ],
    );
  }

  // ==================== گره منو ====================
  Widget _buildMenuNode(SidebarNode node) {
    if (!node.isActive) return const SizedBox.shrink();
    if (!node.allowed && !node.hasChildren) return const SizedBox.shrink();

    if (node.hasChildren) {
      final visibleChildren = node.children
          .where((c) => c.isActive && (c.allowed || c.hasChildren))
          .toList();
      if (visibleChildren.isEmpty) return const SizedBox.shrink();

      return Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.only(right: 16),
          leading: node.iconData != null
              ? Icon(node.iconData, size: 20)
              : node.iconName.isNotEmpty
              ? const Icon(Icons.menu_rounded, size: 20)
              : null,
          title: Text(
            node.title,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          initiallyExpanded: false,
          children: visibleChildren.map((c) => _buildMenuNode(c)).toList(),
        ),
      );
    }

    if (!node.allowed) return const SizedBox.shrink();

    // ظاهر گردش‌کار همسان‌گزینی در سایدبار مثل بقیهٔ منوهاست
    // (style_group فقط برای فوتر موبایل نگه داشته می‌شود).
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: node.iconData != null
          ? Icon(node.iconData, size: 20)
          : node.iconName.isNotEmpty
          ? const Icon(Icons.menu_rounded, size: 20)
          : null,
      title: Text(node.title),
      selected: _isMenuActive(node.url),
      selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
      onTap: () => _onMenuItemTap(node.url),
    );
  }

  /// آیتم گردش‌کار همسان‌گزینی: کاشی رنگی با آیکن برجسته و نشانگر مرحله.
  Widget _buildWorkflowTile(SidebarNode node) {
    final theme = Theme.of(context);
    final isActive = _isMenuActive(node.url);
    final color = theme.colorScheme.tertiary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: isActive
            ? color.withOpacity(0.18)
            : color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => _onMenuItemTap(node.url),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActive ? color.withOpacity(0.55) : color.withOpacity(0.18),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  node.iconData ?? Icons.workspaces_rounded,
                  size: 18,
                  color: color,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    node.title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isActive ? color : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== بررسی فعال بودن منو ====================
  bool _isMenuActive(String url) {
    if (url.isEmpty || url == '#') return false;
    final currentRoute = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .matches
        .last
        .matchedLocation;
    // مسیرهای روتر از اسلش انتهایی پاک شده‌اند؛ برای مقایسه درست، اسلش
    // انتهایی URL منو (سبک جانگو) را هم حذف می‌کنیم.
    String normUrl = url;
    final q = normUrl.indexOf('?');
    if (q != -1) normUrl = normUrl.substring(0, q);
    if (normUrl.length > 1 && normUrl.endsWith('/')) {
      normUrl = normUrl.substring(0, normUrl.length - 1);
    }
    return currentRoute == normUrl || currentRoute.startsWith('$normUrl/');
  }

  // ==================== کلیک روی منو ====================
  void _onMenuItemTap(String url) {
    if (url.isEmpty || url == '#') return;

    widget.onMenuTap();

    // مسیر را پیش از ناوبری نرمال می‌کنیم تا ریدیرکت سراسری دیگر URL جدیدی
    // برنگرداند. اگر اسلش انتهایی (سبک جانگو) یا توکن به URL اضافه کنیم،
    // ریدیرکت در app_routes یک Uri تازه برمی‌گرداند و یک دورِ ناوبری دوم
    // اجرا می‌شود؛ همین پرشِ دوبه‌ای باعث می‌شود URL فوری عوض شود ولی محتوای
    // شل (صفحه) با تأخیر/کندی جا‌به‌جا شود. پس اینجا اسلش انتهایی را حذف و
    // توکن را حذف می‌کنیم تا context.go مستقیماً روی همان روت بنشیند.
    // (توکن در URL برای هیچ صفحه‌ای خوانده نمی‌شود؛ فقط center_service توکنِ
    //  redirect_urlِ سرور را پارس می‌کند، نه آدرس مرورگر.)
    String route = url;
    final q = route.indexOf('?');
    if (q != -1) {
      route = route.substring(0, q);
    }
    if (route.length > 1 && route.endsWith('/')) {
      route = route.substring(0, route.length - 1);
    }

    context.go(route);
  }
}
