// Admin · میز پذیرش — KPI + جدول مراجعان + اکشن‌ها داخل دیالوگ.
// بدون فیلد خام inline در بالای لیست.

import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_dialogs.dart';

class ReceptionDeskView extends ConsumerStatefulWidget {
  const ReceptionDeskView({super.key});

  @override
  ConsumerState<ReceptionDeskView> createState() => _ReceptionDeskViewState();
}

class _ReceptionDeskViewState extends ConsumerState<ReceptionDeskView> {
  bool _loading = true;
  String? _error;
  List<ClientSummary> _clients = const [];
  List<ProviderSummary> _providers = const [];
  List<ServiceData> _services = const [];
  List<FormResponseData> _responses = const [];
  final _searchCtrl = TextEditingController();
  String _statusFilter = 'همه';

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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final centerId = center.centerId;
      final regionId = center.regionId;

      final clients = await ref.read(profilesRepositoryProvider).listClients(
            centerId: centerId,
            regionId: regionId,
          );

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

      var responses = <FormResponseData>[];
      try {
        if (ref.read(canViewFormResponsesProvider)) {
          responses =
              await ref.read(formBuilderRepositoryProvider).listResponses(
                    centerId: centerId,
                    regionId: regionId,
                  );
        }
      } catch (_) {
        responses = const [];
      }

      if (!mounted) return;
      setState(() {
        _clients = clients;
        _providers = providers;
        _services = services;
        _responses = responses;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت داده‌های پذیرش';
      });
    }
  }

  List<ClientSummary> get _filtered {
    final q = _searchCtrl.text.trim();
    return _clients.where((c) {
      if (_statusFilter == 'فعال' && c.status == 'archived') return false;
      if (_statusFilter == 'بایگانی' && c.status != 'archived') return false;
      if (q.isEmpty) return true;
      final name = c.fullName;
      return name.contains(q);
    }).toList();
  }

  int get _activeCount =>
      _clients.where((c) => c.status != 'archived').length;

  Future<void> _openWalkIn({ClientSummary? client}) async {
    final ok = await showWalkInBookingDialog(
      context,
      clients: _clients,
      providers: _providers,
      services: _services,
      prefillClient: client,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _openIntake({ClientSummary? client}) async {
    final ok = await showIntakeRequestDialog(
      context,
      clients: _clients,
      responses: _responses,
      prefillClient: client,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _openPayment() async {
    final ok = await showCollectPaymentDialog(context, clients: _clients);
    if (ok == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'مراجعی یافت نشد',
      emptySubtitle: 'جستجو را تغییر دهید یا رزرو حضوری ثبت کنید',
      kpis: [
        AdminKpiData(
          label: 'کل مراجعان',
          value: CommerceFormat.qty(_clients.length),
          icon: Icons.groups_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(_activeCount),
          icon: Icons.person_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'خدمات',
          value: CommerceFormat.qty(_services.where((s) => s.isActive).length),
          icon: Icons.medical_services_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'متخصصان',
          value: CommerceFormat.qty(_providers.length),
          icon: Icons.badge_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام مراجع…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('بایگانی', 'بایگانی'),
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
          AdminButton(
            label: DeskStrings.collectPayment,
            icon: Icons.payments_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _openPayment,
          ),
          AdminButton(
            label: DeskStrings.createIntake,
            icon: Icons.assignment_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => _openIntake(),
          ),
          AdminButton(
            label: '+ رزرو حضوری',
            icon: Icons.event_available_outlined,
            onPressed: () => _openWalkIn(),
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('مراجع', flex: 3),
          AdminColumn('وضعیت', flex: 1),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final c in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'نام',
                  c.fullName.isEmpty ? 'مراجع' : c.fullName,
                ),
                AdminMobileField(
                  'وضعیت',
                  c.status == 'archived' ? 'بایگانی' : 'فعال',
                ),
              ],
              cells: [
                Text(
                  c.fullName.isEmpty ? '—' : c.fullName,
                  style: adminCellStyle(bold: true),
                ),
                CommerceStatusBadge(
                  status: c.status == 'archived' ? 'ARCHIVED' : 'ACTIVE',
                  label: c.status == 'archived' ? 'بایگانی' : 'فعال',
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.event_available_outlined,
                      tooltip: DeskStrings.walkInBooking,
                      onTap: () => _openWalkIn(client: c),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.assignment_outlined,
                      tooltip: DeskStrings.createIntake,
                      onTap: () => _openIntake(client: c),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.person_outline,
                      tooltip: 'پرونده مراجع',
                      onTap: () =>
                          context.push('/profiles/clients/${c.clientId}'),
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
