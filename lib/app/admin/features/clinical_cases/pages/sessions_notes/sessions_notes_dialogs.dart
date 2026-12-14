// دیالوگ‌های زبانهٔ جلسات و یادداشت: رزرو، جابجایی، لغو، حضور و یادداشت.

import 'package:booking/booking.dart';
import 'package:centers/centers.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

const _noteTypes = <(String, String)>[
  ('general', 'عمومی'),
  ('session', 'جلسه'),
  ('progress', 'پیشرفت'),
  ('assessment', 'ارزیابی'),
  ('supervision', 'نظارت'),
];

String _failureText(Object error, String fallback) {
  if (error is StateError) {
    final message = error.message.trim();
    if (message.isNotEmpty && message != 'hold') return message;
  }
  if (error is DioException) {
    final inner = error.error;
    if (inner is ApiError && inner.message.trim().isNotEmpty) {
      return inner.message.trim();
    }
    final parsed = ApiError.fromDio(error).message.trim();
    if (parsed.isNotEmpty) return parsed;
  }
  return fallback;
}

String _slotLabel(
  SlotSearchResult slot, {
  required Map<int, String> providers,
  required Map<int, String> rooms,
}) {
  final when = formBuilderJalaliDate(slot.start);
  final who = providers[slot.providerId]?.trim();
  final counselor = (who == null || who.isEmpty) ? 'مشاور' : who;
  final roomId = slot.resourceId;
  if (roomId == null || roomId <= 0) {
    return '$when · $counselor';
  }
  final room = rooms[roomId]?.trim();
  final roomLabel = (room == null || room.isEmpty) ? 'اتاق' : room;
  return '$when · $counselor · $roomLabel';
}

List<(String, String)> _modeItems({String? extra}) {
  final items = <(String, String)>[
    ('in_person', ServiceSessionsStrings.modeLabel('in_person')),
    ('online', ServiceSessionsStrings.modeLabel('online')),
  ];
  if (extra == 'phone') {
    items.add(('phone', ServiceSessionsStrings.modeLabel('phone')));
  }
  return items;
}

