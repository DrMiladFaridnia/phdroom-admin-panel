// Admin · کانبان/لیست پذیرش امروز — دسکتاپ فرماندهی + حالت فشرده اپ

import 'dart:async';

import 'package:booking/booking.dart';
import 'package:center_desk/center_desk.dart';
import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_ui.dart';

enum _BoardLane { waiting, inSession, checkout }

class _BoardItem {
  const _BoardItem.session(this.session)
      : booking = null,
        assert(session != null);

  const _BoardItem.booking(this.booking)
      : session = null,
        assert(booking != null);

  final ServiceSessionData? session;
  final BookingData? booking;

  bool get isSession => session != null;
  int get bookingId => session?.bookingId ?? booking!.id;
  int get providerId => session?.providerId ?? booking!.providerId;
  int? get clientId => session?.clientId ?? booking?.clientId;
  int? get serviceId => session?.serviceId ?? booking?.serviceId;
  int get caseId => session?.caseId ?? 0;
  String get startAt => session?.startAt ?? booking!.startAt;
  String get mode => session?.mode ?? 'in_person';
  String? get bookingStatus => session?.bookingStatus ?? booking?.status;
  bool get isUnpaid =>
      session?.isUnpaid == true ||
      bookingStatus == 'pending_payment' ||
      bookingStatus == 'held';
  bool get isOnline =>
      mode == 'online' || mode == 'hybrid' || mode == 'phone';

  _BoardLane get lane {
    final s = session;
    if (s == null) return _BoardLane.waiting;
    if (s.isInProgress) return _BoardLane.inSession;
    if (s.isDocumented || s.isLocked) return _BoardLane.checkout;
    return _BoardLane.waiting;
  }
}

class ReceptionTodayBoardView extends ConsumerStatefulWidget {
  const ReceptionTodayBoardView({
    super.key,
    this.onOfferedCandidates,
    this.compact = false,
  });

  final ValueChanged<List<WaitlistEntryData>>? onOfferedCandidates;

  /// App-style single-column board (used by ReceptionDeskMobileView).
  final bool compact;

  @override
  ConsumerState<ReceptionTodayBoardView> createState() =>
      _ReceptionTodayBoardViewState();
}

