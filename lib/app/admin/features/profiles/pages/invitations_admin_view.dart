// Admin · invitations list + create/revoke dialog (Admin UI Kit).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/profiles_admin_dialogs.dart';

class InvitationsAdminView extends ConsumerStatefulWidget {
  const InvitationsAdminView({super.key});

  @override
  ConsumerState<InvitationsAdminView> createState() =>
      _InvitationsAdminViewState();
}

class _InvitationsAdminViewState extends ConsumerState<InvitationsAdminView> {
  bool _loading = true;
  String? _error;
  List<InvitationSummary> _items = const [];
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'همه';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(canManageInvitationsProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final list = await ref.read(profilesRepositoryProvider).listInvitations(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            profilesApiErrorMessage(e, fallback: 'خطا در دریافت دعوت‌نامه‌ها');
      });
    }
  }

  String _typeFa(String t) {
    switch (t) {
      case 'client':
        return 'مراجع';
      case 'provider':
        return 'متخصص';
      case 'staff':
        return 'کارمند';
      default:
        return t.isEmpty ? '—' : t;
    }
  }

  DateTime? _parseExpiry(String raw) => DateTime.tryParse(raw);

  String _expiryFa(String raw) {
    final dt = _parseExpiry(raw);
    return CommerceFormat.dateTime(dt);
  }

  bool _isExpired(InvitationSummary inv) {
    final dt = _parseExpiry(inv.expiresAt);
    if (dt == null) return false;
    return dt.toLocal().isBefore(DateTime.now());
  }

  bool _isConsumed(InvitationSummary inv) =>
      inv.maxUses > 0 && inv.usedCount >= inv.maxUses;

  bool _isValid(InvitationSummary inv) =>
      !inv.isRevoked && !_isExpired(inv) && !_isConsumed(inv);

  List<InvitationSummary> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((inv) {
      if (_typeFilter != 'همه' && inv.targetType != _typeFilter) return false;
      if (q.isEmpty) return true;
      return _typeFa(inv.targetType).contains(q) ||
          _expiryFa(inv.expiresAt).contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    final ok = await showCreateInvitationDialog(context);
    if (ok == true && mounted) await _load();
  }

  Future<void> _revoke(InvitationSummary inv) async {
    if (inv.isRevoked) return;
    final result = await showAdminConfirm(
      context,
      title: 'ابطال دعوت‌نامه',
      message: 'دعوت «${_typeFa(inv.targetType)}» باطل شود؟',
      confirmLabel: 'ابطال',
      danger: true,
      icon: Icons.block,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(profilesRepositoryProvider).revokeInvitation(
            inv.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'دعوت باطل شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        profilesApiErrorMessage(e, fallback: 'خطا در ابطال'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageInvitationsProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت دعوت‌نامه‌ها را ندارید.')),
      );
    }

    final rows = _filtered;
    final valid = _items.where(_isValid).length;
    final expired = _items.where(_isExpired).length;
    final consumed = _items.where(_isConsumed).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'دعوتی یافت نشد',
      emptySubtitle: 'هنوز دعوت‌نامه‌ای ساخته نشده است',
      kpis: [
        AdminKpiData(
          label: 'کل دعوت‌ها',
          value: CommerceFormat.qty(_items.length),
          icon: Icons.mail_outline,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'معتبر',
          value: CommerceFormat.qty(valid),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'منقضی',
          value: CommerceFormat.qty(expired),
          icon: Icons.timer_off_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'مصرف‌شده',
          value: CommerceFormat.qty(consumed),
          icon: Icons.done_all_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _typeFilter,
              items: const [
                ('همه', 'همه انواع'),
                ('client', 'مراجع'),
                ('provider', 'متخصص'),
                ('staff', 'کارمند'),
              ],
              onChanged: (v) => setState(() => _typeFilter = v ?? 'همه'),
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو…',
            onChanged: (_) => setState(() {}),
            width: 220,
          ),
          AdminButton(
            label: 'ساخت دعوت',
            icon: Icons.add_rounded,
            onPressed: _openCreate,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _typeFilter = 'همه');
              _load();
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('نوع', flex: 2),
          AdminColumn('انقضا', flex: 3),
          AdminColumn('مصرف', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final inv in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('نوع', _typeFa(inv.targetType)),
                AdminMobileField('انقضا', _expiryFa(inv.expiresAt)),
                AdminMobileField(
                  'مصرف',
                  '${CommerceFormat.qty(inv.usedCount)} از ${CommerceFormat.qty(inv.maxUses)}',
                ),
              ],
              cells: [
                Text(_typeFa(inv.targetType), style: adminCellStyle(bold: true)),
                Text(_expiryFa(inv.expiresAt), style: adminCellStyle()),
                Text(
                  '${CommerceFormat.qty(inv.usedCount)} / ${CommerceFormat.qty(inv.maxUses)}',
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: inv.isRevoked
                      ? 'CANCELLED'
                      : _isConsumed(inv)
                          ? 'USED'
                          : (_isExpired(inv) ? 'EXPIRED' : 'ACTIVE'),
                  label: inv.isRevoked
                      ? 'باطل'
                      : _isConsumed(inv)
                          ? 'مصرف‌شده'
                          : (_isExpired(inv) ? 'منقضی' : 'معتبر'),
                ),
                if (!inv.isRevoked)
                  AdminRowActionIcon(
                    icon: Icons.block,
                    tooltip: 'ابطال',
                    isDelete: true,
                    onTap: () => _revoke(inv),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
        ],
      ),
    );
  }
}
