import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _geJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

class GroupEventDetailView extends ConsumerStatefulWidget {
  const GroupEventDetailView({super.key, required this.eventId});

  final int eventId;

  @override
  ConsumerState<GroupEventDetailView> createState() =>
      _GroupEventDetailViewState();
}

class _GroupEventDetailViewState extends ConsumerState<GroupEventDetailView> {
  bool _loading = true;
  String _error = '';
  GroupEventData? _event;
  List<ClientSummary> _clients = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
        _error = 'بارگذاری جزئیات ناموفق بود';
      });
    }
  }

  String _clientName(int id) {
    for (final c in _clients) {
      if (c.clientId == id) return c.fullName.isEmpty ? 'مراجع' : c.fullName;
    }
    return 'مراجع';
  }

  Future<void> _openRegister() async {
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
        builder: (ctx, setLocal) {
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
              final center =
                  p.Provider.of<CenterProvider>(context, listen: false);
              await ref.read(groupEventsRepositoryProvider).register(
                    widget.eventId,
                    clientId: clientId,
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
              if (!mounted) return;
              ToastService().showSuccess(context, 'ثبت‌نام انجام شد');
              Navigator.of(context, rootNavigator: true).pop(true);
            } catch (_) {
              busy.value = false;
              if (!mounted) return;
              ToastService()
                  .showError(context, GroupEventsStrings.capacityFull);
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
    if (ok == true) await _load(soft: true);
  }

  @override
  Widget build(BuildContext context) {
    final canRegister = ref.watch(canRegisterGroupEventsProvider);
    final event = _event;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && event == null,
      emptyTitle: GroupEventsStrings.emptyList,
      kpis: [
        AdminKpiData(
          label: 'ظرفیت',
          value: event == null ? '—' : '${event.seatsTaken}/${event.capacity}',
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
          label: 'هزینه هر نفر',
          value: event == null
              ? '—'
              : CommerceFormat.money(event.pricePerPerson),
          icon: Icons.payments_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          const Spacer(),
          if (canRegister)
            AdminButton(
              label: GroupEventsStrings.registerTitle,
              icon: Icons.person_add_outlined,
              onPressed: _openRegister,
            ),
          AdminButton(
            label: GroupEventsStrings.attendanceTitle,
            icon: Icons.fact_check_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () =>
                context.go('/group-events/${widget.eventId}/attendance'),
          ),
          AdminButton(
            label: 'بازگشت',
            icon: Icons.arrow_forward_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => context.go('/group-events'),
          ),
        ],
      ),
      child: event == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(event.title, style: adminCellStyle(bold: true)),
                const SizedBox(height: 6),
                Text(
                  'شروع: ${_geJalali(event.startAt)} · پایان: ${_geJalali(event.endAt)}',
                  style: adminSoftCellStyle(),
                ),
                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(event.description, style: adminCellStyle()),
                ],
                const SizedBox(height: 16),
                AdminTableBox(
                  columns: const [
                    AdminColumn('مراجع', flex: 3),
                    AdminColumn('وضعیت', flex: 2),
                    AdminColumn('حضور', flex: 2),
                  ],
                  rows: [
                    for (final r in event.registrations)
                      AdminRowData(
                        mobile: [
                          AdminMobileField('مراجع', _clientName(r.clientId)),
                          AdminMobileField(
                            'وضعیت',
                            GroupEventsStrings.statusLabel(r.status),
                          ),
                          AdminMobileField(
                            'حضور',
                            GroupEventsStrings.attendanceLabel(r.attendance),
                          ),
                        ],
                        cells: [
                          Text(_clientName(r.clientId),
                              style: adminCellStyle(bold: true)),
                          Text(
                            GroupEventsStrings.statusLabel(r.status),
                            style: adminCellStyle(),
                          ),
                          Text(
                            GroupEventsStrings.attendanceLabel(r.attendance),
                            style: adminCellStyle(),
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