class _ReceptionTodayBoardViewState
    extends ConsumerState<ReceptionTodayBoardView> {
  bool _loading = true;
  String? _error;
  bool _kanban = true;
  int _providerFilter = 0; // 0 = همه
  int _branchFilter = 0; // 0 = همه
  _BoardLane _mobileLane = _BoardLane.waiting;
  final _searchCtrl = TextEditingController();
  Timer? _tick;

  List<_BoardItem> _items = const [];
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];
  List<BranchData> _branches = const [];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String _todayIso() {
    final n = DateTime.now();
    final y = n.year.toString().padLeft(4, '0');
    final m = n.month.toString().padLeft(2, '0');
    final d = n.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool _isToday(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final sessions =
          await ref.read(serviceSessionsRepositoryProvider).listSessions(
                centerId: centerId,
                regionId: regionId,
                date: _todayIso(),
              );

      var bookings = <BookingData>[];
      try {
        bookings = await ref.read(bookingRepositoryProvider).listBookings(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        bookings = const [];
      }

      var clients = <ClientSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        clients = const [];
      }

      var providers = <ProviderSummary>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        providers = const [];
      }

      var services = <ServiceData>[];
      try {
        services =
            await ref.read(serviceCatalogRepositoryProvider).listServices(
                  centerId: centerId,
                  regionId: regionId,
                );
      } catch (_) {
        services = const [];
      }

      var branches = <BranchData>[];
      try {
        branches = await ref.read(centersRepositoryProvider).listBranches(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        branches = const [];
      }

      final sessionBookingIds = {
        for (final s in sessions)
          if (s.bookingId > 0) s.bookingId,
      };

      final items = <_BoardItem>[
        for (final s in sessions)
          if (!s.isCancelled) _BoardItem.session(s),
        for (final b in bookings)
          if (_isToday(b.startAt) &&
              (b.status == 'confirmed' || b.status == 'pending_payment') &&
              !sessionBookingIds.contains(b.id))
            _BoardItem.booking(b),
      ];

      if (!mounted) return;
      setState(() {
        _items = items;
        _clients = clients;
        _providers = providers;
        _services = services;
        _branches = branches;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت نوبت‌های امروز';
      });
    }
  }

  String _clientName(_BoardItem item) {
    final fromSession = item.session?.clientName.trim() ?? '';
    if (fromSession.isNotEmpty) return fromSession;
    final id = item.clientId;
    if (id == null || id <= 0) return 'مراجع';
    for (final c in _clients) {
      if (c.clientId == id) {
        return c.fullName.isEmpty ? 'مراجع' : c.fullName;
      }
    }
    return 'مراجع';
  }

  String _clientPhone(_BoardItem item) {
    final id = item.clientId;
    if (id == null || id <= 0) return '';
    for (final c in _clients) {
      if (c.clientId == id) return c.phone.trim();
    }
    return '';
  }

  String _providerName(int providerId) {
    for (final p in _providers) {
      if (p.id == providerId) {
        return p.fullName.isEmpty ? 'مشاور' : p.fullName;
      }
    }
    return 'مشاور';
  }

  String _jalaliTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '—';
    return CommerceFormat.dateTime(dt);
  }

  bool _providerInBranch(int providerId, int branchId) {
    if (branchId <= 0) return true;
    for (final p in _providers) {
      if (p.id == providerId) {
        if (p.branchIds.isEmpty) return true;
        return p.branchIds.contains(branchId);
      }
    }
    return true;
  }

  String _waitingLabel(String startAt) {
    final dt = DateTime.tryParse(startAt)?.toLocal();
    if (dt == null) return '';
    final mins = DateTime.now().difference(dt).inMinutes;
    if (mins < 0) {
      final left = -mins;
      if (left < 60) return '$leftد تا شروع';
      return '${left ~/ 60}س تا شروع';
    }
    if (mins < 60) return '${DeskStrings.waitingTimeLabel} $minsد';
    return '${DeskStrings.waitingTimeLabel} ${mins ~/ 60}س ${mins % 60}د';
  }

  ClientSummary? _clientOf(_BoardItem item) {
    final id = item.clientId;
    if (id == null || id <= 0) return null;
    for (final c in _clients) {
      if (c.clientId == id) return c;
    }
    return null;
  }

  String? _defaultFee(int providerId) {
    for (final p in _providers) {
      if (p.id == providerId && p.sessionFee != null) {
        return p.sessionFee!.round().toString();
      }
    }
    return null;
  }

  List<_BoardItem> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((item) {
      if (_providerFilter > 0 && item.providerId != _providerFilter) {
        return false;
      }
      if (_branchFilter > 0 &&
          !_providerInBranch(item.providerId, _branchFilter)) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        _clientName(item),
        _clientPhone(item),
        _providerName(item.providerId),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  List<_BoardItem> _lane(_BoardLane lane) =>
      _filtered.where((i) => i.lane == lane).toList();

  Color _laneTone(_BoardLane lane) => switch (lane) {
        _BoardLane.waiting => ReceptionUi.sand,
        _BoardLane.inSession => ReceptionUi.sky,
        _BoardLane.checkout => ReceptionUi.forest,
      };

  Color _laneWash(_BoardLane lane) => switch (lane) {
        _BoardLane.waiting => ReceptionUi.sandWash,
        _BoardLane.inSession => ReceptionUi.skyWash,
        _BoardLane.checkout => ReceptionUi.mintWash,
      };

  IconData _laneIcon(_BoardLane lane) => switch (lane) {
        _BoardLane.waiting => Icons.hourglass_top_rounded,
        _BoardLane.inSession => Icons.meeting_room_rounded,
        _BoardLane.checkout => Icons.task_alt_rounded,
      };

  String _laneTitle(_BoardLane lane) => switch (lane) {
        _BoardLane.waiting => DeskStrings.colWaiting,
        _BoardLane.inSession => DeskStrings.colInSession,
        _BoardLane.checkout => DeskStrings.colCheckout,
      };

  Future<void> _openIntake() async {
    if (!canRunReceptionIntake(ref)) return;
    final ok = await showOneClickIntakeDialog(
      context,
      clients: _clients,
      providers: _providers,
      services: _services,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _openWalkIn() async {
    if (!canOperateReceptionDesk(ref)) return;
    final ok = await showWalkInBookingDialog(
      context,
      clients: _clients,
      providers: _providers,
      services: _services,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _checkIn(_BoardItem item) async {
    if (!canOperateReceptionDesk(ref)) return;
    try {
      final (centerId, regionId) = _scope();
      await ref.read(receptionRepositoryProvider).checkIn(
            centerId: centerId,
            regionId: regionId,
            bookingId: item.isSession ? null : item.bookingId,
            sessionId: item.isSession ? item.session!.id : null,
            mode: item.mode,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, DeskStrings.checkIn);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت حضور ناموفق بود');
    }
  }

  Future<void> _settle(_BoardItem item) async {
    if (!canSettleReceptionPayment(ref)) return;
    final client = _clientOf(item);
    if (client == null) {
      ToastService().showError(context, 'مراجع این نوبت یافت نشد');
      return;
    }
    final ok = await showQuickSettleDialog(
      context,
      client: client,
      bookingId: item.bookingId,
      defaultAmount: _defaultFee(item.providerId),
      clientDisplayName: _clientName(item),
    );
    if (ok == true && mounted) await _load();
  }

  void _openCase(_BoardItem item) {
    final caseId = item.caseId;
    if (caseId <= 0) {
      ToastService().showError(context, 'پرونده‌ای برای این نوبت نیست');
      return;
    }
    context.push('/clinical-cases/$caseId');
  }

  Future<void> _cancelBooking(_BoardItem item) async {
    if (!canOperateReceptionDesk(ref)) return;
    final name = _clientName(item);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'لغو نوبت',
      subtitle: 'لغو نوبت «$name»',
      icon: Icons.event_busy_outlined,
      width: 460,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          'پس از لغو، نامزدهای لیست انتظار برای همین خدمت/مشاور پیشنهاد می‌شوند.',
          style: adminCellStyle(),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: 'لغو نوبت',
          icon: Icons.check_rounded,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;

    try {
      final (centerId, regionId) = _scope();
      await ref.read(bookingRepositoryProvider).cancelBooking(
            item.bookingId,
            centerId: centerId,
            regionId: regionId,
          );

      List<WaitlistEntryData> offered = const [];
      try {
        final entries =
            await ref.read(waitlistRepositoryProvider).listEntries(
                  centerId: centerId,
                  regionId: regionId,
                );
        offered = entries.where((e) {
          if (!e.isOffered) return false;
          final serviceMatch =
              item.serviceId == null || e.serviceId == item.serviceId;
          final providerMatch = e.providerId == null ||
              e.providerId == item.providerId ||
              e.offeredProviderId == item.providerId;
          return serviceMatch && providerMatch;
        }).toList();
      } catch (_) {
        offered = const [];
      }

      if (!mounted) return;
      ToastService().showSuccess(context, 'نوبت لغو شد');
      await _load();

      if (!mounted) return;
      if (offered.isNotEmpty) {
        await showWaitlistReplacementDialog(
          context,
          entries: offered,
          clients: _clients,
          providers: _providers,
          services: _services,
        );
        if (!mounted) return;
        widget.onOfferedCandidates?.call(offered);
      }
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'لغو نوبت ناموفق بود');
    }
  }

  Widget _itemCard(_BoardItem item, {required bool compact}) {
    final canOperate = canOperateReceptionDesk(ref);
    final canSettle = canSettleReceptionPayment(ref);
    final name = _clientName(item);
    final tone = _laneTone(item.lane);
    final modeLabel =
        item.isOnline ? DeskStrings.modeOnline : DeskStrings.modeInPerson;
    final payLabel =
        item.isUnpaid ? DeskStrings.paymentPending : DeskStrings.paymentPaid;
    final payColors = item.isUnpaid
        ? (ReceptionUi.sandWash, ReceptionUi.sand)
        : (ReceptionUi.mintWash, ReceptionUi.forest);
    final modeColors = item.isOnline
        ? (AdminTokens.purplePale, AdminTokens.purple)
        : (ReceptionUi.skyWash, ReceptionUi.sky);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: ReceptionUi.anim,
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        margin: EdgeInsets.only(bottom: compact ? 12 : 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(compact ? 22 : 16),
          border: Border.all(color: tone.withValues(alpha: 0.16)),
          boxShadow: ReceptionUi.softLift(tone),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: tone,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(22),
                    bottomStart: Radius.circular(22),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 14 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          ReceptionAvatar(name: name, tone: tone, size: compact ? 46 : 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: AdminText.ts(
                                    compact ? 15.5 : 14.5,
                                    FontWeight.w800,
                                    ReceptionUi.ink,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _providerName(item.providerId),
                                  style: AdminText.ts(
                                    12.5,
                                    FontWeight.w600,
                                    AdminTokens.muted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _jalaliTime(item.startAt),
                                style: AdminText.ts(
                                  12,
                                  FontWeight.w800,
                                  tone,
                                ),
                              ),
                              if (item.lane == _BoardLane.waiting) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _waitingLabel(item.startAt),
                                  style: AdminText.ts(
                                    11,
                                    FontWeight.w700,
                                    ReceptionUi.sand,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ReceptionPill(
                            label: modeLabel,
                            bg: modeColors.$1,
                            fg: modeColors.$2,
                          ),
                          ReceptionPill(
                            label: payLabel,
                            bg: payColors.$1,
                            fg: payColors.$2,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (canOperate && item.lane == _BoardLane.waiting)
                            _ActionChip(
                              label: DeskStrings.checkIn,
                              icon: Icons.how_to_reg_rounded,
                              filled: true,
                              tone: tone,
                              onTap: () => _checkIn(item),
                            ),
                          if (canSettle &&
                              (item.lane == _BoardLane.checkout ||
                                  item.isUnpaid))
                            _ActionChip(
                              label: DeskStrings.settle,
                              icon: Icons.payments_outlined,
                              tone: ReceptionUi.forest,
                              onTap: () => _settle(item),
                            ),
                          if (item.caseId > 0)
                            _ActionChip(
                              label: DeskStrings.openCase,
                              icon: Icons.folder_shared_outlined,
                              tone: ReceptionUi.sky,
                              onTap: () => _openCase(item),
                            ),
                          if (canOperate)
                            _ActionChip(
                              label: 'لغو',
                              icon: Icons.event_busy_outlined,
                              tone: AdminTokens.red,
                              onTap: () => _cancelBooking(item),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kanbanColumn({
    required _BoardLane lane,
    required List<_BoardItem> items,
  }) {
    final tone = _laneTone(lane);
    final wash = _laneWash(lane);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [wash, Colors.white.withValues(alpha: 0.55)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tone.withValues(alpha: 0.18)),
          boxShadow: ReceptionUi.softLift(tone),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                gradient: LinearGradient(
                  colors: [
                    tone.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_laneIcon(lane), size: 18, color: tone),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _laneTitle(lane),
                      style: AdminText.ts(13.5, FontWeight.w800, tone),
                    ),
                  ),
                  ReceptionPill(
                    label: CommerceFormat.qty(items.length),
                    bg: tone.withValues(alpha: 0.14),
                    fg: tone,
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? ReceptionEmptyLane(
                      message: 'صف این مرحله خالی است',
                      tone: tone,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                      itemCount: items.length,
                      itemBuilder: (_, i) =>
                          _itemCard(items[i], compact: false),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listView(List<_BoardItem> rows) {
    final canOperate = canOperateReceptionDesk(ref);
    final canSettle = canSettleReceptionPayment(ref);
    if (rows.isEmpty) {
      return ReceptionEmptyLane(
        message: 'نوبتی برای امروز نیست.',
        tone: ReceptionUi.forest,
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مراجع', flex: 2),
        AdminColumn('مشاور', flex: 2),
        AdminColumn('زمان', flex: 2),
        AdminColumn('نحوه', flex: 1),
        AdminColumn('پرداخت', flex: 1),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final item in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('مراجع', _clientName(item)),
              AdminMobileField('مشاور', _providerName(item.providerId)),
              AdminMobileField('زمان', _jalaliTime(item.startAt)),
            ],
            cells: [
              Text(_clientName(item), style: adminCellStyle(bold: true)),
              Text(_providerName(item.providerId), style: adminCellStyle()),
              Text(_jalaliTime(item.startAt), style: adminCellStyle()),
              ReceptionPill(
                label: item.isOnline
                    ? DeskStrings.modeOnline
                    : DeskStrings.modeInPerson,
                bg: item.isOnline
                    ? AdminTokens.purplePale
                    : ReceptionUi.skyWash,
                fg: item.isOnline ? AdminTokens.purple : ReceptionUi.sky,
              ),
              ReceptionPill(
                label: item.isUnpaid
                    ? DeskStrings.paymentPending
                    : DeskStrings.paymentPaid,
                bg: item.isUnpaid
                    ? ReceptionUi.sandWash
                    : ReceptionUi.mintWash,
                fg: item.isUnpaid ? ReceptionUi.sand : ReceptionUi.forest,
              ),
              Text(_laneTitle(item.lane), style: adminCellStyle()),
              Wrap(
                spacing: 2,
                runSpacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (canOperate && item.lane == _BoardLane.waiting)
                    AdminRowActionIcon(
                      icon: Icons.how_to_reg_outlined,
                      tooltip: DeskStrings.checkIn,
                      onTap: () => _checkIn(item),
                    ),
                  if (canSettle &&
                      (item.lane == _BoardLane.checkout || item.isUnpaid))
                    AdminRowActionIcon(
                      icon: Icons.payments_outlined,
                      tooltip: DeskStrings.settle,
                      onTap: () => _settle(item),
                    ),
                  if (item.caseId > 0)
                    AdminRowActionIcon(
                      icon: Icons.folder_shared_outlined,
                      tooltip: DeskStrings.openCase,
                      onTap: () => _openCase(item),
                    ),
                  if (canOperate)
                    AdminRowActionIcon(
                      icon: Icons.event_busy_outlined,
                      tooltip: 'لغو نوبت',
                      onTap: () => _cancelBooking(item),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _desktopToolbar({
    required List<(int, String)> providerItems,
    required List<(int, String)> branchItems,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ReceptionUi.line),
      ),
      child: AdminFilterBar(
        children: [
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: DeskStrings.clientSearch,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (branchItems.length > 1)
            SizedBox(
              width: 160,
              child: AdminDropdown<int>(
                value: _branchFilter,
                items: branchItems,
                onChanged: (v) => setState(() => _branchFilter = v ?? 0),
              ),
            ),
          SizedBox(
            width: 180,
            child: AdminDropdown<int>(
              value: _providerFilter,
              items: providerItems,
              onChanged: (v) => setState(() => _providerFilter = v ?? 0),
            ),
          ),
          _ViewToggle(
            kanban: _kanban,
            onChanged: (v) => setState(() => _kanban = v),
          ),
          if (canRunReceptionIntake(ref))
            AdminButton(
              label: DeskStrings.oneClickIntake,
              icon: Icons.add_rounded,
              onPressed: _openIntake,
            ),
          if (canOperateReceptionDesk(ref))
            AdminButton(
              label: DeskStrings.walkInBooking,
              icon: Icons.event_available_outlined,
              kind: AdminButtonKind.ghost,
              onPressed: _openWalkIn,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
        ],
      ),
    );
  }

  Widget _buildDesktop() {
    final waiting = _lane(_BoardLane.waiting);
    final inSession = _lane(_BoardLane.inSession);
    final checkout = _lane(_BoardLane.checkout);
    final all = _filtered;

    final providerItems = <(int, String)>[
      (0, DeskStrings.counselorFilterAll),
      for (final p in _providers)
        (p.id, p.fullName.isEmpty ? 'مشاور' : p.fullName),
    ];
    final branchItems = <(int, String)>[
      (0, DeskStrings.branchFilterAll),
      for (final b in _branches)
        (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
    ];

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReceptionFlowMeter(
                label: DeskStrings.colWaiting,
                count: waiting.length,
                tone: ReceptionUi.sand,
                wash: ReceptionUi.sandWash,
                icon: Icons.hourglass_top_rounded,
                onTap: () => setState(() => _kanban = true),
              ),
              const SizedBox(width: 12),
              ReceptionFlowMeter(
                label: DeskStrings.colInSession,
                count: inSession.length,
                tone: ReceptionUi.sky,
                wash: ReceptionUi.skyWash,
                icon: Icons.meeting_room_rounded,
                onTap: () => setState(() => _kanban = true),
              ),
              const SizedBox(width: 12),
              ReceptionFlowMeter(
                label: DeskStrings.colCheckout,
                count: checkout.length,
                tone: ReceptionUi.forest,
                wash: ReceptionUi.mintWash,
                icon: Icons.task_alt_rounded,
                onTap: () => setState(() => _kanban = true),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _desktopToolbar(
            providerItems: providerItems,
            branchItems: branchItems,
          ),
        ],
      ),
      child: _kanban
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _kanbanColumn(lane: _BoardLane.waiting, items: waiting),
                _kanbanColumn(lane: _BoardLane.inSession, items: inSession),
                _kanbanColumn(lane: _BoardLane.checkout, items: checkout),
              ],
            )
          : _listView(all),
    );
  }

  Widget _buildCompact() {
    final waiting = _lane(_BoardLane.waiting);
    final inSession = _lane(_BoardLane.inSession);
    final checkout = _lane(_BoardLane.checkout);
    final active = _lane(_mobileLane);
    final now = DateTime.now();
    final clock =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: adminCellStyle()),
            const SizedBox(height: 12),
            AdminButton(label: 'تلاش مجدد', onPressed: _load),
          ],
        ),
      );
    }

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: ReceptionUi.heroWash(),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'پذیرش زنده',
                                  style: AdminText.ts(
                                    12,
                                    FontWeight.w700,
                                    Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DeskStrings.todayTab,
                                  style: AdminText.ts(
                                    22,
                                    FontWeight.w900,
                                    Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  clock,
                                  style: AdminText.ts(
                                    13,
                                    FontWeight.w800,
                                    Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _HeroStat(
                            label: 'انتظار',
                            value: waiting.length,
                          ),
                          _HeroStat(
                            label: 'جلسه',
                            value: inSession.length,
                          ),
                          _HeroStat(
                            label: 'تسویه',
                            value: checkout.length,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: AdminText.ts(14, FontWeight.w600, ReceptionUi.ink),
                      decoration: InputDecoration(
                        hintText: DeskStrings.clientSearch,
                        hintStyle: AdminText.ts(
                          13.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: ReceptionUi.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: ReceptionUi.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(
                            color: ReceptionUi.forest,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final lane in _BoardLane.values) ...[
                            ReceptionLaneChip(
                              label: _laneTitle(lane),
                              count: _lane(lane).length,
                              tone: _laneTone(lane),
                              wash: _laneWash(lane),
                              icon: _laneIcon(lane),
                              selected: _mobileLane == lane,
                              onTap: () =>
                                  setState(() => _mobileLane = lane),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (canOperateReceptionDesk(ref)) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openWalkIn,
                              icon: const Icon(Icons.event_available_outlined),
                              label: const Text(DeskStrings.walkInBooking),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ReceptionUi.forest,
                                side: const BorderSide(color: ReceptionUi.line),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        IconButton.filledTonal(
                          onPressed: _load,
                          style: IconButton.styleFrom(
                            backgroundColor: ReceptionUi.mintWash,
                            foregroundColor: ReceptionUi.forest,
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (active.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ReceptionEmptyLane(
                  message: 'در این مرحله نوبتی نیست',
                  tone: _laneTone(_mobileLane),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _itemCard(active[i], compact: true),
                    childCount: active.length,
                  ),
                ),
              ),
          ],
        ),
        if (canRunReceptionIntake(ref))
          PositionedDirectional(
          start: 16,
          end: 16,
          // Content stack already sits above ReceptionBottomNav.
          bottom: 16,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openIntake,
              borderRadius: BorderRadius.circular(22),
              child: Ink(
                height: 56,
                decoration: BoxDecoration(
                  gradient: ReceptionUi.heroWash(),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      DeskStrings.oneClickIntake,
                      style: AdminText.ts(
                        14.5,
                        FontWeight.w800,
                        Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _buildCompact();
    return _buildDesktop();
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final Color tone;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? tone : tone.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: filled ? Colors.white : tone),
              const SizedBox(width: 6),
              Text(
                label,
                style: AdminText.ts(
                  12,
                  FontWeight.w800,
                  filled ? Colors.white : tone,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.kanban,
    required this.onChanged,
  });

  final bool kanban;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ReceptionUi.mist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ReceptionUi.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleBit(
            label: DeskStrings.viewKanban,
            selected: kanban,
            onTap: () => onChanged(true),
          ),
          _ToggleBit(
            label: DeskStrings.viewList,
            selected: !kanban,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _ToggleBit extends StatelessWidget {
  const _ToggleBit({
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
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              FontWeight.w800,
              selected ? ReceptionUi.forest : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: AdminText.ts(18, FontWeight.w900, Colors.white),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AdminText.ts(
                11,
                FontWeight.w700,
                Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
