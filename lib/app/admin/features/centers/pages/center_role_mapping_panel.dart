// نگاشت نقش‌های عملیاتی مرکز — الگوی UI مشابه
// regions/components/_org_workflow_setup_dialog.dart

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class CenterRoleMappingPanel extends ConsumerStatefulWidget {
  const CenterRoleMappingPanel({
    super.key,
    required this.canManage,
  });

  final bool canManage;

  @override
  ConsumerState<CenterRoleMappingPanel> createState() =>
      CenterRoleMappingPanelState();
}

class CenterRoleMappingPanelState
    extends ConsumerState<CenterRoleMappingPanel> {
  final RoleService _roleService = RoleService();

  bool _loading = true;
  bool _saving = false;
  bool _creatingRole = false;
  String? _error;
  List<CenterRoleMappingRow> _rows = const [];
  List<RoleModel> _roles = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(centersRepositoryProvider);
      final mappings = await repo.listRoleMappings(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final roleRes = await _roleService.getRoles(
        centerId: center.centerId,
        regionId: center.regionId,
        forCenterId: center.centerId,
        forRegionId: -1,
      );
      final roles = roleRes['success'] == true
          ? (roleRes['results'] as List<RoleModel>? ?? const <RoleModel>[])
          : const <RoleModel>[];
      if (!mounted) return;
      setState(() {
        _rows = mappings;
        _roles = roles;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(() {
        _loading = false;
        _error = msg.isNotEmpty ? msg : 'خطا در دریافت نگاشت نقش‌ها';
      });
    }
  }

  Future<void> _refreshRoles() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final roleRes = await _roleService.getRoles(
        centerId: center.centerId,
        regionId: center.regionId,
        forCenterId: center.centerId,
        forRegionId: -1,
      );
      if (!mounted) return;
      if (roleRes['success'] == true) {
        setState(() {
          _roles =
              roleRes['results'] as List<RoleModel>? ?? const <RoleModel>[];
        });
      }
    } catch (e) {
      // Keep previous roles; surface API message so silent failures don't hide validation.
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      if (msg.isNotEmpty) {
        ToastService().showError(context, msg);
      }
    }
  }

  Future<void> _createRole(int rowIndex) async {
    if (!widget.canManage || _creatingRole) return;
    setState(() => _creatingRole = true);
    RoleModel? created;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final preset = _rows[rowIndex].operationalLabel;
      await showRoleFormDialog(
        context,
        presetName: preset,
        centerId: center.centerId,
        regionId: -1,
        scopeNote:
            'نقش در دامنهٔ همین مرکز ثبت می‌شود و می‌تواند به نقش عملیاتی '
            '«$preset» نگاشت شود.',
        onCreated: (r) => created = r,
      );
    } finally {
      if (mounted) setState(() => _creatingRole = false);
    }
    await _refreshRoles();
    if (created != null && mounted) {
      final row = _rows[rowIndex];
      final List<int> ids;
      if (_isMultiSlot(row)) {
        ids = [...row.effectiveRoleIds];
        if (!ids.contains(created!.id)) ids.add(created!.id);
      } else {
        ids = [created!.id];
      }
      _assignRoles(rowIndex, ids, fallback: created);
    }
  }

  bool _isMultiSlot(CenterRoleMappingRow row) =>
      row.allowMultiple || row.operationalCode == 'counselor';

  String _roleName(int id, {RoleModel? fallback}) {
    for (final role in _roles) {
      if (role.id == id) return role.name;
    }
    if (fallback != null && fallback.id == id) return fallback.name;
    return '';
  }

  void _assignRoles(int index, List<int> ids, {RoleModel? fallback}) {
    final names = [for (final id in ids) _roleName(id, fallback: fallback)];
    setState(() {
      _rows = [
        for (var j = 0; j < _rows.length; j++)
          if (j == index)
            _rows[j].copyWith(
              roleId: ids.isEmpty ? null : ids.first,
              roleName: names.isEmpty ? '' : names.first,
              roleIds: List<int>.from(ids),
              roleNames: names,
            )
          else
            _rows[j],
      ];
    });
  }

  void _clearRow(int index) {
    final current = _rows[index];
    setState(() {
      _rows = [
        for (var j = 0; j < _rows.length; j++)
          if (j == index)
            CenterRoleMappingRow(
              operationalCode: current.operationalCode,
              operationalLabel: current.operationalLabel,
              allowMultiple: current.allowMultiple,
            )
          else
            _rows[j],
      ];
    });
  }

  Future<bool> save() async {
    if (!widget.canManage || _saving) return false;
    setState(() => _saving = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(centersRepositoryProvider).putRoleMappings(
            _rows,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return false;
      setState(() {
        _rows = rows;
        _saving = false;
      });
      ToastService().showSuccess(context, 'نگاشت نقش‌ها ذخیره شد');
      return true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _saving = false);
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : 'ذخیره نگاشت نقش‌ها ناموفق بود',
      );
      return false;
    }
  }

  bool get saving => _saving;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }
    if (_error != null && _error!.isNotEmpty) {
      return Column(
        children: [
          AdminEmptyState(
            title: 'بارگذاری ناموفق',
            subtitle: _error!,
            icon: Icons.error_outline,
          ),
          const SizedBox(height: 12),
          AdminButton(label: 'تلاش مجدد', onPressed: _load),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: AdminTokens.surface(context, softFill: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_tree_rounded,
                  size: 20,
                  color: context.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CentersStrings.tabRoleMapping,
                      style: AdminText.header,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CentersStrings.roleMappingHelp,
                      style: AdminText.headerHelp,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(
            height: 1,
            color: context.outlineVariant.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          KitNotice(
            icon: Icons.info_outline_rounded,
            title: 'مشاور → ارائه‌دهندگان',
            message:
                'کاربرانی که نقش نگاشت‌شدهٔ «مشاور/ارائه‌دهنده» را بگیرند، خودکار '
                'در فهرست ارائه‌دهندگان مرکز ظاهر می‌شوند؛ دعوت جداگانه لازم نیست.',
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _MappingTile(
              row: _rows[i],
              roles: _roles,
              multi: _isMultiSlot(_rows[i]),
              enabled: widget.canManage && !_creatingRole,
              onRoles: (ids) => _assignRoles(i, ids),
              onClear: () => _clearRow(i),
              onCreateRole: () => _createRole(i),
            ),
          ],
        ],
      ),
    );
  }
}

