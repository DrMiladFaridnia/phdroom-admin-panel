// دیالوگ «نگاشت نقش‌های مرکز» — الگوی UI مستقیماً از
// regions/components/_org_workflow_setup_dialog.dart.

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';

/// Opens the center operational-role mapping dialog (safe close while busy).
Future<bool?> showCenterRoleMappingDialog(
  BuildContext context, {
  bool canManage = true,
}) {
  final stateKey = GlobalKey<_CenterRoleMappingBodyState>();
  final busy = ValueNotifier<bool>(false);

  void cancel() {
    if (busy.value) return;
    Navigator.of(context, rootNavigator: true).pop(false);
  }

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.roleMappingDialogTitle,
    subtitle: CentersStrings.roleMappingDialogSubtitle,
    icon: Icons.account_tree_rounded,
    width: 780,
    height: 660,
    onClose: cancel,
    body: _CenterRoleMappingBody(
      key: stateKey,
      busy: busy,
      canManage: canManage,
    ),
    actions: [
      KitSecondaryButton(label: 'انصراف', onPressed: cancel),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره نگاشت',
        enabled: canManage,
        onPressed: canManage ? () => stateKey.currentState?.submit() : null,
      ),
    ],
  );
}

class _CenterRoleMappingBody extends ConsumerStatefulWidget {
  const _CenterRoleMappingBody({
    super.key,
    required this.busy,
    required this.canManage,
  });

  final ValueNotifier<bool> busy;
  final bool canManage;

  @override
  ConsumerState<_CenterRoleMappingBody> createState() =>
      _CenterRoleMappingBodyState();
}

class _CenterRoleMappingBodyState
    extends ConsumerState<_CenterRoleMappingBody> {
  final RoleService _roleService = RoleService();

  List<CenterRoleMappingRow> _rows = const [];
  List<RoleModel> _roles = const [];
  bool _loading = true;
  String _error = '';
  bool _creatingRole = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final mappings =
          await ref.read(centersRepositoryProvider).listRoleMappings(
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
    } catch (_) {
      // keep previous dropdown list
    }
  }

  Future<void> _createRole(int rowIndex) async {
    if (!widget.canManage || _creatingRole || widget.busy.value) return;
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

  Future<void> submit() async {
    if (!widget.canManage || widget.busy.value) return;
    widget.busy.value = true;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(centersRepositoryProvider).putRoleMappings(
            _rows,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() => _rows = rows);
      ToastService().showSuccess(context, 'نگاشت نقش‌ها ذخیره شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : 'ذخیره نگاشت نقش‌ها ناموفق بود',
      );
    } finally {
      if (mounted) widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            CentersStrings.roleMappingHelp,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: DialogKit.muted,
            ),
          ),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KitNotice(
              icon: Icons.error_outline_rounded,
              title: 'بارگذاری ناموفق',
              message: _error,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: KitNotice(
            icon: Icons.info_outline_rounded,
            title: 'مشاور → ارائه‌دهندگان',
            message:
                'کاربرانی که نقش نگاشت‌شدهٔ «مشاور/ارائه‌دهنده» را بگیرند، '
                'خودکار در فهرست ارائه‌دهندگان مرکز ظاهر می‌شوند؛ دعوت جداگانه '
                'لازم نیست.',
          ),
        ),
        if (_error.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AdminButton(label: 'تلاش مجدد', onPressed: _load),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            children: [
              for (var i = 0; i < _rows.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _MappingStepTile(
                  index: i,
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
        ),
      ],
    );
  }
}

class _MappingStepTile extends StatelessWidget {
  const _MappingStepTile({
    required this.index,
    required this.row,
    required this.roles,
    required this.multi,
    required this.enabled,
    required this.onRoles,
    required this.onClear,
    required this.onCreateRole,
  });

  final int index;
  final CenterRoleMappingRow row;
  final List<RoleModel> roles;
  final bool multi;
  final bool enabled;
  final ValueChanged<List<int>> onRoles;
  final VoidCallback onClear;
  final VoidCallback onCreateRole;

  int get _singleValue {
    final id = row.effectiveRoleIds.length == 1
        ? row.effectiveRoleIds.first
        : row.roleId;
    if (id == null || !roles.any((r) => r.id == id)) return 0;
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final selected = row.effectiveRoleIds.toSet();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  DialogKit.fa(index + 1),
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DialogKit.muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  row.operationalLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.optionTitleSize,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ),
              Text(
                row.operationalCode,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11.5,
                  color: DialogKit.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (multi) ...[
            const Text(
              'نقش‌های مرکز',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in roles)
                  FilterChip(
                    label: Text(
                      role.name,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected.contains(role.id)
                            ? DialogKit.noticeText
                            : DialogKit.labelDark,
                      ),
                    ),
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
                    selectedColor: DialogKit.noticeBg,
                    checkmarkColor: DialogKit.noticeText,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected.contains(role.id)
                          ? DialogKit.noticeBorder
                          : DialogKit.cardBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(DialogKit.fieldRadius),
                    ),
                  ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: CentersStrings.addRole,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  color: DialogKit.toggleOn,
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled ? onCreateRole : null,
                ),
                if (selected.isNotEmpty)
                  IconButton(
                    tooltip: 'پاک کردن',
                    icon: const Icon(Icons.clear_rounded),
                    visualDensity: VisualDensity.compact,
                    onPressed: enabled ? onClear : null,
                  ),
              ],
            ),
          ] else
            Row(
              children: [
                const SizedBox(
                  width: 96,
                  child: Text(
                    'نقش مرکز',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: DialogKit.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: AdminDropdown<int>(
                    value: _singleValue,
                    items: [
                      const (0, '— انتخاب نشده —'),
                      for (final r in roles) (r.id, r.name),
                    ],
                    onChanged: (v) {
                      if (!enabled) return;
                      onRoles(v == null || v == 0 ? const <int>[] : [v]);
                    },
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: CentersStrings.addRole,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  color: DialogKit.toggleOn,
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled ? onCreateRole : null,
                ),
                if (selected.isNotEmpty)
                  IconButton(
                    tooltip: 'پاک کردن',
                    icon: const Icon(Icons.clear_rounded),
                    visualDensity: VisualDensity.compact,
                    onPressed: enabled ? onClear : null,
                  ),
              ],
            ),
          if (roles.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                'این مرکز هنوز نقشی ندارد؛ با دکمهٔ ‎+ نقش تازه یک نقش بسازید '
                'تا خودکار روی همین جایگاه بنشیند.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11.5,
                  color: DialogKit.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
