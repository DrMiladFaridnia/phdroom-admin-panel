import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:online_meetings/online_meetings.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _omJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

class _LabeledRows extends StatelessWidget {
  const _LabeledRows({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 140,
                  child: Text(
                    label,
                    style: adminCellStyle(color: AdminTokens.muted),
                  ),
                ),
                Expanded(
                  child: Text(value, style: adminCellStyle(bold: true)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class OnlineMeetingStatusView extends ConsumerStatefulWidget {
  const OnlineMeetingStatusView({super.key, required this.roomId});

  final int roomId;

  @override
  ConsumerState<OnlineMeetingStatusView> createState() =>
      _OnlineMeetingStatusViewState();
}

class _OnlineMeetingStatusViewState
    extends ConsumerState<OnlineMeetingStatusView> {
  bool _loading = true;
  String? _error;
  OnlineRoomData? _room;
  ServiceSessionData? _session;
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
      final room = await ref.read(onlineMeetingsRepositoryProvider).getRoom(
            widget.roomId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      ServiceSessionData? session;
      if (room.sessionId > 0) {
        try {
          session = await ref.read(serviceSessionsRepositoryProvider).getSession(
                room.sessionId,
                centerId: center.centerId,
                regionId: center.regionId,
              );
        } catch (_) {
          session = null;
        }
      }
      var providers = <ProviderSummary>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _room = room;
        _session = session;
        _providers = providers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = OnlineMeetingsStrings.notConfigured;
      });
    }
  }

  String _providerName(int providerId) {
    if (providerId <= 0) return 'متخصص';
    for (final provider in _providers) {
      if (provider.id == providerId && provider.fullName.trim().isNotEmpty) {
        return provider.fullName.trim();
      }
    }
    return 'متخصص';
  }

  String _headline(OnlineRoomData room) {
    final who = _providerName(_session?.providerId ?? 0);
    final when = _omJalali(_session?.startAt ?? room.startedAt);
    if (when == '—') {
      return who == 'متخصص' ? OnlineMeetingsStrings.statusTitle : who;
    }
    if (who == 'متخصص') return when;
    return '$who · $when';
  }

  KpiTone _tone(String status) {
    switch (status) {
      case 'live':
        return KpiTone.green;
      case 'ended':
        return KpiTone.purple;
      default:
        return KpiTone.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canJoin = ref.watch(canJoinOnlineMeetingsProvider);
    if (!canJoin) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده وضعیت جلسه را ندارید.')),
      );
    }
    final room = _room;
    final session = _session;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && room == null,
      emptyTitle: OnlineMeetingsStrings.statusTitle,
      emptySubtitle: OnlineMeetingsStrings.notConfigured,
      kpis: [
        AdminKpiData(
          label: OnlineMeetingsStrings.statusTitle,
          value: room == null
              ? '—'
              : OnlineMeetingsStrings.statusLabel(room.status),
          icon: Icons.info_outline,
          tone: room == null ? KpiTone.blue : _tone(room.status),
        ),
        AdminKpiData(
          label: 'متخصص',
          value: _providerName(session?.providerId ?? 0),
          icon: Icons.person_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'زمان جلسه',
          value: _omJalali(session?.startAt ?? room?.startedAt),
          icon: Icons.schedule_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: room == null
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_headline(room), style: AdminText.header),
                  const SizedBox(height: 6),
                  Text(
                    OnlineMeetingsStrings.statusLabel(room.status),
                    style: adminSoftCellStyle(),
                  ),
                  if (!room.configured || !room.canJoin) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AdminTokens.box(),
                      child: Text(
                        room.canJoin
                            ? 'اتاق آماده پیوستن است'
                            : OnlineMeetingsStrings.notConfigured,
                        style: adminCellStyle(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _LabeledRows(
                    rows: [
                      ('متخصص', _providerName(session?.providerId ?? 0)),
                      if (session != null)
                        ('شیوه', ServiceSessionsStrings.modeLabel(session.mode)),
                      (
                        'شروع جلسه',
                        _omJalali(session?.startAt ?? room.startedAt),
                      ),
                      (
                        'پایان جلسه',
                        _omJalali(session?.endAt ?? room.endedAt),
                      ),
                      (
                        'وضعیت اتاق',
                        OnlineMeetingsStrings.statusLabel(room.status),
                      ),
                      (
                        'اتاق انتظار',
                        room.waitingRoomEnabled ? 'فعال' : 'غیرفعال',
                      ),
                      (
                        'پیوستن',
                        room.canJoin ? 'آماده پیوستن' : 'هنوز آماده نیست',
                      ),
                      ('شروع اتاق', _omJalali(room.startedAt)),
                      ('پایان اتاق', _omJalali(room.endedAt)),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
