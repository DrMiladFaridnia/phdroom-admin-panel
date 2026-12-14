// مدیریت دسترسی نقش
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/role_menu_access_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/role_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/menu_permission_table.dart';

class RoleAccessDetailView extends StatefulWidget {
  final int roleId;
  const RoleAccessDetailView({super.key, required this.roleId});

  @override
  State<RoleAccessDetailView> createState() => _RoleAccessDetailViewState();
}

class _RoleAccessDetailViewState extends State<RoleAccessDetailView> {
  final _search = TextEditingController();

  bool _disposed = false;
  bool _ready = false;
  RoleModel? _role;
  String _query = '';
  String _lens = 'همه'; // همه | کامل | ناقص | خالی
  late PermissionCacheProvider _perms;

  bool get _canView =>
      _perms.isLoaded && _perms.canView('/access/roles');
  bool get _canMutate =>
      _perms.isLoaded &&
      (_perms.canEdit('/access/roles') || _perms.canAdd('/access/roles'));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && mounted && !_ready) {
        _ready = true;
        _load();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _perms = PermissionCacheProvider.of(context);
    if (!_perms.isLoaded) {
      final c = context.read<CenterProvider>();
      _perms.loadPermissions(centerId: c.centerId, regionId: c.regionId);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_disposed || !mounted) return;
    final roles = context.read<RoleProvider>();
    final center = context.read<CenterProvider>();
    final access = context.read<RoleMenuAccessProvider>();

    final match = roles.roles.where((r) => r.id == widget.roleId);
    _role = match.isNotEmpty ? match.first : null;

    final seed = _role ??
        RoleModel(
          id: widget.roleId,
          name: '',
          code: '',
          isActive: true,
          centerId: center.centerId,
          regionId: center.regionId,
          setCenter: false,
          createdAt: DateTime.now(),
        );

    await access.selectRole(
      role: seed,
      centerId: center.centerId,
      regionId: center.regionId,
    );

    if (_disposed || !mounted) return;

    // نام واقعی نقش را از پاسخ سرور یا لیست نقش‌ها بگیر
    final fromAccess = access.selectedRole ?? access.accessData?.selectedRole;
    if (fromAccess != null && fromAccess.name.trim().isNotEmpty) {
      _role = fromAccess;
    } else if (_role == null || _role!.name.trim().isEmpty) {
      _role = fromAccess ?? _role;
    }
    if (mounted) setState(() {});
  }

  String get _roleTitle {
    final n = _role?.name.trim();
    if (n != null && n.isNotEmpty) return n;
    final access = context.read<RoleMenuAccessProvider>();
    final fromAccess =
        access.selectedRole?.name.trim() ??
        access.accessData?.selectedRole?.name.trim();
    if (fromAccess != null && fromAccess.isNotEmpty) return fromAccess;
    return 'نقش انتخاب‌شده';
  }

  Future<void> _save() async {
    final access = context.read<RoleMenuAccessProvider>();
    final center = context.read<CenterProvider>();
    if (access.selectedRole == null) return;
    final ok = await access.saveAccess(
      centerId: center.centerId,
      regionId: center.regionId,
    );
    if (_disposed || !mounted) return;
    if (ok) {
      // Refresh granted action codes for ActionGate / hostActionChecker.
      await _perms.reloadPermissions(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (_disposed || !mounted) return;
      ToastService().showSuccessGlobal(
        access.successMessage ?? 'دسترسی‌ها ذخیره شد',
      );
    } else {
      ToastService().showErrorGlobal(access.error ?? 'خطا در ذخیره');
    }
  }

  void _back() {
    context.read<RoleMenuAccessProvider>().resetSilent();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/access/roles');
    }
  }

  void _selectAll() {
    final p = context.read<RoleMenuAccessProvider>();
    final data = p.accessData;
    if (data == null) return;
    for (final m in data.flatMenus) {
      m.canView = m.canAdd = m.canEdit = m.canDelete = true;
    }
    if (data.cardMenus != null) {
      for (final list in data.cardMenus!.values) {
        for (final m in list) {
          m.canView = m.canAdd = m.canEdit = m.canDelete = true;
        }
      }
    }
    for (final a in data.actions) {
      a.canView = true;
    }
    p.selectAllCards(true);
    ToastService().showSuccessGlobal('همه دسترسی‌ها انتخاب شدند');
  }

  Future<void> _reset() async {
    final r = await showAdminConfirm(
      context,
      title: 'بازنشانی دسترسی‌ها',
      message:
          'همه دسترسی‌های این نقش پاک می‌شوند. تا قبل از ذخیره قابل برگشت است.',
      confirmLabel: 'بازنشانی',
      danger: true,
      icon: Icons.refresh_rounded,
    );
    if (_disposed || !mounted || !r.confirmed) return;
    context.read<RoleMenuAccessProvider>().resetAllPermissions();
    ToastService().showSuccessGlobal('دسترسی‌ها بازنشانی شد');
  }

  List<MenuPermissionItem> _filter(List<MenuPermissionItem> menus) {
    var list = menus;
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (m) =>
                m.title.toLowerCase().contains(q) ||
                m.url.toLowerCase().contains(q),
          )
          .toList();
    }
    int g(MenuPermissionItem m) =>
        (m.canView ? 1 : 0) +
        (m.canAdd ? 1 : 0) +
        (m.canEdit ? 1 : 0) +
        (m.canDelete ? 1 : 0);
    switch (_lens) {
      case 'کامل':
        return list.where((m) => g(m) == 4).toList();
      case 'ناقص':
        return list.where((m) => g(m) > 0 && g(m) < 4).toList();
      case 'خالی':
        return list.where((m) => g(m) == 0).toList();
      default:
        return list;
    }
  }

  List<MenuPermissionItem> _allMenus(RoleMenuAccessResponse d) {
    if (d.flatMenus.isNotEmpty) return d.flatMenus;
    if (d.cardMenus == null) return const [];
    return d.cardMenus!.values.expand((e) => e).toList();
  }

  @override
  Widget build(BuildContext context) {
    // تیکِ دسترسی‌ها جدا از هویتِ آبجکت است؛ toggle همان لیست را درجا عوض می‌کند.
    final snap = context.select<RoleMenuAccessProvider, _AccessSnap>(
      _readAccessSnap,
    );
    final access = context.read<RoleMenuAccessProvider>();

    if (_perms.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_perms.isLoaded || !_canView) {
      return Scaffold(
        body: Center(
          child: Text(
            !_perms.isLoaded
                ? 'دسترسی‌ها بارگذاری نشد'
                : 'اجازهٔ مشاهده این بخش را ندارید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              color: context.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final data = snap.data;
    final isColleague = data != null &&
        data.selectedRole?.setCenter == true &&
        data.listType != 'menus';
    // ویژگی‌ها / زیر‌اقدام‌ها فقط در تابان (نه مناطق، مراکز، موسسه‌ها)
    final showFeatures = isTabanCenter(
      context.watch<CenterProvider>().centerId,
    );
    final featureActions = showFeatures && data != null
        ? data.actions
        : const <MenuPermissionItem>[];
    final menus = data == null ? const <MenuPermissionItem>[] : _allMenus(data);
    final slots = menus.length * 4;
    final granted = menus.fold<int>(
      0,
      (s, m) =>
          s +
          (m.canView ? 1 : 0) +
          (m.canAdd ? 1 : 0) +
          (m.canEdit ? 1 : 0) +
          (m.canDelete ? 1 : 0),
    );
    final ratio = slots == 0 ? 0.0 : granted / slots;
    final isMobile = MediaQuery.sizeOf(context).width < 860;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: snap.loading && data == null
            ? const Center(child: CircularProgressIndicator())
            : data == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snap.error ?? 'داده‌ای نیست',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: context.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
                  ],
                ),
              )
            : isMobile
                  ? _MobileObservatory(
                      roleTitle: _roleTitle,
                      ratio: ratio,
                      granted: granted,
                      slots: slots,
                      search: _search,
                      query: _query,
                      lens: _lens,
                      onQuery: (v) => setState(() => _query = v),
                      onLens: (v) => setState(() => _lens = v),
                      canMutate: _canMutate,
                      saving: snap.saving,
                      onSave: _save,
                      onSelectAll: _selectAll,
                      onReset: _reset,
                      child: _MenusWithActions(
                        shrinkWrap: true,
                        actions: featureActions,
                        canMutate: _canMutate,
                        onToggleAction: (id, v) =>
                            access.toggleActionAllowed(actionId: id, value: v),
                        menusChild: isColleague
                            ? _ColleaguePortals(
                                provider: access,
                                data: data,
                                filter: _filter,
                                canMutate: _canMutate,
                                onConfirmToggle: _confirmCard,
                                shrinkWrap: true,
                                actionsByMenuId:
                                    _actionsByMenuId(featureActions),
                                onToggleAction: (id, v) => access
                                    .toggleActionAllowed(
                                  actionId: id,
                                  value: v,
                                ),
                              )
                            : MenuPermissionTable(
                                menus: _filter(data.flatMenus),
                                readOnly: !_canMutate,
                                actionsByMenuId:
                                    _actionsByMenuId(featureActions),
                                onToggleAction: _canMutate
                                    ? (id, v) => access.toggleActionAllowed(
                                          actionId: id,
                                          value: v,
                                        )
                                    : null,
                                onPermissionChanged: (id, p, v) =>
                                    access.toggleFlatMenuPermission(
                                  menuId: id,
                                  permission: p,
                                  value: v,
                                ),
                                onToggleAll: _canMutate
                                    ? (p, v) {
                                        for (final m
                                            in _filter(data.flatMenus)) {
                                          access.toggleFlatMenuPermission(
                                            menuId: m.menuId,
                                            permission: p,
                                            value: v,
                                          );
                                        }
                                      }
                                    : null,
                              ),
                      ),
                    )
                  : _DesktopObservatory(
                      roleTitle: _roleTitle,
                      role: _role ?? data.selectedRole,
                      ratio: ratio,
                      granted: granted,
                      slots: slots,
                      search: _search,
                      query: _query,
                      lens: _lens,
                      onQuery: (v) => setState(() => _query = v),
                      onLens: (v) => setState(() => _lens = v),
                      onBack: _back,
                      canMutate: _canMutate,
                      saving: snap.saving,
                      onSave: _save,
                      onSelectAll: _selectAll,
                      onReset: _reset,
                      listTypeLabel: data.listTypePluralLabel,
                      isColleague: isColleague,
                      showFeatures: showFeatures,
                      child: _MenusWithActions(
                        shrinkWrap: false,
                        actions: featureActions,
                        canMutate: _canMutate,
                        onToggleAction: (id, v) =>
                            access.toggleActionAllowed(actionId: id, value: v),
                        menusChild: isColleague
                            ? _ColleaguePortals(
                                provider: access,
                                data: data,
                                filter: _filter,
                                canMutate: _canMutate,
                                onConfirmToggle: _confirmCard,
                                actionsByMenuId:
                                    _actionsByMenuId(featureActions),
                                onToggleAction: (id, v) => access
                                    .toggleActionAllowed(
                                  actionId: id,
                                  value: v,
                                ),
                              )
                            : MenuPermissionTable(
                                menus: _filter(data.flatMenus),
                                readOnly: !_canMutate,
                                actionsByMenuId:
                                    _actionsByMenuId(featureActions),
                                onToggleAction: _canMutate
                                    ? (id, v) => access.toggleActionAllowed(
                                          actionId: id,
                                          value: v,
                                        )
                                    : null,
                                onPermissionChanged: (id, p, v) =>
                                    access.toggleFlatMenuPermission(
                                  menuId: id,
                                  permission: p,
                                  value: v,
                                ),
                                onToggleAll: _canMutate
                                    ? (p, v) {
                                        for (final m
                                            in _filter(data.flatMenus)) {
                                          access.toggleFlatMenuPermission(
                                            menuId: m.menuId,
                                            permission: p,
                                            value: v,
                                          );
                                        }
                                      }
                                    : null,
                              ),
                      ),
                    ),
      ),
    );
  }

  Future<void> _confirmCard(String title, VoidCallback onYes) async {
    final r = await showAdminConfirm(
      context,
      title: 'تغییر وضعیت انتخاب',
      message: 'وضعیت انتخاب «$title» عوض شود؟',
      confirmLabel: 'تغییر وضعیت',
      icon: Icons.swap_horiz_rounded,
    );
    if (_disposed || !mounted) return;
    if (r.confirmed) onYes();
  }
}


