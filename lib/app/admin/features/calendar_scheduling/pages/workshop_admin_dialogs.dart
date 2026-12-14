// دیالوگ‌های کارگاه — create/edit + شرکت‌کنندگان با showAdminDialog و Kit.
// فرم ایجاد/ویرایش هم‌سبک discounts / service_catalog: دو KitSectionCard.

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_events/group_events.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/required_resources_section.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/resource_assignment_row.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

const int _kNone = 0;

int? _parseFaInt(String raw) {
  final cleaned = raw
      .trim()
      .toEnglishDigit()
      .replaceAll(',', '')
      .replaceAll('٬', '')
      .replaceAll(RegExp(r'[^0-9-]'), '');
  if (cleaned.isEmpty) return null;
  return int.tryParse(cleaned);
}

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final friendly = error.friendlyMessage.trim();
    if (friendly.isNotEmpty) return friendly;
    final am = (error.error is ApiError)
        ? (error.error as ApiError).message.trim()
        : '';
    if (am.isNotEmpty) return am;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

String _hmOf(DateTime dt) =>
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

List<(String, String)> _workshopTimeOptions({int fromH = 7, int toH = 22}) {
  final out = <(String, String)>[];
  for (var h = fromH; h <= toH; h++) {
    for (final m in const [0, 15, 30, 45]) {
      if (h == toH && m != 0) continue;
      final v =
          '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
      out.add((v, studioClock(v)));
    }
  }
  return out;
}

/// ایجاد / ویرایش کارگاه — هم‌سبک discounts_admin_dialogs / service_catalog.
Future<bool> showWorkshopFormDialog({
  required BuildContext context,
  required WidgetRef ref,
  required DateTime start,
  DateTime? end,
  int? providerId,
  int? resourceId,
  GroupEventData? existing,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
  required List<ResourceData> rooms,
  List<BranchData> branches = const [],
}) async {
  final editing = existing != null && existing.id > 0;
  final formKey = GlobalKey<_WorkshopFormBodyState>();
  final busy = ValueNotifier<bool>(false);

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: editing ? 'ویرایش کارگاه' : 'کارگاه جدید',
      subtitle: 'تعریف اطلاعات، زمان و محل برگزاری رویداد گروهی',
      icon: Icons.groups_outlined,
      width: 660,
      height: 740,
      body: _WorkshopFormBody(
        key: formKey,
        busy: busy,
        start: start,
        end: end,
        providerId: providerId,
        resourceId: resourceId,
        existing: existing,
        providers: providers,
        services: services,
        rooms: rooms,
        branches: branches,
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: editing ? 'ذخیره تغییرات' : 'ثبت کارگاه',
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    return ok == true;
  } finally {
    busy.dispose();
  }
}

class _WorkshopFormBody extends ConsumerStatefulWidget {
  const _WorkshopFormBody({
    super.key,
    required this.busy,
    required this.start,
    this.end,
    this.providerId,
    this.resourceId,
    this.existing,
    required this.providers,
    required this.services,
    required this.rooms,
    this.branches = const [],
  });

  final ValueNotifier<bool> busy;
  final DateTime start;
  final DateTime? end;
  final int? providerId;
  final int? resourceId;
  final GroupEventData? existing;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final List<ResourceData> rooms;
  final List<BranchData> branches;

  @override
  ConsumerState<_WorkshopFormBody> createState() => _WorkshopFormBodyState();
}

