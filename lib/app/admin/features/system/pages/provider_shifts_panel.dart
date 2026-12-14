// پنل شیفت متخصصان داخل /system/scheduler — دیالوگ Admin Kit.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

const _weekdayLabels = <(int, String)>[
  (0, 'دوشنبه'),
  (1, 'سه‌شنبه'),
  (2, 'چهارشنبه'),
  (3, 'پنجشنبه'),
  (4, 'جمعه'),
  (5, 'شنبه'),
  (6, 'یکشنبه'),
];

class ProviderShiftsPanel extends ConsumerStatefulWidget {
  const ProviderShiftsPanel({super.key});

  @override
  ConsumerState<ProviderShiftsPanel> createState() =>
      _ProviderShiftsPanelState();
}

class _ProviderShiftsPanelState extends ConsumerState<ProviderShiftsPanel> {
  bool _loading = true;
  String _error = '';
  List<ShiftData> _shifts = const [];
  List<ProviderSummary> _providers = const [];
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
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final shifts = await ref.read(schedulingRepositoryProvider).listShifts(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      var providers = <ProviderSummary>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {
        providers = const [];
      }
      if (!mounted) return;
      setState(() {
        _shifts = shifts;
        _providers = providers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(() {
        _loading = false;
        _error = msg.isNotEmpty ? msg : 'خطا در دریافت شیفت‌ها';
      });
    }
  }

  String _providerName(int id) {
    for (final pvd in _providers) {
      if (pvd.id == id) {
        return pvd.fullName.isEmpty ? 'متخصص #$id' : pvd.fullName;
      }
    }
    return 'متخصص #$id';
  }

  String _weekdayLabel(int? weekday) {
    if (weekday == null) return 'بازه تاریخی';
    for (final row in _weekdayLabels) {
      if (row.$1 == weekday) return row.$2;
    }
    return 'روز $weekday';
  }

  String _timeLabel(String raw) {
    final parts = raw.split(':');
    if (parts.length >= 2) return '${parts[0]}:${parts[1]}';
    return raw.isEmpty ? '—' : raw;
  }

  List<ShiftData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _shifts;
    return _shifts.where((s) {
      final name = _providerName(s.ownerId);
      final day = _weekdayLabel(s.weekday);
      return name.contains(q) || day.contains(q);
    }).toList();
  }

