import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

String _waitlistJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

(Color, Color) _waitlistStatusColors(String status) {
  switch (status) {
    case 'waiting':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'offered':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'booked':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'expired':
      return (AdminTokens.border, AdminTokens.muted);
    case 'cancelled':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

(Color, Color) _waitlistPriorityColors(int priority) {
  if (priority >= 5) return (AdminTokens.redPale, AdminTokens.red);
  if (priority >= 1) return (AdminTokens.orangePale, AdminTokens.orange);
  return (AdminTokens.bluePale, AdminTokens.blue);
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

class CenterWaitlistView extends ConsumerStatefulWidget {
  const CenterWaitlistView({
    super.key,
    this.highlightOffered,
    this.onConverted,
  });

  /// When non-empty, soft a soft banner and prefer these offered candidates.
  final List<WaitlistEntryData>? highlightOffered;
  final VoidCallback? onConverted;

  @override
  ConsumerState<CenterWaitlistView> createState() => _CenterWaitlistViewState();
}

class _CenterWaitlistViewState extends ConsumerState<CenterWaitlistView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<WaitlistEntryData> _rows = const [];
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];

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

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canManageWaitlistProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
        _rows = const [];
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
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final (centerId, regionId) = scope;
      final rows = await ref.read(waitlistRepositoryProvider).listEntries(
            centerId: centerId,
            regionId: regionId,
          );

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
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {
        services = const [];
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _clients = clients;
        _providers = providers;
        _services = services;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت صف انتظار';
      });
    }
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) {
        return c.fullName.isEmpty ? 'مراجع' : c.fullName;
      }
    }
    return 'مراجع';
  }

  String _serviceName(int serviceId) {
    for (final s in _services) {
      if (s.id == serviceId) {
        return s.name.isEmpty ? 'خدمت' : s.name;
      }
    }
    return 'خدمت';
  }

  String _providerName(int? providerId) {
    if (providerId == null || providerId <= 0) return 'بدون ترجیح';
    for (final p in _providers) {
      if (p.id == providerId) {
        return p.fullName.isEmpty ? 'مشاور' : p.fullName;
      }
    }
    return 'مشاور';
  }

  Set<int> get _highlightIds => {
        for (final e in widget.highlightOffered ?? const <WaitlistEntryData>[])
          e.id,
      };

  List<WaitlistEntryData> get _filtered {
    final q = _searchCtrl.text.trim();
    final highlightIds = _highlightIds;
    final preferOffered = highlightIds.isNotEmpty;
    var rows = _rows.where((r) {
      if (preferOffered && !r.isOffered && !highlightIds.contains(r.id)) {
        return false;
      }
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        _clientName(r.clientId),
        _serviceName(r.serviceId),
        _providerName(r.providerId),
        WaitlistStrings.statusLabel(r.status),
        WaitlistStrings.priorityLabel(r.priority),
      ].join(' ');
      return hay.contains(q);
    }).toList();

    if (preferOffered) {
      rows = [
        ...rows.where((r) => highlightIds.contains(r.id)),
        ...rows.where((r) => !highlightIds.contains(r.id)),
      ];
    }
    return rows;
  }

  Future<void> _openJoinDialog() async {
    final formKey = GlobalKey<_JoinWaitlistBodyState>();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: WaitlistStrings.join,
      subtitle: 'مراجع، خدمت، مشاور پیشنهادی و بازه ترجیحی را مشخص کنید',
      icon: Icons.queue_outlined,
      width: 640,
      height: 640,
      body: _JoinWaitlistBody(
        key: formKey,
        busy: busy,
        clients: _clients,
        providers: _providers,
        services: _services,
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: WaitlistStrings.join,
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    if (ok == true) await _load(soft: true);
  }

  Future<void> _leave(WaitlistEntryData row) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: WaitlistStrings.leave,
      subtitle: 'آیا از خروج «${_clientName(row.clientId)}» از صف مطمئن هستید؟',
      icon: Icons.logout_rounded,
      width: 480,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          'این ردیف از صف انتظار حذف می‌شود و وضعیت آن به لغو تغییر می‌کند.',
          style: adminCellStyle(),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: WaitlistStrings.leave,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(waitlistRepositoryProvider).leave(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'از صف خارج شد');
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خروج از صف ناموفق بود');
    }
  }

  Future<void> _convert(WaitlistEntryData row) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: WaitlistStrings.convertToBooking,
      subtitle: 'پیشنهاد زمان برای ${_clientName(row.clientId)} به رزرو تبدیل می‌شود',
      icon: Icons.event_available_outlined,
      width: 480,
      height: 300,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('خدمت: ${_serviceName(row.serviceId)}', style: adminCellStyle()),
            const SizedBox(height: 6),
            Text(
              'بازه پیشنهادی: ${_waitlistJalali(row.offeredStartAt ?? row.preferredStart)}'
              ' → ${_waitlistJalali(row.offeredEndAt ?? row.preferredEnd)}',
              style: adminCellStyle(),
            ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: WaitlistStrings.convertToBooking,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final result = await ref.read(waitlistRepositoryProvider).acceptOffer(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        result.bookingCode.isEmpty
            ? 'رزرو ثبت شد'
            : 'رزرو «${result.bookingCode}» ثبت شد',
      );
      widget.onConverted?.call();
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'تبدیل به نوبت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageWaitlistProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت صف انتظار را ندارید.')),
      );
    }

    final waiting = _rows.where((r) => r.isWaiting).length;
    final offered = _rows.where((r) => r.isOffered).length;
    final booked = _rows.where((r) => r.isBooked).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل صف',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.queue_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: WaitlistStrings.statusWaiting,
          value: CommerceFormat.qty(waiting),
          icon: Icons.hourglass_empty_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: WaitlistStrings.statusOffered,
          value: CommerceFormat.qty(offered),
          icon: Icons.mark_email_unread_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: WaitlistStrings.statusBooked,
          value: CommerceFormat.qty(booked),
          icon: Icons.event_available_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((widget.highlightOffered ?? const []).isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AdminTokens.orangePale,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AdminTokens.orange.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.swap_horiz_rounded,
                    size: 20,
                    color: AdminTokens.orange,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${WaitlistStrings.candidatesAfterCancel} · ${CommerceFormat.qty(widget.highlightOffered!.length)}',
                      style: AdminText.ts(
                        AdminText.caption,
                        FontWeight.w700,
                        AdminTokens.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          AdminFilterBar(
            children: [
              SizedBox(
                width: 160,
                child: AdminDropdown<String>(
                  value: _statusFilter,
                  items: const [
                    (_all, 'همه وضعیت‌ها'),
                    ('waiting', WaitlistStrings.statusWaiting),
                    ('offered', WaitlistStrings.statusOffered),
                    ('booked', WaitlistStrings.statusBooked),
                    ('expired', WaitlistStrings.statusExpired),
                    ('cancelled', WaitlistStrings.statusCancelled),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v ?? _all),
                ),
              ),
              Expanded(
                child: AdminSearchField(
                  controller: _searchCtrl,
                  hint: 'جستجوی مراجع، خدمت یا مشاور…',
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
                label: WaitlistStrings.join,
                icon: Icons.add_rounded,
                onPressed: _openJoinDialog,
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
        ],
      ),
      child: _table(),
    );
  }

  Widget _table() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? WaitlistStrings.emptySubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مراجع', flex: 2),
        AdminColumn('خدمت', flex: 2),
        AdminColumn('مشاور پیشنهادی', flex: 2),
        AdminColumn('اولویت', flex: 1),
        AdminColumn('پیگیری', flex: 2),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('مراجع', _clientName(r.clientId)),
              AdminMobileField('خدمت', _serviceName(r.serviceId)),
              AdminMobileField('مشاور', _providerName(r.providerId)),
              AdminMobileField(
                'اولویت',
                _Pill(
                  label: WaitlistStrings.priorityLabel(r.priority),
                  bg: _waitlistPriorityColors(r.priority).$1,
                  fg: _waitlistPriorityColors(r.priority).$2,
                ),
              ),
              AdminMobileField(
                'پیگیری',
                r.followUpNote.trim().isEmpty ? '—' : r.followUpNote.trim(),
              ),
              AdminMobileField(
                'وضعیت',
                _Pill(
                  label: WaitlistStrings.statusLabel(r.status),
                  bg: _waitlistStatusColors(r.status).$1,
                  fg: _waitlistStatusColors(r.status).$2,
                ),
              ),
            ],
            cells: [
              Text(_clientName(r.clientId), style: adminCellStyle(bold: true)),
              Text(_serviceName(r.serviceId), style: adminCellStyle()),
              Text(_providerName(r.providerId), style: adminCellStyle()),
              _Pill(
                label: WaitlistStrings.priorityLabel(r.priority),
                bg: _waitlistPriorityColors(r.priority).$1,
                fg: _waitlistPriorityColors(r.priority).$2,
              ),
              InkWell(
                onTap: () => _editFollowUp(r),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.followUpNote.trim().isEmpty
                              ? WaitlistStrings.followUpNoteHint
                              : r.followUpNote.trim(),
                          style: r.followUpNote.trim().isEmpty
                              ? adminSoftCellStyle()
                              : adminCellStyle(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.edit_note_outlined, size: 18),
                    ],
                  ),
                ),
              ),
              _Pill(
                label: WaitlistStrings.statusLabel(r.status),
                bg: _waitlistStatusColors(r.status).$1,
                fg: _waitlistStatusColors(r.status).$2,
              ),
              Wrap(
                spacing: 2,
                runSpacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (r.isOffered)
                    AdminRowActionIcon(
                      icon: Icons.event_available_outlined,
                      tooltip: WaitlistStrings.convertToBooking,
                      onTap: () => _convert(r),
                    ),
                  AdminRowActionIcon(
                    icon: Icons.phone_callback_outlined,
                    tooltip: WaitlistStrings.followUpNoteHint,
                    onTap: () => _editFollowUp(r),
                  ),
                  if (r.isWaiting || r.isOffered)
                    AdminRowActionIcon(
                      icon: Icons.logout_rounded,
                      tooltip: WaitlistStrings.leave,
                      onTap: () => _leave(r),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _editFollowUp(WaitlistEntryData row) async {
    final ctrl = TextEditingController(text: row.followUpNote);
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'یادداشت تماس پیگیری',
      subtitle: _clientName(row.clientId),
      icon: Icons.phone_callback_outlined,
      width: 500,
      height: 360,
      body: SingleChildScrollView(
        child: KitTextField(
          controller: ctrl,
          label: 'یادداشت یک‌خطی',
          hint: WaitlistStrings.followUpNoteHint,
          icon: Icons.notes_outlined,
          required: false,
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره',
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final note = ctrl.text.trim();
    ctrl.dispose();
    busy.dispose();
    if (ok != true || !mounted) return;

    final scope = _scopeOrNull();
    if (scope == null) return;
    final (centerId, regionId) = scope;
    try {
      final updated =
          await ref.read(waitlistRepositoryProvider).updateFollowUpNote(
                row.id,
                centerId: centerId,
                regionId: regionId,
                note: note,
              );
      if (!mounted) return;
      setState(() {
        _rows = [
          for (final r in _rows)
            if (r.id == row.id) updated else r,
        ];
      });
      ToastService().showSuccess(context, WaitlistStrings.followUpNoteSaved);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ذخیره یادداشت ناموفق بود');
    }
  }
}

class _JoinWaitlistBody extends ConsumerStatefulWidget {
  const _JoinWaitlistBody({
    super.key,
    required this.busy,
    required this.clients,
    required this.providers,
    required this.services,
  });

  final ValueNotifier<bool> busy;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;

  @override
  ConsumerState<_JoinWaitlistBody> createState() => _JoinWaitlistBodyState();
}

class _JoinWaitlistBodyState extends ConsumerState<_JoinWaitlistBody> {
  List<TaxonomyOption> _client = const [];
  List<TaxonomyOption> _service = const [];
  List<TaxonomyOption> _provider = const [];
  DateTime? _start;
  DateTime? _end;
  String _priority = '0';
  String? _error;

  List<TaxonomyOption> get _clientOpts => [
        for (final c in widget.clients)
          if (c.status != 'archived')
            TaxonomyOption(
              value: c.clientId,
              label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
            ),
      ];

  List<TaxonomyOption> get _serviceOpts => [
        for (final s in widget.services)
          if (s.isActive)
            TaxonomyOption(
              value: s.id,
              label: s.name.isEmpty ? 'خدمت' : s.name,
            ),
      ];

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  Future<void> _pick({required bool start}) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: (start ? _start : _end) ?? DateTime.now(),
        includeTime: true,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final clientId =
        _client.isEmpty ? null : int.tryParse('${_client.first.value}');
    final serviceId =
        _service.isEmpty ? null : int.tryParse('${_service.first.value}');
    final providerId =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    if (clientId == null || serviceId == null || _start == null || _end == null) {
      setState(() => _error = 'مراجع، خدمت و بازه ترجیحی لازم است');
      return;
    }
    if (!_end!.isAfter(_start!)) {
      setState(() => _error = 'پایان بازه باید بعد از شروع باشد');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final body = <String, dynamic>{
        'client_id': clientId,
        'service_id': serviceId,
        'preferred_start': _start!.toUtc().toIso8601String(),
        'preferred_end': _end!.toUtc().toIso8601String(),
        'priority': int.tryParse(_priority) ?? 0,
      };
      if (providerId != null) body['provider_id'] = providerId;
      await ref.read(waitlistRepositoryProvider).join(
            centerId: center.centerId,
            regionId: center.regionId,
            body: body,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'به صف اضافه شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = 'افزودن به صف ناموفق بود');
    }
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: true),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: context.outlineVariant),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined, size: 20, color: context.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value == null ? 'انتخاب تاریخ و ساعت' : CommerceFormat.dateTime(value),
                    style: adminCellStyle(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                AdminOptionPicker(
                  label: 'مراجع',
                  hint: 'جستجو و انتخاب مراجع',
                  searchHint: 'نام مراجع…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  staticOptions: _clientOpts,
                  selected: _client,
                  onChanged: (v) => setState(() => _client = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'خدمت',
                  hint: 'جستجو و انتخاب خدمت',
                  searchHint: 'نام خدمت…',
                  multiple: false,
                  required: true,
                  icon: Icons.medical_services_outlined,
                  staticOptions: _serviceOpts,
                  selected: _service,
                  onChanged: (v) => setState(() => _service = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مشاور پیشنهادی',
                  hint: 'اختیاری — بدون ترجیح بگذارید',
                  searchHint: 'نام مشاور…',
                  multiple: false,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 14),
                _dateField('شروع بازه ترجیحی', _start, () => _pick(start: true)),
                const SizedBox(height: 14),
                _dateField('پایان بازه ترجیحی', _end, () => _pick(start: false)),
                const SizedBox(height: 14),
                const KitFieldLabel('اولویت'),
                AdminDropdown<String>(
                  value: _priority,
                  items: const [
                    ('0', WaitlistStrings.priorityNormal),
                    ('3', WaitlistStrings.priorityMedium),
                    ('5', WaitlistStrings.priorityHigh),
                  ],
                  onChanged: (v) => setState(() => _priority = v ?? '0'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle().copyWith(color: AdminTokens.red)),
                ],
              ],
      ),
    );
  }
}
