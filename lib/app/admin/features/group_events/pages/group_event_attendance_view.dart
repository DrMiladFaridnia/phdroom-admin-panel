import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: AdminText.ts(AdminText.caption, FontWeight.w600, fg),
      ),
    );
  }
}

(Color, Color) _attendanceColors(String value) {
  switch (value) {
    case 'present':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'absent':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.border, AdminTokens.muted);
  }
}

(Color, Color) _regColors(String status) {
  switch (status) {
    case 'paid':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'reserved':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'cancelled':
      return (AdminTokens.border, AdminTokens.muted);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class GroupEventAttendanceView extends ConsumerStatefulWidget {
  const GroupEventAttendanceView({super.key, required this.eventId});

  final int eventId;

  @override
  ConsumerState<GroupEventAttendanceView> createState() =>
      _GroupEventAttendanceViewState();
}

class _GroupEventAttendanceViewState
    extends ConsumerState<GroupEventAttendanceView> {
  bool _loading = true;
  String _error = '';
  GroupEventData? _event;
  List<ClientSummary> _clients = const [];
  List<GroupRegistrationData> _regs = const [];
  final _searchCtrl = TextEditingController();
  final Set<int> _busyIds = {};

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

  Future<void> _load({bool soft = false}) async {
    setState(() {
      if (!soft || _event == null) {
        _loading = true;
      }
      _error = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final event = await ref.read(groupEventsRepositoryProvider).getEvent(
            widget.eventId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      var clients = <ClientSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _event = event;
        _clients = clients;
        _regs = event.registrations.where((r) => r.isActive).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری حضور ناموفق بود';
      });
    }
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) {
        return c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim();
      }
    }
    return 'مراجع';
  }

  List<GroupRegistrationData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _regs.where((r) {
      if (q.isEmpty) return true;
      final hay =
          '${_clientName(r.clientId)} ${GroupEventsStrings.statusLabel(r.status)} '
          '${GroupEventsStrings.attendanceLabel(r.attendance)}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _togglePresent(GroupRegistrationData reg, bool present) async {
    if (_busyIds.contains(reg.id)) return;
    final attendance = present ? 'present' : 'absent';
    setState(() => _busyIds.add(reg.id));
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final updated =
          await ref.read(groupEventsRepositoryProvider).setAttendance(
                reg.id,
                attendance: attendance,
                centerId: center.centerId,
                regionId: center.regionId,
              );
      if (!mounted) return;
      setState(() {
        _regs = [
          for (final r in _regs)
            if (r.id == reg.id) updated else r,
        ];
        _busyIds.remove(reg.id);
      });
      ToastService().showSuccess(
        context,
        present ? GroupEventsStrings.present : GroupEventsStrings.absent,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyIds.remove(reg.id));
      ToastService().showError(context, 'ثبت حضور ناموفق بود');
    }
  }

  Future<void> _attachOnline() async {
    setState(() => _loading = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final session =
          await ref.read(groupEventsRepositoryProvider).attachOnlineSession(
                widget.eventId,
                centerId: center.centerId,
                regionId: center.regionId,
              );
      if (!mounted) return;
      if (session.hasOnlineRoom) {
        ToastService().showSuccess(context, 'اتاق آنلاین متصل شد');
      } else {
        ToastService().showError(context, GroupEventsStrings.onlineNotConfigured);
      }
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ToastService().showError(context, GroupEventsStrings.onlineNotConfigured);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageGroupEventsProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز حضور گروهی را ندارید.')),
      );
    }
    final event = _event;
    final present = _regs.where((r) => r.attendance == 'present').length;
    final absent = _regs.where((r) => r.attendance == 'absent').length;
    final rows = _filtered;
    final title = (event?.title.trim().isNotEmpty ?? false)
        ? event!.title.trim()
        : GroupEventsStrings.attendanceTitle;

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _regs.isEmpty,
      emptyTitle: GroupEventsStrings.attendanceTitle,
      emptySubtitle: title,
      kpis: [
        AdminKpiData(
          label: 'حاضرین فعال',
          value: CommerceFormat.qty(_regs.length),
          icon: Icons.fact_check_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: GroupEventsStrings.present,
          value: CommerceFormat.qty(present),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: GroupEventsStrings.absent,
          value: CommerceFormat.qty(absent),
          icon: Icons.person_off_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminCellStyle(bold: true),
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام مراجع…',
            onChanged: (_) => setState(() {}),
            width: 240,
          ),
          if (event != null && event.isOnline)
            AdminButton(
              label: 'اتصال اتاق آنلاین',
              icon: Icons.videocam_outlined,
              onPressed: _attachOnline,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
        ],
      ),
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'نتیجه‌ای با این جستجو یافت نشد.',
                style: adminCellStyle(),
              ),
            )
          : Container(
              decoration: AdminTokens.surface(context),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = rows[i];
                  final isPresent = r.attendance == 'present';
                  final busy = _busyIds.contains(r.id);
                  final att = _attendanceColors(r.attendance);
                  final reg = _regColors(r.status);
                  return CheckboxListTile(
                    value: isPresent,
                    onChanged: busy ? null : (v) => _togglePresent(r, v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    title: Text(
                      _clientName(r.clientId),
                      style: adminCellStyle(bold: true),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Pill(
                            label: GroupEventsStrings.statusLabel(r.status),
                            bg: reg.$1,
                            fg: reg.$2,
                          ),
                          _Pill(
                            label: GroupEventsStrings.attendanceLabel(
                              r.attendance,
                            ),
                            bg: att.$1,
                            fg: att.$2,
                          ),
                        ],
                      ),
                    ),
                    secondary: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    activeColor: AdminTokens.green,
                  );
                },
              ),
            ),
    );
  }
}