class _WorkshopFormBodyState extends ConsumerState<_WorkshopFormBody> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _capacityCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _linkCtrl;
  late String _mode;
  late DateTime _eventDate;
  late String _startHm;
  late String _endHm;
  late bool _published;
  late String _keptDescription;
  int _serviceId = _kNone;
  int _providerId = _kNone;
  int _branchId = _kNone;
  int _roomId = _kNone;
  List<ResourcePoolData> _pools = const [];
  final List<RequiredResourceRow> _reqRows = [];
  String? _reqErr;
  ResourceAssignmentState _assignment = const ResourceAssignmentState();
  bool _assignmentBusy = false;
  bool _saveBlocked = false;

  String? _titleErr;
  String? _serviceErr;
  String? _capacityErr;
  String? _branchErr;
  String? _dateErr;
  String? _timeErr;
  String? _banner;

  static const _modeChoices = [
    AdminChoice(
      label: 'حضوری',
      icon: Icons.meeting_room_outlined,
      description: 'در شعبه / اتاق',
    ),
    AdminChoice(
      label: 'آنلاین',
      icon: Icons.videocam_outlined,
      description: 'جلسه مجازی',
    ),
  ];

  bool get _isOnline => _mode == 'online' || _mode == 'hybrid';

  int get _modeIndex => _isOnline ? 1 : 0;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _capacityCtrl = TextEditingController(
      text: NumberHelper.toPersian(e?.capacity ?? 12),
    );
    _feeCtrl = TextEditingController(
      text: NumberHelper.toPersian(e?.pricePerPerson ?? 0),
    );
    // UI فقط حضوری/آنلاین؛ hybrid در UI مثل آنلاین دیده می‌شود و تا وقتی کاربر
    // حالت را عوض نکند همان مقدار API حفظ می‌شود (legacy-safe).
    _mode = e?.mode ?? 'in_person';
    if (_mode != 'online' && _mode != 'hybrid' && _mode != 'in_person') {
      _mode = 'in_person';
    }
    _published = e?.isPublished ?? true;
    _keptDescription = e?.description ?? '';
    _linkCtrl = TextEditingController(
      text: _isOnline ? _keptDescription : '',
    );

    final startAt =
        DateTime.tryParse(e?.startAt ?? '')?.toLocal() ?? widget.start;
    final endAt = DateTime.tryParse(e?.endAt ?? '')?.toLocal() ??
        widget.end ??
        widget.start.add(const Duration(minutes: 90));
    _eventDate = DateTime(startAt.year, startAt.month, startAt.day);
    _startHm = _hmOf(startAt);
    _endHm = _hmOf(endAt);

    final sid = e?.serviceId ?? 0;
    _serviceId = sid > 0 ? sid : _kNone;

    final pid = e?.providerId ?? widget.providerId ?? 0;
    _providerId = pid > 0 ? pid : _kNone;

    final rid = e?.resourceId ?? widget.resourceId ?? 0;
    _roomId = rid > 0 ? rid : _kNone;
    if (_roomId > 0) {
      for (final r in widget.rooms) {
        if (r.id == _roomId && (r.branchId ?? 0) > 0) {
          _branchId = r.branchId!;
          break;
        }
      }
    }
    final existingReqs = e?.resourceRequirements ?? const [];
    if (existingReqs.isNotEmpty) {
      for (final row in existingReqs) {
        final pid = (row['resource_group_id'] as num?)?.toInt() ??
            (row['resource_pool_id'] as num?)?.toInt();
        final qty = (row['quantity'] as num?)?.toInt() ?? 1;
        _reqRows.add(
          RequiredResourceRow(
            poolId: pid,
            qtyCtrl: TextEditingController(
              text: NumberHelper.toPersian(qty < 1 ? 1 : qty),
            ),
          ),
        );
      }
    } else {
      _reqRows.add(RequiredResourceRow());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPools());
  }

  Future<void> _loadPools() async {
    try {
      final scope = p.Provider.of<CenterProvider>(context, listen: false);
      final pools = await ref.read(resourcesRepositoryProvider).listPools(
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      setState(() => _pools = pools);
      await _resolveAssignment(keepManual: _roomId > 0);
    } catch (_) {
      // Pools optional for offline/legacy; backend still validates.
      if (mounted) await _resolveAssignment(keepManual: _roomId > 0);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _capacityCtrl.dispose();
    _feeCtrl.dispose();
    _linkCtrl.dispose();
    for (final r in _reqRows) {
      r.dispose();
    }
    super.dispose();
  }

  List<(int, String)> get _serviceItems => [
        (_kNone, 'انتخاب خدمت'),
        for (final s in widget.services)
          if (s.isActive)
            (s.id, s.name.trim().isEmpty ? 'خدمت' : s.name.trim()),
      ];

  List<(int, String)> get _providerItems => [
        (_kNone, 'اختیاری — بدون مدرس'),
        for (final row in widget.providers)
          (
            row.id,
            row.fullName.trim().isEmpty ? 'مدرس' : row.fullName.trim(),
          ),
      ];

  List<(int, String)> get _branchItems => [
        (_kNone, 'انتخاب شعبه'),
        for (final b in widget.branches)
          if (b.isActive)
            (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
      ];

  List<(String, String)> get _timeItems {
    final items = _workshopTimeOptions();
    void ensure(String hm) {
      if (!items.any((e) => e.$1 == hm)) {
        items.insert(0, (hm, studioClock(hm)));
      }
    }

    ensure(_startHm);
    ensure(_endHm);
    return items;
  }

  DateTime _combine(DateTime day, String hm) {
    final parts = hm.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  Future<void> _pickEventDate() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _eventDate,
        includeTime: false,
      ),
    );
    if (picked == null) return;
    setState(() {
      _eventDate = DateTime(picked.year, picked.month, picked.day);
      _dateErr = null;
    });
    await _resolveAssignment();
  }

  Future<void> _resolveAssignment({bool keepManual = false}) async {
    if (_isOnline) {
      setState(() {
        _assignment = const ResourceAssignmentState();
        _saveBlocked = false;
        _roomId = _kNone;
      });
      return;
    }
    final requirements = <Map<String, dynamic>>[
      for (final row in _reqRows)
        if (row.toJson() != null) row.toJson()!,
    ];
    final poolIds = requirementPoolIds(requirements);
    if (_branchId <= 0) {
      setState(() {
        _assignment = const ResourceAssignmentState(
          reason: 'برای کارگاه حضوری ابتدا شعبه را انتخاب کنید',
        );
        _saveBlocked = true;
      });
      return;
    }
    if (poolIds.isEmpty) {
      setState(() {
        _assignment = const ResourceAssignmentState(
          reason: 'حداقل یک گروه منابع الزامی است',
        );
        _saveBlocked = true;
      });
      return;
    }
    setState(() => _assignmentBusy = true);
    try {
      final scope = p.Provider.of<CenterProvider>(context, listen: false);
      final startAt = _combine(_eventDate, _startHm);
      final endAt = _combine(_eventDate, _endHm);
      final free = <ResourceData>[];
      final seen = <int>{};
      for (final poolId in poolIds) {
        final result =
            await ref.read(resourcesRepositoryProvider).listFreeResources(
                  centerId: scope.centerId,
                  regionId: scope.regionId,
                  startAt: startAt.toUtc().toIso8601String(),
                  endAt: endAt.toUtc().toIso8601String(),
                  branchId: _branchId,
                  poolId: poolId,
                  suggest: true,
                );
        for (final r in result.free) {
          if (seen.add(r.id)) free.add(r);
        }
        final sug = result.suggested;
        if (sug != null && seen.add(sug.id)) free.insert(0, sug);
      }
      if (!mounted) return;
      final next = buildResourceAssignment(
        free: free,
        catalog: widget.rooms,
        preferredId: keepManual && _roomId > 0
            ? _roomId
            : (_roomId > 0 ? _roomId : null),
        keepManual: keepManual,
      );
      setState(() {
        _assignment = next;
        _roomId = next.resolvedId ?? _kNone;
        _assignmentBusy = false;
        _saveBlocked = !next.isReady;
        if (next.capacity != null && next.capacity! > 0) {
          _capacityCtrl.text = NumberHelper.toPersian(next.capacity!);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _assignmentBusy = false;
        _assignment = ResourceAssignmentState(
          reason: _dioText(e, 'بررسی منابع آزاد ناموفق بود'),
        );
        _saveBlocked = true;
      });
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final title = _titleCtrl.text.trim();
    final capacity = _parseFaInt(_capacityCtrl.text) ?? 0;
    final fee = _parseFaInt(_feeCtrl.text) ?? 0;
    final serviceId = _serviceId > 0 ? _serviceId : null;
    final providerId = _providerId > 0 ? _providerId : null;
    final roomId = !_isOnline && _assignment.resolvedId != null
        ? _assignment.resolvedId
        : (!_isOnline && _roomId > 0 ? _roomId : null);
    final startAt = _combine(_eventDate, _startHm);
    final endAt = _combine(_eventDate, _endHm);

    String? titleErr;
    String? serviceErr;
    String? capacityErr;
    String? branchErr;
    String? timeErr;
    if (title.isEmpty) titleErr = 'عنوان کارگاه الزامی است';
    if (serviceId == null) serviceErr = 'خدمت مرتبط را انتخاب کنید';
    if (capacity < 1) capacityErr = 'ظرفیت باید حداقل ۱ نفر باشد';
    if (!endAt.isAfter(startAt)) {
      timeErr = 'ساعت پایان باید بعد از ساعت شروع باشد';
    }
    final requirements = <Map<String, dynamic>>[
      for (final row in _reqRows)
        if (row.toJson() != null) row.toJson()!,
    ];
    String? reqErr;
    if (!_isOnline) {
      if (_branchId <= 0 && _branchItems.length > 1) {
        branchErr = 'شعبه الزامی است';
      }
      if (requirements.isEmpty) {
        reqErr = 'برای کارگاه حضوری حداقل یک گروه منابع الزامی است';
      }
      if (_saveBlocked || roomId == null) {
        reqErr ??=
            _assignment.reason ?? 'منبع آزاد برای این بازه یافت نشد';
      }
    }

    if (titleErr != null ||
        serviceErr != null ||
        capacityErr != null ||
        branchErr != null ||
        timeErr != null ||
        reqErr != null) {
      setState(() {
        _titleErr = titleErr;
        _serviceErr = serviceErr;
        _capacityErr = capacityErr;
        _branchErr = branchErr;
        _timeErr = timeErr;
        _reqErr = reqErr;
        _dateErr = null;
        _banner = null;
      });
      return;
    }

    final description = _isOnline
        ? _linkCtrl.text.trim()
        : (_keptDescription.trim().isNotEmpty
            ? _keptDescription.trim()
            : '');

    widget.busy.value = true;
    setState(() {
      _titleErr = null;
      _serviceErr = null;
      _capacityErr = null;
      _branchErr = null;
      _timeErr = null;
      _reqErr = null;
      _dateErr = null;
      _banner = null;
    });
    try {
      final scope = p.Provider.of<CenterProvider>(context, listen: false);
      final body = <String, dynamic>{
        'title': title,
        'service_id': serviceId,
        'capacity': capacity,
        'price_per_person': fee,
        'start_at': startAt.toUtc().toIso8601String(),
        'end_at': endAt.toUtc().toIso8601String(),
        'mode': _mode,
        'description': description,
        'is_published': _published,
        'provider_id': ?providerId,
        'resource_id': _isOnline ? null : roomId,
        if (!_isOnline && _branchId > 0) 'branch_id': _branchId,
        'resource_requirements': requirements,
      };
      final repo = ref.read(groupEventsRepositoryProvider);
      if (widget.existing != null && widget.existing!.id > 0) {
        await repo.updateEvent(
          widget.existing!.id,
          body: body,
          centerId: scope.centerId,
          regionId: scope.regionId,
        );
      } else {
        await repo.createEvent(
          body: body,
          centerId: scope.centerId,
          regionId: scope.regionId,
        );
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(
        () => _banner = _dioText(
          e,
          widget.existing == null
              ? 'ثبت کارگاه ناموفق بود'
              : 'ذخیره کارگاه ناموفق بود',
        ),
      );
    }
  }

  Widget _row(Widget a, Widget b) => MFormRow(children: [a, b]);

  Widget _iconBox(BuildContext context, IconData icon) {
    final palette = context.palette;
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.primary500.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon, size: 20, color: palette.primary500),
    );
  }

  Widget _dateField(BuildContext context) {
    final palette = context.palette;
    final hasError = _dateErr != null && _dateErr!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitFieldLabel('تاریخ برگزاری', required: true),
        InkWell(
          onTap: _pickEventDate,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(
                color: hasError ? DialogKit.required : context.outlineVariant,
              ),
            ),
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Row(
              children: [
                _iconBox(context, Icons.calendar_month_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    DateHelper.toPersianDateShort(_eventDate),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _dateErr!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  Widget _timeDropdown({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
    String? errorText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: true),
        AdminDropdown<String>(
          value: value,
          items: _timeItems,
          onChanged: (v) {
            if (v == null) return;
            onChanged(v);
          },
        ),
        if (errorText != null && errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  Widget _labeledDropdown({
    required String label,
    required int value,
    required List<(int, String)> items,
    required ValueChanged<int> onChanged,
    bool required = false,
    String? errorText,
  }) {
    final safeValue =
        items.any((e) => e.$1 == value) ? value : (items.isEmpty ? _kNone : items.first.$1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: required),
        AdminDropdown<int>(
          value: safeValue,
          items: items,
          onChanged: (v) {
            if (v == null) return;
            onChanged(v);
          },
        ),
        if (errorText != null && errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  /// Dropdown با جستجو برای فهرست‌های بلند (خدمت / مدرس) — ظاهر هم‌سبک AdminDropdown.
  Widget _searchablePick({
    required String label,
    required IconData icon,
    required List<(int, String)> items,
    required int value,
    required ValueChanged<int> onChanged,
    bool required = false,
    String? errorText,
    String hint = 'انتخاب کنید',
  }) {
    var pickedLabel = hint;
    for (final e in items) {
      if (e.$1 == value) {
        pickedLabel = e.$2;
        break;
      }
    }
    final selected = <TaxonomyOption>[
      if (value > 0) TaxonomyOption(value: value, label: pickedLabel),
    ];
    final opts = [
      for (final (id, name) in items)
        if (id > 0) TaxonomyOption(value: id, label: name),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminOptionPicker(
          label: label,
          hint: hint,
          searchHint: 'جستجو…',
          multiple: false,
          required: required,
          icon: icon,
          staticOptions: opts,
          selected: selected,
          onChanged: (v) {
            final next = v.isEmpty
                ? _kNone
                : (int.tryParse('${v.first.value}') ?? _kNone);
            onChanged(next);
          },
        ),
        if (errorText != null && errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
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
          if (_banner != null && _banner!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _banner!,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.required,
                ),
              ),
            ),
          KitSectionCard(
            icon: Icons.info_outline_rounded,
            title: 'اطلاعات کارگاه',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitTextField(
                    controller: _titleCtrl,
                    label: 'عنوان کارگاه',
                    icon: Icons.title_outlined,
                    required: true,
                    hint: 'مثلاً کارگاه مدیریت استرس',
                    errorText: _titleErr,
                    onChanged: (_) {
                      if (_titleErr != null) {
                        setState(() => _titleErr = null);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  _row(
                    _searchablePick(
                      label: 'خدمت مرتبط',
                      icon: Icons.medical_services_outlined,
                      items: _serviceItems,
                      value: _serviceId,
                      required: true,
                      hint: 'انتخاب خدمت',
                      errorText: _serviceErr,
                      onChanged: (v) => setState(() {
                        _serviceId = v;
                        _serviceErr = null;
                      }),
                    ),
                    _searchablePick(
                      label: 'مدرس / مشاور',
                      icon: Icons.badge_outlined,
                      items: _providerItems,
                      value: _providerId,
                      hint: 'اختیاری',
                      onChanged: (v) => setState(() => _providerId = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _row(
                    KitTextField(
                      controller: _capacityCtrl,
                      label: 'ظرفیت',
                      icon: Icons.people_outline,
                      required: true,
                      keyboardType: TextInputType.number,
                      suffixText: 'نفر',
                      errorText: _capacityErr,
                      onChanged: (_) {
                        if (_capacityErr != null) {
                          setState(() => _capacityErr = null);
                        }
                      },
                    ),
                    KitTextField(
                      controller: _feeCtrl,
                      label: 'هزینه ثبت‌نام',
                      icon: Icons.payments_outlined,
                      keyboardType: TextInputType.number,
                      suffixText: 'تومان',
                      hint: '۰ = رایگان',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          KitSectionCard(
            icon: Icons.event_available_outlined,
            title: 'زمان و محل برگزاری',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MFormRow(
                    children: [
                      _dateField(context),
                      _timeDropdown(
                        label: 'ساعت شروع',
                        value: _startHm,
                        onChanged: (v) {
                          setState(() {
                            _startHm = v;
                            _timeErr = null;
                          });
                          _resolveAssignment(
                            keepManual: _assignment.manualOverride,
                          );
                        },
                      ),
                      _timeDropdown(
                        label: 'ساعت پایان',
                        value: _endHm,
                        errorText: _timeErr,
                        onChanged: (v) {
                          setState(() {
                            _endHm = v;
                            _timeErr = null;
                          });
                          _resolveAssignment(
                            keepManual: _assignment.manualOverride,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const KitFieldLabel('حالت برگزاری', required: true),
                  AdminChoiceGroup(
                    options: _modeChoices,
                    value: _modeIndex,
                    onSelected: (i) {
                      if (i == _modeIndex) return;
                      setState(() {
                        _mode = i == 1 ? 'online' : 'in_person';
                      });
                      _resolveAssignment();
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_isOnline)
                    KitTextField(
                      controller: _linkCtrl,
                      label: 'لینک جلسه آنلاین',
                      icon: Icons.videocam_outlined,
                      ltr: true,
                      hint: 'https://…',
                    )
                  else ...[
                    if (_branchItems.length > 1) ...[
                      _labeledDropdown(
                        label: 'شعبه',
                        value: _branchId,
                        items: _branchItems,
                        errorText: _branchErr,
                        onChanged: (v) {
                          setState(() {
                            _branchId = v;
                            _branchErr = null;
                            _roomId = _kNone;
                          });
                          _resolveAssignment();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_assignmentBusy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(minHeight: 2),
                      )
                    else
                      ResourceAssignmentRow(
                        state: _assignment,
                        showCapacity: true,
                        onOverride: (id) {
                          var label = _assignment.resolvedLabel;
                          for (final o in _assignment.freeOptions) {
                            if (o.$1 == id) {
                              label = o.$2;
                              break;
                            }
                          }
                          var cap = _assignment.capacity;
                          for (final r in widget.rooms) {
                            if (r.id == id) {
                              cap = r.capacity;
                              break;
                            }
                          }
                          setState(() {
                            _roomId = id;
                            _assignment = _assignment.copyWith(
                              resolvedId: id,
                              resolvedLabel: label,
                              manualOverride: true,
                              clearReason: true,
                              capacity: cap,
                            );
                            _saveBlocked = false;
                            if (cap != null && cap > 0) {
                              _capacityCtrl.text =
                                  NumberHelper.toPersian(cap);
                            }
                          });
                        },
                        onClearOverride: () {
                          _roomId = _kNone;
                          _resolveAssignment();
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
          if (!_isOnline) ...[
            const SizedBox(height: 14),
            RequiredResourcesSection(
              pools: _pools,
              rows: _reqRows,
              errorText: _reqErr,
              onChanged: () {
                setState(() => _reqErr = null);
                _resolveAssignment();
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// شرکت‌کنندگان کارگاه — مشاهده، ثبت‌نام، حضور.
Future<void> showWorkshopParticipantsDialog({
  required BuildContext context,
  required WidgetRef ref,
  required GroupEventData event,
  required List<ClientSummary> clients,
}) async {
  final formKey = GlobalKey<_ParticipantsSheetState>();
  final busy = ValueNotifier<bool>(false);
  final canRegister = ref.read(canRegisterGroupEventsProvider);

  await showAdminDialog<void>(
    context,
    title: 'شرکت‌کنندگان کارگاه',
    subtitle: event.title.trim().isEmpty ? 'کارگاه' : event.title.trim(),
    icon: Icons.people_outline,
    width: 720,
    height: 680,
    body: _ParticipantsSheet(
      key: formKey,
      eventId: event.id,
      clients: clients,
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
}

class _ParticipantsSheet extends ConsumerStatefulWidget {
  const _ParticipantsSheet({
    super.key,
    required this.eventId,
    required this.clients,
    required this.canRegister,
    required this.busy,
  });

  final int eventId;
  final List<ClientSummary> clients;
  final bool canRegister;
  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_ParticipantsSheet> createState() => _ParticipantsSheetState();
}

class _ParticipantsSheetState extends ConsumerState<_ParticipantsSheet> {
  bool _loading = true;
  GroupEventData? _event;
  List<TaxonomyOption> _clientPick = const [];
  String? _message;
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  String _clientName(int id) {
    for (final c in widget.clients) {
      if (c.clientId == id) {
        return c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim();
      }
    }
    return 'مراجع';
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = _dioText(e, 'بارگذاری شرکت‌کنندگان ناموفق بود');
      });
    }
  }

  Future<void> register() async {
    if (widget.busy.value) return;
    final clientId = _clientPick.isEmpty
        ? null
        : int.tryParse('${_clientPick.first.value}');
    if (clientId == null) {
      setState(() => _message = 'مراجع را انتخاب کنید');
      return;
    }
    widget.busy.value = true;
    setState(() => _message = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).register(
            widget.eventId,
            clientId: clientId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      _clientPick = const [];
      if (!mounted) return;
      ToastService().showSuccess(context, 'ثبت‌نام انجام شد');
      await _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = _dioText(e, GroupEventsStrings.capacityFull));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _toggleAttendance(GroupRegistrationData reg) async {
    if (_busyIds.contains(reg.id)) return;
    final next = reg.attendance == 'present'
        ? 'absent'
        : reg.attendance == 'absent'
            ? ''
            : 'present';
    setState(() => _busyIds.add(reg.id));
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).setAttendance(
            reg.id,
            attendance: next,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      await _reload();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت حضور ناموفق بود');
    } finally {
      if (mounted) setState(() => _busyIds.remove(reg.id));
    }
  }

  Future<void> _cancelReg(GroupRegistrationData reg) async {
    final confirm = await showAdminConfirm(
      context,
      title: 'لغو ثبت‌نام',
      message: 'ثبت‌نام «${_clientName(reg.clientId)}» لغو شود؟',
      confirmLabel: 'لغو ثبت‌نام',
      danger: true,
    );
    if (!confirm.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).cancelRegistration(
            reg.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ثبت‌نام لغو شد');
      await _reload();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'لغو ثبت‌نام ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final opts = [
      for (final c in widget.clients)
        if (c.status != 'archived')
          TaxonomyOption(
            value: c.clientId,
            label: c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim(),
          ),
    ];
    final regs = _event?.registrations ?? const <GroupRegistrationData>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else ...[
          if (widget.canRegister) ...[
            AdminOptionPicker(
              label: 'افزودن مراجع',
              hint: 'جستجو و انتخاب مراجع',
              multiple: false,
              icon: Icons.person_add_outlined,
              staticOptions: opts,
              selected: _clientPick,
              onChanged: (v) => setState(() => _clientPick = v),
            ),
            const SizedBox(height: 12),
          ],
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _message!,
                style: AdminText.ts(
                  AdminText.caption,
                  FontWeight.w600,
                  AdminTokens.red,
                ),
              ),
            ),
          Expanded(
            child: regs.isEmpty
                ? Center(
                    child: Text(
                      'هنوز شرکت‌کننده‌ای ثبت نشده است.',
                      style: adminCellStyle(),
                    ),
                  )
                : ListView.separated(
                    itemCount: regs.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final r = regs[i];
                      final busy = _busyIds.contains(r.id);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _clientName(r.clientId),
                          style: adminCellStyle(bold: true),
                        ),
                        subtitle: Text(
                          '${GroupEventsStrings.statusLabel(r.status)} · '
                          '${GroupEventsStrings.attendanceLabel(r.attendance)}',
                          style: adminSoftCellStyle(),
                        ),
                        trailing: r.isActive
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (busy)
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else
                                    IconButton(
                                      tooltip: 'تغییر حضور',
                                      onPressed: () => _toggleAttendance(r),
                                      icon: Icon(
                                        r.attendance == 'present'
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked,
                                        color: r.attendance == 'present'
                                            ? AdminTokens.green
                                            : AdminTokens.muted,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: 'لغو ثبت‌نام',
                                    onPressed: () => _cancelReg(r),
                                    icon: const Icon(
                                      Icons.person_remove_outlined,
                                      color: AdminTokens.red,
                                    ),
                                  ),
                                ],
                              )
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}
