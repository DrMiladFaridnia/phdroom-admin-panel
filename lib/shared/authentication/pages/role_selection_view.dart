// lib/app/pages/authentication/role_selection_view.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/center_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_chrome.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_dial_pane.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

class RoleSelectionView extends StatefulWidget {
  const RoleSelectionView({super.key});

  @override
  State<RoleSelectionView> createState() => _RoleSelectionViewState();
}

class _RoleSelectionViewState extends State<RoleSelectionView> {
  int _index = 0;
  String _query = '';

  List<RoleModel> _filtered(List<RoleModel> roles) {
    final q = _query.trim();
    if (q.isEmpty) return roles;
    return roles.where((r) {
      final label = '${r.name} ${_roleSubtitle(r)}';
      return label.contains(q);
    }).toList();
  }

  String _roleSubtitle(RoleModel role) {
    if (role.isGlobal) return AppConfig.globalInstituteName;
    if (role.isRegion) return 'موسسه ${role.regionId}';
    if (role.isCenter) return 'مرکز ${role.centerId}';
    if (role.isColleague) return 'همکار';
    return 'نقش عادی';
  }

  List<String> _roleTags(RoleModel role) {
    final tags = <String>[_roleSubtitle(role)];
    if (role.isColleague) tags.add('همکار');
    if (role.isGlobal) tags.add('سراسری');
    return tags;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final roles = authProvider.roles;

    if (authProvider.user?.isSuperuser == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/dashboard');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (roles.length == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleRoleSelection(context, roles.first);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final filtered = _filtered(roles);
    if (_index >= filtered.length) _index = 0;
    final selected = filtered.isEmpty ? null : filtered[_index];
    final desktop = MediaQuery.sizeOf(context).width >= 900;

    if (desktop) {
      return _desktop(context, filtered, selected);
    }
    return _mobile(context, filtered, selected);
  }

  Widget _desktop(
    BuildContext context,
    List<RoleModel> roles,
    RoleModel? selected,
  ) {
    final size = MediaQuery.sizeOf(context);
    final scale = (size.width / 1440).clamp(0.0, size.height / 900);

    return Scaffold(
      backgroundColor: LoginBrandGradients.stageBg,
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowUp): () {
            if (roles.isEmpty) return;
            setState(() => _index = (_index - 1 + roles.length) % roles.length);
          },
          const SingleActivator(LogicalKeyboardKey.arrowDown): () {
            if (roles.isEmpty) return;
            setState(() => _index = (_index + 1) % roles.length);
          },
        },
        child: Focus(
          autofocus: true,
          child: Center(
            child: SizedBox(
              width: 1440 * scale,
              height: 900 * scale,
              child: FittedBox(
                child: SizedBox(
                  width: 1440,
                  height: 900,
                  child: ColoredBox(
                    color: Colors.white,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 840,
                          height: 900,
                          child: LoginDialPane(
                            step: LoginVisualStep.role,
                            roleTitle: selected?.name,
                            roleSubtitle: selected == null
                                ? null
                                : _roleSubtitle(selected),
                          ),
                        ),
                        SizedBox(
                          width: 600,
                          height: 900,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(90, 56, 90, 40),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const LoginEyebrow('گام سوم'),
                                const LoginPaneTitle('انتخاب نقش'),
                                const LoginPaneSub(
                                  'نقش مورد نظر خود را انتخاب کنید.',
                                ),
                                const SizedBox(height: 24),
                                _searchField(),
                                if (selected != null) ...[
                                  const SizedBox(height: 22),
                                  _roleCard(selected, roles),
                                ],
                                const SizedBox(height: 12),
                                Text(
                                  'با ↑ ↓ هم می‌توانید بچرخانید.',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    color: LoginTheme.of(context).muted,
                                  ),
                                ),
                                const Spacer(),
                                LoginHtmlPrimaryButton(
                                  label: 'ورود به پنل',
                                  onPressed: selected == null
                                      ? null
                                      : () => _handleRoleSelection(
                                            context,
                                            selected,
                                          ),
                                ),
                                LoginLinksRow(
                                  leading: 'خروج از حساب کاربری',
                                  onLeading: () {
                                    Provider.of<AuthProvider>(
                                      context,
                                      listen: false,
                                    ).logout();
                                    context.go('/authentication/signin');
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mobile(
    BuildContext context,
    List<RoleModel> roles,
    RoleModel? selected,
  ) {
    final theme = LoginTheme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LoginAdminHero(step: LoginVisualStep.role),
              const SizedBox(height: 8),
              _searchField(),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: roles.length,
                  itemBuilder: (context, i) {
                    final role = roles[i];
                    final sel = i == _index;
                    return InkWell(
                      onTap: () => setState(() => _index = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFEEF2F4)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 300),
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: sel ? 24 : 19,
                                      fontWeight: FontWeight.w900,
                                      color: sel
                                          ? theme.navy
                                          : const Color(0xFFB5C0C6),
                                    ),
                                    child: Text(role.name),
                                  ),
                                  if (sel) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      children: _roleTags(role).map((t) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.softFill,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            t,
                                            style: TextStyle(
                                              fontFamily: 'Vazirmatn',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: theme.primaryDark,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            AnimatedOpacity(
                              opacity: sel ? 1 : 0,
                              duration: const Duration(milliseconds: 300),
                              child: Icon(
                                Icons.arrow_back,
                                color: theme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              LoginHtmlPrimaryButton(
                label: 'ورود به پنل',
                inkStyle: true,
                showArrow: true,
                onPressed: selected == null
                    ? null
                    : () => _handleRoleSelection(context, selected),
              ),
              LoginLinksRow(
                leading: 'خروج از حساب کاربری',
                onLeading: () {
                  Provider.of<AuthProvider>(context, listen: false).logout();
                  context.go('/authentication/signin');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField() {
    final theme = LoginTheme.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: LoginBrandGradients.canvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: theme.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() {
                _query = v;
                _index = 0;
              }),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'جستجوی نقش، مرکز یا موسسه',
                hintStyle: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: theme.muted,
                ),
              ),
              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleCard(RoleModel role, List<RoleModel> roles) {
    final theme = LoginTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white,
        border: Border.all(color: theme.primary, width: 2),
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.logoB.withValues(alpha: 0.35),
            blurRadius: 40,
            offset: const Offset(0, 20),
            spreadRadius: -24,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.name,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: theme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: _roleTags(role).map((t) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.softFill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.primaryDark,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Column(
            children: [
              _navBtn(
                Icons.keyboard_arrow_up,
                () => setState(
                  () => _index = (_index - 1 + roles.length) % roles.length,
                ),
              ),
              const SizedBox(height: 6),
              _navBtn(
                Icons.keyboard_arrow_down,
                () => setState(() => _index = (_index + 1) % roles.length),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: LoginBrandGradients.canvas,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 36,
          height: 30,
          child: Icon(icon, size: 18, color: LoginBrandGradients.ink),
        ),
      ),
    );
  }

  void _handleRoleSelection(BuildContext context, RoleModel role) async {
    if (role.needsLocationSelection) {
      await _showLocationSelectionDialog(context, role);
      return;
    }
    await _proceedWithRole(context, role, role.centerId, role.regionId);
  }

  Future<void> _showLocationSelectionDialog(
    BuildContext context,
    RoleModel role,
  ) async {
    final theme = Theme.of(context);
    final items = role.hasMultipleCenters
        ? role.accessibleCenters
        : role.accessibleRegions;
    final isCenter = role.hasMultipleCenters;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isCenter ? 'انتخاب مرکز' : 'انتخاب موسسه'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final id = items[i];
              return ListTile(
                leading: Icon(
                  isCenter ? Icons.storefront_rounded : Icons.map_rounded,
                  color: theme.primaryColor,
                ),
                title: Text(isCenter ? 'مرکز $id' : 'موسسه $id'),
                onTap: () {
                  Navigator.pop(ctx);
                  _proceedWithRole(
                    context,
                    role,
                    isCenter ? id : -1,
                    isCenter ? -1 : id,
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
        ],
      ),
    );
  }

  Future<void> _proceedWithRole(
    BuildContext context,
    RoleModel role,
    int centerId,
    int regionId,
  ) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    authProvider.selectRole(role);

    final centerService = CenterService();
    final result = await centerService.setCenter(
      centerId: centerId,
      regionId: regionId,
    );

    if (result['success']) {
      final cid = result['center_id'] as int? ?? centerId;
      final rid = result['region_id'] as int? ?? regionId;
      centerProvider.setCenter(
        centerId: cid,
        regionId: rid,
        token: result['token'],
      );
      if (context.mounted) {
        try {
          await Provider.of<SidebarMenuProvider>(context, listen: false)
              .loadMenus(
            centerId: cid,
            regionId: rid,
            customerScope: false,
            force: true,
          );
        } catch (_) {}
      }
      if (context.mounted) {
        context.go('/dashboard');
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['error'] ?? 'خطا در انتخاب مرکز'),
            backgroundColor: AcnooAppColors.kError,
          ),
        );
      }
    }
  }
}
