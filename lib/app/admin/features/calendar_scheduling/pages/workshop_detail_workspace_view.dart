// جزئیات کارگاه — ۴ تب: جلسات، ثبت‌نام، حضور ماتریسی، گواهی.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

void _popDialog(BuildContext dialogContext, [bool ok = false]) {
  Navigator.of(dialogContext, rootNavigator: true).pop(ok);
}

class WorkshopDetailWorkspaceView extends ConsumerStatefulWidget {
  const WorkshopDetailWorkspaceView({super.key, required this.eventId});

  final int eventId;

  @override
  ConsumerState<WorkshopDetailWorkspaceView> createState() =>
      _WorkshopDetailWorkspaceViewState();
}

class _WorkshopDetailWorkspaceViewState
    extends ConsumerState<WorkshopDetailWorkspaceView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _loading = true;
  bool _busy = false;
  String _error = '';
  GroupEventData? _event;
  List<ClientSummary> _clients = const [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load({bool soft = false}) async {
    setState(() {
      if (!soft || _event == null) _loading = true;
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
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری جزئیات کارگاه ناموفق بود';
      });
    }
  }

  String _clientName(int id) {
    for (final c in _clients) {
      if (c.clientId == id) {
        return c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim();
      }
    }
    return 'مراجع';
  }

  String _jalaliRange(String? startIso, String? endIso) {
    final s = DateTime.tryParse(startIso ?? '')?.toLocal();
    if (s == null) return '—';
    final j = Jalali.fromDateTime(s);
    final start =
        '${studioFaNum(j.day)} ${studioJalaliMonths[j.month - 1]} · ${studioHm(s)}';
    final e = DateTime.tryParse(endIso ?? '')?.toLocal();
    if (e == null) return start;
    return '$start – ${studioHm(e)}';
  }

  Future<void> _attachOnline() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).attachOnlineSession(
            widget.eventId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'لینک آنلاین آماده شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(
        context,
        GroupEventsStrings.onlineNotConfigured,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addSession() async {
    var start = DateTime.now().add(const Duration(days: 7));
    var end = start.add(const Duration(hours: 1, minutes: 30));
    final notesCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    VoidCallback? submitFn;
    final ok = await showAdminDialog<bool>(
      context,
      title: 'جلسه جدید',
      subtitle: 'افزودن جلسه به دوره چندجلسه‌ای',
      icon: Icons.event_available_outlined,
      width: 520,
      height: 440,
      body: StatefulBuilder(
        builder: (dialogContext, setLocal) {
          Future<void> submit() async {
            if (busy.value) return;
            if (!end.isAfter(start)) return;
            busy.value = true;
            try {
              final center = p.Provider.of<CenterProvider>(
                dialogContext,
                listen: false,
              );
              await ref.read(groupEventsRepositoryProvider).addSession(
                    widget.eventId,
                    startAt: start.toUtc().toIso8601String(),
                    endAt: end.toUtc().toIso8601String(),
                    notes: notesCtrl.text.trim(),
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
              if (!dialogContext.mounted) return;
              _popDialog(dialogContext, true);
            } catch (_) {
              busy.value = false;
            }
          }

          submitFn = () {
            submit();
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('شروع'),
                subtitle: Text(_jalaliRange(start.toIso8601String(), null)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () async {
                  final picked = await showDialog<DateTime>(
                    context: dialogContext,
                    builder: (_) => JalaliDateTimePickerDialog(
                      initial: start,
                      includeTime: true,
                    ),
                  );
                  if (picked != null) setLocal(() => start = picked);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('پایان'),
                subtitle: Text(_jalaliRange(end.toIso8601String(), null)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () async {
                  final picked = await showDialog<DateTime>(
                    context: dialogContext,
                    builder: (_) => JalaliDateTimePickerDialog(
                      initial: end,
                      includeTime: true,
                    ),
                  );
                  if (picked != null) setLocal(() => end = picked);
                },
              ),
              KitTextField(
                controller: notesCtrl,
                label: 'یادداشت',
                icon: Icons.notes_outlined,
                maxLines: 2,
                hint: 'اختیاری',
              ),
            ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'افزودن',
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    notesCtrl.dispose();
    busy.dispose();
    if (ok == true) await _load(soft: true);
  }

  Future<void> _register() async {
    List<TaxonomyOption> selected = const [];
    final busy = ValueNotifier(false);
    VoidCallback? submitFn;
    final ok = await showAdminDialog<bool>(
      context,
      title: GroupEventsStrings.registerTitle,
      subtitle: 'مراجع را برای ثبت‌نام انتخاب کنید',
      icon: Icons.person_add_outlined,
      width: 500,
      height: 380,
      body: StatefulBuilder(
        builder: (dialogContext, setLocal) {
          final opts = [
            for (final c in _clients)
              if (c.status != 'archived')
                TaxonomyOption(
                  value: c.clientId,
                  label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
                ),
          ];
          Future<void> submit() async {
            if (busy.value) return;
            final clientId = selected.isEmpty
                ? null
                : int.tryParse('${selected.first.value}');
            if (clientId == null) return;
            busy.value = true;
            try {
              final center = p.Provider.of<CenterProvider>(
                dialogContext,
                listen: false,
              );
              await ref.read(groupEventsRepositoryProvider).register(
                    widget.eventId,
                    clientId: clientId,
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
              if (!dialogContext.mounted) return;
              _popDialog(dialogContext, true);
            } catch (_) {
              busy.value = false;
              if (!dialogContext.mounted) return;
              ToastService().showError(
                dialogContext,
                GroupEventsStrings.capacityFull,
              );
            }
          }

          submitFn = () {
            submit();
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'مراجع',
                  hint: 'جستجو و انتخاب مراجع',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  staticOptions: opts,
                  selected: selected,
                  onChanged: (v) => setLocal(() => selected = v),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: GroupEventsStrings.registerTitle,
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    busy.dispose();
    if (ok == true && mounted) {
      ToastService().showSuccess(context, 'ثبت‌نام انجام شد');
      await _load(soft: true);
    }
  }

  Future<void> _toggleMatrix(
    GroupRegistrationData reg,
    int sessionId,
    String current,
  ) async {
    final next = current == 'present'
        ? 'absent'
        : current == 'absent'
            ? ''
            : 'present';
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).setAttendance(
            reg.id,
            attendance: next,
            sessionId: sessionId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'به‌روزرسانی حضور ناموفق بود');
    }
  }

  Future<void> _markPaid(GroupRegistrationData reg) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).markPaid(
            reg.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت پرداخت ناموفق بود');
    }
  }

  Future<void> _printCertificate(GroupRegistrationData reg) async {
    final event = _event;
    if (event == null) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final centerTitle =
        (center.currentCenter?.name.trim().isNotEmpty ?? false)
            ? center.currentCenter!.name.trim()
            : 'مرکز مشاوره';
    final name = _clientName(reg.clientId);
    final j = Jalali.now();
    final dateLabel =
        '${studioFaNum(j.day)} ${studioJalaliMonths[j.month - 1]} ${studioFaNum(j.year)}';
    final text = '''
════════════════════════════════════
سربرگ مرکز · $centerTitle
════════════════════════════════════

گواهی حضور در کارگاه / دوره گروهی

بدین‌وسیله گواهی می‌شود که «$name»
در کارگاه «${event.title}»
با موفقیت حضور داشته‌اند.

تاریخ صدور: $dateLabel
وضعیت ثبت‌نام: ${GroupEventsStrings.statusLabel(reg.status)}

— سامانه تابان —
''';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    await showAdminDialog<void>(
      context,
      title: 'گواهی حضور',
      subtitle: 'متن گواهی با سربرگ مرکز (کپی شد)',
      icon: Icons.workspace_premium_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: SelectableText(
          text,
          style: AdminText.ts(AdminText.cell, FontWeight.w500, AdminTokens.ink),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: AdminPage(
          loading: _loading,
          error: _error,
          onRetry: _load,
          empty: !_loading && _error.isEmpty && event == null,
          emptyTitle: 'کارگاه یافت نشد',
          kpis: [
            AdminKpiData(
              label: 'ظرفیت',
              value: event == null
                  ? '—'
                  : '${studioFaNum(event.seatsTaken)}/${studioFaNum(event.capacity)}',
              icon: Icons.event_available_outlined,
              tone: KpiTone.blue,
            ),
            AdminKpiData(
              label: 'شیوه',
              value: event == null
                  ? '—'
                  : GroupEventsStrings.modeLabel(event.mode),
              icon: Icons.place_outlined,
              tone: KpiTone.purple,
            ),
            AdminKpiData(
              label: 'جلسات',
              value: event == null
                  ? '—'
                  : studioFaNum(
                      event.sessions.isEmpty ? 1 : event.sessions.length,
                    ),
              icon: Icons.view_week_outlined,
              tone: KpiTone.green,
            ),
          ],
          filter: AdminFilterBar(
            children: [
              Expanded(
                child: Text(
                  event?.title ?? 'کارگاه',
                  style: AdminText.ts(
                    AdminText.sectionTitle,
                    FontWeight.w700,
                    AdminTokens.ink,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AdminButton(
                label: 'ثبت‌نام',
                icon: Icons.person_add_outlined,
                onPressed: _register,
              ),
              AdminButton(
                label: 'بازگشت',
                icon: Icons.arrow_forward_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: () =>
                    context.go('/calendar-scheduling?tab=4'),
              ),
            ],
          ),
          child: event == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TabBar(
                      controller: _tabs,
                      labelColor: AdminTokens.blue,
                      unselectedLabelColor: AdminTokens.muted,
                      indicatorColor: AdminTokens.blue,
                      isScrollable: true,
                      tabs: const [
                        Tab(text: 'جلسات و لینک آنلاین'),
                        Tab(text: 'ثبت‌نام‌شدگان و پرداخت'),
                        Tab(text: 'حضوروغیاب ماتریسی'),
                        Tab(text: 'جزوه و گواهی حضور'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        controller: _tabs,
                        children: [
                          _sessionsTab(event),
                          _registrationsTab(event),
                          _matrixTab(event),
                          _certsTab(event),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _sessionsTab(GroupEventData event) {
    final sessions = event.sessions.isEmpty
        ? [
            GroupSessionData(
              id: 0,
              eventId: event.id,
              startAt: event.startAt,
              endAt: event.endAt,
            ),
          ]
        : event.sessions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AdminButton(
              label: 'ساخت/ورود به اتاق آنلاین',
              icon: Icons.videocam_outlined,
              onPressed: _busy ? null : _attachOnline,
            ),
            const SizedBox(width: 8),
            AdminButton(
              label: 'جلسه جدید',
              icon: Icons.add_rounded,
              kind: AdminButtonKind.ghost,
              onPressed: _addSession,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: AdminTableBox(
            columns: const [
              AdminColumn('جلسه', flex: 1),
              AdminColumn('زمان', flex: 3),
              AdminColumn('اتاق آنلاین', flex: 2),
              AdminColumn('یادداشت', flex: 2),
            ],
            rows: [
              for (var i = 0; i < sessions.length; i++)
                AdminRowData(
                  mobile: [
                    AdminMobileField('جلسه', studioFaNum(i + 1)),
                    AdminMobileField(
                      'زمان',
                      _jalaliRange(sessions[i].startAt, sessions[i].endAt),
                    ),
                  ],
                  cells: [
                    Text(studioFaNum(i + 1), style: adminCellStyle(bold: true)),
                    Text(
                      _jalaliRange(sessions[i].startAt, sessions[i].endAt),
                      style: adminCellStyle(),
                    ),
                    Text(
                      sessions[i].hasOnlineRoom
                          ? 'اتاق ${studioFaNum(sessions[i].onlineRoomId!)}'
                          : '—',
                      style: adminCellStyle(),
                    ),
                    Text(
                      sessions[i].notes.isEmpty ? '—' : sessions[i].notes,
                      style: adminSoftCellStyle(),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _registrationsTab(GroupEventData event) {
    final regs =
        event.registrations.where((r) => !r.isCancelled).toList(growable: false);
    return AdminTableBox(
      columns: const [
        AdminColumn('مراجع', flex: 3),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn('پرداخت', flex: 2),
        AdminColumn('عملیات', flex: 2),
      ],
      rows: [
        for (final r in regs)
          AdminRowData(
            mobile: [
              AdminMobileField('مراجع', _clientName(r.clientId)),
              AdminMobileField(
                'وضعیت',
                GroupEventsStrings.statusLabel(r.status),
              ),
            ],
            cells: [
              Text(_clientName(r.clientId), style: adminCellStyle(bold: true)),
              Text(
                GroupEventsStrings.statusLabel(r.status),
                style: adminCellStyle(),
              ),
              Text(
                r.isPaid
                    ? 'پرداخت‌شده'
                    : (r.orderId != null ? 'در انتظار' : 'بدون فاکتور'),
                style: adminCellStyle(),
              ),
              if (!r.isPaid)
                AdminButton(
                  label: 'تأیید پرداخت',
                  kind: AdminButtonKind.ghost,
                  onPressed: () => _markPaid(r),
                )
              else
                Text('✓', style: adminCellStyle()),
            ],
          ),
      ],
    );
  }

  Widget _matrixTab(GroupEventData event) {
    final sessions = event.sessions.isEmpty
        ? [
            GroupSessionData(
              id: 0,
              eventId: event.id,
              startAt: event.startAt,
              endAt: event.endAt,
            ),
          ]
        : event.sessions;
    final regs =
        event.registrations.where((r) => r.isActive).toList(growable: false);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(
            AdminTokens.blue.withValues(alpha: 0.06),
          ),
          columns: [
            const DataColumn(label: Text('مراجع')),
            for (var i = 0; i < sessions.length; i++)
              DataColumn(label: Text('جلسه ${studioFaNum(i + 1)}')),
          ],
          rows: [
            for (final r in regs)
              DataRow(
                cells: [
                  DataCell(Text(_clientName(r.clientId))),
                  for (final s in sessions)
                    DataCell(
                      InkWell(
                        onTap: s.id <= 0
                            ? null
                            : () => _toggleMatrix(
                                  r,
                                  s.id,
                                  r.attendanceForSession(s.id),
                                ),
                        child: _AttendChip(
                          value: s.id <= 0
                              ? r.attendance
                              : r.attendanceForSession(s.id),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _certsTab(GroupEventData event) {
    final present = event.registrations
        .where((r) => r.isActive && (r.attendance == 'present' || r.isPaid))
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'چاپ گواهی حضور با سربرگ مرکز برای شرکت‌کنندگان',
          style: AdminText.ts(AdminText.caption, FontWeight.w500, AdminTokens.muted),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: AdminTableBox(
            columns: const [
              AdminColumn('مراجع', flex: 3),
              AdminColumn('حضور', flex: 2),
              AdminColumn('گواهی', flex: 2),
            ],
            rows: [
              for (final r in present)
                AdminRowData(
                  mobile: [
                    AdminMobileField('مراجع', _clientName(r.clientId)),
                  ],
                  cells: [
                    Text(_clientName(r.clientId), style: adminCellStyle(bold: true)),
                    Text(
                      GroupEventsStrings.attendanceLabel(r.attendance),
                      style: adminCellStyle(),
                    ),
                    AdminButton(
                      label: 'چاپ گواهی',
                      icon: Icons.print_outlined,
                      kind: AdminButtonKind.ghost,
                      onPressed: () => _printCertificate(r),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttendChip extends StatelessWidget {
  const _AttendChip({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    final present = value == 'present';
    final absent = value == 'absent';
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: present
            ? const Color(0xFFDCFCE7)
            : absent
                ? const Color(0xFFFEE2E2)
                : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: present
              ? const Color(0xFF16A34A)
              : absent
                  ? const Color(0xFFDC2626)
                  : AdminTokens.border,
        ),
      ),
      child: Icon(
        present
            ? Icons.check_rounded
            : absent
                ? Icons.close_rounded
                : Icons.remove_rounded,
        size: 18,
        color: present
            ? const Color(0xFF16A34A)
            : absent
                ? const Color(0xFFDC2626)
                : AdminTokens.muted,
      ),
    );
  }
}
