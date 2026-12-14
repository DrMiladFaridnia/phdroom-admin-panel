import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:resource_sharing/resource_sharing.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _capacityJalali(String? iso) {
  final raw = iso?.trim() ?? '';
  if (raw.isEmpty) return '—';
  final dt = DateTime.tryParse(raw);
  if (dt != null) return CommerceFormat.date(dt.toLocal());
  final parts = raw.split('-');
  if (parts.length >= 3) {
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2].split('T').first);
    if (y != null && m != null && d != null) {
      return CommerceFormat.date(DateTime(y, m, d));
    }
  }
  return '—';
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

class SharedCapacityView extends ConsumerStatefulWidget {
  const SharedCapacityView({super.key});

  @override
  ConsumerState<SharedCapacityView> createState() => _SharedCapacityViewState();
}

class _SharedCapacityViewState extends ConsumerState<SharedCapacityView> {
  bool _loading = true;
  String? _error;
  List<SharingAgreementData> _rows = const [];
  List<CenterModel> _centers = const [];
  List<ServiceData> _services = const [];
  final _searchCtrl = TextEditingController();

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
    if (!ref.read(canUseResourceSharingProvider)) {
      setState(() {
        _loading = false;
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
      final rows =
          await ref.read(resourceSharingRepositoryProvider).listAgreements(
                centerId: center.centerId,
                regionId: center.regionId,
                asRole: 'guest',
              );

      var centers = <CenterModel>[];
      try {
        final res = await CloudService().getRegionCenters(
          regionId: center.regionId > 0 ? center.regionId : 34,
          centerId: center.centerId,
          regionContextId: center.regionId,
        );
        if (res['success'] == true && res['results'] is List) {
          centers = (res['results'] as List).whereType<CenterModel>().toList();
        }
      } catch (_) {
        centers = const [];
      }

      var services = <ServiceData>[];
      try {
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {
        services = const [];
      }

      if (!mounted) return;
      setState(() {
        _rows = rows.where((r) => r.isActive && r.remainingUnits > 0).toList();
        _centers = centers;
        _services = services;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت ظرفیت اشتراکی';
      });
    }
  }

  String _centerName(int? id) {
    if (id == null || id <= 0) return 'مرکز';
    for (final c in _centers) {
      if (c.id == id && c.name.trim().isNotEmpty) return c.name.trim();
    }
    return 'مرکز';
  }

  String _resourceName(SharingAgreementData row) {
    if (row.resourceId != null) {
      for (final s in _services) {
        if (s.id == row.resourceId && s.name.trim().isNotEmpty) {
          return s.name.trim();
        }
      }
      return 'منبع اشتراکی';
    }
    final pool = row.poolKey.trim();
    if (pool.isNotEmpty && !RegExp(r'^\d+$').hasMatch(pool)) return pool;
    if (row.title.trim().isNotEmpty) return row.title.trim();
    return 'منبع عمومی';
  }

  String _titleOf(SharingAgreementData row) {
    if (row.title.trim().isNotEmpty) return row.title.trim();
    return '${_centerName(row.hostCenterId)} · ${_resourceName(row)}';
  }

  String _range(SharingAgreementData row) {
    return '${_capacityJalali(row.validFrom)} تا ${_capacityJalali(row.validTo)}';
  }

  List<SharingAgreementData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (q.isEmpty) return true;
      final hay = [
        _titleOf(r),
        _centerName(r.hostCenterId),
        _resourceName(r),
        _range(r),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canUseResourceSharingProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز استفاده از ظرفیت اشتراکی را ندارید.')),
      );
    }
    final remaining = _rows.fold<int>(0, (s, r) => s + r.remainingUnits);
    final capacity = _rows.fold<int>(0, (s, r) => s + r.capacityUnits);
    final rows = _filtered;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _rows.isEmpty,
      emptyTitle: ResourceSharingStrings.emptyTitle,
      emptySubtitle: 'ظرفیت اشتراکی فعالی برای این مرکز نیست',
      kpis: [
        AdminKpiData(
          label: 'قرارداد فعال',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.handshake_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: ResourceSharingStrings.remaining,
          value: CommerceFormat.qty(remaining),
          icon: Icons.event_available_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: ResourceSharingStrings.capacity,
          value: CommerceFormat.qty(capacity),
          icon: Icons.inventory_2_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی مرکز، منبع یا عنوان…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load();
            },
          ),
        ],
      ),
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'نتیجه‌ای با این جستجو یافت نشد.',
                style: adminCellStyle(),
              ),
            )
          : AdminTableBox(
              minRowWidth: 980,
              columns: const [
                AdminColumn('عنوان', flex: 3),
                AdminColumn('میزبان', flex: 2),
                AdminColumn('منبع', flex: 2),
                AdminColumn('بازه', flex: 3),
                AdminColumn('باقی‌مانده', flex: 1),
                AdminColumn('وضعیت', flex: 1),
              ],
              rows: [
                for (final row in rows)
                  AdminRowData(
                    mobile: [
                      AdminMobileField('عنوان', _titleOf(row)),
                      AdminMobileField('میزبان', _centerName(row.hostCenterId)),
                      AdminMobileField('منبع', _resourceName(row)),
                      AdminMobileField('بازه', _range(row)),
                      AdminMobileField(
                        'باقی‌مانده',
                        CommerceFormat.qty(row.remainingUnits),
                      ),
                      AdminMobileField('وضعیت', 'فعال'),
                    ],
                    cells: [
                      Text(_titleOf(row), style: adminCellStyle(bold: true)),
                      Text(
                        _centerName(row.hostCenterId),
                        style: adminCellStyle(),
                      ),
                      Text(_resourceName(row), style: adminCellStyle()),
                      Text(_range(row), style: adminCellStyle()),
                      Text(
                        CommerceFormat.qty(row.remainingUnits),
                        style: adminCellStyle(bold: true),
                      ),
                      const _Pill(
                        label: 'فعال',
                        bg: AdminTokens.greenPale,
                        fg: AdminTokens.green,
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