class _MenusWithActions extends StatelessWidget {
  const _MenusWithActions({
    required this.menusChild,
    required this.actions,
    required this.canMutate,
    required this.onToggleAction,
    required this.shrinkWrap,
  });

  final Widget menusChild;
  final List<MenuPermissionItem> actions;
  final bool canMutate;
  final void Function(int actionId, bool value) onToggleAction;
  final bool shrinkWrap;

  /// One row per AccessAction code (same grant may nest under many menus).
  List<MenuPermissionItem> get _uniqueActions {
    final seen = <int>{};
    final out = <MenuPermissionItem>[];
    for (final a in actions) {
      if (!seen.add(a.menuId)) continue;
      out.add(a);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final unique = _uniqueActions;
    if (unique.isEmpty) return menusChild;

    final actionsSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
          child: Row(
            children: [
              Text(
                'مجوز ویژگی‌ها',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${unique.length} مورد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
          child: Text(
            'سوییچ‌های اجرایی مثل برنامه‌ریز خودکار، شیفت، رزرو و …',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: MenuPermissionTable(
            menus: unique,
            readOnly: !canMutate,
            onPermissionChanged: (id, permission, value) {
              if (permission == 'view') onToggleAction(id, value);
            },
            onToggleAll: canMutate
                ? (permission, value) {
                    if (permission != 'view') return;
                    for (final a in unique) {
                      onToggleAction(a.menuId, value);
                    }
                  }
                : null,
          ),
        ),
      ],
    );

    if (shrinkWrap) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'مجوز ویژگی‌ها',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'سوییچ‌های اجرایی مثل برنامه‌ریز خودکار، شیفت، رزرو و …',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          MenuPermissionTable(
            menus: unique,
            readOnly: !canMutate,
            onPermissionChanged: (id, permission, value) {
              if (permission == 'view') onToggleAction(id, value);
            },
            onToggleAll: canMutate
                ? (permission, value) {
                    if (permission != 'view') return;
                    for (final a in unique) {
                      onToggleAction(a.menuId, value);
                    }
                  }
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            'فهرست منوها',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          menusChild,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(flex: 2, child: actionsSection),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            'فهرست منوها',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(flex: 3, child: menusChild),
      ],
    );
  }
}

Map<int, List<MenuPermissionItem>> _actionsByMenuId(
  List<MenuPermissionItem> actions,
) {
  final map = <int, List<MenuPermissionItem>>{};
  for (final a in actions) {
    final mid = a.linkedMenuId;
    if (mid == null) continue;
    map.putIfAbsent(mid, () => []).add(a);
  }
  return map;
}

// ═══════════════════════════════════════════════════════════
// دسکتاپ
// ═══════════════════════════════════════════════════════════

class _DesktopObservatory extends StatelessWidget {
  const _DesktopObservatory({
    required this.roleTitle,
    required this.role,
    required this.ratio,
    required this.granted,
    required this.slots,
    required this.search,
    required this.query,
    required this.lens,
    required this.onQuery,
    required this.onLens,
    required this.onBack,
    required this.canMutate,
    required this.saving,
    required this.onSave,
    required this.onSelectAll,
    required this.onReset,
    required this.listTypeLabel,
    required this.isColleague,
    required this.showFeatures,
    required this.child,
  });