Future<bool?> showBookSessionDialog(
  BuildContext context, {
  required int caseId,
  required int clientId,
}) {
  if (clientId <= 0) {
    ToastService().showError(context, 'مراجع این پرونده مشخص نیست');
    return Future<bool?>.value(false);
  }
  final formKey = GlobalKey<_ScheduleBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'رزرو جلسه',
    subtitle: 'شیوه، مشاور، خدمت و زمان آزاد را انتخاب کنید',
    icon: Icons.event_available_outlined,
    width: 640,
    height: 680,
    body: _ScheduleBody(
      key: formKey,
      busy: busy,
      kind: _ScheduleKind.book,
      caseId: caseId,
      clientId: clientId,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'رزرو جلسه',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

Future<bool?> showRescheduleSessionDialog(
  BuildContext context, {
  required int caseId,
  required ServiceSessionData session,
}) {
  final formKey = GlobalKey<_ScheduleBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'جابجایی جلسه',
    subtitle: 'زمان جدید را از نوبت‌های آزاد همین خدمت انتخاب کنید',
    icon: Icons.swap_horiz_rounded,
    width: 640,
    height: 680,
    body: _ScheduleBody(
      key: formKey,
      busy: busy,
      kind: _ScheduleKind.move,
      caseId: caseId,
      clientId: session.clientId ?? 0,
      session: session,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'جابجایی',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

enum _ScheduleKind { book, move }

class _ScheduleBody extends ConsumerStatefulWidget {
  const _ScheduleBody({
    super.key,
    required this.busy,
    required this.kind,
    required this.caseId,
    required this.clientId,
    this.session,
  });

  final ValueNotifier<bool> busy;
  final _ScheduleKind kind;
  final int caseId;
  final int clientId;
  final ServiceSessionData? session;

  @override
  ConsumerState<_ScheduleBody> createState() => _ScheduleBodyState();
}

class _ScheduleBodyState extends ConsumerState<_ScheduleBody> {
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];
  Map<int, String> _rooms = const {};
  String _mode = 'in_person';
  int? _providerId;
  int? _serviceId;
  List<SlotSearchResult> _slots = const [];
  int? _slotIndex;
  bool _loading = true;
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      if (session.mode == 'online' || session.mode == 'phone') {
        _mode = session.mode;
      }
      if (session.providerId > 0) _providerId = session.providerId;
      if (session.serviceId != null && session.serviceId! > 0) {
        _serviceId = session.serviceId;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCatalog());
  }

  List<ServiceData> get _visibleServices {
    final active = _services.where((s) => s.isActive).toList();
    final matched = active
        .where(
          (s) => s.deliveryModes.isEmpty || s.deliveryModes.contains(_mode),
        )
        .toList();
    return matched.isEmpty ? active : matched;
  }

  ServiceData? get _service {
    final id = _serviceId;
    if (id == null) return null;
    for (final service in _services) {
      if (service.id == id) return service;
    }
    return null;
  }

  List<ProviderSummary> get _visibleProviders {
    final service = _service;
    final matched = _providers.where((provider) {
      if (provider.deliveryModes.isNotEmpty &&
          !provider.deliveryModes.contains(_mode)) {
        return false;
      }
      final eligible = service?.eligibleProviderIds ?? const <int>[];
      if (eligible.isNotEmpty && !eligible.contains(provider.id)) {
        return false;
      }
      return true;
    }).toList();
    return matched.isEmpty ? _providers : matched;
  }

  Map<int, String> get _providerNames => {
        for (final provider in _providers)
          provider.id: provider.fullName.trim().isEmpty
              ? 'مشاور'
              : provider.fullName.trim(),
      };

  void _syncSelection() {
    final services = _visibleServices;
    if (services.isEmpty) {
      _serviceId = null;
    } else if (_serviceId == null ||
        !services.any((service) => service.id == _serviceId)) {
      _serviceId = services.first.id;
    }
    final providers = _visibleProviders;
    if (providers.isEmpty) {
      _providerId = null;
    } else if (_providerId == null ||
        !providers.any((provider) => provider.id == _providerId)) {
      _providerId = providers.first.id;
    }
  }

  Future<void> _loadCatalog() async {
    final (centerId, regionId) = caseWorkspaceScope(context);
    try {
      _providers = await ref.read(profilesRepositoryProvider).listProviders(
            centerId: centerId,
            regionId: regionId,
          );
    } catch (_) {
      _providers = const [];
    }
    try {
      _services = await ref.read(serviceCatalogRepositoryProvider).listServices(
            centerId: centerId,
            regionId: regionId,
          );
    } catch (_) {
      _services = const [];
    }
    try {
      final rooms = await ref.read(resourcesRepositoryProvider).listResources(
            centerId: centerId,
            regionId: regionId,
          );
      _rooms = {
        for (final room in rooms)
          if (room.name.trim().isNotEmpty) room.id: room.name.trim(),
      };
    } catch (_) {
      _rooms = const {};
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _syncSelection();
      if (_providers.isEmpty || _services.isEmpty) {
        _error = 'فهرست مشاور یا خدمت در دسترس نیست';
      }
    });
  }

  Future<void> _search() async {
    final serviceId = _serviceId;
    final providerId = _providerId;
    if (serviceId == null || providerId == null) {
      setState(() => _error = 'مشاور و خدمت را انتخاب کنید');
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
      _slots = const [];
      _slotIndex = null;
    });
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final from = DateTime.now().toUtc();
      final duration = _service?.durationMinutes ?? 0;
      final slots = await ref.read(bookingRepositoryProvider).searchSlots(
            centerId: centerId,
            regionId: regionId,
            body: {
              'service_id': serviceId,
              'provider_id': providerId,
              'start': from.toIso8601String(),
              'end': from.add(const Duration(days: 14)).toIso8601String(),
              'mode': _mode,
              if (duration > 0) 'service_duration': duration,
            },
          );
      if (!mounted) return;
      final visible = slots.length > 48 ? slots.sublist(0, 48) : slots;
      setState(() {
        _slots = visible;
        _slotIndex = visible.isEmpty ? null : 0;
        _searching = false;
        if (visible.isEmpty) {
          _error = 'زمان آزادی در دو هفتهٔ آینده پیدا نشد';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = _failureText(error, 'جستجوی زمان ناموفق بود');
      });
    }
  }

  SlotSearchResult? get _selectedSlot {
    final index = _slotIndex;
    if (index == null || index < 0 || index >= _slots.length) return null;
    return _slots[index];
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final slot = _selectedSlot;
    if (slot == null) {
      setState(() => _error = 'ابتدا یک زمان آزاد انتخاب کنید');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      if (widget.kind == _ScheduleKind.book) {
        await _book(slot);
      } else {
        await _move(slot);
      }
      if (!mounted) return;
      widget.busy.value = false;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (error) {
      widget.busy.value = false;
      if (!mounted) return;
      setState(() => _error = _failureText(error, 'ثبت زمان ناموفق بود'));
    }
  }

  Future<void> _book(SlotSearchResult slot) async {
    final (centerId, regionId) = caseWorkspaceScope(context);
    final bookingRepo = ref.read(bookingRepositoryProvider);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final holdBody = <String, dynamic>{
      'service_id': slot.serviceId > 0 ? slot.serviceId : _serviceId,
      'provider_id': slot.providerId > 0 ? slot.providerId : _providerId,
      'client_id': widget.clientId,
      'start_at': slot.start,
      'mode': _mode,
    };
    if (slot.end.isNotEmpty) holdBody['end_at'] = slot.end;
    final roomId = slot.resourceId;
    if (roomId != null && roomId > 0) holdBody['resource_id'] = roomId;

    final held = await bookingRepo.createHold(
      centerId: centerId,
      regionId: regionId,
      body: holdBody,
      idempotencyKey: 'case-${widget.caseId}-hold-$stamp',
    );
    if (held.id <= 0) {
      throw StateError('hold');
    }
    final confirmed = await bookingRepo.confirmHold(
      held.id,
      centerId: centerId,
      regionId: regionId,
      idempotencyKey: 'case-${widget.caseId}-confirm-$stamp',
    );
    try {
      await ref.read(serviceSessionsRepositoryProvider).createFromBooking(
            bookingId: confirmed.id > 0 ? confirmed.id : held.id,
            caseId: widget.caseId,
            mode: _mode,
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
    } catch (error) {
      throw StateError(
        _failureText(error, 'رزرو تأیید شد اما ساخت جلسه ناموفق بود'),
      );
    }
  }

  Future<void> _move(SlotSearchResult slot) async {
    final session = widget.session;
    if (session == null) return;
    final (centerId, regionId) = caseWorkspaceScope(context);
    final roomId = slot.resourceId;
    await ref.read(serviceSessionsRepositoryProvider).reschedule(
          session.id,
          startAtIso: slot.start,
          endAtIso: slot.end.isEmpty ? null : slot.end,
          providerId: slot.providerId > 0 ? slot.providerId : _providerId,
          resourceId: (roomId != null && roomId > 0) ? roomId : null,
          mode: _mode,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final services = _visibleServices;
    final providers = _visibleProviders;
    final slot = _selectedSlot;
    final roomId = slot?.resourceId;
    final roomName = roomId == null ? '' : (_rooms[roomId] ?? '').trim();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitFieldLabel('شیوه برگزاری'),
          AdminDropdown<String>(
            value: _mode,
            items: _modeItems(extra: _mode),
            onChanged: (value) {
              if (value == null || value == _mode) return;
              setState(() {
                _mode = value;
                _slots = const [];
                _slotIndex = null;
                _syncSelection();
              });
            },
          ),
          const SizedBox(height: 12),
          const KitFieldLabel('خدمت'),
          if (services.isEmpty)
            Text(
              'خدمت فعالی برای این شیوه نیست',
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
            )
          else
            AdminDropdown<int>(
              value: _serviceId,
              searchable: true,
              searchHint: 'جستجوی خدمت…',
              items: [
                for (final service in services)
                  (
                    service.id,
                    service.name.trim().isEmpty ? 'خدمت' : service.name.trim(),
                  ),
              ],
              onChanged: (value) {
                if (value == null || value == _serviceId) return;
                setState(() {
                  _serviceId = value;
                  _slots = const [];
                  _slotIndex = null;
                  _syncSelection();
                });
              },
            ),
          const SizedBox(height: 12),
          const KitFieldLabel('مشاور'),
          if (providers.isEmpty)
            Text(
              'مشاوری برای این انتخاب نیست',
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
            )
          else
            AdminDropdown<int>(
              value: _providerId,
              searchable: true,
              searchHint: 'جستجوی مشاور…',
              items: [
                for (final provider in providers)
                  (provider.id, _providerNames[provider.id] ?? 'مشاور'),
              ],
              onChanged: (value) {
                if (value == null || value == _providerId) return;
                setState(() {
                  _providerId = value;
                  _slots = const [];
                  _slotIndex = null;
                });
              },
            ),
          const SizedBox(height: 14),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: KitSecondaryButton(
              label: _searching ? 'در حال جستجو…' : 'جستجوی زمان آزاد',
              icon: Icons.search_rounded,
              width: 180,
              onPressed: _searching
                  ? null
                  : () {
                      _search();
                    },
            ),
          ),
          if (_slots.isNotEmpty) ...[
            const SizedBox(height: 14),
            const KitFieldLabel('زمان آزاد'),
            AdminDropdown<int>(
              value: _slotIndex,
              items: [
                for (var i = 0; i < _slots.length; i++)
                  (
                    i,
                    _slotLabel(
                      _slots[i],
                      providers: _providerNames,
                      rooms: _rooms,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _slotIndex = value),
            ),
            if (roomName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'اتاق این نوبت: $roomName',
                style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.red),
            ),
          ],
        ],
      ),
    );
  }
}

