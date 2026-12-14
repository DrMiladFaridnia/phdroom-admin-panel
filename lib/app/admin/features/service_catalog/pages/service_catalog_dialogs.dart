// Admin Kit create/edit dialogs for service catalog.
// الگوی بدنه: discounts_admin_dialogs (_DiscountForm) + dialog_kit.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const _deliveryModeOptions = <(String, String, IconData)>[
  ('in_person', 'حضوری', Icons.storefront_outlined),
  ('online', 'آنلاین', Icons.videocam_outlined),
  ('both', 'هر دو', Icons.sync_alt_outlined),
];

const _deliveryChoices = <AdminChoice>[
  AdminChoice(
    label: 'حضوری',
    description: 'فقط در مرکز',
    icon: Icons.storefront_outlined,
  ),
  AdminChoice(
    label: 'آنلاین',
    description: 'جلسهٔ مجازی',
    icon: Icons.videocam_outlined,
  ),
  AdminChoice(
    label: 'هر دو',
    description: 'حضوری و آنلاین',
    icon: Icons.sync_alt_outlined,
  ),
];

const _depositModes = <(String, String)>[
  ('none', 'بدون بیعانه'),
  ('percent', 'درصدی از تعرفه'),
  ('fixed', 'مبلغ ثابت'),
];