  final String roleTitle;
  final RoleModel? role;
  final double ratio;
  final int granted;
  final int slots;
  final TextEditingController search;
  final String query;
  final String lens;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onLens;
  final VoidCallback onBack;
  final bool canMutate;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onSelectAll;
  final VoidCallback onReset;
  final String listTypeLabel;
  final bool isColleague;
  final bool showFeatures;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 292,
            child: _CommandRail(
              roleTitle: roleTitle,
              role: role,
              ratio: ratio,
              granted: granted,
              slots: slots,
              search: search,
              onQuery: onQuery,
              lens: lens,
              onLens: onLens,
              onBack: onBack,
              canMutate: canMutate,
              saving: saving,
              onSave: onSave,
              onSelectAll: onSelectAll,
              onReset: onReset,
              listTypeLabel: listTypeLabel,
              isColleague: isColleague,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: context.cardBackground,
                border: Border.all(
                  color: context.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                    child: Row(
                      children: [
                        Text(
                          showFeatures ? 'منوها و ویژگی‌ها' : 'منوها',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: context.onSurface,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          query.isEmpty && lens == 'همه'
                              ? 'همه موارد'
                              : 'فیلتر فعال',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommandRail extends StatelessWidget {
  const _CommandRail({
    required this.roleTitle,
    required this.role,
    required this.ratio,
    required this.granted,
    required this.slots,
    required this.search,
    required this.onQuery,
    required this.lens,
    required this.onLens,
    required this.onBack,
    required this.canMutate,
    required this.saving,
    required this.onSave,
    required this.onSelectAll,
    required this.onReset,
    required this.listTypeLabel,
    required this.isColleague,
  });

  final String roleTitle;
  final RoleModel? role;
  final double ratio;
  final int granted;
  final int slots;
  final TextEditingController search;
  final ValueChanged<String> onQuery;
  final String lens;
  final ValueChanged<String> onLens;
  final VoidCallback onBack;
  final bool canMutate;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onSelectAll;
  final VoidCallback onReset;
  final String listTypeLabel;
  final bool isColleague;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: context.cardBackground,
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _GlassIconButton(
                    // در RTL با mirror درست به سمت عقب صفحه می‌رود
                    icon: Icons.arrow_back_rounded,
                    onTap: onBack,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'مدیریت دسترسی',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: context.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _CoverageOrb(
                ratio: ratio,
                label: roleTitle,
                detail:
                    '${CommerceFormat.qty(granted)} از ${CommerceFormat.qty(slots)}',
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MetaPill(
                    label: _roleType(role).$1,
                    color: _roleType(role).$2,
                  ),
                  _MetaPill(
                    label: (role?.isActive ?? true) ? 'فعال' : 'غیرفعال',
                    color: (role?.isActive ?? true)
                        ? const Color(0xFF0D9488)
                        : const Color(0xFFE11D48),
                  ),
                  if ((role?.code ?? '').isNotEmpty)
                    _MetaPill(
                      label: role!.code,
                      color: context.onSurfaceVariant,
                    ),
                  if (isColleague)
                    _MetaPill(label: listTypeLabel, color: context.info),
                ],
              ),
              const SizedBox(height: 18),
              _SearchCapsule(controller: search, onChanged: onQuery),
              const SizedBox(height: 12),
              Text(
                'فیلتر پوشش',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final l in const ['همه', 'کامل', 'ناقص', 'خالی'])
                    _LensChip(
                      label: l,
                      selected: lens == l,
                      onTap: () => onLens(l),
                    ),
                ],
              ),
              const Spacer(),
              if (canMutate) ...[
                _RailAction(
                  label: 'انتخاب همه',
                  icon: Icons.select_all_rounded,
                  tone: context.primary,
                  onTap: onSelectAll,
                ),
                const SizedBox(height: 8),
                _RailAction(
                  label: 'بازنشانی',
                  icon: Icons.refresh_rounded,
                  tone: const Color(0xFFE11D48),
                  outlined: true,
                  onTap: onReset,
                ),
                const SizedBox(height: 10),
                _RailAction(
                  label: saving ? 'در حال ذخیره…' : 'ذخیره دسترسی‌ها',
                  icon: Icons.save_rounded,
                  tone: context.primary,
                  filled: true,
                  onTap: saving ? null : onSave,
                ),
              ],
            ],
          ),
    );
  }