int _cancelBeforeHours(Map<String, dynamic> policy) {
  final raw = policy['cancel_before_hours'];
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? 24;
}

String _cancelPreview({required int beforeHours, required String startAt}) {
  final window = 'لغو رایگان تا $beforeHours ساعت قبل از شروع جلسه است.';
  final start = DateTime.tryParse(startAt)?.toLocal();
  if (start == null) return window;
  final hours = start.difference(DateTime.now()).inMinutes / 60;
  if (hours >= beforeHours) {
    return '$window این جلسه هنوز داخل بازهٔ رایگان است.';
  }
  return '$window این جلسه خارج از بازهٔ رایگان است و ممکن است جریمه شود.';
}

String _penaltyMessage(PenaltyInfo penalty) {
  if (penalty.withinFreeWindow) return 'جلسه بدون جریمه لغو شد';
  if (penalty.penaltyAmount > 0) {
    return 'جلسه خارج از بازهٔ رایگان لغو شد. مبلغ جریمه: ${penalty.penaltyAmount}';
  }
  return 'جلسه خارج از بازهٔ رایگان لغو شد';
}

Future<String?> showCancelSessionDialog(
  BuildContext context, {
  required ServiceSessionData session,
}) {
  final formKey = GlobalKey<_CancelBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<String>(
    context,
    title: 'لغو جلسه',
    subtitle: formBuilderJalaliDate(session.startAt),
    icon: Icons.event_busy_outlined,
    width: 520,
    height: 460,
    body: _CancelBody(key: formKey, busy: busy, session: session),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'لغو جلسه',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CancelBody extends ConsumerStatefulWidget {
  const _CancelBody({
    super.key,
    required this.busy,
    required this.session,
  });

  final ValueNotifier<bool> busy;
  final ServiceSessionData session;

  @override
  ConsumerState<_CancelBody> createState() => _CancelBodyState();
}

class _CancelBodyState extends ConsumerState<_CancelBody> {
  final _reasonCtrl = TextEditingController();
  int _beforeHours = 24;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPolicy());
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPolicy() async {
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final profile = await ref.read(centersRepositoryProvider).getMe(
            centerId: centerId,
            regionId: regionId,
          );
      if (!mounted) return;
      setState(() => _beforeHours = _cancelBeforeHours(profile.cancelPolicy));
    } catch (_) {}
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'دلیل لغو را بنویسید');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      var message = 'جلسه لغو شد';
      if (widget.session.bookingId > 0) {
        final result = await ref.read(bookingRepositoryProvider).cancelBooking(
              widget.session.bookingId,
              centerId: centerId,
              regionId: regionId,
              body: {'reason': reason},
            );
        message = _penaltyMessage(result.penalty);
      }
      await ref.read(serviceSessionsRepositoryProvider).reschedule(
            widget.session.id,
            status: 'cancelled',
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
      if (!mounted) return;
      widget.busy.value = false;
      Navigator.of(context, rootNavigator: true).pop(message);
    } catch (error) {
      widget.busy.value = false;
      if (!mounted) return;
      setState(() => _error = _failureText(error, 'لغو جلسه ناموفق بود'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _cancelPreview(
              beforeHours: _beforeHours,
              startAt: widget.session.startAt,
            ),
            style: AdminText.ts(13, FontWeight.w600, AdminTokens.ink),
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _reasonCtrl,
            label: 'دلیل لغو',
            hint: 'علت لغو را برای پرونده بنویسید',
            icon: Icons.notes_outlined,
            maxLines: 3,
            required: true,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.red),
            ),
          ],
        ],
      ),
    );
  }
}

