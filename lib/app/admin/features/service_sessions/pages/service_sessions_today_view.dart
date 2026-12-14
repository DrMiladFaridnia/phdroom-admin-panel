// Admin · جلسات خدمت امروز — KPI + فیلتر + جدول + دیالوگ ایجاد (رزرو یا حضوری).

import 'package:booking/booking.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

class ServiceSessionsTodayView extends ConsumerStatefulWidget {
  const ServiceSessionsTodayView({super.key});

  @override
  ConsumerState<ServiceSessionsTodayView> createState() =>
      _ServiceSessionsTodayViewState();
}

class _ServiceSessionsTodayViewState
    extends ConsumerState<ServiceSessionsTodayView> {
  bool _loading = true;
  String? _error;
  List<ServiceSessionData> _rows = const [];
  List<BookingData> _bookings = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];
  final _searchCtrl = TextEditingController();
  String _statusFilter = 'همه';

  String get _today {
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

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
    if (!ref.read(canViewServiceSessionsProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final centerId = center.centerId;
      final regionId = center.regionId;
      final rows =
          await ref.read(serviceSessionsRepositoryProvider).listSessions(
                centerId: centerId,
                regionId: regionId,
                date: _today,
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

      var cases = <ClinicalCaseData>[];
      try {
        cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        cases = const [];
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

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _bookings = bookings;
        _cases = cases;
        _clients = clients;
        _providers = providers;
        _services = services;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(() {
        _loading = false;
        _error = msg.isNotEmpty ? msg : 'خطا در دریافت جلسه‌ها';
      });
    }
  }

  List<ServiceSessionData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != 'همه' && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final label = ServiceSessionsStrings.statusLabel(r.status);
      final mode = ServiceSessionsStrings.modeLabel(r.mode);
      final when = _jalali(r.startAt);
      return label.contains(q) || mode.contains(q) || when.contains(q);
    }).toList();
  }

  String _jalali(String iso) {
    final dt = DateHelper.parseApi(iso);
    if (dt == null) return '—';
    return CommerceFormat.dateTime(dt);
  }

  String _bookingLabel(BookingData b) {
    final when = _jalali(b.startAt);
    final code = b.code.isEmpty ? 'رزرو' : b.code;
    return '$code · $when · ${_faBookingStatus(b.status)}';
  }

  String _caseLabel(ClinicalCaseData c) {
    final code = c.code.isEmpty ? 'پرونده' : c.code;
    return '$code · ${_faCaseStatus(c.status)}';
  }

  String _faBookingStatus(String s) {
    switch (s) {
      case 'confirmed':
        return 'تأییدشده';
      case 'held':
        return 'هلد';
      case 'cancelled':
        return 'لغو';
      case 'completed':
        return 'انجام‌شده';
      default:
        return s.isEmpty ? '—' : s;
    }
  }

  String _faCaseStatus(String s) {
    switch (s) {
      case 'open':
        return 'باز';
      case 'closed':
        return 'بسته';
      default:
        return s.isEmpty ? '—' : s;
    }
  }

  (Color, Color) _statusColors(String status) {
    switch (status) {
      case 'scheduled':
        return (AdminTokens.bluePale, AdminTokens.blue);
      case 'in_progress':
        return (AdminTokens.orangePale, AdminTokens.orange);
      case 'documented':
        return (AdminTokens.greenPale, AdminTokens.green);
      case 'locked':
        return (AdminTokens.purplePale, AdminTokens.purple);
      case 'cancelled':
        return (AdminTokens.redPale, AdminTokens.red);
      default:
        return (AdminTokens.border, AdminTokens.muted);
    }
  }

  Future<void> _openCreateDialog() async {
    if (!ref.read(canManageServiceSessionsProvider)) return;
    List<TaxonomyOption> bookingPick = const [];
    List<TaxonomyOption> casePick = const [];
    List<TaxonomyOption> clientPick = const [];
    List<TaxonomyOption> providerPick = const [];
    List<TaxonomyOption> servicePick = const [];
    DateTime? startAt;
    var mode = 'in_person';
    var tab = 0; // 0 = from booking, 1 = direct walk-in
    String? formError;
    final busy = ValueNotifier(false);

    final bookingOpts = [
      for (final b in _bookings)
        if (b.status == 'confirmed')
          TaxonomyOption(value: b.id, label: _bookingLabel(b)),
    ];
    final caseOpts = [
      for (final c in _cases)
        if (c.isOpen) TaxonomyOption(value: c.id, label: _caseLabel(c)),
    ];
    final clientOpts = [
      for (final c in _clients)
        if (c.status != 'archived')
          TaxonomyOption(
            value: c.clientId,
            label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
          ),
    ];
    final providerOpts = [
      for (final pvd in _providers)
        TaxonomyOption(
          value: pvd.id,
          label: pvd.fullName.isEmpty ? 'متخصص' : pvd.fullName,
        ),
    ];
    final serviceOpts = [
      for (final s in _services)
        if (s.isActive)
          TaxonomyOption(
            value: s.id,
            label: s.name.isEmpty ? 'خدمت' : s.name,
          ),
    ];

    // Prefer walk-in when no confirmed booking/open case is ready.
    if (bookingOpts.isEmpty || caseOpts.isEmpty) {
      tab = 1;
    }

    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد جلسه',
      subtitle: 'از روی رزرو تأییدشده، یا جلسه حضوری مستقیم',
      icon: Icons.event_note_outlined,
      width: 640,
      height: 620,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> pickStart() async {
            final picked = await showDialog<DateTime>(
              context: ctx,
              builder: (_) => JalaliDateTimePickerDialog(
                initial: startAt ?? DateTime.now(),
                includeTime: true,
              ),
            );
            if (picked != null) setLocal(() => startAt = picked);
          }

          Future<void> submit() async {
            if (busy.value) return;
            final center =
                p.Provider.of<CenterProvider>(ctx, listen: false);
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final repo = ref.read(serviceSessionsRepositoryProvider);
              if (tab == 0) {
                final bookingId = bookingPick.isEmpty
                    ? null
                    : int.tryParse('${bookingPick.first.value}');
                final caseId = casePick.isEmpty
                    ? null
                    : int.tryParse('${casePick.first.value}');
                if (bookingId == null || caseId == null) {
                  busy.value = false;
                  setLocal(() => formError = 'رزرو و پرونده لازم است');
                  return;
                }
                await repo.createFromBooking(
                  bookingId: bookingId,
                  caseId: caseId,
                  mode: mode,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              } else {
                final clientId = clientPick.isEmpty
                    ? null
                    : int.tryParse('${clientPick.first.value}');
                final providerId = providerPick.isEmpty
                    ? null
                    : int.tryParse('${providerPick.first.value}');
                final serviceId = servicePick.isEmpty
                    ? null
                    : int.tryParse('${servicePick.first.value}');
                final caseId = casePick.isEmpty
                    ? null
                    : int.tryParse('${casePick.first.value}');
                if (clientId == null ||
                    providerId == null ||
                    serviceId == null ||
                    startAt == null) {
                  busy.value = false;
                  setLocal(
                    () => formError =
                        'مراجع، متخصص، خدمت و زمان شروع لازم است',
                  );
                  return;
                }
                await repo.createDirect(
                  clientId: clientId,
                  providerId: providerId,
                  serviceId: serviceId,
                  startAtIso: startAt!.toUtc().toIso8601String(),
                  mode: mode,
                  caseId: caseId,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              }
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              final msg = e is DioException
                  ? e.friendlyMessage.trim()
                  : e.toString().trim();
              setLocal(
                () => formError = msg.isNotEmpty
                    ? msg
                    : 'ایجاد جلسه ناموفق بود',
              );
            }
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('از رزرو'),
                      selected: tab == 0,
                      onSelected: (_) => setLocal(() {
                        tab = 0;
                        formError = null;
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('حضوری مستقیم'),
                      selected: tab == 1,
                      onSelected: (_) => setLocal(() {
                        tab = 1;
                        formError = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (tab == 0) ...[
                  if (bookingOpts.isEmpty)
                    Text(
                      'رزرو تأییدشده‌ای نیست — تب «حضوری مستقیم» را امتحان کنید یا از پذیرش رزرو بسازید.',
                      style: adminSoftCellStyle(),
                    )
                  else
                    AdminOptionPicker(
                      label: 'رزرو',
                      hint: 'جستجو و انتخاب رزرو',
                      searchHint: 'کد یا زمان…',
                      multiple: false,
                      required: true,
                      icon: Icons.event_available_outlined,
                      staticOptions: bookingOpts,
                      selected: bookingPick,
                      onChanged: (v) => setLocal(() => bookingPick = v),
                    ),
                  const SizedBox(height: 14),
                  if (caseOpts.isEmpty)
                    Text(
                      'پرونده باز نیست — در مسیر حضوری مستقیم، پرونده به‌صورت خودکار ساخته می‌شود.',
                      style: adminSoftCellStyle(),
                    )
                  else
                    AdminOptionPicker(
                      label: 'پرونده بالینی',
                      hint: 'جستجو و انتخاب پرونده',
                      searchHint: 'کد پرونده…',
                      multiple: false,
                      required: true,
                      icon: Icons.folder_shared_outlined,
                      staticOptions: caseOpts,
                      selected: casePick,
                      onChanged: (v) => setLocal(() => casePick = v),
                    ),
                ] else ...[
                  AdminOptionPicker(
                    label: 'مراجع',
                    hint: 'جستجو و انتخاب مراجع',
                    searchHint: 'نام مراجع…',
                    multiple: false,
                    required: true,
                    icon: Icons.person_outline,
                    staticOptions: clientOpts,
                    selected: clientPick,
                    onChanged: (v) => setLocal(() => clientPick = v),
                  ),
                  const SizedBox(height: 14),
                  AdminOptionPicker(
                    label: 'متخصص',
                    hint: 'جستجو و انتخاب متخصص',
                    searchHint: 'نام متخصص…',
                    multiple: false,
                    required: true,
                    icon: Icons.badge_outlined,
                    staticOptions: providerOpts,
                    selected: providerPick,
                    onChanged: (v) => setLocal(() => providerPick = v),
                  ),
                  const SizedBox(height: 14),
                  AdminOptionPicker(
                    label: 'خدمت',
                    hint: 'جستجو و انتخاب خدمت',
                    searchHint: 'نام خدمت…',
                    multiple: false,
                    required: true,
                    icon: Icons.medical_services_outlined,
                    staticOptions: serviceOpts,
                    selected: servicePick,
                    onChanged: (v) => setLocal(() => servicePick = v),
                  ),
                  const SizedBox(height: 14),
                  KitFieldLabel('زمان شروع (جلالی)'),
                  InkWell(
                    onTap: pickStart,
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                        border: OutlineInputBorder(),
                      ),
                      child: Text(
                        startAt == null
                            ? 'انتخاب تاریخ و ساعت'
                            : CommerceFormat.dateTime(startAt!),
                        style: adminCellStyle(),
                      ),
                    ),
                  ),
                  if (caseOpts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    AdminOptionPicker(
                      label: 'پرونده (اختیاری)',
                      hint: 'در صورت خالی بودن، پرونده باز ساخته می‌شود',
                      searchHint: 'کد پرونده…',
                      multiple: false,
                      required: false,
                      icon: Icons.folder_shared_outlined,
                      staticOptions: caseOpts,
                      selected: casePick,
                      onChanged: (v) => setLocal(() => casePick = v),
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                const KitFieldLabel('نحوه برگزاری'),
                AdminDropdown<String>(
                  value: mode,
                  items: const [
                    ('in_person', 'حضوری'),
                    ('online', 'آنلاین'),
                    ('phone', 'تلفنی'),
                  ],
                  onChanged: (v) =>
                      setLocal(() => mode = v ?? 'in_person'),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    KitSecondaryButton(
                      label: 'انصراف',
                      onPressed: () => Navigator.of(
                        context,
                        rootNavigator: true,
                      ).pop(false),
                    ),
                    const SizedBox(width: 10),
                    AdminPrimaryButton(
                      busy: busy,
                      label: 'ایجاد جلسه',
                      icon: Icons.check_rounded,
                      onPressed: () {
                        submit();
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    busy.dispose();
    if (ok == true && mounted) {
      ToastService().showSuccess(context, 'جلسه ایجاد شد');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewServiceSessionsProvider);
    final canManage = ref.watch(canManageServiceSessionsProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ جلسه‌ها را ندارید.')),
      );
    }

    final filtered = _filtered;
    final scheduled =
        _rows.where((r) => r.status == 'scheduled').length;
    final inProgress =
        _rows.where((r) => r.status == 'in_progress').length;
    final locked = _rows.where((r) => r.status == 'locked').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && filtered.isEmpty,
      emptyTitle: 'جلسه‌ای برای امروز نیست',
      emptySubtitle: canManage
          ? 'با «ایجاد جلسه» از روی رزرو یا مسیر حضوری مستقیم بسازید'
          : 'جلسه‌های امروز در دسترس شما خالی است',
      kpis: [
        AdminKpiData(
          label: 'کل امروز',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.event_available_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: ServiceSessionsStrings.statusScheduled,
          value: CommerceFormat.qty(scheduled),
          icon: Icons.schedule_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: ServiceSessionsStrings.statusInProgress,
          value: CommerceFormat.qty(inProgress),
          icon: Icons.play_circle_outline,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: ServiceSessionsStrings.lockedLabel,
          value: CommerceFormat.qty(locked),
          icon: Icons.lock_outline,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در وضعیت یا زمان…',
            onChanged: (_) => setState(() {}),
            width: 260,
          ),
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('scheduled', ServiceSessionsStrings.statusScheduled),
                ('in_progress', ServiceSessionsStrings.statusInProgress),
                ('documented', ServiceSessionsStrings.statusDocumented),
                ('locked', ServiceSessionsStrings.statusLocked),
                ('cancelled', ServiceSessionsStrings.statusCancelled),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? 'همه'),
            ),
          ),
          AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => setState(() {
              _searchCtrl.clear();
              _statusFilter = 'همه';
            }),
          ),
          if (canManage)
            AdminButton(
              label: 'ایجاد جلسه',
              icon: Icons.add_rounded,
              onPressed: _openCreateDialog,
            ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('زمان شروع', flex: 2),
          AdminColumn('مراجع', flex: 2),
          AdminColumn('نحوه', flex: 1),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('حضور', flex: 1),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final row in filtered)
            AdminRowData(
              mobile: [
                AdminMobileField('زمان', _jalali(row.startAt)),
                AdminMobileField(
                  'مراجع',
                  row.clientName.isEmpty ? '—' : row.clientName,
                ),
                AdminMobileField(
                  'وضعیت',
                  ServiceSessionsStrings.statusLabel(row.status),
                ),
                AdminMobileField(
                  'نحوه',
                  ServiceSessionsStrings.modeLabel(row.mode),
                ),
                AdminMobileField(
                  'حضور',
                  ServiceSessionsStrings.attendanceLabel(row.attendance),
                ),
                if (row.packageLabel.isNotEmpty)
                  AdminMobileField('پکیج', row.packageLabel),
                if (row.consentOk != null)
                  AdminMobileField(
                    'رضایت',
                    row.consentOk == true
                        ? 'تأیید شد'
                        : 'نیاز به امضا',
                  ),
              ],
              cells: [
                Text(_jalali(row.startAt), style: adminCellStyle(bold: true)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      row.clientName.isEmpty ? '—' : row.clientName,
                      style: adminCellStyle(bold: true),
                    ),
                    if (row.packageLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _MiniBadge(
                        label: row.packageLabel,
                        bg: const Color(0xFFECFDF5),
                        fg: const Color(0xFF047857),
                      ),
                    ],
                  ],
                ),
                Text(
                  ServiceSessionsStrings.modeLabel(row.mode),
                  style: adminCellStyle(),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Builder(
                      builder: (_) {
                        final (bg, fg) = _statusColors(row.status);
                        return _MiniBadge(
                          label: ServiceSessionsStrings.statusLabel(row.status),
                          bg: bg,
                          fg: fg,
                        );
                      },
                    ),
                    if (row.consentOk == true)
                      const _MiniBadge(
                        label: 'رضایت‌نامه تأیید شد ✓',
                        bg: Color(0xFFECFDF5),
                        fg: Color(0xFF047857),
                      )
                    else if (row.consentOk == false)
                      const _MiniBadge(
                        label: 'نیاز به امضای رضایت‌نامه',
                        bg: Color(0xFFFFF7ED),
                        fg: Color(0xFFC2410C),
                      ),
                  ],
                ),
                Text(
                  ServiceSessionsStrings.attendanceLabel(row.attendance),
                  style: adminCellStyle(),
                ),
                AdminRowActionIcon(
                  icon: Icons.visibility_outlined,
                  tooltip: 'جزئیات',
                  onTap: () => context.go('/service-sessions/${row.id}'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.label,
    required this.bg,
    required this.fg,
  });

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
