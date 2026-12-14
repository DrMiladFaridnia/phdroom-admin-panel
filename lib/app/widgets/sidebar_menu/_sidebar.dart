// lib/app/widgets/sidebar_menu/_sidebar.dart
//
// سایدبار ناوبری — موبایل (Drawer) و دسکتاپ (Rail / Expanded).
// پروفایل در فوتر سایدبار است؛ جستجو و تغییر مرکز در هدر ادمین‌اند.

import 'dart:ui';

import 'package:expansion_widget/expansion_widget.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_selection_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/sidebar_menu/sidebar_mobile_drawer.dart';

const double _kSidebarExpanded = 300;
const double _kSidebarRail = 76;

class SidebarMenu extends StatefulWidget {
  const SidebarMenu({
    super.key,
    required this.onMenuTap,
    this.iconOnly = false,
  });

  final VoidCallback onMenuTap;
  final bool iconOnly;

  @override
  State<SidebarMenu> createState() => _SidebarMenuState();
}

class _SidebarMenuState extends State<SidebarMenu> {
  final GlobalKey _profileKey = GlobalKey();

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
    // هنگام لود/خالی بودن منو، برای متقاضی با region واقعی «بهار نکو»
    // (دامنهٔ مدیریت کل) را فلش نکن — همان باگ QA دل‌آرام.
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

  bool get _isCompactShell => MediaQuery.sizeOf(context).width <= 1240;