Future<bool?> showAttendanceDialog(
  BuildContext context, {
  required ServiceSessionData session,
}) {
  final formKey = GlobalKey<_AttendanceBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ثبت حضور / غیبت',
    subtitle: formBuilderJalaliDate(session.startAt),
    icon: Icons.how_to_reg_outlined,
    width: 480,
    height: 360,
    body: _AttendanceBody(key: formKey, busy: busy, session: session),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _AttendanceBody extends ConsumerStatefulWidget {
  const _AttendanceBody({
    super.key,
    required this.busy,
    required this.session,
  });

  final ValueNotifier<bool> busy;
  final ServiceSessionData session;

  @override
  ConsumerState<_AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends ConsumerState<_AttendanceBody> {
  late String _attendance;
  String? _error;

  static const _choices = <String>['present', 'absent', 'late', 'partial'];

  @override
  void initState() {
    super.initState();
    final current = widget.session.attendance;
    _attendance = _choices.contains(current) ? current : 'present';
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(serviceSessionsRepositoryProvider).setAttendance(
            widget.session.id,
            _attendance,
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
      if (!mounted) return;
      widget.busy.value = false;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (error) {
      widget.busy.value = false;
      if (!mounted) return;
      setState(() => _error = _failureText(error, 'ثبت حضور ناموفق بود'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitFieldLabel('وضعیت حضور'),
          AdminDropdown<String>(
            value: _attendance,
            items: [
              for (final code in _choices)
                (code, ServiceSessionsStrings.attendanceLabel(code)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _attendance = value);
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.red),
            ),
          ],
        ],
      ),
    );
  }
}

Future<String?> showClinicalNoteDialog(
  BuildContext context, {
  required int caseId,
  required List<ServiceSessionData> sessions,
  ClinicalNoteData? draft,
}) {
  final editing = draft != null && draft.isDraft;
  final formKey = GlobalKey<_NoteBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<String>(
    context,
    title: editing ? 'ویرایش پیش‌نویس' : 'افزودن یادداشت',
    subtitle: editing
        ? 'پیش‌نویس را به‌روز کنید یا نهایی کنید'
        : 'عنوان، متن، نوع و در صورت نیاز پیوند جلسه',
    icon: Icons.edit_note_rounded,
    width: 640,
    height: 680,
    body: _NoteBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      sessions: sessions,
      draft: editing ? draft : null,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      if (editing) ...[
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'ذخیره پیش‌نویس',
          icon: Icons.save_outlined,
          width: 150,
          onPressed: () => formKey.currentState?.submit(finalize: false),
        ),
      ],
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: editing ? 'نهایی‌سازی' : 'ثبت یادداشت',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(finalize: true),
      ),
    ],
  );
}