class _MappingTile extends StatelessWidget {
  const _MappingTile({
    required this.row,
    required this.roles,
    required this.multi,
    required this.enabled,
    required this.onRoles,
    required this.onClear,
    required this.onCreateRole,
  });

  final CenterRoleMappingRow row;
  final List<RoleModel> roles;
  final bool multi;
  final bool enabled;
  final ValueChanged<List<int>> onRoles;
  final VoidCallback onClear;
  final VoidCallback onCreateRole;

  int? get _singleValue {
    final id = row.effectiveRoleIds.length == 1
        ? row.effectiveRoleIds.first
        : row.roleId;
    if (id == null || !roles.any((r) => r.id == id)) return null;
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final selected = row.effectiveRoleIds.toSet();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            row.operationalLabel,
            style: AdminText.ts(
              AdminText.cardTitle,
              FontWeight.w700,
              context.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'کد عملیاتی: ${row.operationalCode}',
            style: AdminText.headerHelp,
          ),
          const SizedBox(height: 10),
          if (multi) ...[
            Text('نقش‌های مرکز', style: AdminText.headerHelp),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in roles)
                  FilterChip(
                    label: Text(role.name),
                    selected: selected.contains(role.id),
                    onSelected: enabled
                        ? (sel) {
                            final next = [...row.effectiveRoleIds];
                            if (sel) {
                              if (!next.contains(role.id)) next.add(role.id);
                            } else {
                              next.remove(role.id);
                            }
                            onRoles(next);
                          }
                        : null,
                    selectedColor: AdminTokens.bluePale,
                    checkmarkColor: AdminTokens.blue,
                    labelStyle: AdminText.ts(
                      12,
                      FontWeight.w600,
                      selected.contains(role.id)
                          ? AdminTokens.blue
                          : AdminTokens.ink,
                    ),
                    side: BorderSide(
                      color: selected.contains(role.id)
                          ? AdminTokens.blue.withValues(alpha: 0.45)
                          : AdminTokens.border,
                    ),
                    backgroundColor: AdminTokens.card,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: enabled ? onCreateRole : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(CentersStrings.addRole),
                ),
                if (selected.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'پاک کردن',
                    onPressed: enabled ? onClear : null,
                    icon: const Icon(Icons.clear_rounded),
                  ),
                ],
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const KitFieldLabel('نقش مرکز'),
                      IgnorePointer(
                        ignoring: !enabled,
                        child: Opacity(
                          opacity: enabled ? 1 : 0.45,
                          child: AdminDropdown<int?>(
                            value: _singleValue,
                            items: [
                              (null, '— انتخاب نشده —'),
                              for (final r in roles) (r.id, r.name),
                            ],
                            onChanged: (id) {
                              if (!enabled) return;
                              onRoles(id == null ? const <int>[] : [id]);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: enabled ? onCreateRole : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(CentersStrings.addRole),
                ),
                if (selected.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'پاک کردن',
                    onPressed: enabled ? onClear : null,
                    icon: const Icon(Icons.clear_rounded),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