  static (String, Color) _roleType(RoleModel? role) {
    if (role?.setCenter == true) {
      return ('همکار', const Color(0xFF0D9488));
    }
    if (role?.isGlobal == true) {
      return ('سراسری', const Color(0xFF2563EB));
    }
    if (role?.isRegion == true) {
      return ('منطقه', const Color(0xFF7C3AED));
    }
    return ('مرکز', const Color(0xFFD97706));
  }
}

// ═══════════════════════════════════════════════════════════
// موبایل
// ═══════════════════════════════════════════════════════════

class _MobileObservatory extends StatelessWidget {
  const _MobileObservatory({
    required this.roleTitle,
    required this.ratio,
    required this.granted,
    required this.slots,
    required this.search,
    required this.query,
    required this.lens,
    required this.onQuery,
    required this.onLens,
    required this.canMutate,
    required this.saving,
    required this.onSave,
    required this.onSelectAll,
    required this.onReset,
    required this.child,
  });

  final String roleTitle;
  final double ratio;
  final int granted;
  final int slots;
  final TextEditingController search;
  final String query;
  final String lens;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onLens;
  final bool canMutate;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onSelectAll;
  final VoidCallback onReset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    // کل صفحه یک اسکرول واحد است تا هدر ثابت نماند و سطوح دسترسی کامل دیده شوند.
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      roleTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: _CoverageOrb(
                        ratio: ratio,
                        label: 'پوشش دسترسی',
                        detail:
                            '${CommerceFormat.qty(granted)} از ${CommerceFormat.qty(slots)}',
                        compact: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SearchCapsule(controller: search, onChanged: onQuery),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final l
                              in const ['همه', 'کامل', 'ناقص', 'خالی']) ...[
                            _LensChip(
                              label: l,
                              selected: lens == l,
                              onTap: () => onLens(l),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 110 + bottom),
              sliver: SliverToBoxAdapter(child: child),
            ),
          ],
        ),
        if (canMutate)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + bottom,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: context.cardBackground,
                border: Border.all(color: context.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: context.primary.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _DockBtn(
                    icon: Icons.select_all_rounded,
                    tip: 'انتخاب همه',
                    onTap: onSelectAll,
                  ),
                  const SizedBox(width: 6),
                  _DockBtn(
                    icon: Icons.refresh_rounded,
                    tip: 'بازنشانی',
                    danger: true,
                    onTap: onReset,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: saving ? null : onSave,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: Text(saving ? '…' : 'ذخیره'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DockBtn extends StatelessWidget {
  const _DockBtn({
    required this.icon,
    required this.tip,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tip,
      child: Material(
        color: (danger ? context.error : context.primary).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(
              icon,
              color: danger ? context.error : context.primary,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// بخش‌های همکار
// ═══════════════════════════════════════════════════════════

class _ColleaguePortals extends StatelessWidget {
  const _ColleaguePortals({
    required this.provider,
    required this.data,
    required this.filter,
    required this.canMutate,
    required this.onConfirmToggle,
    this.shrinkWrap = false,
    this.actionsByMenuId = const {},
    this.onToggleAction,
  });

  final RoleMenuAccessProvider provider;
  final RoleMenuAccessResponse data;
  final List<MenuPermissionItem> Function(List<MenuPermissionItem>) filter;
  final bool canMutate;
  final Future<void> Function(String title, VoidCallback onYes) onConfirmToggle;
  final bool shrinkWrap;
  final Map<int, List<MenuPermissionItem>> actionsByMenuId;
  final void Function(int actionId, bool value)? onToggleAction;

  @override
  Widget build(BuildContext context) {
    final regionSelf = data.listType == 'centers' && data.regionKey != null
        ? int.tryParse(data.regionKey!.replaceAll('region_self_', ''))
        : null;

    final portals = <_PortalSpec>[];

    if (data.listType == 'regions' &&
        data.cardMenus != null &&
        data.cardMenus!.containsKey(0)) {
      portals.add(
        _PortalSpec(
          id: 0,
          title: 'مدیریت کل',
          kind: 'global',
          menus: data.cardMenus![0] ?? [],
          selected: data.items.any((i) => i.id == 0 && i.selected),
        ),
      );
    }

    if (data.listType == 'centers' &&
        data.regionKey != null &&
        data.cardMenus != null) {
      final id = regionSelf ?? -1;
      portals.add(
        _PortalSpec(
          id: id,
          title: 'دسترسی‌های موسسه',
          kind: 'self',
          menus: data.cardMenus![id] ?? [],
          selected: data.items.any((i) => i.id == id && i.selected),
        ),
      );
    }

    for (final item in data.items.where(
      (i) => i.id != 0 && i.id != regionSelf,
    )) {
      portals.add(
        _PortalSpec(
          id: item.id,
          title: item.name,
          kind: 'normal',
          menus: data.cardMenus?[item.id] ?? [],
          selected: item.selected,
        ),
      );
    }

    return ListView.builder(
      itemCount: portals.length,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemBuilder: (context, i) {
        final p = portals[i];
        return _PortalWorld(
          spec: p,
          menus: filter(p.menus),
          canMutate: canMutate,
          actionsByMenuId: actionsByMenuId,
          onToggleAction: onToggleAction,
          onToggleSelection: () => onConfirmToggle(
            p.title,
            () => provider.toggleCardSelection(p.id),
          ),
          onPermissionChanged: (menuId, perm, value) {
            provider.toggleCardMenuPermission(
              cardId: p.id,
              menuId: menuId,
              permission: perm,
              value: value,
            );
          },
          onToggleAll: (perm, value) {
            for (final m in filter(p.menus)) {
              provider.toggleCardMenuPermission(
                cardId: p.id,
                menuId: m.menuId,
                permission: perm,
                value: value,
              );
            }
          },
          onAllInCard: (v) => provider.toggleAllPermissionsInCard(p.id, v),
        );
      },
    );
  }
}

class _PortalSpec {
  const _PortalSpec({
    required this.id,
    required this.title,
    required this.kind,
    required this.menus,
    required this.selected,
  });
  final int id;
  final String title;
  final String kind;
  final List<MenuPermissionItem> menus;
  final bool selected;
}

class _PortalWorld extends StatefulWidget {
  const _PortalWorld({
    required this.spec,
    required this.menus,
    required this.canMutate,
    required this.onToggleSelection,
    required this.onPermissionChanged,
    required this.onToggleAll,
    required this.onAllInCard,
    this.actionsByMenuId = const {},
    this.onToggleAction,
  });

  final _PortalSpec spec;
  final List<MenuPermissionItem> menus;
  final bool canMutate;
  final VoidCallback onToggleSelection;
  final void Function(int, String, bool) onPermissionChanged;
  final void Function(String, bool) onToggleAll;
  final void Function(bool) onAllInCard;
  final Map<int, List<MenuPermissionItem>> actionsByMenuId;
  final void Function(int actionId, bool value)? onToggleAction;

  @override
  State<_PortalWorld> createState() => _PortalWorldState();
}

class _PortalWorldState extends State<_PortalWorld> {
  bool open = false;

  Color get accent => switch (widget.spec.kind) {
        'global' => const Color(0xFFE11D48),
        'self' => const Color(0xFF2563EB),
        _ => context.primary,
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: widget.spec.selected ? 0.18 : 0.07),
            context.cardBackground,
          ],
        ),
        border: Border.all(
          color: widget.spec.selected
              ? accent.withValues(alpha: 0.6)
              : context.outlineVariant,
          width: widget.spec.selected ? 1.6 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: accent.withValues(alpha: 0.15),
              child: Icon(
                widget.spec.kind == 'global'
                    ? Icons.public_rounded
                    : widget.spec.kind == 'self'
                        ? Icons.apartment_rounded
                        : Icons.hub_rounded,
                color: accent,
              ),
            ),
            title: Text(
              widget.spec.title,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
            subtitle: Text(
              open ? 'باز است' : 'برای مشاهده منوها ضربه بزنید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: context.onSurfaceVariant,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.canMutate)
                  IconButton(
                    tooltip: widget.spec.selected ? 'لغو انتخاب' : 'انتخاب',
                    onPressed: widget.onToggleSelection,
                    icon: Icon(
                      widget.spec.selected
                          ? Icons.toggle_on_rounded
                          : Icons.toggle_off_rounded,
                      color: widget.spec.selected
                          ? const Color(0xFF0D9488)
                          : context.onSurfaceVariant,
                      size: 34,
                    ),
                  ),
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => open = !open);
                  },
                  icon: AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ),
              ],
            ),
            onTap: () => setState(() => open = !open),
          ),
          if (open) ...[
            const Divider(height: 1),
            if (widget.canMutate)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => widget.onAllInCard(true),
                        child: const Text('انتخاب همه'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => widget.onAllInCard(false),
                        child: const Text('پاک کردن'),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: MenuPermissionTable(
                menus: widget.menus,
                readOnly: !widget.canMutate,
                actionsByMenuId: widget.actionsByMenuId,
                onToggleAction: widget.canMutate
                    ? widget.onToggleAction
                    : null,
                onPermissionChanged: widget.onPermissionChanged,
                onToggleAll: widget.canMutate ? widget.onToggleAll : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// اجزای مشترک بصری
// ═══════════════════════════════════════════════════════════

class _CoverageOrb extends StatelessWidget {
  const _CoverageOrb({
    required this.ratio,
    required this.label,
    required this.detail,
    this.compact = false,
  });

  final double ratio;
  final String label;
  final String detail;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 148.0 : 168.0;
    final pct = (ratio * 100).round();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _OrbPainter(
              ratio: ratio,
              ring: context.primary,
              track: context.outlineVariant.withValues(alpha: 0.4),
              glow: context.brandSecondary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${NumberHelper.toPersian(pct)}٪',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: compact ? 28 : 34,
                  fontWeight: FontWeight.w900,
                  color: context.onSurface,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.onSurfaceVariant,
                ),
              ),
              Text(
                detail,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: context.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required this.ratio,
    required this.ring,
    required this.track,
    required this.glow,
  });

  final double ratio;
  final Color ring;
  final Color track;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 8;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = track
        ..strokeCap = StrokeCap.round,
    );
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = glow.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * ratio,
      false,
      glowPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * ratio,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          colors: [ring, glow, ring],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) =>
      old.ratio != ratio || old.ring != ring;
}

class _SearchCapsule extends StatelessWidget {
  const _SearchCapsule({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        color: context.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'جستجوی نام یا مسیر منو…',
        hintStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          color: context.onSurfaceVariant,
        ),
        prefixIcon: Icon(Icons.radar_rounded, color: context.primary),
        filled: true,
        fillColor: context.scaffoldBackground.withValues(alpha: 0.65),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.primary, width: 1.4),
        ),
      ),
    );
  }
}