  @override
  Widget build(BuildContext context) {
    // موبایل / مرورگر باریک: پنل اپ اختصاصی — استایل دسکتاپ دست‌نخورده می‌ماند.
    if (appChromeModeOf(context) && !widget.iconOnly) {
      return SidebarMobileDrawer(onMenuTap: widget.onMenuTap);
    }

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sidebarProvider = Provider.of<SidebarMenuProvider>(context);
    final menus = sidebarProvider.menus;
    final isLoading = sidebarProvider.isLoading;
    final tokens = _SidebarTokens.of(context);

    Widget body;
    if (isLoading) {
      body = Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: tokens.accent),
        ),
      );
    } else if (menus.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'هیچ منویی در دسترس نیست',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: tokens.muted),
          ),
        ),
      );
    } else {
      body = ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            widget.iconOnly ? 8 : 12,
            4,
            widget.iconOnly ? 8 : 12,
            14,
          ),
          children: [...menus.map((g) => _buildGroup(g, tokens))],
        ),
      );
    }

    return Drawer(
      clipBehavior: Clip.antiAlias,
      width: widget.iconOnly ? _kSidebarRail : _kSidebarExpanded,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(left: BorderSide(color: tokens.edge)),
          boxShadow: widget.iconOnly
              ? null
              : [
                  BoxShadow(
                    color: cs.primary.withValues(alpha: 0.05),
                    blurRadius: 24,
                    offset: const Offset(-4, 0),
                  ),
                ],
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _SidebarWash()),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildBrand(menus, tokens),
                  Expanded(child: body),
                  _buildProfileFooter(tokens),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── برند بزرگ (نسخهٔ قبلی + اصلاحات) ────────────────────

  Widget _buildBrand(List<SidebarGroup> menus, _SidebarTokens tokens) {
    final theme = Theme.of(context);
    final isGlobal = _isGlobal(menus);
    final label = _resolveLabel(menus);
    final logoUrl = _resolveLogoUrl(menus);
    final caption = _scopeCaption(menus);

    if (widget.iconOnly) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
        child: _LogoMark(
          size: 52,
          isGlobal: isGlobal,
          logoUrl: logoUrl,
          tokens: tokens,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        children: [
          if (_isCompactShell)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: 'بستن',
                onPressed: widget.onMenuTap,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: tokens.muted,
                ),
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: tokens.card,
              border: Border.all(color: tokens.edge),
            ),
            child: Column(
              children: [
                if (isGlobal)
                  _GlowingLogo(
                    size: const Size(double.infinity, 100),
                    borderRadius: 18,
                    child: SmartImage.asset(
                      AppConfig.globalInstituteLogo,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.apps_rounded,
                        size: 48,
                        color: tokens.accent,
                      ),
                    ),
                  )
                else
                  _LogoMark(
                    size: 108,
                    isGlobal: false,
                    logoUrl: logoUrl,
                    tokens: tokens,
                  ),
                if (caption.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      caption,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.ink,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── فوتر پروفایل (کلیک روی کل باکس) ─────────────────────

  Widget _buildProfileFooter(_SidebarTokens tokens) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final theme = Theme.of(context);
    final name = (user?.fullName?.trim().isNotEmpty == true)
        ? user!.fullName!.trim()
        : (user?.username.isNotEmpty == true ? user!.username : 'کاربر');
    final role = (auth.userType == 'customer')
        ? 'متقاضی'
        : (user?.roleDisplay?.trim().isNotEmpty == true
            ? user!.roleDisplay!.trim()
            : (auth.roles.isNotEmpty ? auth.roles.first.name : 'کاربر سیستم'));
    final initial = name.isNotEmpty ? String.fromCharCode(name.runes.first) : '؟';
    final avatar = _avatarProvider(user?.avatar);

    Widget avatarWidget({double radius = 20}) => CircleAvatar(
          radius: radius,
          backgroundColor: tokens.accentSoft,
          backgroundImage: avatar,
          child: avatar == null
              ? Text(
                  initial,
                  style: TextStyle(
                    color: tokens.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: radius * 0.75,
                  ),
                )
              : null,
        );

    if (widget.iconOnly) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
        child: InkWell(
          onTap: () => _openProfileSheet(tokens, name, role),
          borderRadius: BorderRadius.circular(16),
          child: avatarWidget(radius: 20),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: _profileKey,
          onTap: () => _openProfileSheet(tokens, name, role),
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            decoration: BoxDecoration(
              color: tokens.card.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.edge),
              boxShadow: [
                BoxShadow(
                  color: tokens.accent.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                avatarWidget(radius: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.ink,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        role,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.muted,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 22,
                  color: tokens.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openProfileSheet(
    _SidebarTokens tokens,
    String name,
    String role,
  ) async {
    final box = _profileKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) {
      // fallback
      final picked = await showMenu<String>(
        context: context,
        position: const RelativeRect.fromLTRB(16, 400, 16, 0),
        items: _profileMenuEntries(),
      );
      if (picked != null) _onProfileAction(picked);
      return;
    }

    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final size = box.size;
    final menuHeight = 132.0;
    final top = (origin.dy - menuHeight - 8).clamp(8.0, overlay.size.height);

    final picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        origin.dx,
        top,
        overlay.size.width - origin.dx - size.width,
        overlay.size.height - top - menuHeight,
      ),
      constraints: BoxConstraints.tightFor(width: size.width),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: tokens.card,
      elevation: 12,
      shadowColor: tokens.accent.withValues(alpha: 0.18),
      items: _profileMenuEntries(),
    );
    if (picked != null) _onProfileAction(picked);
  }

  List<PopupMenuEntry<String>> _profileMenuEntries() {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return [
      PopupMenuItem(
        value: 'profile',
        height: 52,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'پروفایل و تنظیمات',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
      const PopupMenuDivider(height: 8),
      PopupMenuItem(
        value: 'logout',
        height: 52,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.logout_rounded, size: 18, color: cs.error),
            ),
            const SizedBox(width: 12),
            Text(
              'خروج از حساب',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: cs.error,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  ImageProvider? _avatarProvider(String? avatar) {
    if (avatar == null || avatar.isEmpty) return null;
    final url =
        avatar.startsWith('http') ? avatar : '${AppConfig.apiBaseUrl}$avatar';
    return NetworkImage(url);
  }

  void _onProfileAction(String value) {
    if (value == 'profile') {
      widget.onMenuTap();
      context.go('/customer-dashboard/profile-settiengs');
      return;
    }
    if (value == 'logout') {
      _handleLogout();
    }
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

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final sidebarProvider =
        Provider.of<SidebarMenuProvider>(context, listen: false);
    final selectionProvider =
        Provider.of<CenterSelectionProvider>(context, listen: false);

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
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  // ─── گروه‌ها / گره‌ها ─────────────────────────────────────

  /// منوی دامنهٔ موسسه: admin_menu؛ اگر خالی بود فالبک یک مرکز (نه همه).
  List<SidebarNode> _regionMenuItems(SidebarGroup group) {
    final admin = group.adminMenu ?? const <SidebarNode>[];
    final preferredCenterId = context.read<CenterProvider>().centerId;
    final centers = group.centers ?? const <SidebarCenter>[];

    if (preferredCenterId > 0) {
      final matched = centers.where((c) => c.centerId == preferredCenterId);
      if (matched.isNotEmpty) {
        return List<SidebarNode>.from(matched.first.menu);
      }
    }
    if (admin.isNotEmpty) {
      return List<SidebarNode>.from(admin);
    }
    // admin خالی (باگ قدیمی مدیر مرکز با پاسخ type=region): یک مرکز کافی است.
    if (centers.isNotEmpty) {
      return List<SidebarNode>.from(centers.first.menu);
    }
    return <SidebarNode>[];
  }

  Widget _buildGroup(SidebarGroup group, _SidebarTokens tokens) {
    List<SidebarNode> menuItems = [];
    if (group.type == 'global') {
      menuItems = group.menu ?? [];
    } else if (group.type == 'region') {
      // دامنهٔ موسسه: فقط admin_menu. چسباندن منوی همهٔ centers
      // همان آیتم‌ها را دوبار می‌کشید (دو «داشبورد» و تکرار کل لیست).
      menuItems = _regionMenuItems(group);
    } else if (group.type == 'center') {
      menuItems = group.menu ?? [];
    }

    menuItems = menuItems
        .where((n) => n.isActive && (n.allowed || n.hasChildren))
        .toList();
    if (menuItems.isEmpty) return const SizedBox.shrink();

    // فقط منوهای سطح دسترسی فعلی — بدون مراکز/مناطق زیرمجموعه
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...menuItems.map((node) => _buildMenuNode(node, tokens)),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildMenuNode(SidebarNode node, _SidebarTokens tokens) {
    if (!node.isActive) return const SizedBox.shrink();
    if (!node.allowed && !node.hasChildren) return const SizedBox.shrink();

    final isSelected = _isMenuActive(node.url);
    final isAnyChildSelected = _hasActiveDescendant(node);
    final isParentSelected =
        isSelected || (node.hasChildren && isAnyChildSelected);

    if (node.hasChildren) {
      final visibleChildren = _visibleChildren(node);
      if (visibleChildren.isEmpty) return const SizedBox.shrink();

      if (widget.iconOnly) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: PopupMenuButton<SidebarNode>(
              offset: const Offset(_kSidebarRail - 8, 0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              color: tokens.card,
              tooltip: node.title,
              itemBuilder: (context) {
                final leaves = <SidebarNode>[];
                for (final c in visibleChildren) {
                  _collectLeafNodes(c, leaves);
                }
                return [
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      node.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                  ...leaves.map(
                    (leaf) => PopupMenuItem(
                      value: leaf,
                      child: Text(leaf.title),
                    ),
                  ),
                ];
              },
              onSelected: (v) => _onMenuItemTap(v.url),
              child: _MenuTile(
                node: node,
                selected: isParentSelected,
                iconOnly: true,
                tokens: tokens,
                onTap: null,
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: ExpansionWidget(
          key: ValueKey('side-exp-${node.id}'),
          titleBuilder: (aV, eIV, iE, tF) => _MenuTile(
            node: node,
            selected: isParentSelected,
            iconOnly: false,
            tokens: tokens,
            isExpanded: iE,
            onTap: () => tF(animated: true),
          ),
          initiallyExpanded: isParentSelected,
          content: Padding(
            padding: const EdgeInsetsDirectional.only(start: 10, top: 6),
            child: Column(
              children: visibleChildren
                  .map((c) => _buildSubmenuItem(c, tokens))
                  .toList(),
            ),
          ),
        ),
      );
    }

    if (!node.allowed) return const SizedBox.shrink();

    // style_group=matchmaking_workflow فقط برای فوتر/گیت است؛
    // ظاهر سایدبار باید مثل بقیهٔ آیتم‌ها باشد (نه کاشی رنگی جدا).
    final tile = _MenuTile(
      node: node,
      selected: isSelected,
      iconOnly: widget.iconOnly,
      tokens: tokens,
      onTap: () => _onMenuItemTap(node.url),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: widget.iconOnly
          ? Tooltip(message: _sidebarLabel(node), child: tile)
          : tile,
    );
  }

  List<SidebarNode> _visibleChildren(SidebarNode node) => node.children
      .where((c) => c.isActive && (c.allowed || c.hasChildren))
      .toList();

  bool _hasActiveDescendant(SidebarNode node) {
    if (_isMenuActive(node.url)) return true;
    return node.children.any(_hasActiveDescendant);
  }

  void _collectLeafNodes(SidebarNode node, List<SidebarNode> out) {
    final kids = _visibleChildren(node);
    if (kids.isEmpty) {
      out.add(node);
    } else {
      for (final k in kids) {
        _collectLeafNodes(k, out);
      }
    }
  }

  /// زیرمنوی تودرتو بدون کادر/خط دور — فقط تورفتگی نرم.
  Widget _buildSubmenuItem(
    SidebarNode submenu,
    _SidebarTokens tokens, {
    int depth = 1,
  }) {
    final theme = Theme.of(context);
    final kids = _visibleChildren(submenu);
    final indent = 10.0 + (depth - 1) * 12.0;

    if (kids.isNotEmpty) {
      final parentActive = _hasActiveDescendant(submenu);
      return Padding(
        padding: EdgeInsetsDirectional.only(start: indent, bottom: 8),
        child: ExpansionWidget(
          key: ValueKey('sub-exp-${submenu.id}'),
          titleBuilder: (aV, eIV, iE, tF) => InkWell(
            onTap: () => tF(animated: true),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: parentActive
                          ? tokens.accent.withValues(alpha: 0.14)
                          : tokens.accent.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      submenu.iconData ?? Icons.folder_rounded,
                      size: 18,
                      color: tokens.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      submenu.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        height: 1.3,
                        color: parentActive ? tokens.accent : tokens.ink,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: iE ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: tokens.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          initiallyExpanded: parentActive,
          content: Column(
            children: kids
                .map(
                  (c) => _buildSubmenuItem(c, tokens, depth: depth + 1),
                )
                .toList(),
          ),
        ),
      );
    }

    final isSelected = _isMenuActive(submenu.url);
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, bottom: 8, end: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onMenuItemTap(submenu.url),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected ? tokens.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tokens.accent.withValues(alpha: 0.16)
                        : tokens.accent.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    submenu.iconData ?? Icons.circle_outlined,
                    size: 18,
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    submenu.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSelected ? tokens.accent : tokens.ink,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 14.5,
                      height: 1.3,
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

  void _onMenuItemTap(String url) {
    if (url.isEmpty || url == '#') return;
    widget.onMenuTap();
    String route = url;
    final q = route.indexOf('?');
    final pathPart = q == -1 ? route : route.substring(0, q);
    final queryPart = q == -1 ? '' : route.substring(q);
    if (pathPart.length > 1 && pathPart.endsWith('/')) {
      route = pathPart.substring(0, pathPart.length - 1) + queryPart;
    }
    GoRouter.of(context).go(route);
  }
}

// =============================================================================
// Tokens + tiles
// =============================================================================

class _SidebarTokens {
  const _SidebarTokens({
    required this.surface,
    required this.card,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.accentSoft,
    required this.edge,
  });

  final Color surface;
  final Color card;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color accentSoft;
  final Color edge;

  factory _SidebarTokens.of(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return _SidebarTokens(
      surface: isDark
          ? Color.alphaBlend(cs.primary.withValues(alpha: 0.05), cs.surface)
          : const Color(0xFFF8FBFD),
      card: isDark ? cs.surfaceContainerHigh : Colors.white,
      ink: cs.onSurface,
      muted: cs.onSurfaceVariant.withValues(alpha: 0.8),
      accent: cs.primary,
      accentSoft: cs.primary.withValues(alpha: isDark ? 0.22 : 0.12),
      edge: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFFE4ECF3),
    );
  }
}

class _SidebarWash extends StatelessWidget {
  const _SidebarWash();

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: 0.045),
              Colors.transparent,
              accent.withValues(alpha: 0.03),
            ],
            stops: const [0, 0.45, 1],
          ),
        ),
      ),
    );
  }
}

/// لوگوی مربعی با هاله از رنگ خود تصویر (نه رنگ تم).
class _LogoMark extends StatelessWidget {
  const _LogoMark({
    required this.size,
    required this.isGlobal,
    required this.logoUrl,
    required this.tokens,
  });

  final double size;
  final bool isGlobal;
  final String? logoUrl;
  final _SidebarTokens tokens;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      isGlobal ? Icons.apps_rounded : Icons.apartment_rounded,
      color: tokens.accent,
      size: size * 0.42,
    );

    final Widget image;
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

    return _GlowingLogo(
      size: Size.square(size),
      borderRadius: size * 0.22,
      child: image,
    );
  }
}

/// هاله نرم از خود تصویر: کپی بلور‌شده پشت لوگو = سایه هم‌رنگ تصویر.
class _GlowingLogo extends StatelessWidget {
  const _GlowingLogo({
    required this.size,
    required this.borderRadius,
    required this.child,
  });

  final Size size;
  final double borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasInfiniteWidth = !size.width.isFinite;
    final w = hasInfiniteWidth ? null : size.width;
    final h = size.height;

    return SizedBox(
      width: w ?? double.infinity,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // هاله: همان تصویر، بلور و کم‌رنگ
          Positioned.fill(
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Opacity(
                  opacity: 0.55,
                  child: Transform.scale(
                    scale: 1.08,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
          // سطح اصلی — contain تا چیزی بریده نشود
          Container(
            width: w,
            height: h,
            padding: EdgeInsets.all(hasInfiniteWidth ? 10 : size.width * 0.08),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: const Color(0xFFE8EEF4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius * 0.7),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.node,
    required this.selected,
    required this.iconOnly,
    required this.tokens,
    required this.onTap,
    this.isExpanded = false,
  });

  final SidebarNode node;
  final bool selected;
  final bool iconOnly;
  final _SidebarTokens tokens;
  final VoidCallback? onTap;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          margin: const EdgeInsets.only(bottom: 2),
          padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      tokens.accent,
                      Color.lerp(tokens.accent, const Color(0xFF0E7490), 0.25)!,
                    ],
                  )
                : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: tokens.accent.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: iconOnly
              ? Center(
                  child: Icon(
                    _sidebarIcon(node),
                    size: 22,
                    color: selected ? Colors.white : tokens.ink,
                  ),
                )
              : Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.18)
                            : tokens.accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _sidebarIcon(node),
                        size: 18,
                        color: selected ? Colors.white : tokens.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _sidebarLabel(node),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: selected ? Colors.white : tokens.ink,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 14.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (node.hasChildren)
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 22,
                          color: selected
                              ? Colors.white.withValues(alpha: 0.9)
                              : tokens.muted,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// عنوان نمایشی سایدبار: مرحلهٔ ورکفلو همیشه «همسان‌گزینی» است.
String _sidebarLabel(SidebarNode node) =>
    node.styleGroup == 'matchmaking_workflow' ? 'همسان‌گزینی' : node.title;

/// آیکن یکدست با بقیهٔ ردیف‌ها؛ برای ورکفلو همسان‌گزینی قلب/مپ خالی نمی‌ماند.
IconData _sidebarIcon(SidebarNode node) {
  if (node.iconData != null) return node.iconData!;
  if (node.styleGroup == 'matchmaking_workflow') {
    return Icons.favorite_rounded;
  }
  return Icons.menu_rounded;
}