class _NoteBody extends ConsumerStatefulWidget {
  const _NoteBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.sessions,
    this.draft,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final List<ServiceSessionData> sessions;
  final ClinicalNoteData? draft;

  @override
  ConsumerState<_NoteBody> createState() => _NoteBodyState();
}

class _NoteBodyState extends ConsumerState<_NoteBody> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late String _type;
  late bool _confidential;
  late int _sessionId;
  int? _savedId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _titleCtrl = TextEditingController(text: draft?.title ?? '');
    _bodyCtrl = TextEditingController(text: draft?.body ?? '');
    final type = draft?.noteType ?? 'general';
    _type = _noteTypes.any((item) => item.$1 == type) ? type : 'general';
    _confidential = draft?.confidential ?? false;
    final linked = draft?.serviceSessionId ?? 0;
    _sessionId = linked > 0 ? linked : 0;
    _savedId = draft?.id;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  List<ServiceSessionData> get _linkable {
    return widget.sessions
        .where((session) => !session.isCancelled || session.id == _sessionId)
        .toList();
  }

  String _sessionOption(ServiceSessionData session) {
    final when = formBuilderJalaliDate(session.startAt);
    final who = session.providerName.trim();
    final status = ServiceSessionsStrings.statusLabel(session.status);
    if (who.isEmpty) return '$when · $status';
    return '$when · $who · $status';
  }

  Future<void> submit({required bool finalize}) async {
    if (widget.busy.value) return;
    final body = _bodyCtrl.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'متن یادداشت را بنویسید');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final repo = ref.read(clinicalNotesRepositoryProvider);
      final sessionId = _sessionId > 0 ? _sessionId : null;
      if (_savedId == null) {
        final created = await repo.createDraft(
          widget.caseId,
          title: _titleCtrl.text.trim(),
          body: body,
          noteType: _type,
          confidential: _confidential,
          serviceSessionId: sessionId,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
        _savedId = created.id;
      } else {
        await repo.updateDraft(
          widget.caseId,
          _savedId!,
          title: _titleCtrl.text.trim(),
          body: body,
          noteType: _type,
          confidential: _confidential,
          serviceSessionId: sessionId,
          setServiceSessionId: true,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
      }
      if (finalize) {
        await repo.finalizeNote(
          widget.caseId,
          _savedId!,
          centerId: centerId,
          regionId: regionId,
          reasonCode: clinicalCaseFixedReason,
        );
      }
      if (!mounted) return;
      widget.busy.value = false;
      Navigator.of(context, rootNavigator: true).pop(finalize ? 'final' : 'draft');
    } catch (error) {
      widget.busy.value = false;
      if (!mounted) return;
      setState(
        () => _error = _failureText(
          error,
          finalize ? 'ثبت یادداشت ناموفق بود' : 'ذخیره پیش‌نویس ناموفق بود',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessions = _linkable;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _titleCtrl,
            label: 'عنوان',
            hint: 'عنوان کوتاه یادداشت',
            icon: Icons.title_outlined,
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _bodyCtrl,
            label: 'متن',
            hint: 'شرح بالینی را بنویسید',
            icon: Icons.notes_outlined,
            maxLines: 5,
            required: true,
          ),
          const SizedBox(height: 12),
          const KitFieldLabel('نوع'),
          AdminDropdown<String>(
            value: _type,
            items: [for (final type in _noteTypes) (type.$1, type.$2)],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _type = value);
            },
          ),
          const SizedBox(height: 12),
          const KitFieldLabel('پیوند جلسه'),
          AdminDropdown<int>(
            value: sessions.any((session) => session.id == _sessionId)
                ? _sessionId
                : 0,
            items: [
              (0, 'بدون پیوند به جلسه'),
              for (final session in sessions)
                (session.id, _sessionOption(session)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _sessionId = value);
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'محرمانه',
              style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink),
            ),
            subtitle: Text(
              'فقط نویسنده و نقش‌های مجاز این یادداشت را می‌بینند',
              style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
            ),
            value: _confidential,
            onChanged: (value) => setState(() => _confidential = value),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.red),
            ),
          ],
        ],
      ),
    );
  }
}
