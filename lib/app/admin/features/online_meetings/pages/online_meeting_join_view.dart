import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:online_meetings/online_meetings.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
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

(Color, Color) _roomColors(String status) {
  switch (status) {
    case 'live':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'waiting':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'ended':
      return (AdminTokens.border, AdminTokens.muted);
    default:
      return (AdminTokens.bluePale, AdminTokens.blue);
  }
}

class _SessionRow {
  const _SessionRow({
    required this.session,
    this.room,
  });

  final ServiceSessionData session;
  final OnlineRoomData? room;
}

class OnlineMeetingJoinView extends ConsumerStatefulWidget {
  const OnlineMeetingJoinView({super.key, this.roomId});

  final int? roomId;

  @override
  ConsumerState<OnlineMeetingJoinView> createState() =>
      _OnlineMeetingJoinViewState();
}

class _OnlineMeetingJoinViewState extends ConsumerState<OnlineMeetingJoinView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String _error = '';
  List<_SessionRow> _rows = const [];
  List<ProviderSummary> _providers = const [];
  final _searchCtrl = TextEditingController();
  String _statusFilter = _all;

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

  (int, int)? _scopeOrNull() {
    if (!mounted) return null;
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String get _today {
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  Future<void> _load({bool soft = false}) async {
    final canJoin = ref.read(canJoinOnlineMeetingsProvider);
    final canCreate = ref.read(canCreateOnlineMeetingsProvider);
    if (!canJoin && !canCreate) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = '';
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final (centerId, regionId) = scope;

      final sessions = await ref
          .read(serviceSessionsRepositoryProvider)
          .listSessions(
            centerId: centerId,
            regionId: regionId,
            date: _today,
          );
      final onlineSessions = sessions
          .where((s) => s.mode == 'online' || s.mode == 'hybrid')
          .where((s) => !s.isCancelled && !s.isLocked)
          .toList();

      List<OnlineRoomData> rooms = const [];
      try {
        rooms = await ref.read(onlineMeetingsRepositoryProvider).listRooms(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        rooms = const [];
      }

      final bySession = <int, OnlineRoomData>{
        for (final r in rooms) r.sessionId: r,
      };

      var providers = <ProviderSummary>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}

      // Include rooms without matching today-session so active rooms remain visible.
      final rows = <_SessionRow>[
        for (final s in onlineSessions)
          _SessionRow(session: s, room: bySession[s.id]),
      ];
      for (final r in rooms) {
        if (onlineSessions.any((s) => s.id == r.sessionId)) continue;
        rows.add(
          _SessionRow(
            session: ServiceSessionData(
              id: r.sessionId,
              bookingId: 0,
              caseId: 0,
              providerId: 0,
              startAt: r.startedAt ?? '',
              endAt: r.endedAt ?? '',
              mode: 'online',
              attendance: 'unknown',
              status: r.status,
              dataClass: 'clinical',
              centerId: r.centerId,
              regionId: r.regionId,
            ),
            room: r,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _providers = providers;
        _loading = false;
        _refreshing = false;
      });

      if (widget.roomId != null && widget.roomId! > 0) {
        final match = rows.where((r) => r.room?.id == widget.roomId).toList();
        if (match.isNotEmpty) {
          await _showStatus(match.first);
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'بارگذاری جلسات آنلاین ناموفق بود';
      });
    }
  }

  String _providerName(int providerId) {
    if (providerId <= 0) return 'جلسه آنلاین';
    for (final p in _providers) {
      if (p.id == providerId) {
        return p.fullName.isEmpty ? 'مشاور' : p.fullName;
      }
    }
    return 'مشاور';
  }

  List<_SessionRow> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      final status = r.room?.status ?? 'بدون اتاق';
      if (_statusFilter == 'no_room' && r.room != null) return false;
      if (_statusFilter != _all &&
          _statusFilter != 'no_room' &&
          status != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay =
          '${_providerName(r.session.providerId)} ${_omJalali(r.session.startAt)} '
          '${OnlineMeetingsStrings.statusLabel(r.room?.status ?? '')} '
          '${ServiceSessionsStrings.modeLabel(r.session.mode)}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _createRoom(_SessionRow row) async {
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final room = await ref.read(onlineMeetingsRepositoryProvider).createRoom(
            sessionId: row.session.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, OnlineMeetingsStrings.roomCreated);
      await _load(soft: true);
      await _issueTokenDialog(row.session, room);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, OnlineMeetingsStrings.notConfigured);
    }
  }

  Future<void> _issueTokenDialog(
    ServiceSessionData session,
    OnlineRoomData room,
  ) async {
    String role = 'specialist';
    String? joinUrl;
    String? message;
    final busy = ValueNotifier(false);

    await showAdminDialog<void>(
      context,
      title: OnlineMeetingsStrings.issueToken,
      subtitle: 'نقش ورود را انتخاب کنید؛ لینک فقط برای شما نمایش داده می‌شود',
      icon: Icons.link_rounded,
      width: 560,
      height: 420,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'مشاور: ${_providerName(session.providerId)}',
                style: adminCellStyle(bold: true),
              ),
              const SizedBox(height: 6),
              Text('زمان: ${_omJalali(session.startAt)}', style: adminCellStyle()),
              const SizedBox(height: 14),
              const Text('نقش ورود'),
              const SizedBox(height: 6),
              AdminDropdown<String>(
                value: role,
                items: const [
                  ('specialist', 'متخصص'),
                  ('client', 'مراجع'),
                  ('observer', 'ناظر'),
                ],
                onChanged: (v) => setLocal(() => role = v ?? 'specialist'),
              ),
              const SizedBox(height: 16),
              AdminButton(
                label: busy.value ? 'در حال صدور…' : OnlineMeetingsStrings.issueToken,
                icon: Icons.vpn_key_outlined,
                onPressed: busy.value
                    ? null
                    : () async {
                        busy.value = true;
                        setLocal(() {
                          message = null;
                          joinUrl = null;
                        });
                        try {
                          final scope = _scopeOrNull();
                          if (scope == null) return;
                          final join = await ref
                              .read(onlineMeetingsRepositoryProvider)
                              .issueJoinToken(
                                room.id,
                                role: role,
                                centerId: scope.$1,
                                regionId: scope.$2,
                              );
                          setLocal(() {
                            joinUrl = join.joinUrl;
                            message = OnlineMeetingsStrings.tokenIssued;
                          });
                        } catch (_) {
                          setLocal(() => message = OnlineMeetingsStrings.notConfigured);
                        } finally {
                          busy.value = false;
                          setLocal(() {});
                        }
                      },
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(message!, style: adminCellStyle()),
              ],
              if (joinUrl != null && joinUrl!.isNotEmpty) ...[
                const SizedBox(height: 8),
                SelectableText(joinUrl!, style: adminCellStyle()),
                const SizedBox(height: 8),
                AdminButton(
                  label: 'کپی لینک',
                  icon: Icons.copy_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: joinUrl!));
                    if (!mounted) return;
                    ToastService().showSuccess(context, 'لینک کپی شد');
                  },
                ),
              ],
            ],
          );
        },
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
    busy.dispose();
  }

  Future<void> _showStatus(_SessionRow row) async {
    final room = row.room;
    if (room == null) return;
    await showAdminDialog<void>(
      context,
      title: OnlineMeetingsStrings.statusTitle,
      subtitle: _providerName(row.session.providerId),
      icon: Icons.videocam_outlined,
      width: 520,
      height: 360,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Pill(
            label: OnlineMeetingsStrings.statusLabel(room.status),
            bg: _roomColors(room.status).$1,
            fg: _roomColors(room.status).$2,
          ),
          const SizedBox(height: 12),
          Text(
            room.configured
                ? (room.canJoin ? 'آمادهٔ ورود' : 'در انتظار پیکربندی کامل')
                : OnlineMeetingsStrings.notConfigured,
            style: adminCellStyle(),
          ),
          const SizedBox(height: 8),
          Text('شروع: ${_omJalali(room.startedAt ?? row.session.startAt)}',
              style: adminCellStyle()),
          if (room.endedAt != null && room.endedAt!.isNotEmpty)
            Text('پایان: ${_omJalali(room.endedAt)}', style: adminCellStyle()),
          const SizedBox(height: 16),
          AdminButton(
            label: 'اتاق انتظار',
            icon: Icons.hourglass_bottom_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              context.go('/online-meetings/${room.id}/waiting');
            },
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canJoin = ref.watch(canJoinOnlineMeetingsProvider);
    final canCreate = ref.watch(canCreateOnlineMeetingsProvider);
    if (!canJoin && !canCreate) {
      return const Scaffold(
        body: Center(child: Text('مجوز ورود به جلسه آنلاین را ندارید.')),
      );
    }

    final withRoom = _rows.where((r) => r.room != null).length;
    final live = _rows.where((r) => r.room?.isLive == true).length;
    final waiting = _rows.where((r) => r.room?.isWaiting == true).length;

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'جلسات امروز',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.videocam_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'دارای اتاق',
          value: CommerceFormat.qty(withRoom),
          icon: Icons.meeting_room_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'زنده',
          value: CommerceFormat.qty(live),
          icon: Icons.sensors,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'اتاق انتظار',
          value: CommerceFormat.qty(waiting),
          icon: Icons.hourglass_empty_rounded,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('no_room', 'بدون اتاق'),
                ('waiting', 'اتاق انتظار'),
                ('live', 'زنده'),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی مشاور یا زمان…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _statusFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
        ],
      ),
      child: _table(canCreate, canJoin),
    );
  }

  Widget _table(bool canCreate, bool canJoin) {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? OnlineMeetingsStrings.emptySessions
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مشاور / جلسه', flex: 3),
        AdminColumn('زمان', flex: 2),
        AdminColumn('شیوه', flex: 1),
        AdminColumn('وضعیت اتاق', flex: 2),
        AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('جلسه', _providerName(r.session.providerId)),
              AdminMobileField('زمان', _omJalali(r.session.startAt)),
              AdminMobileField(
                'شیوه',
                ServiceSessionsStrings.modeLabel(r.session.mode),
              ),
              AdminMobileField(
                'وضعیت',
                r.room == null
                    ? _Pill(
                        label: 'بدون اتاق',
                        bg: AdminTokens.border,
                        fg: AdminTokens.muted,
                      )
                    : _Pill(
                        label: OnlineMeetingsStrings.statusLabel(r.room!.status),
                        bg: _roomColors(r.room!.status).$1,
                        fg: _roomColors(r.room!.status).$2,
                      ),
              ),
            ],
            cells: [
              Text(
                _providerName(r.session.providerId),
                style: adminCellStyle(bold: true),
              ),
              Text(_omJalali(r.session.startAt), style: adminCellStyle()),
              Text(
                ServiceSessionsStrings.modeLabel(r.session.mode),
                style: adminCellStyle(),
              ),
              r.room == null
                  ? _Pill(
                      label: 'بدون اتاق',
                      bg: AdminTokens.border,
                      fg: AdminTokens.muted,
                    )
                  : _Pill(
                      label: OnlineMeetingsStrings.statusLabel(r.room!.status),
                      bg: _roomColors(r.room!.status).$1,
                      fg: _roomColors(r.room!.status).$2,
                    ),
              Wrap(
                spacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (r.room == null && canCreate)
                    AdminRowActionIcon(
                      icon: Icons.add_box_outlined,
                      tooltip: OnlineMeetingsStrings.createRoom,
                      onTap: () => _createRoom(r),
                    ),
                  if (r.room != null && (canJoin || canCreate))
                    AdminRowActionIcon(
                      icon: Icons.link_rounded,
                      tooltip: OnlineMeetingsStrings.issueToken,
                      onTap: () => _issueTokenDialog(r.session, r.room!),
                    ),
                  if (r.room != null)
                    AdminRowActionIcon(
                      icon: Icons.info_outline,
                      tooltip: OnlineMeetingsStrings.viewStatus,
                      onTap: () => _showStatus(r),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}
