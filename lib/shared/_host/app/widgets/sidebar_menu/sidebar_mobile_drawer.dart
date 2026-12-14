// lib/app/widgets/sidebar_menu/sidebar_mobile_drawer.dart
//
// پنل ناوبری موبایل / مرورگر باریک (appChromeMode) —
// تجربهٔ اپ نیتیو، نه فشرده‌سازی سایدبار دسکتاپ.
// دسکتاپ همچنان از `_sidebar.dart` استفاده می‌کند و اینجا دست نمی‌خورد.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_selection_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';

/// دریور تمام‌قد اپ برای منوی سایدبار.
class SidebarMobileDrawer extends StatefulWidget {
  const SidebarMobileDrawer({
    super.key,
    required this.onMenuTap,
  });

  final VoidCallback onMenuTap;

  @override
  State<SidebarMobileDrawer> createState() => _SidebarMobileDrawerState();
}

class _SidebarMobileDrawerState extends State<SidebarMobileDrawer>
    with SingleTickerProviderStateMixin {
  final Set<int> _expanded = {};
  late final AnimationController _enter;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
    _loadMenus();
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  void _loadMenus() {
    final centerProvider = context.read<CenterProvider>();
    final authProvider = context.read<AuthProvider>();
    final sidebarProvider = context.read<SidebarMenuProvider>();
    final customerScope = (authProvider.userType == 'customer');
    sidebarProvider.loadMenus(
      centerId: customerScope
          ? authProvider.customerCenterId
          : centerProvider.centerId,
      regionId: customerScope
          ? authProvider.customerRegionId
          : centerProvider.regionId,
      customerScope: customerScope,
    );
  }

  String _resolveLabel(List<SidebarGroup> menus) {
    if (menus.isEmpty) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if ((auth.userType == 'customer') && auth.customerRegionId > 0) {
        return 'موسسه';
      }
      return AppConfig.globalInstituteName;
    }
    final group = menus.first;
    if (group.type == 'global') return AppConfig.globalInstituteName;
    if (group.type == 'region') return group.name ?? 'موسسه';
    if (group.type == 'center') {
      return (group.center?['name'] as String?) ?? 'مرکز';
    }
    return AppConfig.globalInstituteName;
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

  bool _isGlobal(List<SidebarGroup> menus) =>
      menus.isNotEmpty && menus.first.type == 'global';

  String _scopeCaption(List<SidebarGroup> menus) {
    if (menus.isEmpty) return '';
    return switch (menus.first.type) {
      'global' => 'مدیریت سراسری',
      'region' => 'موسسه',
      'center' => 'مرکز فعال',
      _ => '',
    };
  }

  List<SidebarNode> _rootItems(List<SidebarGroup> menus) {
    final preferredCenterId = context.read<CenterProvider>().centerId;
    final out = <SidebarNode>[];
    for (final group in menus) {
      List<SidebarNode> items = [];
      if (group.type == 'global' || group.type == 'center') {
        items = List<SidebarNode>.from(group.menu ?? const <SidebarNode>[]);
      } else if (group.type == 'region') {
        // دامنهٔ موسسه: فقط admin_menu. چسباندن همهٔ centers منو را دوبل
        // می‌کرد؛ اگر admin خالی بود فقط یک مرکز به‌عنوان فالبک.
        final admin = group.adminMenu ?? const <SidebarNode>[];
        final centers = group.centers ?? const <SidebarCenter>[];
        if (preferredCenterId > 0) {
          final matched =
              centers.where((c) => c.centerId == preferredCenterId);
          if (matched.isNotEmpty) {
            items = List<SidebarNode>.from(matched.first.menu);
          } else {
            items = List<SidebarNode>.from(admin);
          }
        } else if (admin.isNotEmpty) {
          items = List<SidebarNode>.from(admin);
        } else if (centers.isNotEmpty) {
          items = List<SidebarNode>.from(centers.first.menu);
        }
      }
      out.addAll(
        items.where((n) => n.isActive && (n.allowed || n.hasChildren)),
      );
    }
    return out;
  }

  List<SidebarNode> _visibleChildren(SidebarNode node) => node.children
      .where((c) => c.isActive && (c.allowed || c.hasChildren))
      .toList();

  bool _isMenuActive(String url) {
    if (url.isEmpty || url == '#') return false;
    final currentRoute = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .fullPath
        .split('?')
        .first;
    final cleanUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    final cleanRoute = currentRoute.endsWith('/')
        ? currentRoute.substring(0, currentRoute.length - 1)
        : currentRoute;
    return cleanRoute == cleanUrl ||
        cleanRoute.startsWith(cleanUrl) ||
        cleanRoute.startsWith('$cleanUrl/');
  }

  bool _hasActiveDescendant(SidebarNode node) {
    if (_isMenuActive(node.url)) return true;
    return node.children.any(_hasActiveDescendant);
  }

  void _onMenuItemTap(String url) {
    if (url.isEmpty || url == '#') return;
    HapticFeedback.selectionClick();
    widget.onMenuTap();
    var route = url;
    final q = route.indexOf('?');
    final pathPart = q == -1 ? route : route.substring(0, q);
    final queryPart = q == -1 ? '' : route.substring(q);
    if (pathPart.length > 1 && pathPart.endsWith('/')) {
      route = pathPart.substring(0, pathPart.length - 1) + queryPart;
    }
    GoRouter.of(context).go(route);
  }

  Future<void> _handleLogout() async {
    final confirm = await DialogService().confirmAction(
      context: context,
      title: 'خروج از حساب',
      message: 'آیا مطمئن هستید که می‌خواهید خارج شوید؟',
      confirmText: 'خروج',
      cancelText: 'انصراف',
      confirmColor: AcnooAppColors.kError,
      icon: Icons.logout_rounded,
      isDestructive: true,
    );
    if (confirm != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final centerProvider = context.read<CenterProvider>();
    final sidebarProvider = context.read<SidebarMenuProvider>();
    final selectionProvider = context.read<CenterSelectionProvider>();

    try {
      await authProvider.logout();
      centerProvider.reset();
      sidebarProvider.reset();
      selectionProvider.reset();
      if (mounted) context.read<DashboardProvider>().reset();
      if (mounted) context.go('/login');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در خروج: $e'),
          backgroundColor: context.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final drawerW = math.min(360.0, width * 0.88);
    final sidebar = context.watch<SidebarMenuProvider>();
    final menus = sidebar.menus;
    final isLoading = sidebar.isLoading;
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final name = (user?.fullName?.trim().isNotEmpty == true)
        ? user!.fullName!.trim()
        : (user?.username.isNotEmpty == true ? user!.username : 'کاربر');
    final role = (auth.userType == 'customer')
        ? 'متقاضی'
        : (user?.roleDisplay?.trim().isNotEmpty == true
            ? user!.roleDisplay!.trim()
            : (auth.roles.isNotEmpty ? auth.roles.first.name : 'کاربر سیستم'));
    final greeting = _greetingFa();

    return Drawer(
      width: drawerW,
      elevation: 0,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: ClipRRect(
        borderRadius: const BorderRadiusDirectional.only(
          topEnd: Radius.circular(28),
          bottomEnd: Radius.circular(28),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const _MobileAtmosphere(),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MobileHeader(
                    greeting: greeting,
                    name: name,
                    role: role,
                    scopeLabel: _resolveLabel(menus),
                    scopeCaption: _scopeCaption(menus),
                    isGlobal: _isGlobal(menus),
                    logoUrl: _resolveLogoUrl(menus),
                    onClose: widget.onMenuTap,
                    enter: _enter,
                  ),
                  // جستجو فقط در هدر (SidebarOmnibar) — اینجا تکرار نشود
                  const SizedBox(height: 8),
                  Expanded(
                    child: isLoading
                        ? Center(
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: context.primary,
                              ),
                            ),
                          )
                        : _buildList(menus),
                  ),
                  _MobileProfileDock(
                    name: name,
                    role: role,
                    avatarUrl: user?.avatar,
                    onProfile: () {
                      widget.onMenuTap();
                      context.go('/customer-dashboard/profile-settiengs');
                    },
                    onLogout: _handleLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<SidebarGroup> menus) {
    final items = _rootItems(menus);
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'هیچ منویی در دسترس نیست',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _enter,
      builder: (context, _) {
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final node = items[index];
            final raw = ((_enter.value * (items.length + 1)) - index)
                .clamp(0.0, 1.0);
            final t = Curves.easeOutCubic.transform(raw);
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(12 * (1 - t), 0),
                child: _buildNode(node, forceExpand: false, depth: 0),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNode(
    SidebarNode node, {
    required bool forceExpand,
    required int depth,
  }) {
    if (!node.isActive) return const SizedBox.shrink();
    if (!node.allowed && !node.hasChildren) return const SizedBox.shrink();

    final kids = _visibleChildren(node);
    final selected = _isMenuActive(node.url);
    final parentHot = selected || (node.hasChildren && _hasActiveDescendant(node));
    final isWorkflow = node.styleGroup == 'matchmaking_workflow';

    if (kids.isNotEmpty) {
      final open = forceExpand || _expanded.contains(node.id) || parentHot;
      return Padding(
        padding: EdgeInsets.only(bottom: depth == 0 ? 8 : 4),
        child: _ExpandableNavCard(
          title: node.title,
          icon: node.iconData ?? Icons.folder_rounded,
          selected: parentHot,
          expanded: open,
          depth: depth,
          accentWorkflow: false,
          onHeaderTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              if (_expanded.contains(node.id)) {
                _expanded.remove(node.id);
              } else {
                _expanded.add(node.id);
              }
            });
          },
          children: kids
              .map(
                (c) => _buildNode(
                  c,
                  forceExpand: forceExpand,
                  depth: depth + 1,
                ),
              )
              .toList(),
        ),
      );
    }

    if (!node.allowed) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: depth == 0 ? 8 : 4),
      child: _NavLeafCard(
        // ورکفلو: عنوان ثابت «همسان گزینی»؛ فقط url مرحله عوض می‌شود.
        title: isWorkflow ? 'همسان گزینی' : node.title,
        icon: node.iconData ?? Icons.favorite_border_rounded,
        selected: selected,
        depth: depth,
        workflow: false,
        onTap: () => _onMenuItemTap(node.url),
      ),
    );
  }

  static String _greetingFa() {
    // هم‌تراز با داشبورد staff: ۰–۴ شب، نه صبح
    final h = DateTime.now().hour;
    if (h < 5) return 'شب بخیر';
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'ظهر بخیر';
    if (h < 21) return 'عصر بخیر';
    return 'شب بخیر';
  }
}

// ─── Atmosphere ─────────────────────────────────────────────

class _MobileAtmosphere extends StatelessWidget {
  const _MobileAtmosphere();

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final surface = context.surface;
    final low = context.surfaceContainerLow;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(primary.withValues(alpha: 0.10), surface),
            surface,
            Color.alphaBlend(primary.withValues(alpha: 0.06), low),
          ],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            left: -30,
            child: _Blob(
              size: 160,
              color: primary.withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            bottom: 80,
            right: -50,
            child: _Blob(
              size: 200,
              color: primary.withValues(alpha: 0.08),
            ),
          ),
          // mesh soft dots
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotFieldPainter(
                  color: context.onSurface.withValues(alpha: 0.035),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

class _DotFieldPainter extends CustomPainter {
  _DotFieldPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 18.0;
    for (double y = 0; y < size.height; y += step) {
      for (double x = 0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotFieldPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ─── Header ────────────────────────────────────────────────

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({
    required this.greeting,
    required this.name,
    required this.role,
    required this.scopeLabel,
    required this.scopeCaption,
    required this.isGlobal,
    required this.logoUrl,
    required this.onClose,
    required this.enter,
  });

  final String greeting;
  final String name;
  final String role;
  final String scopeLabel;
  final String scopeCaption;
  final bool isGlobal;
  final String? logoUrl;
  final VoidCallback onClose;
  final AnimationController enter;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: enter, curve: Curves.easeOut),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'منو',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Material(
                  color: context.surfaceContainerHighest.withValues(alpha: 0.65),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onClose,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    context.primary,
                    Color.lerp(context.primary, context.primary700, 0.35)!,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.primary.withValues(alpha: 0.28),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _BrandMark(
                    isGlobal: isGlobal,
                    logoUrl: logoUrl,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greeting، ${name.split(' ').first}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: context.onPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          scopeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.onPrimary.withValues(alpha: 0.9),
                          ),
                        ),
                        if (scopeCaption.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.onPrimary.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$scopeCaption · $role',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: context.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.isGlobal, required this.logoUrl});
  final bool isGlobal;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      isGlobal ? Icons.apps_rounded : Icons.apartment_rounded,
      color: context.primary,
      size: 26,
    );
    Widget image;
    if (isGlobal) {
      image = SmartImage.asset(
        AppConfig.globalInstituteMark,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    } else if (logoUrl != null) {
      image = Image.network(
        logoUrl!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    } else {
      image = fallback;
    }

    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: image,
      ),
    );
  }
}

// ─── Nav cards ─────────────────────────────────────────────

class _NavLeafCard extends StatelessWidget {
  const _NavLeafCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.depth,
    required this.workflow,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final int depth;
  final bool workflow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent =
        workflow ? Theme.of(context).colorScheme.tertiary : context.primary;
    final padStart = 4.0 + depth * 10.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsetsDirectional.fromSTEB(padStart, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected
                ? accent.withValues(alpha: 0.14)
                : context.surfaceContainerLowest.withValues(alpha: 0.75),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.35)
                  : context.outlineVariant.withValues(alpha: 0.55),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 3.5,
                height: 28,
                decoration: BoxDecoration(
                  color: selected ? accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: selected
                      ? accent.withValues(alpha: 0.18)
                      : context.mintTile.withValues(alpha: 0.85),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? accent : context.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14.2,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? accent : context.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                size: 22,
                color: selected
                    ? accent.withValues(alpha: 0.85)
                    : context.onSurfaceVariant.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandableNavCard extends StatelessWidget {
  const _ExpandableNavCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.expanded,
    required this.depth,
    required this.accentWorkflow,
    required this.onHeaderTap,
    required this.children,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final bool expanded;
  final int depth;
  final bool accentWorkflow;
  final VoidCallback onHeaderTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final accent = accentWorkflow
        ? Theme.of(context).colorScheme.tertiary
        : context.primary;
    final padStart = 4.0 + depth * 10.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: expanded
            ? context.surfaceContainerLow.withValues(alpha: 0.65)
            : context.surfaceContainerLowest.withValues(alpha: 0.75),
        border: Border.all(
          color: selected
              ? accent.withValues(alpha: 0.3)
              : context.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onHeaderTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(padStart, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: selected
                          ? LinearGradient(
                              colors: [
                                accent,
                                Color.lerp(accent, context.primary700, 0.2)!,
                              ],
                            )
                          : null,
                      color: selected
                          ? null
                          : context.mintTile.withValues(alpha: 0.9),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? Colors.white : context.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14.4,
                        fontWeight: FontWeight.w800,
                        color: selected ? accent : context.onSurface,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(children: children),
            ),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}

// ─── Profile dock ──────────────────────────────────────────

class _MobileProfileDock extends StatelessWidget {
  const _MobileProfileDock({
    required this.name,
    required this.role,
    required this.avatarUrl,
    required this.onProfile,
    required this.onLogout,
  });

  final String name;
  final String role;
  final String? avatarUrl;
  final VoidCallback onProfile;
  final Future<void> Function() onLogout;

  ImageProvider? get _avatar {
    if (avatarUrl == null || avatarUrl!.isEmpty) return null;
    final url = avatarUrl!.startsWith('http')
        ? avatarUrl!
        : '${AppConfig.apiBaseUrl}$avatarUrl';
    return NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    final initial =
        name.isNotEmpty ? String.fromCharCode(name.runes.first) : '؟';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: context.surface.withValues(alpha: 0.78),
              border: Border.all(
                color: context.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: context.mintTile,
                  backgroundImage: _avatar,
                  child: _avatar == null
                      ? Text(
                          initial,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontWeight: FontWeight.w800,
                            color: context.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: onProfile,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: context.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'پروفایل',
                  onPressed: onProfile,
                  icon: Icon(
                    Icons.manage_accounts_rounded,
                    color: context.primary,
                  ),
                ),
                IconButton(
                  tooltip: 'خروج',
                  onPressed: () => onLogout(),
                  icon: Icon(Icons.logout_rounded, color: context.error),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
