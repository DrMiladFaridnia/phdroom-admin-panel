// Admin · single menu for resources + pools (Admin UI Kit). Dialogs for CRUD.

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/resources/pages/resource_detail_panel.dart';

class ResourcesManageView extends ConsumerStatefulWidget {
  const ResourcesManageView({
    super.key,
    this.embedded = false,
    this.branchId,
  });

  /// When true, skip outer AdminPage chrome (used inside CentersManageView tab).
  final bool embedded;

  /// When set, lists this branch plus resources that are not tied to a branch.
  final int? branchId;

  @override
  ConsumerState<ResourcesManageView> createState() =>
      _ResourcesManageViewState();
}

class _ResourcesManageViewState extends ConsumerState<ResourcesManageView> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<ResourceTypeData> _types = const [];
  List<ResourceData> _resources = const [];
  List<ResourcePoolData> _pools = const [];
  List<BranchData> _branches = const [];
  final _searchCtrl = TextEditingController();
  final _busyResourceIds = <int>{};

  /// Branch filter key: `all`, `none`, or `id:<n>`. Locked when [widget.branchId] is set.
  String _branchKey = 'all';
  String _typeKey = '';
  int _poolKey = 0;
  String _statusKey = 'all';

  static const _tabChoices = [
    AdminChoice(label: ResourcesStrings.tabResources, icon: Icons.meeting_room_outlined),
    AdminChoice(label: ResourcesStrings.tabPools, icon: Icons.layers_outlined),
  ];

  /// Persian type label — prefer API title, else standard catalog.
  String _typeLabel(ResourceData r) {
    final fa = r.typeTitleFa.trim();
    if (fa.isNotEmpty && !fa.contains('\uFFFD')) {
      return fa;
    }
    for (final t in _types) {
      if (t.code == r.typeCode && t.titleFa.trim().isNotEmpty) {
        return t.titleFa.trim();
      }
    }
    return switch (r.typeCode) {
      'room' => 'اتاق مشاوره',
      'classroom' => 'کلاس / سالن کارگاه',
      'equipment' => 'تجهیزات مشترک',
      _ => r.typeCode.isEmpty ? 'منبع' : r.typeCode,
    };
  }

  /// Display stored name as-is (never silently rename corrupted rows).
  String _displayName(ResourceData r) {
    final name = r.name;
    if (name.trim().isEmpty) return '—';
    return name;
  }

  bool _isCorruptedName(ResourceData r) {
    if (r.nameCorrupted) return true;
    final name = r.name.trim();
    if (name.contains('\uFFFD')) return true;
    final letters = name.runes.where((u) {
      final c = String.fromCharCode(u);
      return RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(c);
    }).length;
    final q = '?'.allMatches(name).length;
    return q >= 3 && letters <= 2;
  }

  String _dioMessage(Object err, String fallback) {
    try {
      // ignore: avoid_dynamic_calls
      final resp = (err as dynamic).response;
      final data = resp?.data;
      if (data is Map) {
        final msg = data['message']?.toString();
        if (msg != null && msg.trim().isNotEmpty) return msg.trim();
        final errors = data['errors'];
        if (errors is Map) {
          for (final v in errors.values) {
            if (v is List && v.isNotEmpty) return v.first.toString();
            if (v is String && v.trim().isNotEmpty) return v;
          }
        }
      }
    } catch (_) {}
    return fallback;
  }

  Future<bool> _confirmImpact({
    required String title,
    required ResourceImpactData impact,
  }) async {
    final busy = ValueNotifier(false);
    final lines = <String>[
      if (impact.message.trim().isNotEmpty) impact.message.trim(),
      if (impact.futureSessions.isNotEmpty)
        'نوبت‌های آینده: ${impact.futureSessions.length}',
      for (final s in impact.futureSessions.take(8))
        '• نوبت #${s['id']} — ${s['start_at'] ?? ''}',
      if (impact.services.isNotEmpty) 'خدمات وابسته: ${impact.services.length}',
      for (final s in impact.services.take(8))
        '• خدمت «${s['name'] ?? s['id']}»',
    ];
    final ok = await showAdminDialog<bool>(
      context,
      title: title,
      subtitle: ResourcesStrings.impactTitle,
      icon: Icons.warning_amber_rounded,
      width: 520,
      height: 420,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitNotice(
              title:
                  'ادامه ممکن است نوبت‌های آینده را بدون منبع بگذارد. لطفاً لیست را بررسی کنید.',
              tone: KitNoticeTone.warning,
            ),
            const SizedBox(height: 12),
            for (final line in lines) ...[
              Text(line, style: AdminText.soft),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: ResourcesStrings.cancel,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: ResourcesStrings.confirmImpact,
          icon: Icons.check_rounded,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    return ok == true;
  }

  @override
  void initState() {
    super.initState();
    _branchKey = _lockedBranchKey();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(ResourcesManageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.branchId != widget.branchId) {
      _branchKey = _lockedBranchKey();
      _load();
    }
  }

  String _lockedBranchKey() =>
      widget.branchId == null ? 'all' : 'id:${widget.branchId}';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(canViewResourcesProvider)) {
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
      final repo = ref.read(resourcesRepositoryProvider);
      final types = await repo.listTypes(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final resources = await repo.listResources(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      // Keep unscoped groups in the payload. An embedded calendar narrows in
      // `_matchesBranch` (this branch, plus rows with no branch). Passing
      // `branchId` here would drop those unscoped groups.
      final pools = await repo.listPools(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      List<BranchData> branches = const [];
      try {
        branches = await ref.read(centersRepositoryProvider).listBranches(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {
        branches = const [];
      }
      if (!mounted) return;
      setState(() {
        _types = types;
        _resources = resources;
        _pools = pools;
        _branches = branches;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت منابع';
      });
    }
  }

  bool _matchesBranch(int? id) {
    final locked = widget.branchId;
    if (locked != null) return id == null || id == locked;
    if (_branchKey == 'none') return id == null;
    if (_branchKey.startsWith('id:')) {
      final parsed = int.tryParse(_branchKey.substring(3));
      return parsed != null && id == parsed;
    }
    return true;
  }

  String _branchLabel(int? id) {
    if (id == null) return 'بدون شعبه';
    for (final b in _branches) {
      if (b.id == id) {
        final name = b.name.trim();
        return name.isEmpty ? 'شعبه #$id' : name;
      }
    }
    return 'شعبه #$id';
  }

  List<String> _groupNames(ResourceData resource) {
    if (resource.pools.isNotEmpty) {
      return [
        for (final pool in resource.pools)
          if (pool.name.trim().isNotEmpty) pool.name.trim(),
      ];
    }
    return [
      for (final id in resource.poolIds)
        for (final pool in _pools)
          if (pool.id == id && pool.name.trim().isNotEmpty) pool.name.trim(),
    ];
  }

  bool get _resourceFiltersActive {
    if (_searchCtrl.text.trim().isNotEmpty) return true;
    if (widget.branchId == null && _branchKey != 'all') return true;
    return _typeKey.isNotEmpty || _poolKey != 0 || _statusKey != 'all';
  }

  bool get _poolFiltersActive {
    if (_searchCtrl.text.trim().isNotEmpty) return true;
    return widget.branchId == null && _branchKey != 'all';
  }

  List<ResourceData> get _scopedResources =>
      _resources.where((e) => _matchesBranch(e.branchId)).toList();

  List<ResourcePoolData> get _scopedPools =>
      _pools.where((e) => _matchesBranch(e.branchId)).toList();

  List<ResourceData> get _filteredResources {
    final q = _searchCtrl.text.trim();
    return _scopedResources.where((e) {
      if (_typeKey.isNotEmpty && e.typeCode != _typeKey) return false;
      if (_poolKey != 0 &&
          !e.poolIds.contains(_poolKey) &&
          !e.pools.any((p) => p.id == _poolKey)) {
        return false;
      }
      if (_statusKey == 'active' && !e.isActive) return false;
      if (_statusKey == 'inactive' && e.isActive) return false;
      if (q.isEmpty) return true;
      final blob = [
        e.name,
        e.typeTitleFa,
        e.typeCode,
        _typeLabel(e),
        _branchLabel(e.branchId),
        ..._groupNames(e),
      ].join(' ');
      return blob.contains(q);
    }).toList();
  }

  List<ResourcePoolData> get _filteredPools {
    final q = _searchCtrl.text.trim();
    return _scopedPools.where((e) {
      if (q.isEmpty) return true;
      final blob = [
        e.name,
        _branchLabel(e.branchId),
        ...e.services.map((s) => s.name),
        ...e.warnings,
      ].join(' ');
      return blob.contains(q);
    }).toList();
  }

  List<(String, String)> get _branchItems {
    if (widget.branchId != null) {
      return [('id:${widget.branchId}', _branchLabel(widget.branchId))];
    }
    return [
      ('all', 'همه شعب'),
      ('none', 'بدون شعبه'),
      for (final b in _branches)
        (
          'id:${b.id}',
          b.name.trim().isEmpty ? 'شعبه #${b.id}' : b.name.trim(),
        ),
    ];
  }

  List<(String, String)> get _typeItems => [
        ('', 'همه انواع'),
        for (final t in _types)
          (t.code, t.titleFa.trim().isEmpty ? t.code : t.titleFa.trim()),
      ];

  List<(int, String)> get _poolFilterItems => [
        (0, 'همه گروه‌ها'),
        for (final p in _pools)
          (p.id, p.name.trim().isEmpty ? 'گروه #${p.id}' : p.name.trim()),
      ];

  static const _statusItems = <(String, String)>[
    ('all', 'همه وضعیت‌ها'),
    ('active', ResourcesStrings.active),
    ('inactive', ResourcesStrings.inactive),
  ];

  Future<void> _openResourceDialog({ResourceData? existing}) async {
    if (!ref.read(canManageResourcesProvider)) return;
    final fallbackTypes = <(String, String)>[
      ('room', 'اتاق مشاوره'),
      ('classroom', 'کلاس / سالن کارگاه'),
      ('equipment', 'تجهیزات مشترک'),
    ];
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final capacityCtrl = TextEditingController(
      text: '${existing?.capacity ?? 1}',
    );
    final setupCtrl = TextEditingController(
      text: '${existing?.setupBufferMinutes ?? 0}',
    );
    final cleanupCtrl = TextEditingController(
      text: '${existing?.cleanupBufferMinutes ?? 0}',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    List<BranchData> branches = const [];
    try {
      final scope = p.Provider.of<CenterProvider>(context, listen: false);
      branches = await ref.read(centersRepositoryProvider).listBranches(
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
    } catch (_) {
      branches = const [];
    }
    if (!mounted) return;
    var branchId = existing?.branchId ?? widget.branchId;
    var typeCode = existing?.typeCode.isNotEmpty == true
        ? existing!.typeCode
        : (_types.isNotEmpty ? _types.first.code : 'room');
    var isActive = existing?.isActive ?? true;
    final selectedPools = <int>{
      for (final id in existing?.poolIds ?? const <int>[]) id,
    };
    final isEdit = existing != null;
    final typeItems = _types.isNotEmpty
        ? [for (final t in _types) (t.code, t.titleFa)]
        : List<(String, String)>.from(fallbackTypes);
    if (!typeItems.any((t) => t.$1 == typeCode)) {
      typeItems.add((typeCode, typeCode));
    }
    final busy = ValueNotifier(false);
    String? nameErr;
    VoidCallback? submitFn;

    final ok = await showAdminDialog<bool>(
      context,
      title: isEdit
          ? ResourcesStrings.editResource
          : ResourcesStrings.createResource,
      subtitle: 'نام، نوع، ظرفیت و شعبه منبع',
      icon: Icons.meeting_room_outlined,
      width: 560,
      height: 760,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          submitFn = () {
            if (nameCtrl.text.trim().isEmpty) {
              setLocal(() => nameErr = ResourcesStrings.nameRequired);
              return;
            }
            Navigator.of(ctx, rootNavigator: true).pop(true);
          };
          final branchItems = <(int?, String)>[
            (null, 'بدون شعبه'),
            for (final b in branches)
              (
                b.id,
                b.name.trim().isEmpty ? 'شعبه' : b.name.trim(),
              ),
            if (branchId != null && !branches.any((b) => b.id == branchId))
              (branchId, 'شعبه'),
          ];
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (existing != null && _isCorruptedName(existing)) ...[
                  const KitNotice(
                    title: ResourcesStrings.corruptedNameBadge,
                    message:
                        'نام ذخیره‌شده خراب است؛ بدون تغییر خودکار نمایش داده می‌شود. لطفاً نام صحیح را وارد و ذخیره کنید.',
                    tone: KitNoticeTone.warning,
                  ),
                  const SizedBox(height: 12),
                ],
                KitTextField(
                  controller: nameCtrl,
                  label: ResourcesStrings.name,
                  icon: Icons.badge_outlined,
                  required: true,
                  errorText: nameErr,
                  onChanged: (_) {
                    if (nameErr != null) setLocal(() => nameErr = null);
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel(ResourcesStrings.type, required: true),
                AdminDropdown<String>(
                  value: typeCode,
                  items: typeItems,
                  onChanged: (v) => setLocal(() => typeCode = v ?? typeCode),
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: capacityCtrl,
                  label: ResourcesStrings.capacity,
                  icon: Icons.groups_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'نفر / صندلی',
                  hint: 'سالن کارگاه می‌تواند ظرفیت > ۱ داشته باشد',
                ),
                const SizedBox(height: 12),
                const KitFieldLabel(ResourcesStrings.branch),
                AdminDropdown<int?>(
                  value: branchId,
                  items: branchItems,
                  enabled: widget.branchId == null,
                  onChanged: (v) => setLocal(() {
                    branchId = v;
                    selectedPools.removeWhere((id) {
                      for (final candidate in _pools) {
                        if (candidate.id != id) continue;
                        if (candidate.branchId == null || v == null) {
                          return false;
                        }
                        return candidate.branchId != v;
                      }
                      return true;
                    });
                  }),
                ),
                const SizedBox(height: 12),
                const KitFieldLabel(ResourcesStrings.groups),
                if (_pools.where((p) {
                  if (p.branchId == null || branchId == null) return true;
                  return p.branchId == branchId;
                }).isEmpty)
                  Text(ResourcesStrings.emptyPools, style: AdminText.soft)
                else
                  Container(
                    constraints: const BoxConstraints(maxHeight: 180),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                      border: Border.all(color: DialogKit.inputBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final pool in _pools)
                          if (pool.branchId == null ||
                              branchId == null ||
                              pool.branchId == branchId)
                            CheckboxListTile(
                              dense: true,
                              value: selectedPools.contains(pool.id),
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                pool.name.trim().isEmpty
                                    ? 'گروه #${pool.id}'
                                    : pool.name.trim(),
                                style: const TextStyle(
                                  fontFamily: DialogKit.font,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onChanged: (v) => setLocal(() {
                                if (v == true) {
                                  selectedPools.add(pool.id);
                                } else {
                                  selectedPools.remove(pool.id);
                                }
                              }),
                            ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: KitTextField(
                        controller: setupCtrl,
                        label: ResourcesStrings.setupBuffer,
                        icon: Icons.timer_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: KitTextField(
                        controller: cleanupCtrl,
                        label: ResourcesStrings.cleanupBuffer,
                        icon: Icons.timer_off_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: notesCtrl,
                  label: ResourcesStrings.notes,
                  icon: Icons.notes_outlined,
                  maxLines: 2,
                  hint: 'اختیاری',
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    KitToggle(
                      value: isActive,
                      onChanged: (v) => setLocal(() => isActive = v),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ResourcesStrings.active,
                        style: AdminText.ts(
                          13.5,
                          FontWeight.w700,
                          AdminTokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: ResourcesStrings.cancel,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: ResourcesStrings.save,
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    busy.dispose();

    if (ok != true || !mounted) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      ToastService().showError(context, ResourcesStrings.nameRequired);
      return;
    }
    final capacity = int.tryParse(capacityCtrl.text.trim()) ?? 1;
    final body = <String, dynamic>{
      'name': name,
      'type_code': typeCode,
      'capacity': capacity < 1 ? 1 : capacity,
      'branch_id': branchId,
      'notes': notesCtrl.text.trim(),
      'is_active': isActive,
      'setup_buffer_minutes':
          int.tryParse(setupCtrl.text.trim())?.clamp(0, 24 * 60) ?? 0,
      'cleanup_buffer_minutes':
          int.tryParse(cleanupCtrl.text.trim())?.clamp(0, 24 * 60) ?? 0,
      'attributes': existing?.attributes ?? <String, dynamic>{},
      'pool_ids': (selectedPools.toList()..sort()),
    };
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(resourcesRepositoryProvider);
      if (isEdit) {
        final deactivating = existing.isActive && isActive == false;
        var confirm = false;
        if (deactivating) {
          final impact = await repo.resourceImpact(
            existing.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
          if (!mounted) return;
          if (impact.blocked) {
            final okImpact = await _confirmImpact(
              title: 'غیرفعال‌سازی منبع',
              impact: impact,
            );
            if (!okImpact || !mounted) return;
            confirm = true;
          }
        }
        await repo.patchResource(
          existing.id,
          body,
          centerId: center.centerId,
          regionId: center.regionId,
          confirm: confirm,
        );
      } else {
        await repo.createResource(
          body,
          centerId: center.centerId,
          regionId: center.regionId,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(context, 'ذخیره شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        _dioMessage(e, 'ذخیره منبع ناموفق بود'),
      );
    }
  }

  Future<void> _deleteResource(ResourceData item) async {
    if (!ref.read(canManageResourcesProvider)) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(resourcesRepositoryProvider);
    ResourceImpactData? impact;
    try {
      impact = await repo.resourceImpact(
        item.id,
        centerId: center.centerId,
        regionId: center.regionId,
      );
    } catch (_) {
      impact = null;
    }
    if (!mounted) return;
    var confirm = false;
    if (impact != null && impact.blocked) {
      final okImpact = await _confirmImpact(
        title: 'حذف منبع',
        impact: impact,
      );
      if (!okImpact || !mounted) return;
      confirm = true;
    } else {
      final busy = ValueNotifier(false);
      final ok = await showAdminDialog<bool>(
        context,
        title: ResourcesStrings.delete,
        subtitle: 'این عمل قابل بازگشت نیست',
        icon: Icons.delete_outline,
        width: 460,
        height: 280,
        body: SingleChildScrollView(
          child: Text('منبع «${_displayName(item)}» حذف شود؟'),
        ),
        actions: [
          KitSecondaryButton(
            label: ResourcesStrings.cancel,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
          ),
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: busy,
            label: ResourcesStrings.delete,
            icon: Icons.delete_outline,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          ),
        ],
      );
      busy.dispose();
      if (ok != true || !mounted) return;
    }
    try {
      await repo.deleteResource(
        item.id,
        centerId: center.centerId,
        regionId: center.regionId,
        confirm: confirm,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'حذف شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        _dioMessage(e, 'حذف منبع ناموفق بود'),
      );
    }
  }

  Future<void> _openPoolDialog({ResourcePoolData? existing}) async {
    if (!ref.read(canManageResourcesProvider)) return;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final capCtrl = TextEditingController(
      text: existing?.capacityOverride?.toString() ?? '',
    );
    // Stable selection set — mutated in place, rebuilt via setLocal.
    final selected = <int>{
      for (final id in existing?.resourceIds ?? const <int>[]) id,
    };
    int? poolBranchId = existing?.branchId ?? widget.branchId;
    final isEdit = existing != null;
    final busy = ValueNotifier(false);
    String? nameErr;
    String? membersErr;
    String? capErr;
    VoidCallback? submitFn;

    List<BranchData> branches = const [];
    try {
      final scope = p.Provider.of<CenterProvider>(context, listen: false);
      branches = await ref.read(centersRepositoryProvider).listBranches(
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
    } catch (_) {
      branches = const [];
    }
    if (!mounted) return;
    final branchNames = <int, String>{
      for (final b in branches)
        b.id: b.name.trim().isEmpty ? 'شعبه' : b.name.trim(),
    };
    final branchItems = <(int?, String)>[
      (null, 'همه شعب / بدون محدودیت'),
      for (final b in branches)
        (
          b.id,
          b.name.trim().isEmpty ? 'شعبه #${b.id}' : b.name.trim(),
        ),
    ];

    final ok = await showAdminDialog<bool>(
      context,
      title: isEdit ? ResourcesStrings.editPool : ResourcesStrings.createPool,
      subtitle:
          'گروه‌بندی اتاق‌ها یا منابع مشابه برای انتخاب خودکار هنگام رزرو',
      icon: Icons.layers_outlined,
      width: 580,
      height: 700,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          List<ResourceData> eligibleMembers() {
            // Branch-scoped: only exact branch. All-branches: any resource.
            return _resources.where((e) {
              if (!e.isActive) return false;
              if (poolBranchId == null) return true;
              return e.branchId == poolBranchId;
            }).toList();
          }

          final members = eligibleMembers();
          final memberById = {for (final r in _resources) r.id: r};
          final selectedMembers = [
            for (final id in selected)
              if (memberById[id] != null) memberById[id]!,
          ];
          final memberSum = selectedMembers.fold<int>(
            0,
            (s, r) => s + (r.capacity < 1 ? 1 : r.capacity),
          );
          final capRaw = capCtrl.text.trim();
          final capOverride = capRaw.isEmpty ? null : int.tryParse(capRaw);
          final concurrent = capOverride == null
              ? memberSum
              : (memberSum == 0
                  ? 0
                  : (capOverride < memberSum ? capOverride : memberSum));
          final allSelected =
              members.isNotEmpty && members.every((r) => selected.contains(r.id));

          submitFn = () {
            var okLocal = true;
            if (nameCtrl.text.trim().isEmpty) {
              nameErr = ResourcesStrings.nameRequired;
              okLocal = false;
            }
            if (selected.isEmpty) {
              membersErr = ResourcesStrings.membersRequired;
              okLocal = false;
            }
            if (capOverride != null &&
                selected.isNotEmpty &&
                capOverride > memberSum) {
              capErr = ResourcesStrings.capacityCapTooHigh;
              okLocal = false;
            }
            if (poolBranchId != null) {
              final bad = selectedMembers.any((r) => r.branchId != poolBranchId);
              if (bad) {
                membersErr = ResourcesStrings.branchMembersOnly;
                okLocal = false;
              }
            }
            setLocal(() {});
            if (!okLocal) return;
            Navigator.of(ctx, rootNavigator: true).pop(true);
          };

          Widget typeBadge(String label) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AdminTokens.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                border: Border.all(
                  color: AdminTokens.blue.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                label,
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w700,
                  AdminTokens.blue,
                ),
              ),
            );
          }

          Widget memberRow(ResourceData r) {
            final checked = selected.contains(r.id);
            final branchLabel = r.branchId == null
                ? 'بدون شعبه'
                : (branchNames[r.branchId!] ?? 'شعبه #${r.branchId}');
            return Material(
              color: checked
                  ? AdminTokens.blue.withValues(alpha: 0.06)
                  : Colors.transparent,
              child: InkWell(
                onTap: () {
                  setLocal(() {
                    if (checked) {
                      selected.remove(r.id);
                    } else {
                      selected.add(r.id);
                    }
                    membersErr = null;
                    capErr = null;
                  });
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: Checkbox(
                          value: checked,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) {
                            setLocal(() {
                              if (v == true) {
                                selected.add(r.id);
                              } else {
                                selected.remove(r.id);
                              }
                              membersErr = null;
                              capErr = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName(r),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                typeBadge(_typeLabel(r)),
                                Text(
                                  branchLabel,
                                  style: AdminText.ts(
                                    AdminText.caption,
                                    FontWeight.w500,
                                    AdminTokens.muted,
                                  ),
                                ),
                                Text(
                                  'ظرفیت ${r.capacity}',
                                  style: AdminText.ts(
                                    AdminText.caption,
                                    FontWeight.w700,
                                    AdminTokens.ink,
                                  ),
                                ),
                                if (_isCorruptedName(r))
                                  Text(
                                    ResourcesStrings.corruptedNameBadge,
                                    style: AdminText.ts(
                                      AdminText.caption,
                                      FontWeight.w700,
                                      AdminTokens.red,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitNotice(
                  title:
                      'وقتی خدمتی به این گروه وصل باشد، سیستم هنگام رزرو به‌صورت خودکار یکی از منابع آزاد گروه را اختصاص می‌دهد. یک منبع فیزیکی حتی در چند گروه فقط یک‌بار قفل می‌شود.',
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: nameCtrl,
                  label: 'نام گروه منابع',
                  icon: Icons.badge_outlined,
                  required: true,
                  hint: 'مثلاً اتاق‌های مشاوره فردی',
                  errorText: nameErr,
                  onChanged: (_) {
                    if (nameErr != null) setLocal(() => nameErr = null);
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('شعبه'),
                AdminDropdown<int?>(
                  value: poolBranchId,
                  items: branchItems,
                  onChanged: (v) {
                    setLocal(() {
                      poolBranchId = v;
                      // Branch-scoped: keep only exact-branch members.
                      if (v != null) {
                        selected.removeWhere((id) {
                          final r = memberById[id];
                          return r == null || r.branchId != v;
                        });
                      }
                      membersErr = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: capCtrl,
                  label: ResourcesStrings.capacityOverride,
                  icon: Icons.groups_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'نفر/اتاق',
                  hint: 'خالی بماند = مجموع ظرفیت اعضای گروه',
                  errorText: capErr,
                  onChanged: (_) => setLocal(() => capErr = null),
                ),
                const SizedBox(height: 10),
                Text(
                  '${ResourcesStrings.concurrentCapacity}: $concurrent',
                  style: AdminText.ts(
                    13.5,
                    FontWeight.w800,
                    AdminTokens.blue,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: KitFieldLabel('اعضای گروه (منابع فیزیکی)'),
                    ),
                    if (members.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          setLocal(() {
                            if (allSelected) {
                              for (final r in members) {
                                selected.remove(r.id);
                              }
                            } else {
                              for (final r in members) {
                                selected.add(r.id);
                              }
                            }
                            membersErr = null;
                            capErr = null;
                          });
                        },
                        child: Text(
                          allSelected ? 'لغو انتخاب همه' : ResourcesStrings.selectAll,
                        ),
                      ),
                  ],
                ),
                if (membersErr != null) ...[
                  Text(
                    membersErr!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (members.isEmpty)
                  Text(
                    ResourcesStrings.emptyResources,
                    style: AdminText.soft,
                  )
                else
                  Container(
                    constraints: const BoxConstraints(maxHeight: 240),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(DialogKit.fieldRadius),
                      border: Border.all(color: DialogKit.inputBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: members.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: DialogKit.inputBorder.withValues(alpha: 0.7),
                      ),
                      itemBuilder: (_, i) => memberRow(members[i]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: ResourcesStrings.cancel,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: ResourcesStrings.save,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    busy.dispose();

    if (ok != true || !mounted) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      ToastService().showError(context, ResourcesStrings.nameRequired);
      return;
    }
    if (selected.isEmpty) {
      ToastService().showError(context, ResourcesStrings.membersRequired);
      return;
    }
    final capRaw = capCtrl.text.trim();
    final capacityOverride = capRaw.isEmpty ? null : int.tryParse(capRaw);
    // Deterministic payload order for M2M round-trip.
    final resourceIds = selected.toList()..sort();
    final body = <String, dynamic>{
      'name': name,
      'branch_id': poolBranchId,
      'resource_ids': resourceIds,
      'capacity_override': capacityOverride,
    };
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(resourcesRepositoryProvider);
      if (isEdit) {
        final oldIds = {...(existing.resourceIds)};
        final removing = oldIds.difference(selected);
        var confirm = false;
        if (removing.isNotEmpty) {
          final impact = await repo.poolImpact(
            existing.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
          if (!mounted) return;
          // Surface impact when future bookings exist on removed members.
          if (impact.blocked &&
              impact.futureSessions.any((s) {
                final rid = s['resource_id'];
                return rid is num && removing.contains(rid.toInt());
              })) {
            final okImpact = await _confirmImpact(
              title: 'تغییر اعضای گروه',
              impact: impact,
            );
            if (!okImpact || !mounted) return;
            confirm = true;
          }
        }
        final saved = await repo.patchPool(
          existing.id,
          body,
          centerId: center.centerId,
          regionId: center.regionId,
          confirm: confirm,
        );
        if (!mounted) return;
        if (saved.resourceIds.length != resourceIds.length ||
            !resourceIds.every(saved.resourceIds.contains)) {
          ToastService().showError(
            context,
            'اعضای گروه کامل ذخیره نشد؛ دوباره تلاش کنید',
          );
        } else {
          ToastService().showSuccess(context, 'ذخیره شد');
        }
      } else {
        final saved = await repo.createPool(
          body,
          centerId: center.centerId,
          regionId: center.regionId,
        );
        if (!mounted) return;
        if (saved.resourceIds.length != resourceIds.length ||
            !resourceIds.every(saved.resourceIds.contains)) {
          ToastService().showError(
            context,
            'اعضای گروه کامل ذخیره نشد؛ دوباره تلاش کنید',
          );
        } else {
          ToastService().showSuccess(context, 'ذخیره شد');
        }
      }
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        _dioMessage(e, 'ذخیره گروه منابع ناموفق بود'),
      );
    }
  }

  Future<void> _deletePool(ResourcePoolData item) async {
    if (!ref.read(canManageResourcesProvider)) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(resourcesRepositoryProvider);
    ResourceImpactData? impact;
    try {
      impact = await repo.poolImpact(
        item.id,
        centerId: center.centerId,
        regionId: center.regionId,
      );
    } catch (_) {
      impact = null;
    }
    if (!mounted) return;
    var confirm = false;
    if (impact != null && impact.blocked) {
      final okImpact = await _confirmImpact(
        title: 'حذف گروه منابع',
        impact: impact,
      );
      if (!okImpact || !mounted) return;
      confirm = true;
    } else {
      final busy = ValueNotifier(false);
      final ok = await showAdminDialog<bool>(
        context,
        title: ResourcesStrings.delete,
        subtitle: 'این عمل قابل بازگشت نیست',
        icon: Icons.delete_outline,
        width: 460,
        height: 280,
        body: SingleChildScrollView(
          child: Text('گروه منابع «${item.name}» حذف شود؟'),
        ),
        actions: [
          KitSecondaryButton(
            label: ResourcesStrings.cancel,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
          ),
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: busy,
            label: ResourcesStrings.delete,
            icon: Icons.delete_outline,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          ),
        ],
      );
      busy.dispose();
      if (ok != true || !mounted) return;
    }
    try {
      await repo.deletePool(
        item.id,
        centerId: center.centerId,
        regionId: center.regionId,
        confirm: confirm,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'حذف شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        _dioMessage(e, 'حذف گروه منابع ناموفق بود'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewResourcesProvider);
    if (!canView) {
      if (widget.embedded) {
        return const AdminEmptyState(
          title: ResourcesStrings.noPermission,
          icon: Icons.lock_outline,
        );
      }
      return const Scaffold(
        body: Center(child: Text(ResourcesStrings.noPermission)),
      );
    }
    final canManage = ref.watch(canManageResourcesProvider);
    final resourceRows = _filteredResources;
    final poolRows = _filteredPools;
    final isResources = _tab == 0;
    final empty = !_loading &&
        _error == null &&
        (isResources ? resourceRows.isEmpty : poolRows.isEmpty);

    final filter = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminChoiceGroup(
          value: _tab,
          options: _tabChoices,
          onSelected: (i) => setState(() {
            _tab = i;
            _searchCtrl.clear();
          }),
        ),
        const SizedBox(height: 12),
        AdminFilterBar(
          narrow: true,
          children: [
            AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجو...',
              onChanged: (_) => setState(() {}),
              width: 240,
            ),
            AdminDropdown<String>(
              value: _branchKey,
              width: 168,
              enabled: widget.branchId == null,
              items: _branchItems,
              onChanged: (v) => setState(() => _branchKey = v ?? 'all'),
            ),
            if (isResources) ...[
              AdminDropdown<String>(
                value: _typeKey,
                width: 160,
                items: _typeItems,
                onChanged: (v) => setState(() => _typeKey = v ?? ''),
              ),
              AdminDropdown<int>(
                value: _poolKey,
                width: 168,
                items: _poolFilterItems,
                onChanged: (v) => setState(() => _poolKey = v ?? 0),
              ),
              AdminDropdown<String>(
                value: _statusKey,
                width: 150,
                items: _statusItems,
                onChanged: (v) => setState(() => _statusKey = v ?? 'all'),
              ),
            ],
            if (canManage)
              AdminButton(
                label: isResources
                    ? ResourcesStrings.createResource
                    : ResourcesStrings.createPool,
                icon: Icons.add_rounded,
                onPressed: () => isResources
                    ? _openResourceDialog()
                    : _openPoolDialog(),
              ),
          ],
        ),
      ],
    );

    final resourceFilteredEmpty =
        _resourceFiltersActive && _scopedResources.isNotEmpty;
    final poolFilteredEmpty = _poolFiltersActive && _scopedPools.isNotEmpty;
    final emptyTitle = isResources
        ? (resourceFilteredEmpty
            ? ResourcesStrings.emptyFiltered
            : ResourcesStrings.emptyResources)
        : (poolFilteredEmpty
            ? ResourcesStrings.emptyFiltered
            : ResourcesStrings.emptyPools);
    final emptySubtitle = isResources
        ? (resourceFilteredEmpty
            ? ResourcesStrings.emptyFilteredHint
            : ResourcesStrings.emptyResourcesHint)
        : (poolFilteredEmpty
            ? ResourcesStrings.emptyFilteredHint
            : ResourcesStrings.emptyPoolsHint);

    final body = isResources
        ? _resourceCards(canManage, resourceRows)
        : _poolCards(canManage, poolRows);

    if (widget.embedded) {
      if (_loading) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        );
      }
      if (_error != null && _error!.isNotEmpty) {
        return AdminEmptyState(
          title: 'بارگذاری ناموفق',
          subtitle: _error!,
          icon: Icons.error_outline,
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            filter,
            const SizedBox(height: 12),
            if (empty)
              AdminEmptyState(
                title: emptyTitle,
                subtitle: emptySubtitle,
              )
            else
              body,
          ],
        ),
      );
    }

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: empty,
      emptyTitle: emptyTitle,
      emptySubtitle: emptySubtitle,
      kpis: [
        AdminKpiData(
          label: ResourcesStrings.resources,
          value: CommerceFormat.qty(_resources.length),
          icon: Icons.meeting_room_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: ResourcesStrings.pools,
          value: CommerceFormat.qty(_pools.length),
          icon: Icons.layers_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: ResourcesStrings.types,
          value: CommerceFormat.qty(_types.length),
          icon: Icons.category_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: filter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 12),
        child: body,
      ),
    );
  }

  Future<void> _setActive(ResourceData item, bool next) async {
    if (!ref.read(canManageResourcesProvider)) return;
    if (item.isActive == next || _busyResourceIds.contains(item.id)) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(resourcesRepositoryProvider);
    var confirm = false;
    if (item.isActive && !next) {
      ResourceImpactData? impact;
      try {
        impact = await repo.resourceImpact(
          item.id,
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } catch (_) {
        impact = null;
      }
      if (!mounted) return;
      if (impact != null && impact.blocked) {
        final okImpact = await _confirmImpact(
          title: 'غیرفعال‌سازی منبع',
          impact: impact,
        );
        if (!okImpact || !mounted) return;
        confirm = true;
      }
    }
    setState(() => _busyResourceIds.add(item.id));
    try {
      await repo.patchResource(
        item.id,
        {'is_active': next},
        centerId: center.centerId,
        regionId: center.regionId,
        confirm: confirm,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, next ? 'فعال شد' : 'غیرفعال شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        _dioMessage(e, 'تغییر وضعیت منبع ناموفق بود'),
      );
    } finally {
      if (mounted) setState(() => _busyResourceIds.remove(item.id));
    }
  }

  Future<void> _openDetail(ResourceData item) async {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    var mutated = false;
    await showAdminDialog<void>(
      context,
      title: ResourcesStrings.detailTitle,
      subtitle: _displayName(item),
      icon: Icons.meeting_room_outlined,
      width: 680,
      height: 740,
      body: ResourceDetailPanel(
        resource: item,
        centerId: center.centerId,
        regionId: center.regionId,
        canManage: ref.read(canManageResourcesProvider),
        typeLabel: _typeLabel(item),
        branchLabel: _branchLabel(item.branchId),
        groupNames: _groupNames(item),
        onMutated: () => mutated = true,
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    if (mutated && mounted) await _load();
  }

  Widget _metaChip(String label, {Color color = AdminTokens.blue}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: AdminText.ts(AdminText.caption, FontWeight.w700, color),
      ),
    );
  }

  Widget _usageBar(String label, int percent) {
    final pct = percent.clamp(0, 100);
    final color = pct >= 85
        ? AdminTokens.red
        : pct >= 60
            ? AdminTokens.orange
            : AdminTokens.blue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w600,
                  AdminTokens.muted,
                ),
              ),
            ),
            Text(
              '$pct%',
              style: AdminText.ts(AdminText.caption, FontWeight.w800, color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
          child: LinearProgressIndicator(
            value: pct / 100,
            minHeight: 6,
            backgroundColor: AdminTokens.border,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _cardWrap(List<Widget> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 1100 ? 3 : (width >= 720 ? 2 : 1);
        const gap = 12.0;
        final cardWidth = cols == 1 ? width : (width - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }

  Widget _resourceCards(bool canManage, List<ResourceData> rows) {
    return _cardWrap([
      for (final e in rows) _resourceCard(canManage, e),
    ]);
  }

  Widget _resourceCard(bool canManage, ResourceData e) {
    final groups = _groupNames(e);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _openDetail(e),
                  child: Text(
                    _isCorruptedName(e)
                        ? '${_displayName(e)} ⚠'
                        : _displayName(e),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      AdminText.cardTitle,
                      FontWeight.w800,
                      AdminTokens.ink,
                    ),
                  ),
                ),
              ),
              AdminRowActionIcon(
                icon: Icons.visibility_outlined,
                tooltip: ResourcesStrings.detailTitle,
                onTap: () => _openDetail(e),
              ),
              if (canManage) ...[
                const SizedBox(width: 4),
                AdminRowActionIcon(
                  icon: Icons.edit_outlined,
                  tooltip: ResourcesStrings.editResource,
                  onTap: () => _openResourceDialog(existing: e),
                ),
                const SizedBox(width: 4),
                AdminRowActionIcon(
                  icon: Icons.delete_outline,
                  tooltip: ResourcesStrings.delete,
                  isDelete: true,
                  onTap: () => _deleteResource(e),
                ),
              ],
            ],
          ),
          if (_isCorruptedName(e)) ...[
            const SizedBox(height: 6),
            Text(
              ResourcesStrings.corruptedNameBadge,
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w700,
                AdminTokens.red,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _metaChip(_typeLabel(e)),
              _metaChip(_branchLabel(e.branchId), color: AdminTokens.teal),
              _metaChip(
                '${ResourcesStrings.capacity}: ${e.capacity}',
                color: AdminTokens.ink,
              ),
              for (final name in groups)
                _metaChip(name, color: AdminTokens.purple),
            ],
          ),
          const SizedBox(height: 12),
          _usageBar(ResourcesStrings.todayUsage, e.todayUsagePercent),
          const SizedBox(height: 12),
          Row(
            children: [
              if (canManage)
                KitToggle(
                  value: e.isActive,
                  onChanged: (v) => _setActive(e, v),
                )
              else
                _metaChip(
                  e.isActive
                      ? ResourcesStrings.active
                      : ResourcesStrings.inactive,
                  color: e.isActive ? AdminTokens.green : AdminTokens.muted,
                ),
              const SizedBox(width: 8),
              Text(
                e.isActive ? ResourcesStrings.active : ResourcesStrings.inactive,
                style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _poolWarningLabel(String raw) {
    if (raw.contains('عضو فعال')) return ResourcesStrings.noActiveMembersBadge;
    if (raw.contains('شعبه')) return ResourcesStrings.crossBranchBadge;
    return raw;
  }

  Widget _poolCards(bool canManage, List<ResourcePoolData> rows) {
    return _cardWrap([
      for (final e in rows) _poolCard(canManage, e),
    ]);
  }

  Widget _poolCard(bool canManage, ResourcePoolData e) {
    final members = e.memberCount > 0 ? e.memberCount : e.resourceIds.length;
    final concurrent = e.concurrentCapacity ?? e.capacityOverride ?? members;
    final warnings = <String>{
      for (final raw in e.warnings) _poolWarningLabel(raw),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  e.name.trim().isEmpty ? 'گروه #${e.id}' : e.name.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w800,
                    AdminTokens.ink,
                  ),
                ),
              ),
              if (canManage) ...[
                AdminRowActionIcon(
                  icon: Icons.edit_outlined,
                  tooltip: ResourcesStrings.editPool,
                  onTap: () => _openPoolDialog(existing: e),
                ),
                const SizedBox(width: 4),
                AdminRowActionIcon(
                  icon: Icons.delete_outline,
                  tooltip: ResourcesStrings.delete,
                  isDelete: true,
                  onTap: () => _deletePool(e),
                ),
              ],
            ],
          ),
          if (warnings.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in warnings)
                  _metaChip(
                    label,
                    color: label == ResourcesStrings.noActiveMembersBadge
                        ? AdminTokens.red
                        : AdminTokens.orange,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${ResourcesStrings.members}: $members'
            ' · ${ResourcesStrings.active}: ${e.activeMemberCount}',
            style: AdminText.soft,
          ),
          const SizedBox(height: 4),
          Text(
            '${ResourcesStrings.concurrency}: $concurrent',
            style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.blue),
          ),
          if (e.branchId != null) ...[
            const SizedBox(height: 6),
            Text(_branchLabel(e.branchId), style: AdminText.soft),
          ],
          if (e.services.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final service in e.services)
                  _metaChip(
                    service.kind == 'workshop'
                        ? 'کارگاه: ${service.name}'
                        : service.name,
                    color: service.kind == 'workshop'
                        ? AdminTokens.purple
                        : AdminTokens.blue,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _usageBar(ResourcesStrings.weekUsage, e.usagePercentWeek),
        ],
      ),
    );
  }

}