class _LensChip extends StatelessWidget {
  const _LensChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected
                ? context.primary.withValues(alpha: 0.14)
                : context.cardBackground.withValues(alpha: 0.5),
            border: Border.all(
              color: selected ? context.primary : context.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? context.primary : context.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _RailAction extends StatelessWidget {
  const _RailAction({
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.filled = false,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final Color tone;
  final VoidCallback? onTap;
  final bool filled;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final bg = filled
        ? tone
        : outlined
            ? Colors.transparent
            : tone.withValues(alpha: 0.1);
    final fg = filled ? Colors.white : tone;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: outlined || !filled
                  ? tone.withValues(alpha: 0.4)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBackground.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: context.onSurface),
        ),
      ),
    );
  }
}

/// اسنپ‌شات برای `context.select`. برابری روی [tick] است، نه هویتِ
/// `accessData`، چون تغییر تیک دسترسی همان آبجکت را درجا عوض می‌کند.
class _AccessSnap {
  const _AccessSnap({
    required this.loading,
    required this.saving,
    required this.error,
    required this.data,
    required this.tick,
  });

  final bool loading;
  final bool saving;
  final String? error;
  final RoleMenuAccessResponse? data;
  final int tick;

  @override
  bool operator ==(Object other) =>
      other is _AccessSnap &&
      other.loading == loading &&
      other.saving == saving &&
      other.error == error &&
      other.tick == tick;

  @override
  int get hashCode => Object.hash(loading, saving, error, tick);
}

_AccessSnap _readAccessSnap(RoleMenuAccessProvider p) {
  final d = p.accessData;
  var tick = 0;
  if (d != null) {
    tick = Object.hash(tick, d.listType, d.flatMenus.length, d.items.length);
    for (final m in d.flatMenus) {
      tick = Object.hash(
        tick,
        m.menuId,
        m.canView,
        m.canAdd,
        m.canEdit,
        m.canDelete,
      );
    }
    for (final item in d.items) {
      tick = Object.hash(tick, item.id, item.selected);
    }
    final cards = d.cardMenus;
    if (cards != null) {
      for (final entry in cards.entries) {
        tick = Object.hash(tick, entry.key);
        for (final m in entry.value) {
          tick = Object.hash(
            tick,
            m.menuId,
            m.canView,
            m.canAdd,
            m.canEdit,
            m.canDelete,
          );
        }
      }
    }
  }
  return _AccessSnap(
    loading: p.isLoading,
    saving: p.isSaving,
    error: p.error,
    data: d,
    tick: tick,
  );
}

