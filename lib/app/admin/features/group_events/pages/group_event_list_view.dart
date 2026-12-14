import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/required_resources_section.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

String _geJalali(String? iso) {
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

class GroupEventListView extends ConsumerStatefulWidget {
  const GroupEventListView({super.key});

  @override
  ConsumerState<GroupEventListView> createState() => _GroupEventListViewState();
}

class _GroupEventListViewState extends ConsumerState<GroupEventListView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String _error = '';
  List<GroupEventData> _items = const [];
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];

  final _searchCtrl = TextEditingController();
  String _modeFilter = _all;
  String _pubFilter = _all;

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
    final canManage = ref.read(canManageGroupEventsProvider);
    final canRegister = ref.read(canRegisterGroupEventsProvider);
    if (!canManage && !canRegister) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = '';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _items.isEmpty) {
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
      final rows = await ref.read(groupEventsRepositoryProvider).listEvents(
            centerId: centerId,
            regionId: regionId,
          );

      var clients = <ClientSummary>[];
      var providers = <ProviderSummary>[];
      var services = <ServiceData>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}
      try {
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _items = rows;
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
        _error = 'بارگذاری رویدادها ناموفق بود';
      });
    }
  }

  String _serviceName(int id) {
    for (final s in _services) {
      if (s.id == id) return s.name.isEmpty ? 'خدمت' : s.name;
    }
    return 'خدمت';
  }

  String _providerName(int? id) {
    if (id == null || id <= 0) return '—';
    for (final p in _providers) {
      if (p.id == id) return p.fullName.isEmpty ? 'مجری' : p.fullName;
    }
    return 'مجری';
  }

  String _clientName(int id) {
    for (final c in _clients) {
      if (c.clientId == id) return c.fullName.isEmpty ? 'مراجع' : c.fullName;
    }
    return 'مراجع';
  }

  List<GroupEventData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((e) {
      if (_modeFilter != _all && e.mode != _modeFilter) return false;
      if (_pubFilter == 'published' && !e.isPublished) return false;
      if (_pubFilter == 'draft' && e.isPublished) return false;
      if (q.isEmpty) return true;
      final hay =
          '${e.title} ${_serviceName(e.serviceId)} ${_providerName(e.providerId)} '
          '${GroupEventsStrings.modeLabel(e.mode)}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    if (!ref.read(canManageGroupEventsProvider)) return;
    final formKey = GlobalKey<_CreateEventBodyState>();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: GroupEventsStrings.createTitle,
      subtitle: 'عنوان، خدمت، ظرفیت، مجری، هزینه و زمان را مشخص کنید',
      icon: Icons.groups_outlined,
      width: 620,
      height: 720,
      body: _CreateEventBody(
        key: formKey,
        providers: _providers,
        services: _services,
        busy: busy,
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: GroupEventsStrings.createTitle,
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    busy.dispose();
    if (ok == true) await _load(soft: true);
  }

  Future<void> _openParticipants(GroupEventData event) async {
    final formKey = GlobalKey<_ParticipantsBodyState>();
    final busy = ValueNotifier<bool>(false);
    final canRegister = ref.read(canRegisterGroupEventsProvider);
    await showAdminDialog<void>(
      context,
      title: GroupEventsStrings.participantsTitle,
      subtitle: event.title,
      icon: Icons.people_outline,
      width: 780,
      height: 660,
      body: _ParticipantsBody(
        key: formKey,
        eventId: event.id,
        clients: _clients,
        clientName: _clientName,
        canRegister: canRegister,
        busy: busy,
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        if (canRegister) ...[
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: busy,
            label: GroupEventsStrings.registerTitle,
            icon: Icons.person_add_outlined,
            onPressed: () => formKey.currentState?.register(),
          ),
        ],
      ],
    );
    busy.dispose();
    await _load(soft: true);
  }

  Future<void> _openQuickAttendance(GroupEventData event) async {
    if (!ref.read(canManageGroupEventsProvider)) return;
    await showAdminDialog<void>(
      context,
      title: GroupEventsStrings.attendanceTitle,
      subtitle: event.title,
      icon: Icons.fact_check_outlined,
      width: 780,
      height: 660,
      body: _QuickAttendanceBody(
        eventId: event.id,
        clientName: _clientName,
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    await _load(soft: true);
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageGroupEventsProvider);
    final canRegister = ref.watch(canRegisterGroupEventsProvider);
    if (!canManage && !canRegister) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده کارگاه‌ها را ندارید.')),
      );
    }

    final published = _items.where((e) => e.isPublished).length;
    final full = _items.where((e) => e.isFull).length;
    final online = _items.where((e) => e.isOnline).length;

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل رویدادها',
          value: CommerceFormat.qty(_items.length),
          icon: Icons.groups_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: GroupEventsStrings.published,
          value: CommerceFormat.qty(published),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'ظرفیت تکمیل',
          value: CommerceFormat.qty(full),
          icon: Icons.event_busy_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'آنلاین / ترکیبی',
          value: CommerceFormat.qty(online),
          icon: Icons.videocam_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _modeFilter,
              items: const [
                (_all, 'همه شیوه‌ها'),
                ('in_person', 'حضوری'),
                ('online', 'آنلاین'),
                ('hybrid', 'ترکیبی'),
              ],
              onChanged: (v) => setState(() => _modeFilter = v ?? _all),
            ),
          ),
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _pubFilter,
              items: const [
                (_all, 'همه انتشار'),
                ('published', GroupEventsStrings.published),
                ('draft', GroupEventsStrings.draft),
              ],
              onChanged: (v) => setState(() => _pubFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی عنوان، خدمت یا مجری…',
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
          if (canManage)
            AdminButton(
              label: GroupEventsStrings.createTitle,
              icon: Icons.add_rounded,
              onPressed: _openCreate,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _modeFilter = _all;
              _pubFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
        ],
      ),
      child: _eventGrid(canManage: canManage, canRegister: canRegister),
    );
  }

  Widget _eventGrid({required bool canManage, required bool canRegister}) {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _items.isEmpty
              ? GroupEventsStrings.emptyList
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AdminTokens.gap;
        final maxW = constraints.maxWidth;
        final cols = maxW >= 1100
            ? 3
            : maxW >= 720
                ? 2
                : 1;
        final cardW = cols == 1 ? maxW : (maxW - gap * (cols - 1)) / cols;
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final e in rows)
                SizedBox(
                  width: cardW,
                  child: _EventCard(
                    event: e,
                    jalaliStart: _geJalali(e.startAt),
                    providerName: _providerName(e.providerId),
                    serviceName: _serviceName(e.serviceId),
                    onDetail: () => context.go('/group-events/${e.id}'),
                    onParticipants:
                        canRegister ? () => _openParticipants(e) : null,
                    onAttendance:
                        canManage ? () => _openQuickAttendance(e) : null,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.jalaliStart,
    required this.providerName,
    required this.serviceName,
    required this.onDetail,
    this.onParticipants,
    this.onAttendance,
  });

  final GroupEventData event;
  final String jalaliStart;
  final String providerName;
  final String serviceName;
  final VoidCallback onDetail;
  final VoidCallback? onParticipants;
  final VoidCallback? onAttendance;

  @override
  Widget build(BuildContext context) {
    final capacity = event.capacity <= 0 ? 1 : event.capacity;
    final progress = (event.seatsTaken / capacity).clamp(0.0, 1.0);
    final barColor = event.isFull
        ? AdminTokens.orange
        : progress >= 0.75
            ? AdminTokens.orange
            : AdminTokens.green;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AdminTokens.surface(context, radius: AdminTokens.radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  event.title.isEmpty ? 'بدون عنوان' : event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w700,
                    AdminTokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Pill(
                label: event.isPublished
                    ? GroupEventsStrings.published
                    : GroupEventsStrings.draft,
                bg: event.isPublished
                    ? AdminTokens.greenPale
                    : AdminTokens.orangePale,
                fg: event.isPublished ? AdminTokens.green : AdminTokens.orange,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 16, color: AdminTokens.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(jalaliStart, style: adminSoftCellStyle()),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.person_outline, size: 16, color: AdminTokens.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  providerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${GroupEventsStrings.modeLabel(event.mode)} · $serviceName',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: adminSoftCellStyle(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('ظرفیت', style: adminSoftCellStyle()),
              const Spacer(),
              Text(
                '${event.seatsTaken}/${event.capacity}',
                style: adminCellStyle(bold: true),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AdminTokens.border,
              color: barColor,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              AdminRowActionIcon(
                icon: Icons.visibility_outlined,
                tooltip: GroupEventsStrings.detailTitle,
                onTap: onDetail,
              ),
              if (onParticipants != null)
                AdminRowActionIcon(
                  icon: Icons.people_outline,
                  tooltip: GroupEventsStrings.participantsTitle,
                  onTap: onParticipants!,
                ),
              if (onAttendance != null)
                AdminRowActionIcon(
                  icon: Icons.fact_check_outlined,
                  tooltip: GroupEventsStrings.attendanceTitle,
                  onTap: onAttendance!,
                ),
              const Spacer(),
              Text(
                CommerceFormat.money(event.pricePerPerson),
                style: adminSoftCellStyle(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateEventBody extends ConsumerStatefulWidget {
  const _CreateEventBody({
    super.key,
    required this.providers,
    required this.services,
    required this.busy,
  });

  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_CreateEventBody> createState() => _CreateEventBodyState();
}

class _CreateEventBodyState extends ConsumerState<_CreateEventBody> {
  final _titleCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController(text: '10');
  final _feeCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController();
  List<TaxonomyOption> _service = const [];
  List<TaxonomyOption> _provider = const [];
  DateTime? _start;
  DateTime? _end;
  String _mode = 'in_person';
  String? _error;
  List<ResourcePoolData> _pools = const [];
  final List<RequiredResourceRow> _reqRows = [RequiredResourceRow()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPools());
  }

  Future<void> _loadPools() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final pools = await ref.read(resourcesRepositoryProvider).listPools(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() => _pools = pools);
    } catch (_) {}
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _capacityCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    for (final r in _reqRows) {
      r.dispose();
    }
    super.dispose();
  }

  List<TaxonomyOption> get _serviceOpts => [
        for (final s in widget.services)
          if (s.isActive)
            TaxonomyOption(value: s.id, label: s.name.isEmpty ? 'خدمت' : s.name),
      ];

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مجری' : p.fullName,
          ),
      ];

  Future<void> _pick({required bool start}) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: (start ? _start : _end) ?? DateTime.now().add(const Duration(days: 1)),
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
    final title = _titleCtrl.text.trim();
    final serviceId =
        _service.isEmpty ? null : int.tryParse('${_service.first.value}');
    final providerId =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    final capacity = int.tryParse(_capacityCtrl.text.trim()) ?? 0;
    final fee = int.tryParse(_feeCtrl.text.trim().replaceAll(',', '')) ?? 0;
    if (title.isEmpty || serviceId == null || capacity < 1 || _start == null || _end == null) {
      setState(() => _error = 'عنوان، خدمت، ظرفیت و زمان لازم است');
      return;
    }
    if (!_end!.isAfter(_start!)) {
      setState(() => _error = 'پایان باید بعد از شروع باشد');
      return;
    }
    final requirements = <Map<String, dynamic>>[
      for (final row in _reqRows)
        if (row.toJson() != null) row.toJson()!,
    ];
    final needsPhysical = _mode == 'in_person' || _mode == 'hybrid';
    if (needsPhysical && requirements.isEmpty) {
      setState(() => _error = 'برای رویداد حضوری/ترکیبی حداقل یک گروه منابع الزامی است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final body = <String, dynamic>{
        'title': title,
        'service_id': serviceId,
        'capacity': capacity,
        'price_per_person': fee,
        'start_at': _start!.toUtc().toIso8601String(),
        'end_at': _end!.toUtc().toIso8601String(),
        'mode': _mode,
        'description': _descCtrl.text.trim(),
        'is_published': true,
        'resource_requirements': requirements,
      };
      if (providerId != null) body['provider_id'] = providerId;
      await ref.read(groupEventsRepositoryProvider).createEvent(
            body: body,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'رویداد ایجاد شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = 'ایجاد رویداد ناموفق بود');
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
                KitTextField(
                  controller: _titleCtrl,
                  label: 'عنوان',
                  icon: Icons.title_outlined,
                  required: true,
                  hint: 'عنوان کارگاه / رویداد',
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'خدمت',
                  hint: 'انتخاب خدمت',
                  multiple: false,
                  required: true,
                  icon: Icons.medical_services_outlined,
                  staticOptions: _serviceOpts,
                  selected: _service,
                  onChanged: (v) => setState(() => _service = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مجری / تسهیل‌گر',
                  hint: 'انتخاب مجری',
                  multiple: false,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: KitTextField(
                        controller: _capacityCtrl,
                        label: 'ظرفیت',
                        icon: Icons.groups_outlined,
                        required: true,
                        keyboardType: TextInputType.number,
                        hint: 'تعداد نفر',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: KitTextField(
                        controller: _feeCtrl,
                        label: 'هزینه هر نفر (تومان)',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                        hint: '۰ = رایگان',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('شیوه برگزاری'),
                AdminDropdown<String>(
                  value: _mode,
                  items: const [
                    ('in_person', 'حضوری'),
                    ('online', 'آنلاین'),
                    ('hybrid', 'ترکیبی'),
                  ],
                  onChanged: (v) => setState(() => _mode = v ?? 'in_person'),
                ),
                const SizedBox(height: 14),
                _dateField('شروع', _start, () => _pick(start: true)),
                const SizedBox(height: 14),
                _dateField('پایان', _end, () => _pick(start: false)),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _descCtrl,
                  label: 'توضیحات',
                  icon: Icons.notes_outlined,
                  maxLines: 3,
                  hint: 'اختیاری',
                ),
                if (_mode == 'in_person' || _mode == 'hybrid') ...[
                  const SizedBox(height: 14),
                  RequiredResourcesSection(
                    pools: _pools,
                    rows: _reqRows,
                    onChanged: () => setState(() {}),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle().copyWith(color: AdminTokens.red)),
                ],
              ],
            ),
    );
  }
}

class _ParticipantsBody extends ConsumerStatefulWidget {
  const _ParticipantsBody({
    super.key,
    required this.eventId,
    required this.clients,
    required this.clientName,
    required this.canRegister,
    required this.busy,
  });

  final int eventId;
  final List<ClientSummary> clients;
  final String Function(int) clientName;
  final bool canRegister;
  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_ParticipantsBody> createState() => _ParticipantsBodyState();
}

class _ParticipantsBodyState extends ConsumerState<_ParticipantsBody> {
  bool _loading = true;
  GroupEventData? _event;
  List<TaxonomyOption> _client = const [];
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final event = await ref.read(groupEventsRepositoryProvider).getEvent(
            widget.eventId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _event = event;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'بارگذاری شرکت‌کنندگان ناموفق بود';
      });
    }
  }

  Future<void> register() async {
    if (widget.busy.value) return;
    final clientId =
        _client.isEmpty ? null : int.tryParse('${_client.first.value}');
    if (clientId == null) {
      setState(() => _message = 'مراجع را انتخاب کنید');
      return;
    }
    widget.busy.value = true;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).register(
            widget.eventId,
            clientId: clientId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      _client = const [];
      if (!mounted) return;
      ToastService().showSuccess(context, 'ثبت‌نام انجام شد');
      await _reload();
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = GroupEventsStrings.capacityFull);
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    final opts = [
      for (final c in widget.clients)
        if (c.status != 'archived')
          TaxonomyOption(
            value: c.clientId,
            label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else ...[
          if (widget.canRegister) ...[
            AdminOptionPicker(
              label: 'افزودن مراجع',
              hint: 'انتخاب مراجع',
              multiple: false,
              icon: Icons.person_add_outlined,
              staticOptions: opts,
              selected: _client,
              onChanged: (v) => setState(() => _client = v),
            ),
            const SizedBox(height: 12),
          ],
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_message!, style: adminCellStyle()),
            ),
          Expanded(
            child: event == null || event.registrations.isEmpty
                ? Center(
                    child: Text('هنوز شرکت‌کننده‌ای ثبت نشده است.', style: adminCellStyle()),
                  )
                : ListView.separated(
                    itemCount: event.registrations.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final r = event.registrations[i];
                      return ListTile(
                        title: Text(widget.clientName(r.clientId)),
                        subtitle: Text(
                          '${GroupEventsStrings.statusLabel(r.status)} · '
                          '${GroupEventsStrings.attendanceLabel(r.attendance)}',
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}

class _QuickAttendanceBody extends ConsumerStatefulWidget {
  const _QuickAttendanceBody({
    required this.eventId,
    required this.clientName,
  });

  final int eventId;
  final String Function(int) clientName;

  @override
  ConsumerState<_QuickAttendanceBody> createState() =>
      _QuickAttendanceBodyState();
}

class _QuickAttendanceBodyState extends ConsumerState<_QuickAttendanceBody> {
  bool _loading = true;
  String? _message;
  List<GroupRegistrationData> _regs = const [];
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final event = await ref.read(groupEventsRepositoryProvider).getEvent(
            widget.eventId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _regs = event.registrations.where((r) => r.isActive).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'بارگذاری حضور ناموفق بود';
      });
    }
  }

  Future<void> _toggle(GroupRegistrationData reg, bool present) async {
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_message != null) {
      return Center(child: Text(_message!, style: adminCellStyle()));
    }
    if (_regs.isEmpty) {
      return Center(
        child: Text(
          'هنوز شرکت‌کنندهٔ فعالی ثبت نشده است.',
          style: adminCellStyle(),
        ),
      );
    }

    final presentCount = _regs.where((r) => r.attendance == 'present').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AdminTokens.bluePale,
            borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          ),
          child: Text(
            'حاضر: $presentCount از ${_regs.length} · تیک = ${GroupEventsStrings.present}',
            style: adminCellStyle(bold: true, color: AdminTokens.blue),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.separated(
            itemCount: _regs.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = _regs[i];
              final isPresent = r.attendance == 'present';
              final busy = _busyIds.contains(r.id);
              return CheckboxListTile(
                value: isPresent,
                onChanged: busy
                    ? null
                    : (v) => _toggle(r, v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  widget.clientName(r.clientId),
                  style: adminCellStyle(bold: true),
                ),
                subtitle: Text(
                  '${GroupEventsStrings.statusLabel(r.status)} · '
                  '${GroupEventsStrings.attendanceLabel(r.attendance)}',
                  style: adminSoftCellStyle(),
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
      ],
    );
  }
}
