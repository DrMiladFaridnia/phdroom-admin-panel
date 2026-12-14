// Admin · service catalog / provider assignment / expiring licenses.
// Admin UI Kit (mobile + desktop) — discounts-style tables & dialogs.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:providers/providers.dart';
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/incomplete_resources_banner.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/resource_requirement_badge.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/service_catalog/pages/provider_assignment_license_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/service_catalog/pages/service_catalog_dialogs.dart';

class ServiceCatalogManageView extends ConsumerStatefulWidget {
  const ServiceCatalogManageView({super.key, this.embedded = false});

  /// وقتی داخل workspace تقویم embed می‌شود، اسکافولد بیرونی حذف می‌شود.
  final bool embedded;

  @override
  ConsumerState<ServiceCatalogManageView> createState() =>
      _ServiceCatalogManageViewState();
}

class _ServiceCatalogManageViewState
    extends ConsumerState<ServiceCatalogManageView> {
  int _tab = 0;
  bool _loading = true;
  String? _error;

  List<ServiceData> _services = const [];
  List<ProviderSummary> _providers = const [];
  List<ExpiringLicenseRow> _expiring = const [];
  List<_AssignmentRow> _assignments = const [];
  List<_PackageRow> _packages = const [];
  List<ResourcePoolData> _pools = const [];
  bool _assignLoading = false;

  final _serviceSearchCtrl = TextEditingController();
  String _serviceStatus = 'همه';

  static const _tabChoices = [
    AdminChoice(label: 'خدمات', icon: Icons.miscellaneous_services_outlined),
    AdminChoice(label: 'تخصیص‌ها', icon: Icons.link_outlined),
    AdminChoice(label: 'پروانه‌ها', icon: Icons.badge_outlined),
    AdminChoice(label: 'پکیج‌های جلسات', icon: Icons.inventory_2_outlined),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _serviceSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final canCatalog = ref.read(canViewServiceCatalogProvider);
    final canProviders = ref.read(canViewProviderServicesProvider);
    if (!canCatalog && !canProviders) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cid = center.centerId;
      final rid = center.regionId;

      List<ServiceData> services = const [];
      List<ResourcePoolData> pools = const [];
      if (canCatalog) {
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: cid,
              regionId: rid,
            );
        try {
          pools = await ref.read(resourcesRepositoryProvider).listPools(
                centerId: cid,
                regionId: rid,
              );
        } catch (_) {
          pools = const [];
        }
      }

      List<ProviderSummary> providers = const [];
      List<ExpiringLicenseRow> expiring = const [];
      if (canProviders) {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: cid,
              regionId: rid,
            );
        if (ref.read(canManageProviderServicesProvider)) {
          expiring = await ref
              .read(providerServicesRepositoryProvider)
              .listExpiringLicenses(
                centerId: cid,
                regionId: rid,
              );
        }
      }

      if (!mounted) return;
      setState(() {
        _services = services;
        _pools = pools;
        _providers = providers;
        _expiring = expiring;
        _loading = false;
      });
      // Secondary loads after primary paint (packages may hit live Dio).
      if (canProviders && providers.isNotEmpty) {
        await _loadAllAssignments(providers);
      } else if (mounted) {
        setState(() => _assignments = const []);
      }
      List<_PackageRow> packages = const [];
      try {
        final pkgRes = await ApiClient().dio.get(
          '/api/v1/entitlements/packages/',
          queryParameters: {'center_id': cid, 'region_id': rid},
        );
        final raw = pkgRes.data;
        final list = raw is Map
            ? ((raw['data'] as List?) ?? const [])
            : (raw is List ? raw : const []);
        packages = [
          for (final item in list)
            if (item is Map)
              _PackageRow.fromJson(Map<String, dynamic>.from(item)),
        ];
      } catch (_) {}
      if (!mounted) return;
      setState(() => _packages = packages);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت داده‌های کاتالوگ';
      });
    }
  }

  Future<void> _loadAllAssignments(List<ProviderSummary> providers) async {
    setState(() => _assignLoading = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cid = center.centerId;
      final rid = center.regionId;
      final repo = ref.read(providerServicesRepositoryProvider);
      final rows = <_AssignmentRow>[];
      for (final pr in providers) {
        final links = await repo.listServices(
          pr.id,
          centerId: cid,
          regionId: rid,
        );
        for (final link in links) {
          rows.add(_AssignmentRow(provider: pr, link: link));
        }
      }
      if (!mounted) return;
      setState(() {
        _assignments = rows;
        _assignLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _assignLoading = false);
    }
  }

  Future<void> _openServiceDialog({ServiceData? existing}) async {
    if (!ref.read(canManageServiceCatalogProvider)) return;
    final ok = await showServiceFormDialog(context, existing: existing);
    if (ok == true && mounted) await _load();
  }

  Future<void> _toggleServiceActive(ServiceData s) async {
    if (!ref.read(canManageServiceCatalogProvider)) return;
    final nextActive = !s.isActive;
    final result = await showAdminConfirm(
      context,
      title: nextActive ? 'فعال‌سازی خدمت' : 'غیرفعال‌سازی خدمت',
      message: nextActive
          ? 'خدمت «${s.name}» فعال شود؟'
          : 'خدمت «${s.name}» غیرفعال شود؟',
      confirmLabel: nextActive ? 'فعال‌سازی' : 'غیرفعال',
      danger: !nextActive,
      icon: nextActive ? Icons.toggle_on_outlined : Icons.toggle_off_outlined,
    );
    if (!result.confirmed || !mounted) return;

    final center = p.Provider.of<CenterProvider>(context, listen: false);
    try {
      await ref.read(serviceCatalogRepositoryProvider).patchService(
            s.id,
            {'is_active': nextActive},
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        nextActive ? 'خدمت فعال شد' : 'خدمت غیرفعال شد',
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'به‌روزرسانی ناموفق بود');
    }
  }

  Future<void> _openAssignmentDialog({_AssignmentRow? existing}) async {
    if (!ref.read(canManageProviderServicesProvider)) return;
    if (_providers.isEmpty) {
      ToastService().showError(context, 'متخصصی در این مرکز ثبت نشده است');
      return;
    }
    final services = _services.where((s) => s.isActive).toList();
    if (services.isEmpty) {
      ToastService().showError(context, 'ابتدا در تب خدمات، خدمت تعریف کنید');
      return;
    }
    final ok = await showProviderAssignmentDialog(
      context,
      providers: _providers,
      services: services,
      existing: existing == null
          ? null
          : AssignmentEditSeed(
              providerId: existing.provider.id,
              link: existing.link,
            ),
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _deleteAssignment(_AssignmentRow row) async {
    if (!ref.read(canManageProviderServicesProvider)) return;
    final serviceName = _services
        .where((s) => s.id == row.link.serviceId)
        .map((s) => s.name)
        .followedBy(['خدمت'])
        .first;
    final result = await showAdminConfirm(
      context,
      title: 'حذف تخصیص',
      message:
          'تخصیص «$serviceName» برای «${row.provider.fullName}» حذف شود؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline,
    );
    if (!result.confirmed || !mounted) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    try {
      final repo = ref.read(providerServicesRepositoryProvider);
      final links = await repo.listServices(
        row.provider.id,
        centerId: center.centerId,
        regionId: center.regionId,
      );
      await repo.putServices(
        row.provider.id,
        [
          for (final l in links)
            if (l.serviceId != row.link.serviceId) l,
        ],
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تخصیص حذف شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'حذف تخصیص ناموفق بود');
    }
  }

  Future<void> _openLicenseDialog({ProviderSummary? existing}) async {
    if (!ref.read(canManageProviderServicesProvider)) return;
    final pool = existing != null
        ? _providers
        : _providers.where((e) => !e.hasLicenseRegistered).toList();
    if (pool.isEmpty && existing == null) {
      ToastService().showError(
        context,
        'مشاوری بدون پروانه برای ثبت باقی نمانده است',
      );
      return;
    }
    final ok = await showProviderLicenseDialog(
      context,
      counselors: pool.isEmpty ? _providers : pool,
      existing: existing,
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _verifyLicense(ProviderSummary provider) async {
    if (!ref.read(canManageProviderServicesProvider)) return;
    if (provider.isVerified) return;
    if (!provider.hasLicenseRegistered) {
      ToastService().showError(context, 'ابتدا پروانه را ثبت کنید');
      return;
    }
    final result = await showAdminConfirm(
      context,
      title: 'تأیید پروانه',
      message: 'پروانه «${provider.fullName}» تأیید شود؟',
      confirmLabel: 'تأیید',
      icon: Icons.verified_outlined,
    );
    if (!result.confirmed || !mounted) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    try {
      await ref.read(profilesRepositoryProvider).verifyProvider(
            provider.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پروانه تأیید شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'تأیید پروانه ناموفق بود');
    }
  }

  Map<int, String> get _poolNames => {
        for (final p in _pools) p.id: p.name,
      };

  String _serviceResourcesLabel(ServiceData s) {
    final reqs = <({int groupId, int quantity})>[
      for (final r in s.resourceRequirements)
        if (r.resourceGroupId > 0)
          (groupId: r.resourceGroupId, quantity: r.quantity),
    ];
    if (reqs.isEmpty && (s.resourcePoolId ?? 0) > 0) {
      reqs.add((groupId: s.resourcePoolId!, quantity: 1));
    }
    return formatResourceRequirementsBadge(
      requirements: reqs,
      poolNames: _poolNames,
    );
  }

  List<ServiceData> get _filteredServices {
    final q = _serviceSearchCtrl.text.trim();
    return _services.where((s) {
      if (_serviceStatus == 'active' && !s.isActive) return false;
      if (_serviceStatus == 'inactive' && s.isActive) return false;
      if (_serviceStatus == 'needs_resources' && !s.needsResourceCompletion) {
        return false;
      }
      if (q.isEmpty) return true;
      return s.name.contains(q) || s.description.contains(q);
    }).toList();
  }

  String _modesFa(List<String> modes) {
    if (modes.isEmpty) return '—';
    return modes
        .map((m) => switch (m) {
              'in_person' => 'حضوری',
              'online' => 'آنلاین',
              'phone' => 'تلفنی',
              _ => m,
            })
        .join('، ');
  }

  @override
  Widget build(BuildContext context) {
    final canCatalog = ref.watch(canViewServiceCatalogProvider);
    final canProviders = ref.watch(canViewProviderServicesProvider);
    if (!canCatalog && !canProviders) {
      if (widget.embedded) {
        return const AdminEmptyState(
          title: ServiceCatalogStrings.noPermission,
          icon: Icons.lock_outline,
        );
      }
      return const Scaffold(
        body: Center(child: Text(ServiceCatalogStrings.noPermission)),
      );
    }

    final canManageCatalog = ref.watch(canManageServiceCatalogProvider);
    final canManageProviders = ref.watch(canManageProviderServicesProvider);
    final activeServices = _services.where((e) => e.isActive).length;

    final filter = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminChoiceGroup(
          value: _tab,
          options: _tabChoices,
          onSelected: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 12),
        if (_tab == 0)
          AdminFilterBar(
            children: [
              SizedBox(
                width: 200,
                child: AdminDropdown<String>(
                  value: _serviceStatus,
                  items: const [
                    ('همه', 'همه وضعیت‌ها'),
                    ('active', 'فعال'),
                    ('inactive', 'غیرفعال'),
                    (
                      'needs_resources',
                      ResourcesStrings.needsResourceCompletion,
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _serviceStatus = v ?? 'همه'),
                ),
              ),
              AdminSearchField(
                controller: _serviceSearchCtrl,
                hint: 'جستجوی خدمت…',
                onChanged: (_) => setState(() {}),
                width: 180,
              ),
              if (canManageCatalog)
                AdminButton(
                  label: ServiceCatalogStrings.addService,
                  icon: Icons.add_rounded,
                  onPressed: () => _openServiceDialog(),
                ),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: () {
                  _serviceSearchCtrl.clear();
                  setState(() => _serviceStatus = 'همه');
                  _load();
                },
              ),
            ],
          )
        else if (_tab == 1 && canProviders)
          AdminFilterBar(
            children: [
              if (canManageProviders)
                AdminButton(
                  label: '+ تخصیص جدید',
                  icon: Icons.add_rounded,
                  onPressed: () => _openAssignmentDialog(),
                ),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          )
        else if (_tab == 2 && canProviders)
          AdminFilterBar(
            children: [
              if (canManageProviders)
                AdminButton(
                  label: '+ ثبت پروانه',
                  icon: Icons.add_rounded,
                  onPressed: () => _openLicenseDialog(),
                ),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          )
        else if (_tab == 3)
          AdminFilterBar(
            children: [
              if (canManageCatalog)
                AdminButton(
                  label: 'افزودن پکیج',
                  icon: Icons.add_rounded,
                  onPressed: () => _openPackageDialog(),
                ),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          )
        else
          AdminFilterBar(
            children: [
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          ),
      ],
    );

    final body = switch (_tab) {
      0 => _servicesTab(canCatalog, canManageCatalog),
      1 => _assignTab(canProviders, canManageProviders),
      3 => _packagesTab(canManageCatalog),
      _ => _licensesTab(canProviders),
    };

    if (widget.embedded) {
      if (_loading) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const IncompleteResourcesBanner(),
            filter,
            const SizedBox(height: 12),
            body,
          ],
        ),
      );
    }

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'خدمات',
          value: CommerceFormat.qty(_services.length),
          icon: Icons.miscellaneous_services_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(activeServices),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'متخصصان',
          value: CommerceFormat.qty(_providers.length),
          icon: Icons.badge_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'هشدار پروانه',
          value: CommerceFormat.qty(_expiring.length),
          icon: Icons.warning_amber_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IncompleteResourcesBanner(),
          filter,
        ],
      ),
      child: body,
    );
  }

  Future<void> _openPackageDialog({_PackageRow? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final codeCtrl = TextEditingController(
      text: existing?.code ?? 'pkg-${DateTime.now().millisecondsSinceEpoch % 100000}',
    );
    final unitsCtrl = TextEditingController(
      text: '${existing?.units ?? 5}',
    );
    final daysCtrl = TextEditingController(
      text: '${existing?.validityDays ?? 90}',
    );
    int? serviceId = existing?.serviceId;
    String? titleErr;
    String? unitsErr;
    final busy = ValueNotifier(false);
    VoidCallback? submitFn;
    final ok = await showAdminDialog<bool>(
      context,
      title: existing == null ? 'پکیج جلسات جدید' : 'ویرایش پکیج',
      subtitle: 'تعداد جلسات، اعتبار و خدمت مرتبط',
      icon: Icons.inventory_2_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          submitFn = () {
            final title = titleCtrl.text.trim();
            final units = int.tryParse(unitsCtrl.text.trim()) ?? 0;
            String? nextTitleErr;
            String? nextUnitsErr;
            if (title.isEmpty) nextTitleErr = 'عنوان الزامی است';
            if (units <= 0) nextUnitsErr = 'تعداد جلسات باید بیشتر از صفر باشد';
            if (nextTitleErr != null || nextUnitsErr != null) {
              setLocal(() {
                titleErr = nextTitleErr;
                unitsErr = nextUnitsErr;
              });
              return;
            }
            Navigator.of(ctx, rootNavigator: true).pop(true);
          };
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: titleCtrl,
                  label: 'عنوان',
                  icon: Icons.title_rounded,
                  required: true,
                  errorText: titleErr,
                  onChanged: (_) {
                    if (titleErr != null) setLocal(() => titleErr = null);
                  },
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: codeCtrl,
                  label: 'کد',
                  hint: 'مثلاً pkg-10001',
                  icon: Icons.tag_rounded,
                  ltr: true,
                  required: true,
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: unitsCtrl,
                  label: 'تعداد جلسات',
                  hint: 'مثلاً ۵ یا ۱۰',
                  icon: Icons.event_repeat_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'جلسه',
                  required: true,
                  errorText: unitsErr,
                  onChanged: (_) {
                    if (unitsErr != null) setLocal(() => unitsErr = null);
                  },
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: daysCtrl,
                  label: 'اعتبار',
                  icon: Icons.calendar_month_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'روز',
                  required: true,
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('خدمت مرتبط'),
                AdminDropdown<int?>(
                  value: serviceId,
                  items: [
                    (null, 'بدون پیوند'),
                    for (final s in _services) (s.id, s.name),
                  ],
                  onChanged: (v) => setLocal(() => serviceId = v),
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
          label: 'ذخیره',
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final body = {
      'title': titleCtrl.text.trim(),
      'code': codeCtrl.text.trim(),
      'units': int.tryParse(unitsCtrl.text.trim()) ?? 5,
      'validity_days': int.tryParse(daysCtrl.text.trim()) ?? 90,
      'service_id': serviceId,
      'is_active': true,
      'service_type': serviceId == null ? '' : 'service:$serviceId',
    };
    try {
      if (existing == null) {
        await ApiClient().dio.post(
          '/api/v1/entitlements/packages/',
          data: body,
          queryParameters: {
            'center_id': center.centerId,
            'region_id': center.regionId,
          },
        );
      } else {
        await ApiClient().dio.patch(
          '/api/v1/entitlements/packages/${existing.id}/',
          data: body,
          queryParameters: {
            'center_id': center.centerId,
            'region_id': center.regionId,
          },
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(context, 'پکیج ذخیره شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : 'ذخیره پکیج ناموفق بود',
      );
    }
  }

  Widget _packagesTab(bool canManage) {
    if (_packages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('هنوز پکیج جلسه‌ای تعریف نشده'),
              if (canManage) ...[
                const SizedBox(height: 12),
                AdminButton(
                  label: 'افزودن پکیج ۵ یا ۱۰ جلسه‌ای',
                  icon: Icons.add_rounded,
                  onPressed: () => _openPackageDialog(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('عنوان', flex: 3),
        AdminColumn('جلسات', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('اعتبار', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('خدمت', flex: 2),
        AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final pkg in _packages)
          AdminRowData(
            onTap: canManage ? () => _openPackageDialog(existing: pkg) : null,
            mobile: [
              AdminMobileField('عنوان', pkg.title),
              AdminMobileField('جلسات', '${pkg.units}'),
              AdminMobileField('اعتبار', '${pkg.validityDays} روز'),
            ],
            cells: [
              Text(pkg.title, style: adminCellStyle(bold: true)),
              Text('${pkg.units}', style: adminCellStyle()),
              Text('${pkg.validityDays} روز', style: adminCellStyle()),
              Text(
                _services
                        .where((s) => s.id == pkg.serviceId)
                        .map((s) => s.name)
                        .followedBy(['—'])
                        .first,
                style: adminCellStyle(),
              ),
              Text(pkg.isActive ? 'فعال' : 'غیرفعال', style: adminCellStyle()),
              AdminRowActionIcon(
                icon: Icons.edit_outlined,
                tooltip: 'ویرایش',
                onTap: canManage ? () => _openPackageDialog(existing: pkg) : null,
              ),
            ],
          ),
      ],
    );
  }

  Widget _servicesTab(bool canView, bool canManage) {
    if (!canView) {
      return const Center(child: Text(ServiceCatalogStrings.noPermission));
    }
    final rows = _filteredServices;
    if (rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(ServiceCatalogStrings.empty),
        ),
      );
    }
    return AdminTableBox(
      minRowWidth: 1100,
      columns: const [
        AdminColumn('نام', flex: 3),
        AdminColumn('مدت', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('قیمت', flex: 2, alignment: AlignmentDirectional.centerEnd),
        AdminColumn('حالت ارائه', flex: 2),
        AdminColumn('منابع', flex: 3),
        AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final s in rows)
          AdminRowData(
            onTap: canManage ? () => _openServiceDialog(existing: s) : null,
            mobile: [
              AdminMobileField('نام', s.name.isEmpty ? 'خدمت' : s.name),
              AdminMobileField(
                'مدت',
                '${CommerceFormat.qty(s.durationMinutes)} دقیقه',
              ),
              AdminMobileField('قیمت', CommerceFormat.money(s.basePrice)),
              AdminMobileField('حالت', _modesFa(s.deliveryModes)),
              AdminMobileField(
                'منابع',
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (s.needsResourceCompletion)
                      resourceRequirementChip(
                        label: ResourcesStrings.needsResourceCompletion,
                        warning: true,
                      ),
                    if (_serviceResourcesLabel(s).isNotEmpty)
                      resourceRequirementChip(
                        label: _serviceResourcesLabel(s),
                      ),
                    if (!s.needsResourceCompletion &&
                        _serviceResourcesLabel(s).isEmpty)
                      const Text('—'),
                  ],
                ),
              ),
              AdminMobileField(
                'وضعیت',
                CommerceStatusBadge(
                  status: s.isActive ? 'ACTIVE' : 'INACTIVE',
                  label: s.isActive ? 'فعال' : 'غیرفعال',
                ),
              ),
            ],
            cells: [
              Text(
                s.name.isEmpty ? 'خدمت' : s.name,
                style: adminCellStyle(bold: true),
              ),
              Text(
                '${CommerceFormat.qty(s.durationMinutes)} دقیقه',
                style: adminCellStyle(),
              ),
              Text(
                CommerceFormat.money(s.basePrice),
                style: adminCellStyle(bold: true),
              ),
              Text(_modesFa(s.deliveryModes), style: adminCellStyle()),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (s.needsResourceCompletion)
                    resourceRequirementChip(
                      label: ResourcesStrings.needsResourceCompletion,
                      warning: true,
                    ),
                  if (_serviceResourcesLabel(s).isNotEmpty)
                    resourceRequirementChip(
                      label: _serviceResourcesLabel(s),
                    ),
                  if (!s.needsResourceCompletion &&
                      _serviceResourcesLabel(s).isEmpty)
                    Text('—', style: adminCellStyle()),
                ],
              ),
              CommerceStatusBadge(
                status: s.isActive ? 'ACTIVE' : 'INACTIVE',
                label: s.isActive ? 'فعال' : 'غیرفعال',
              ),
              if (canManage)
                AdminRowActions(
                  actions: [
                    AdminRowAction(
                      label: 'ویرایش',
                      icon: Icons.edit_outlined,
                      onTap: () => _openServiceDialog(existing: s),
                    ),
                    AdminRowAction(
                      label: s.isActive ? 'غیرفعال‌سازی' : 'فعال‌سازی',
                      icon: s.isActive
                          ? Icons.toggle_off_outlined
                          : Icons.toggle_on_outlined,
                      danger: s.isActive,
                      onTap: () => _toggleServiceActive(s),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),
            ],
          ),
      ],
    );
  }

  Widget _assignTab(bool canView, bool canManage) {
    if (!canView) {
      return const Center(child: Text(ProvidersStrings.noPermission));
    }
    if (_providers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('متخصصی در این مرکز ثبت نشده است.'),
        ),
      );
    }

    if (_assignLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeServices = _services.where((e) => e.isActive).toList();
    if (activeServices.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('ابتدا در تب خدمات، خدمت تعریف کنید.'),
        ),
      );
    }

    if (_assignments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('هنوز تخصیصی ثبت نشده است.'),
              if (canManage) ...[
                const SizedBox(height: 12),
                AdminButton(
                  label: '+ تخصیص جدید',
                  icon: Icons.add_rounded,
                  onPressed: () => _openAssignmentDialog(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    String serviceName(int id) => _services
        .where((s) => s.id == id)
        .map((s) => s.name)
        .followedBy(['—'])
        .first;

    String durationLabel(ProviderServiceLink link) {
      final custom = link.customDurationMinutes;
      if (custom != null) {
        return '${CommerceFormat.qty(custom)} دقیقه';
      }
      final base = _services
          .where((s) => s.id == link.serviceId)
          .map((s) => s.durationMinutes)
          .followedBy([0])
          .first;
      return '${CommerceFormat.qty(base)} دقیقه';
    }

    String priceLabel(ProviderServiceLink link) {
      final custom = link.customPrice;
      if (custom != null) return CommerceFormat.money(custom);
      final base = _services
          .where((s) => s.id == link.serviceId)
          .map((s) => s.basePrice)
          .followedBy([0])
          .first;
      return CommerceFormat.money(base);
    }

    return AdminTableBox(
      minRowWidth: 960,
      columns: const [
        AdminColumn('مشاور', flex: 3),
        AdminColumn('خدمت', flex: 3),
        AdminColumn('مدت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('تعرفه', flex: 2, alignment: AlignmentDirectional.centerEnd),
        AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final row in _assignments)
          AdminRowData(
            onTap: canManage ? () => _openAssignmentDialog(existing: row) : null,
            mobile: [
              AdminMobileField('مشاور', row.provider.fullName),
              AdminMobileField('خدمت', serviceName(row.link.serviceId)),
              AdminMobileField('مدت', durationLabel(row.link)),
              AdminMobileField('تعرفه', priceLabel(row.link)),
              AdminMobileField(
                'وضعیت',
                row.link.isActive ? 'فعال' : 'غیرفعال',
              ),
            ],
            cells: [
              Text(row.provider.fullName, style: adminCellStyle(bold: true)),
              Text(serviceName(row.link.serviceId), style: adminCellStyle()),
              Text(durationLabel(row.link), style: adminCellStyle()),
              Text(priceLabel(row.link), style: adminCellStyle(bold: true)),
              CommerceStatusBadge(
                status: row.link.isActive ? 'ACTIVE' : 'INACTIVE',
                label: row.link.isActive ? 'فعال' : 'غیرفعال',
              ),
              if (canManage)
                AdminRowActions(
                  actions: [
                    AdminRowAction(
                      label: 'ویرایش',
                      icon: Icons.edit_outlined,
                      onTap: () => _openAssignmentDialog(existing: row),
                    ),
                    AdminRowAction(
                      label: 'حذف',
                      icon: Icons.delete_outline,
                      danger: true,
                      onTap: () => _deleteAssignment(row),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),
            ],
          ),
      ],
    );
  }

  Widget _licensesTab(bool canView) {
    if (!canView) {
      return const Center(child: Text(ProvidersStrings.noPermission));
    }
    final canManage = ref.watch(canManageProviderServicesProvider);
    if (_providers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('مشاوری در این مرکز ثبت نشده است.'),
        ),
      );
    }

    return AdminTableBox(
      minRowWidth: 1080,
      columns: const [
        AdminColumn('مشاور', flex: 3),
        AdminColumn('شماره پروانه', flex: 2),
        AdminColumn('مرجع', flex: 2),
        AdminColumn('انقضا', flex: 2),
        AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('تأیید', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final pr in _providers) _licenseRow(pr, canManage),
      ],
    );
  }

  AdminRowData _licenseRow(ProviderSummary pr, bool canManage) {
    final st = licenseStatusOf(pr);
    return AdminRowData(
      onTap: canManage ? () => _openLicenseDialog(existing: pr) : null,
      mobile: [
        AdminMobileField(
          'مشاور',
          pr.fullName.isEmpty ? '—' : pr.fullName,
        ),
        AdminMobileField(
          'شماره',
          pr.licenseNumber.isEmpty ? '—' : pr.licenseNumber,
        ),
        AdminMobileField(
          'مرجع',
          pr.licenseIssuer.isEmpty ? '—' : pr.licenseIssuer,
        ),
        AdminMobileField('انقضا', licenseExpiryFa(pr)),
        AdminMobileField('وضعیت', st.label),
        AdminMobileField(
          'تأیید',
          pr.isVerified ? 'تأییدشده' : 'تأییدنشده',
        ),
      ],
      cells: [
        Text(
          pr.fullName.isEmpty ? '—' : pr.fullName,
          style: adminCellStyle(bold: true),
        ),
        AdminLtrText(
          pr.licenseNumber.isEmpty ? '—' : pr.licenseNumber,
        ),
        Text(
          pr.licenseIssuer.isEmpty ? '—' : pr.licenseIssuer,
          style: adminCellStyle(),
        ),
        Text(licenseExpiryFa(pr), style: adminCellStyle()),
        CommerceStatusBadge(status: st.status, label: st.label),
        Icon(
          pr.isVerified ? Icons.verified_rounded : Icons.verified_outlined,
          size: 20,
          color: pr.isVerified
              ? const Color(0xFF16A34A)
              : const Color(0xFF94A3B8),
        ),
        if (canManage)
          AdminRowActions(
            actions: [
              AdminRowAction(
                label: 'ویرایش پروانه',
                icon: Icons.edit_outlined,
                onTap: () => _openLicenseDialog(existing: pr),
              ),
              AdminRowAction(
                label: pr.isVerified ? 'تأیید شده' : 'تأیید پروانه',
                icon: Icons.verified_outlined,
                enabled: !pr.isVerified && pr.hasLicenseRegistered,
                onTap: pr.isVerified || !pr.hasLicenseRegistered
                    ? null
                    : () => _verifyLicense(pr),
              ),
            ],
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}

class _AssignmentRow {
  const _AssignmentRow({
    required this.provider,
    required this.link,
  });

  final ProviderSummary provider;
  final ProviderServiceLink link;
}

class _PackageRow {
  const _PackageRow({
    required this.id,
    required this.title,
    required this.code,
    required this.units,
    required this.validityDays,
    required this.isActive,
    this.serviceId,
  });

  final int id;
  final String title;
  final String code;
  final int units;
  final int validityDays;
  final bool isActive;
  final int? serviceId;

  factory _PackageRow.fromJson(Map<String, dynamic> json) {
    return _PackageRow(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      code: (json['code'] as String?) ?? '',
      units: (json['units'] as num?)?.toInt() ?? 1,
      validityDays: (json['validity_days'] as num?)?.toInt() ?? 30,
      isActive: json['is_active'] != false,
      serviceId: (json['service_id'] as num?)?.toInt(),
    );
  }
}
