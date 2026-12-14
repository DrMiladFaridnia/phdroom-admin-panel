import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:online_meetings/online_meetings.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _omJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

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

(Color, Color) _waitColors(String status) {
  switch (status) {
    case 'approved':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'denied':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.orangePale, AdminTokens.orange);
  }
}

class OnlineMeetingWaitingView extends ConsumerStatefulWidget {
  const OnlineMeetingWaitingView({super.key, required this.roomId});

  final int roomId;

  @override
  ConsumerState<OnlineMeetingWaitingView> createState() =>
      _OnlineMeetingWaitingViewState();
}

class _OnlineMeetingWaitingViewState
    extends ConsumerState<OnlineMeetingWaitingView> {
  bool _loading = true;
  String? _error;
  List<OnlineAttendanceData> _waiting = const [];
  OnlineRoomData? _room;
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];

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
      final data = await ref.read(onlineMeetingsRepositoryProvider).listWaiting(
            widget.roomId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      var clients = <ClientSummary>[];
      var providers = <ProviderSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _room = data.room;
        _waiting = data.waiting;
        _clients = clients;
        _providers = providers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دریافت اتاق انتظار ناموفق بود';
      });
    }
  }

  String _personName(OnlineAttendanceData row) {
    if (row.role == 'specialist') {
      final id = row.userId;
      if (id != null) {
        for (final provider in _providers) {
          if (provider.id == id && provider.fullName.trim().isNotEmpty) {
            return provider.fullName.trim();
          }
        }
      }
      return 'متخصص';
    }
    for (final id in [row.customerId, row.userId]) {
      if (id == null || id <= 0) continue;
      for (final client in _clients) {
        if ((client.clientId == id || client.id == id) &&
            client.fullName.trim().isNotEmpty) {
          return client.fullName.trim();
        }
      }
    }
    return OnlineMeetingsStrings.roleLabel(row.role);
  }

  Future<void> _decide(OnlineAttendanceData row, bool approve) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(onlineMeetingsRepositoryProvider).approveWaiting(
            widget.roomId,
            attendanceId: row.id,
            approve: approve,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        approve ? OnlineMeetingsStrings.approve : OnlineMeetingsStrings.deny,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'به‌روزرسانی انتظار ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = ref.watch(canCreateOnlineMeetingsProvider);
    if (!canCreate) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت اتاق انتظار را ندارید.')),
      );
    }
    final room = _room;
    final pending = _waiting.where((r) => r.isPending).length;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _waiting.isEmpty,
      emptyTitle: OnlineMeetingsStrings.emptyWaiting,
      emptySubtitle: OnlineMeetingsStrings.waitingTitle,
      kpis: [
        AdminKpiData(
          label: OnlineMeetingsStrings.waitingTitle,
          value: CommerceFormat.qty(_waiting.length),
          icon: Icons.hourglass_top_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'در انتظار تأیید',
          value: CommerceFormat.qty(pending),
          icon: Icons.pending_actions_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'وضعیت اتاق',
          value: room == null
              ? '—'
              : OnlineMeetingsStrings.statusLabel(room.status),
          icon: Icons.meeting_room_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          if (room != null)
            Flexible(
              child: Text(
                '${OnlineMeetingsStrings.statusLabel(room.status)}'
                '${room.startedAt == null ? '' : ' · ${_omJalali(room.startedAt)}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
            ),
          AdminButton(
            label: 'بروزرسانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
        ],
      ),
      child: AdminTableBox(
        minRowWidth: 860,
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('نقش', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('ورود', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final row in _waiting)
            AdminRowData(
              mobile: [
                AdminMobileField('نام', _personName(row)),
                AdminMobileField(
                  'نقش',
                  OnlineMeetingsStrings.roleLabel(row.role),
                ),
                AdminMobileField(
                  'وضعیت',
                  OnlineMeetingsStrings.waitingLabel(row.waitingStatus),
                ),
                AdminMobileField('ورود', _omJalali(row.joinedAt)),
              ],
              cells: [
                Text(_personName(row), style: adminCellStyle(bold: true)),
                Text(
                  OnlineMeetingsStrings.roleLabel(row.role),
                  style: adminCellStyle(),
                ),
                _Pill(
                  label: OnlineMeetingsStrings.waitingLabel(row.waitingStatus),
                  bg: _waitColors(row.waitingStatus).$1,
                  fg: _waitColors(row.waitingStatus).$2,
                ),
                Text(_omJalali(row.joinedAt), style: adminCellStyle()),
                Wrap(
                  spacing: 2,
                  alignment: WrapAlignment.center,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.check_rounded,
                      tooltip: OnlineMeetingsStrings.approve,
                      onTap: () => _decide(row, true),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.close_rounded,
                      tooltip: OnlineMeetingsStrings.deny,
                      isDelete: true,
                      onTap: () => _decide(row, false),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