  Future<void> _openCreateDialog() async {
    List<TaxonomyOption> providerPick = const [];
    var weekday = 0;
    var startTime = '09:00';
    var endTime = '17:00';
    String? formError;
    final busy = ValueNotifier(false);

    final providerOpts = [
      for (final pvd in _providers)
        TaxonomyOption(
          value: pvd.id,
          label: pvd.fullName.isEmpty ? 'متخصص #${pvd.id}' : pvd.fullName,
        ),
    ];

    final ok = await showAdminDialog<bool>(
      context,
      title: 'افزودن شیفت متخصص',
      subtitle: 'روز هفته و بازه زمانی حضور را مشخص کنید',
      icon: Icons.schedule_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> submit() async {
            if (busy.value) return;
            final providerId = providerPick.isEmpty
                ? null
                : int.tryParse('${providerPick.first.value}');
            if (providerId == null) {
              setLocal(() => formError = 'متخصص لازم است');
              return;
            }
            if (startTime.compareTo(endTime) >= 0) {
              setLocal(() => formError = 'ساعت پایان باید بعد از شروع باشد');
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final center =
                  p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).createShift(
                {
                  'owner_type': 'provider',
                  'owner_id': providerId,
                  'weekday': weekday,
                  'start_time': '$startTime:00',
                  'end_time': '$endTime:00',
                  'is_active': true,
                },
                centerId: center.centerId,
                regionId: center.regionId,
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              final msg = e is DioException
                  ? e.friendlyMessage.trim()
                  : e.toString().trim();
              setLocal(
                () => formError =
                    msg.isNotEmpty ? msg : 'ثبت شیفت ناموفق بود',
              );
            }
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (providerOpts.isEmpty)
                  Text(
                    'متخصصی برای این مرکز ثبت نشده است. ابتدا از بخش متخصصان یک پروفایل بسازید.',
                    style: adminSoftCellStyle(),
                  )
                else
                  AdminOptionPicker(
                    label: 'متخصص',
                    hint: 'جستجو و انتخاب متخصص',
                    searchHint: 'نام…',
                    multiple: false,
                    required: true,
                    icon: Icons.person_outline,
                    staticOptions: providerOpts,
                    selected: providerPick,
                    onChanged: (v) => setLocal(() => providerPick = v),
                  ),
                const SizedBox(height: 14),
                const KitFieldLabel('روز هفته'),
                AdminDropdown<int>(
                  value: weekday,
                  items: [
                    for (final row in _weekdayLabels) (row.$1, row.$2),
                  ],
                  onChanged: (v) => setLocal(() => weekday = v ?? 0),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('ساعت شروع'),
                AdminDropdown<String>(
                  value: startTime,
                  items: [
                    for (var h = 7; h <= 21; h++)
                      (
                        '${h.toString().padLeft(2, '0')}:00',
                        '${h.toString().padLeft(2, '0')}:00',
                      ),
                  ],
                  onChanged: (v) =>
                      setLocal(() => startTime = v ?? '09:00'),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('ساعت پایان'),
                AdminDropdown<String>(
                  value: endTime,
                  items: [
                    for (var h = 8; h <= 22; h++)
                      (
                        '${h.toString().padLeft(2, '0')}:00',
                        '${h.toString().padLeft(2, '0')}:00',
                      ),
                  ],
                  onChanged: (v) => setLocal(() => endTime = v ?? '17:00'),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    KitSecondaryButton(
                      label: 'انصراف',
                      onPressed: () => Navigator.of(
                        context,
                        rootNavigator: true,
                      ).pop(false),
                    ),
                    const SizedBox(width: 10),
                    AdminPrimaryButton(
                      busy: busy,
                      label: 'ثبت شیفت',
                      icon: Icons.check_rounded,
                      enabled: providerOpts.isNotEmpty,
                      onPressed: () {
                        submit();
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    busy.dispose();
    if (ok == true && mounted) {
      ToastService().showSuccess(context, 'شیفت ثبت شد');
      await _load();
    }
  }

  Future<void> _deleteShift(ShiftData shift) async {
    final r = await showAdminConfirm(
      context,
      title: 'حذف شیفت',
      message:
          'شیفت ${_providerName(shift.ownerId)} در ${_weekdayLabel(shift.weekday)} حذف شود؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline,
    );
    if (!r.confirmed || !mounted) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    try {
      await ref.read(schedulingRepositoryProvider).deleteShift(
            shift.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'شیفت حذف شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : 'حذف شیفت ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageSchedulingProvider);
    final rows = _filtered;
    final active = _shifts.where((s) => s.isActive).length;

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'شیفتی ثبت نشده',
      emptySubtitle: canManage
          ? 'با «افزودن شیفت» برنامه حضور متخصص را بسازید'
          : 'هنوز شیفتی برای این مرکز نیست',
      kpis: [
        AdminKpiData(
          label: 'کل شیفت‌ها',
          value: CommerceFormat.qty(_shifts.length),
          icon: Icons.schedule_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'متخصصان',
          value: CommerceFormat.qty(_providers.length),
          icon: Icons.groups_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو نام یا روز…',
            onChanged: (_) => setState(() {}),
            width: 260,
          ),
          AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => setState(() => _searchCtrl.clear()),
          ),
          if (canManage)
            AdminButton(
              label: 'افزودن شیفت',
              icon: Icons.add_rounded,
              onPressed: _openCreateDialog,
            ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('متخصص', flex: 2),
          AdminColumn('روز', flex: 1),
          AdminColumn('شروع', flex: 1),
          AdminColumn('پایان', flex: 1),
          AdminColumn('وضعیت', flex: 1),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final s in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('متخصص', _providerName(s.ownerId)),
                AdminMobileField('روز', _weekdayLabel(s.weekday)),
                AdminMobileField(
                  'بازه',
                  '${_timeLabel(s.startTime)} – ${_timeLabel(s.endTime)}',
                ),
              ],
              cells: [
                Text(
                  _providerName(s.ownerId),
                  style: adminCellStyle(bold: true),
                ),
                Text(_weekdayLabel(s.weekday), style: adminCellStyle()),
                Text(_timeLabel(s.startTime), style: adminCellStyle()),
                Text(_timeLabel(s.endTime), style: adminCellStyle()),
                CommerceStatusBadge(
                  status: s.isActive ? 'ACTIVE' : 'INACTIVE',
                ),
                if (canManage)
                  AdminRowActionIcon(
                    icon: Icons.delete_outline,
                    tooltip: 'حذف',
                    onTap: () => _deleteShift(s),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
        ],
      ),
    );
  }
}