Future<bool?> showServiceFormDialog(
  BuildContext context, {
  ServiceData? existing,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_ServiceFormState>();
  return showAdminDialog<bool>(
    context,
    title: existing == null ? ServiceCatalogStrings.addService : 'ویرایش خدمت',
    subtitle: existing == null
        ? 'خدمت جدید در کاتالوگ مرکز'
        : (existing.name.isEmpty ? 'ویرایش مشخصات خدمت' : existing.name),
    icon: Icons.miscellaneous_services_outlined,
    width: 720,
    height: 820,
    onClose: () {
      if (busy.value) return;
      Navigator.of(context, rootNavigator: true).pop(false);
    },
    body: _ServiceForm(key: formKey, busy: busy, existing: existing),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () {
          if (busy.value) return;
          Navigator.of(context, rootNavigator: true).pop(false);
        },
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: existing == null ? 'ثبت خدمت' : 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

Widget _errorBanner(String err) {
  if (err.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      err,
      style: const TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 12.5,
        color: DialogKit.required,
      ),
    ),
  );
}

class _ReqRow {
  _ReqRow({required this.poolId, required this.qtyCtrl});

  int? poolId;
  final TextEditingController qtyCtrl;
}

class _ServiceForm extends ConsumerStatefulWidget {
  const _ServiceForm({
    super.key,
    required this.busy,
    this.existing,
  });

  final ValueNotifier<bool> busy;
  final ServiceData? existing;

  @override
  ConsumerState<_ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends ConsumerState<_ServiceForm> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _bufferCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _depositValueCtrl;
  late final TextEditingController _specialtyCtrl;
  late int _deliveryIndex;
  late String _depositMode;
  String? _nameErr;
  String? _durationErr;
  String? _priceErr;
  String? _modesErr;
  String? _depositErr;
  String _banner = '';

  List<ProviderSummary> _providers = const [];
  List<ResourcePoolData> _pools = const [];
  final Set<int> _eligibleProviders = {};
  final List<_ReqRow> _reqRows = [];
  List<String> _specialties = [];
  List<String> _localWarnings = [];
  bool _loadingMeta = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _durationCtrl = TextEditingController(
      text: faNumberText(e?.durationMinutes ?? 60),
    );
    _bufferCtrl = TextEditingController(
      text: faNumberText(e?.bufferMinutes ?? 0),
    );
    _priceCtrl = TextEditingController(
      text: faNumberText(e?.basePrice ?? 0),
    );
    final modes = {...(e?.deliveryModes ?? const <String>['online'])};
    final hasIn = modes.contains('in_person');
    final hasOn = modes.contains('online');
    if (hasIn && hasOn) {
      _deliveryIndex = 2;
    } else if (hasIn) {
      _deliveryIndex = 0;
    } else {
      _deliveryIndex = 1;
    }
    final deposit = e?.depositRule ?? const {};
    _depositMode = '${deposit['mode'] ?? 'none'}';
    if (_depositMode != 'percent' && _depositMode != 'fixed') {
      _depositMode = 'none';
    }
    _depositValueCtrl = TextEditingController(
      text: faNumberText((deposit['value'] as num?)?.toInt() ?? 0),
    );
    _specialtyCtrl = TextEditingController();
    _eligibleProviders.addAll(e?.eligibleProviderIds ?? const []);
    _specialties = [...(e?.eligibleSpecialties ?? const [])];
    _localWarnings = [...(e?.warnings ?? const [])];
    final existingReqs = e?.resourceRequirements ?? const [];
    if (existingReqs.isNotEmpty) {
      for (final r in existingReqs) {
        _reqRows.add(
          _ReqRow(
            poolId: r.resourceGroupId,
            qtyCtrl: TextEditingController(text: faNumberText(r.quantity)),
          ),
        );
      }
    } else if (e?.resourcePoolId != null && e!.resourcePoolId! > 0) {
      _reqRows.add(
        _ReqRow(
          poolId: e.resourcePoolId,
          qtyCtrl: TextEditingController(text: faNumberText(1)),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMeta());
  }

  Future<void> _loadMeta() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cid = center.centerId;
      final rid = center.regionId;
      final providers = await ref
          .read(profilesRepositoryProvider)
          .listProviders(centerId: cid, regionId: rid);
      final pools = await ref
          .read(resourcesRepositoryProvider)
          .listPools(centerId: cid, regionId: rid);
      if (!mounted) return;
      setState(() {
        _providers = providers;
        _pools = pools;
        _loadingMeta = false;
        _refreshLocalWarnings();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMeta = false);
    }
  }

  void _refreshLocalWarnings() {
    final warnings = <String>[];
    if (_eligibleProviders.isEmpty && _specialties.isEmpty) {
      warnings.add('هیچ مشاور واجد شرایطی برای این خدمت تعریف نشده است.');
    }
    final poolById = {for (final p in _pools) p.id: p};
    for (final row in _reqRows) {
      final pid = row.poolId;
      if (pid == null || pid <= 0) continue;
      final pool = poolById[pid];
      final activeMembers = pool == null
          ? 0
          : pool.resourceIds.length; // membership list; active filter is server-side
      if (pool != null && activeMembers <= 0) {
        warnings.add('گروه منابع «${pool.name}» عضو فعالی ندارد.');
      } else if (pool == null) {
        warnings.add('گروه منابع «#$pid» عضو فعالی ندارد.');
      }
    }
    _localWarnings = warnings;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    _bufferCtrl.dispose();
    _priceCtrl.dispose();
    _depositValueCtrl.dispose();
    _specialtyCtrl.dispose();
    for (final r in _reqRows) {
      r.qtyCtrl.dispose();
    }
    super.dispose();
  }

  List<String> _modesFromChoice() {
    switch (_deliveryModeOptions[_deliveryIndex].$1) {
      case 'in_person':
        return const ['in_person'];
      case 'both':
        return const ['in_person', 'online'];
      default:
        return const ['online'];
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final name = _nameCtrl.text.trim();
    final duration = parseFaNumber(_durationCtrl.text) ?? 0;
    final buffer = parseFaNumber(_bufferCtrl.text) ?? 0;
    final price = parseFaNumber(_priceCtrl.text) ?? 0;
    final depositValue = parseFaNumber(_depositValueCtrl.text) ?? 0;
    String? nameErr;
    String? durationErr;
    String? priceErr;
    String? depositErr;
    if (name.isEmpty) nameErr = 'نام خدمت الزامی است';
    if (duration <= 0) durationErr = 'مدت باید بیشتر از صفر باشد';
    if (price < 0) priceErr = 'قیمت نامعتبر است';
    if (_depositMode != 'none' && depositValue <= 0) {
      depositErr = 'مقدار بیعانه باید بیشتر از صفر باشد';
    }
    if (nameErr != null ||
        durationErr != null ||
        priceErr != null ||
        depositErr != null) {
      setState(() {
        _nameErr = nameErr;
        _durationErr = durationErr;
        _priceErr = priceErr;
        _modesErr = null;
        _depositErr = depositErr;
        _banner = '';
      });
      return;
    }

    widget.busy.value = true;
    setState(() {
      _nameErr = null;
      _durationErr = null;
      _priceErr = null;
      _modesErr = null;
      _depositErr = null;
      _banner = '';
    });

    final existing = widget.existing;
    final requirements = <Map<String, dynamic>>[];
    for (final row in _reqRows) {
      final pid = row.poolId;
      if (pid == null || pid <= 0) continue;
      final qty = parseFaNumber(row.qtyCtrl.text) ?? 1;
      requirements.add({
        'resource_group_id': pid,
        'resource_pool_id': pid,
        'quantity': qty < 1 ? 1 : qty,
      });
    }
    final firstPool =
        requirements.isEmpty ? null : requirements.first['resource_pool_id'] as int?;
    final body = {
      'name': name,
      'description': _descCtrl.text.trim(),
      'duration_minutes': duration,
      'buffer_minutes': buffer < 0 ? 0 : buffer,
      'base_price': price,
      'currency': existing?.currency ?? 'IRT',
      'delivery_modes': _modesFromChoice(),
      'required_resource_type': requirements.isEmpty ? '' : 'room',
      'resource_pool_id': firstPool,
      'resource_requirements': requirements,
      'eligible_provider_ids': _eligibleProviders.toList()..sort(),
      'eligible_role_codes': existing?.eligibleRoleCodes ?? const <String>[],
      'eligible_specialties': _specialties,
      'prerequisites': ServiceData.buildPrerequisites(
        resourcePool: '',
        depositMode: _depositMode,
        depositValue: depositValue,
        extras: existing?.prerequisites ?? const [],
      ),
      'is_active': existing?.isActive ?? true,
      'sort_order': existing?.sortOrder ?? 0,
    };

    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(serviceCatalogRepositoryProvider);
      final ServiceData saved;
      if (existing == null) {
        saved = await repo.createService(
          body,
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } else {
        saved = await repo.patchService(
          existing.id,
          body,
          centerId: center.centerId,
          regionId: center.regionId,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        existing == null ? 'خدمت ثبت شد' : 'خدمت به‌روزرسانی شد',
      );
      if (saved.warnings.isNotEmpty) {
        ToastService().showWarning(context, saved.warnings.first);
      }
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      final shown = msg.isNotEmpty ? msg : 'ذخیره خدمت ناموفق بود';
      setState(() => _banner = shown);
      ToastService().showError(context, shown);
    }
  }

  Widget _row(Widget a, Widget b) => MFormRow(children: [a, b]);

  Widget _warningBox(List<String> warnings) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          border: Border.all(color: const Color(0xFFF0C48A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < warnings.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Text(
                warnings[i],
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: Color(0xFF8A5A00),
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _providerPicker() {
    if (_loadingMeta) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'در حال بارگذاری مشاوران…',
          style: TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
        ),
      );
    }
    if (_providers.isEmpty) {
      return const Text(
        'مشاوری در این مرکز ثبت نشده است.',
        style: TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
      );
    }
    return Container(
      constraints: const BoxConstraints(maxHeight: 160),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _providers.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: DialogKit.inputBorder.withValues(alpha: 0.7),
        ),
        itemBuilder: (_, i) {
          final provider = _providers[i];
          final checked = _eligibleProviders.contains(provider.id);
          return Material(
            color: checked
                ? AdminTokens.blue.withValues(alpha: 0.06)
                : Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  if (checked) {
                    _eligibleProviders.remove(provider.id);
                  } else {
                    _eligibleProviders.add(provider.id);
                  }
                  _refreshLocalWarnings();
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
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _eligibleProviders.add(provider.id);
                            } else {
                              _eligibleProviders.remove(provider.id);
                            }
                            _refreshLocalWarnings();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        provider.fullName.trim().isEmpty
                            ? 'مشاور #${provider.id}'
                            : provider.fullName.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _requirementsEditor() {
    final poolItems = <(int?, String)>[
      (null, 'انتخاب گروه منابع'),
      for (final pool in _pools) (pool.id, pool.name),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _reqRows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminDropdown<int?>(
                      value: _reqRows[i].poolId,
                      items: poolItems,
                      onChanged: (v) {
                        setState(() {
                          _reqRows[i].poolId = v;
                          _refreshLocalWarnings();
                        });
                      },
                    ),
                    if (_reqRows[i].poolId != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _poolConcurrency(_reqRows[i].poolId),
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FaNumberField(
                  controller: _reqRows[i].qtyCtrl,
                  label: 'تعداد',
                  icon: Icons.numbers_outlined,
                  maxValue: 99,
                ),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: () {
                  setState(() {
                    _reqRows[i].qtyCtrl.dispose();
                    _reqRows.removeAt(i);
                    _refreshLocalWarnings();
                  });
                },
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _loadingMeta
                ? null
                : () {
                    setState(() {
                      _reqRows.add(
                        _ReqRow(
                          poolId: null,
                          qtyCtrl: TextEditingController(text: faNumberText(1)),
                        ),
                      );
                    });
                  },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'افزودن گروه منابع',
              style: TextStyle(fontFamily: DialogKit.font),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'برای خدمت حضوری/ترکیبی حداقل یک گروه الزامی است. آنلاین معاف است.',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }

  String _poolConcurrency(int? poolId) {
    if (poolId == null) return '';
    for (final p in _pools) {
      if (p.id == poolId) {
        final cap = p.concurrentCapacity ?? p.capacityOverride;
        if (cap == null) return 'هم‌زمانی: بر اساس اعضا';
        return 'هم‌زمانی: ${faNumberText(cap)}';
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _errorBanner(_banner),
          _warningBox(_localWarnings),
          KitSectionCard(
            icon: Icons.info_outline_rounded,
            title: 'اطلاعات پایه',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitTextField(
                    controller: _nameCtrl,
                    label: 'نام خدمت',
                    icon: Icons.label_outline_rounded,
                    required: true,
                    errorText: _nameErr,
                    onChanged: (_) {
                      if (_nameErr != null) setState(() => _nameErr = null);
                    },
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: _descCtrl,
                    label: 'توضیح',
                    icon: Icons.notes_outlined,
                    maxLines: 2,
                    hint: 'اختیاری',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          KitSectionCard(
            icon: Icons.payments_outlined,
            title: 'قیمت و بیعانه',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FaNumberField(
                    controller: _priceCtrl,
                    label: 'قیمت پایه',
                    icon: Icons.payments_outlined,
                    required: true,
                    suffixText: 'تومان',
                    errorText: _priceErr,
                    onChanged: (_) {
                      if (_priceErr != null) {
                        setState(() => _priceErr = null);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('نوع بیعانه'),
                  AdminDropdown<String>(
                    value: _depositMode,
                    items: _depositModes,
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _depositMode = v;
                        _depositErr = null;
                      });
                    },
                  ),
                  if (_depositMode != 'none') ...[
                    const SizedBox(height: 12),
                    FaNumberField(
                      controller: _depositValueCtrl,
                      label: _depositMode == 'percent'
                          ? 'درصد بیعانه'
                          : 'مبلغ بیعانه',
                      icon: Icons.account_balance_wallet_outlined,
                      required: true,
                      suffixText: _depositMode == 'percent' ? '٪' : 'تومان',
                      errorText: _depositErr,
                      onChanged: (_) {
                        if (_depositErr != null) {
                          setState(() => _depositErr = null);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          KitSectionCard(
            icon: Icons.meeting_room_outlined,
            title: 'حالت ارائه',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const KitFieldLabel('حالت ارائه', required: true),
                  AdminChoiceGroup(
                    options: _deliveryChoices,
                    value: _deliveryIndex,
                    onSelected: (i) => setState(() {
                      _deliveryIndex = i;
                      _modesErr = null;
                    }),
                  ),
                  if (_modesErr != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _modesErr!,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: DialogKit.required,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          KitSectionCard(
            icon: Icons.rule_folder_outlined,
            title: 'منابع موردنیاز',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _row(
                    FaNumberField(
                      controller: _durationCtrl,
                      label: 'مدت',
                      icon: Icons.timer_outlined,
                      required: true,
                      maxValue: 24 * 60,
                      suffixText: 'دقیقه',
                      errorText: _durationErr,
                      onChanged: (_) {
                        if (_durationErr != null) {
                          setState(() => _durationErr = null);
                        }
                      },
                    ),
                    FaNumberField(
                      controller: _bufferCtrl,
                      label: 'بافر',
                      icon: Icons.hourglass_bottom_outlined,
                      maxValue: 24 * 60,
                      suffixText: 'دقیقه',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const KitFieldLabel('مشاوران واجد شرایط'),
                  _providerPicker(),
                  const SizedBox(height: 12),
                  const KitFieldLabel('تخصص‌های مجاز (اختیاری)'),
                  Row(
                    children: [
                      Expanded(
                        child: KitTextField(
                          controller: _specialtyCtrl,
                          label: 'تخصص',
                          icon: Icons.psychology_outlined,
                          hint: 'مثلاً زوج‌درمانی',
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'افزودن',
                        onPressed: () {
                          final s = _specialtyCtrl.text.trim();
                          if (s.isEmpty) return;
                          setState(() {
                            if (!_specialties.contains(s)) {
                              _specialties = [..._specialties, s];
                            }
                            _specialtyCtrl.clear();
                            _refreshLocalWarnings();
                          });
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  if (_specialties.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in _specialties)
                          InputChip(
                            label: Text(
                              s,
                              style: const TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 12,
                              ),
                            ),
                            onDeleted: () {
                              setState(() {
                                _specialties = [
                                  for (final x in _specialties)
                                    if (x != s) x,
                                ];
                                _refreshLocalWarnings();
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  const KitFieldLabel('گروه‌های منابع الزامی'),
                  _requirementsEditor(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
