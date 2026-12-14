// دیالوگ‌های استودیوی تقویم — بستن فقط با Navigator روی context دیالوگ.

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/resource_assignment_row.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/workshop_admin_dialogs.dart';

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

void _popDialog(BuildContext ctx, [bool ok = false]) {
  Navigator.of(ctx, rootNavigator: true).pop(ok);
}

Future<void> showStudioSettingsDialog({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final center = p.Provider.of<CenterProvider>(context, listen: false);
  var buffer = 0;
  var maxDaily = 0;
  var autoRoom = true;
  try {
    final current = await ref.read(schedulingRepositoryProvider).getSchedulingSettings(
          centerId: center.centerId,
          regionId: center.regionId,
        );
    buffer = current.interSessionBufferMinutes;
    maxDaily = current.maxDailySessions;
    autoRoom = current.defaultRoomAutoAllocate;
  } catch (_) {}
  if (!context.mounted) return;

  final bufferCtrl = TextEditingController(text: '$buffer');
  final maxDailyCtrl = TextEditingController(text: '$maxDaily');
  final busy = ValueNotifier(false);
  String? formError;
  String? bufferError;
  String? maxDailyError;
  VoidCallback? submitFn;
  try {
    await showAdminDialog<bool>(
      context,
      title: 'تنظیمات بافر و قوانین',
      subtitle: 'فاصله بین جلسه‌ها، سقف روزانه و تخصیص اتاق',
      icon: Icons.tune_rounded,
      width: 500,
      height: 380,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> submit() async {
            if (busy.value) return;
            final minutes = int.tryParse(bufferCtrl.text.trim());
            final daily = int.tryParse(maxDailyCtrl.text.trim());
            if (minutes == null || minutes < 0) {
              setLocal(() {
                bufferError = 'مقدار بافر باید عدد صفر یا بیشتر باشد';
                maxDailyError = null;
                formError = bufferError;
              });
              return;
            }
            if (daily == null || daily < 0) {
              setLocal(() {
                maxDailyError = 'سقف روزانه باید عدد صفر یا بیشتر باشد';
                bufferError = null;
                formError = maxDailyError;
              });
              return;
            }
            busy.value = true;
            setLocal(() {
              formError = null;
              bufferError = null;
              maxDailyError = null;
            });
            try {
              final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).patchSchedulingSettings(
                {
                  'inter_session_buffer_minutes': minutes,
                  'max_daily_sessions': daily,
                  'default_room_auto_allocate': autoRoom,
                },
                centerId: scope.centerId,
                regionId: scope.regionId,
              );
              if (!ctx.mounted) return;
              _popDialog(ctx, true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(() => formError = _dioText(e, 'ذخیره تنظیمات ناموفق بود'));
            }
          }

          submitFn = () {
            submit();
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: bufferCtrl,
                  label: 'بافر بین جلسات',
                  hint: 'مثلاً ۱۰',
                  icon: Icons.timer_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'دقیقه',
                  errorText: bufferError,
                  onChanged: (_) {
                    if (bufferError != null) {
                      setLocal(() {
                        bufferError = null;
                        formError = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: maxDailyCtrl,
                  label: 'سقف جلسات روزانه',
                  hint: '۰ = بدون سقف',
                  icon: Icons.today_outlined,
                  keyboardType: TextInputType.number,
                  suffixText: 'جلسه',
                  errorText: maxDailyError,
                  onChanged: (_) {
                    if (maxDailyError != null) {
                      setLocal(() {
                        maxDailyError = null;
                        formError = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                _KitToggleRow(
                  label: 'تخصیص خودکار اتاق پیش‌فرض',
                  value: autoRoom,
                  onChanged: (v) => setLocal(() => autoRoom = v),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    formError!,
                    style: AdminText.ts(AdminText.caption, FontWeight.w600, AdminTokens.red),
                  ),
                ],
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
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
  } finally {
    bufferCtrl.dispose();
    maxDailyCtrl.dispose();
    busy.dispose();
  }
}

Future<bool> showStudioAppointmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required DateTime start,
  DateTime? end,
  int? providerId,
  int? clientId,
  int? serviceId,
  int? resourceId,
  int? branchId,
  required List<ClientSummary> clients,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
  required List<ResourceData> rooms,
}) async {
  const none = 0;
  var pickedClient = clientId ?? none;
  var pickedProvider =
      (providerId != null && providerId > 0) ? providerId : none;
  var pickedService = serviceId ?? none;
  var preferredRoom =
      (resourceId != null && resourceId > 0) ? resourceId : none;
  var mode = 'in_person';
  var startAt = start;
  var endAt = end ?? start.add(const Duration(minutes: 50));
  var assignment = const ResourceAssignmentState();
  var assignmentBusy = false;
  var saveBlocked = false;
  var resolveQueued = false;
  String? formError;
  final busy = ValueNotifier(false);
  final canSave = ValueNotifier(true);
  VoidCallback? submitFn;

  final clientItems = <(int, String)>[
    (none, 'انتخاب مراجع…'),
    for (final c in clients)
      if (c.status != 'archived')
        (
          c.clientId,
          c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim(),
        ),
  ];
  final providerItems = <(int, String)>[
    (none, 'انتخاب مشاور…'),
    for (final row in providers)
      (
        row.id,
        row.fullName.trim().isEmpty ? 'مشاور' : row.fullName.trim(),
      ),
  ];
  final serviceItems = <(int, String)>[
    (none, 'انتخاب خدمت…'),
    for (final row in services)
      if (row.isActive)
        (row.id, row.name.trim().isEmpty ? 'خدمت' : row.name.trim()),
  ];

  ServiceData? serviceOf(int id) {
    for (final row in services) {
      if (row.id == id) return row;
    }
    return null;
  }

  int serviceDurationMinutes(int id) {
    final s = serviceOf(id);
    if (s != null && s.durationMinutes > 0) return s.durationMinutes;
    return 50;
  }

  if (end == null && pickedService > 0) {
    endAt = startAt.add(Duration(minutes: serviceDurationMinutes(pickedService)));
  }

  final ok = await showAdminDialog<bool>(
    context,
    title: 'نوبت جدید',
    subtitle: 'ثبت سریع جلسه',
    icon: Icons.event_available_outlined,
    width: 640,
    height: 720,
    body: StatefulBuilder(
      builder: (ctx, setLocal) {
        Future<void> resolveAssignment({bool keepManual = false}) async {
          if (mode != 'in_person' || pickedService <= 0) {
            setLocal(() {
              assignment = const ResourceAssignmentState();
              saveBlocked = false;
              canSave.value = true;
            });
            return;
          }
          final service = serviceOf(pickedService);
          final poolIds = serviceRequiredPoolIds(service);
          if (service?.needsResourceCompletion == true || poolIds.isEmpty) {
            setLocal(() {
              assignment = const ResourceAssignmentState(
                reason:
                    'این خدمت گروه‌های منابع الزامی ندارد؛ ابتدا خدمت را تکمیل کنید',
              );
              saveBlocked = true;
              canSave.value = false;
            });
            return;
          }
          setLocal(() => assignmentBusy = true);
          try {
            final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
            final startIso = startAt.toUtc().toIso8601String();
            final endIso = endAt.toUtc().toIso8601String();
            final free = <ResourceData>[];
            final seen = <int>{};
            for (final poolId in poolIds) {
              final result =
                  await ref.read(resourcesRepositoryProvider).listFreeResources(
                        centerId: scope.centerId,
                        regionId: scope.regionId,
                        startAt: startIso,
                        endAt: endIso,
                        branchId: branchId,
                        poolId: poolId,
                        suggest: true,
                      );
              for (final r in result.free) {
                if (seen.add(r.id)) free.add(r);
              }
              final sug = result.suggested;
              if (sug != null && seen.add(sug.id)) free.insert(0, sug);
            }
            if (!ctx.mounted) return;
            final next = buildResourceAssignment(
              free: free,
              catalog: rooms,
              preferredId: keepManual && preferredRoom > 0
                  ? preferredRoom
                  : (preferredRoom > 0 ? preferredRoom : null),
              keepManual: keepManual,
            );
            setLocal(() {
              assignment = next;
              preferredRoom = next.resolvedId ?? none;
              assignmentBusy = false;
              saveBlocked = !next.isReady;
              canSave.value = next.isReady;
            });
          } catch (e) {
            if (!ctx.mounted) return;
            setLocal(() {
              assignmentBusy = false;
              assignment = ResourceAssignmentState(
                reason: _dioText(e, 'بررسی منابع آزاد ناموفق بود'),
              );
              saveBlocked = true;
              canSave.value = false;
            });
          }
        }

        Future<void> submit() async {
          if (busy.value) return;
          if (pickedClient <= 0 || pickedProvider <= 0 || pickedService <= 0) {
            setLocal(() => formError = 'مراجع، مشاور و خدمت لازم است');
            return;
          }
          if (mode == 'in_person' && saveBlocked) {
            setLocal(
              () => formError =
                  assignment.reason ?? 'منبع آزاد برای این بازه یافت نشد',
            );
            return;
          }
          busy.value = true;
          setLocal(() => formError = null);
          try {
            final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
            final roomId = mode == 'in_person' &&
                    assignment.resolvedId != null &&
                    assignment.resolvedId! > 0
                ? assignment.resolvedId
                : null;
            final created =
                await ref.read(serviceSessionsRepositoryProvider).createDirect(
                      clientId: pickedClient,
                      providerId: pickedProvider,
                      serviceId: pickedService,
                      startAtIso: startAt.toUtc().toIso8601String(),
                      mode: mode,
                      resourceId: roomId,
                      centerId: scope.centerId,
                      regionId: scope.regionId,
                    );
            final patchEnd = endAt.isAfter(startAt);
            if (patchEnd || (roomId != null && created.resourceId != roomId)) {
              await ref.read(serviceSessionsRepositoryProvider).reschedule(
                    created.id,
                    endAtIso: patchEnd ? endAt.toUtc().toIso8601String() : null,
                    resourceId: roomId,
                    centerId: scope.centerId,
                    regionId: scope.regionId,
                  );
            }
            if (!ctx.mounted) return;
            _popDialog(ctx, true);
          } catch (e) {
            busy.value = false;
            if (!ctx.mounted) return;
            setLocal(() => formError = _dioText(e, 'ثبت نوبت ناموفق بود'));
          }
        }

        submitFn = () {
          submit();
        };

        // Kick resolve once when dialog opens with a preselected service.
        if (!resolveQueued &&
            mode == 'in_person' &&
            pickedService > 0 &&
            !assignmentBusy &&
            assignment.resolvedId == null &&
            assignment.reason == null) {
          resolveQueued = true;
          Future.microtask(() => resolveAssignment());
        }

        return SingleChildScrollView(
          child: KitSectionCard(
            icon: Icons.event_note_outlined,
            title: 'اطلاعات نوبت',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const KitFieldLabel('مراجع', required: true),
                            AdminDropdown<int>(
                              value: clientItems.any((e) => e.$1 == pickedClient)
                                  ? pickedClient
                                  : none,
                              items: clientItems,
                              searchable: true,
                              searchHint: 'نام مراجع…',
                              onChanged: (v) => setLocal(
                                () => pickedClient = v ?? none,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const KitFieldLabel('مشاور', required: true),
                            AdminDropdown<int>(
                              value: providerItems
                                      .any((e) => e.$1 == pickedProvider)
                                  ? pickedProvider
                                  : none,
                              items: providerItems,
                              searchable: true,
                              searchHint: 'نام مشاور…',
                              onChanged: (v) => setLocal(
                                () => pickedProvider = v ?? none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('خدمت', required: true),
                  AdminDropdown<int>(
                    value: serviceItems.any((e) => e.$1 == pickedService)
                        ? pickedService
                        : none,
                    items: serviceItems,
                    searchable: true,
                    searchHint: 'نام خدمت…',
                    onChanged: (v) {
                      setLocal(() {
                        pickedService = v ?? none;
                        preferredRoom = none;
                        if (pickedService > 0) {
                          endAt = startAt.add(
                            Duration(
                              minutes: serviceDurationMinutes(pickedService),
                            ),
                          );
                        }
                      });
                      resolveAssignment();
                    },
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('نحوه برگزاری'),
                  AdminChoiceGroup(
                    options: _deliveryModeChoices,
                    value: mode == 'online' ? 1 : 0,
                    onSelected: (i) {
                      setLocal(
                        () => mode = i == 1 ? 'online' : 'in_person',
                      );
                      resolveAssignment();
                    },
                  ),
                  if (mode == 'in_person') ...[
                    const SizedBox(height: 12),
                    if (assignmentBusy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(minHeight: 2),
                      )
                    else
                      ResourceAssignmentRow(
                        state: assignment,
                        onOverride: (id) {
                          preferredRoom = id;
                          setLocal(() {
                            assignment = assignment.copyWith(
                              resolvedId: id,
                              resolvedLabel: () {
                                for (final o in assignment.freeOptions) {
                                  if (o.$1 == id) return o.$2;
                                }
                                return assignment.resolvedLabel;
                              }(),
                              manualOverride: true,
                              clearReason: true,
                            );
                            saveBlocked = false;
                            canSave.value = true;
                          });
                        },
                        onClearOverride: () {
                          preferredRoom = none;
                          resolveAssignment();
                        },
                      ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _DateTile(
                          label: 'زمان شروع',
                          icon: Icons.schedule,
                          value: startAt,
                          onPick: (v) {
                            setLocal(() {
                              startAt = v;
                              if (pickedService > 0) {
                                endAt = startAt.add(
                                  Duration(
                                    minutes:
                                        serviceDurationMinutes(pickedService),
                                  ),
                                );
                              } else if (!endAt.isAfter(startAt)) {
                                endAt =
                                    startAt.add(const Duration(minutes: 50));
                              }
                            });
                            resolveAssignment(keepManual: assignment.manualOverride);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DateTile(
                          label: 'زمان پایان',
                          icon: Icons.schedule_outlined,
                          value: endAt,
                          onPick: (v) {
                            setLocal(() => endAt = v);
                            resolveAssignment(
                              keepManual: assignment.manualOverride,
                            );
                          },
                        ),
                      ),
                    ],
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
                ],
              ),
            ),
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
      ValueListenableBuilder<bool>(
        valueListenable: canSave,
        builder: (_, enabled, __) => AdminPrimaryButton(
          busy: busy,
          label: 'ثبت نوبت',
          icon: Icons.check_rounded,
          onPressed: enabled ? () => submitFn?.call() : null,
        ),
      ),
    ],
  );
  busy.dispose();
  canSave.dispose();
  return ok == true;
}

Future<bool> showStudioWorkshopDialog({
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
}) {
  return showWorkshopFormDialog(
    context: context,
    ref: ref,
    start: start,
    end: end,
    providerId: providerId,
    resourceId: resourceId,
    existing: existing,
    providers: providers,
    services: services,
    rooms: rooms,
    branches: branches,
  );
}

Future<bool> showStudioBlockDialog({
  required BuildContext context,
  required WidgetRef ref,
  required DateTime start,
  DateTime? end,
  int? providerId,
  int? resourceId,
  int? branchId,
  required List<ProviderSummary> providers,
  required List<ResourceData> resources,
  required List<CalendarAppointmentItem> appointments,
  required List<ClientSummary> clients,
  required List<ServiceData> services,
  List<ResourcePoolData> pools = const [],
  List<BranchData> branches = const [],
}) async {
  var ownerKind = resourceId != null && (providerId == null || providerId <= 0)
      ? 'resource'
      : 'provider';
  List<TaxonomyOption> ownerPick = [
    if (ownerKind == 'provider' && providerId != null && providerId > 0)
      TaxonomyOption(
        value: providerId,
        label: studioProviderName(providers, providerId),
      ),
    if (ownerKind == 'resource' && resourceId != null && resourceId > 0)
      TaxonomyOption(
        value: resourceId,
        label: () {
          for (final r in resources) {
            if (r.id == resourceId) {
              return resourceSafeLabel(r, fallback: 'منبع');
            }
          }
          return 'منبع';
        }(),
      ),
  ];
  var useRange = end != null && !studioSameDay(start, end);
  var day = start;
  var rangeStart = start;
  var rangeEnd = end ?? start;
  var filterBranchId = branchId ?? 0;
  final reasonCtrl = TextEditingController();
  String? formError;
  var overlapNotes = <String>[];
  var acknowledged = false;
  final busy = ValueNotifier(false);
  final primaryLabel = ValueNotifier('ثبت مسدودسازی');
  VoidCallback? submitFn;

  List<ResourcePoolData> loadedPools = List.of(pools);

  final providerOpts = [
    for (final row in providers)
      TaxonomyOption(
        value: row.id,
        label: row.fullName.trim().isEmpty ? 'مشاور' : row.fullName.trim(),
      ),
  ];

  List<TaxonomyOption> resourceOptsFor(int branch) {
    return [
      for (final row in selectableResources(resources))
        if (branch <= 0 ||
            row.branchId == null ||
            row.branchId == branch)
          TaxonomyOption(
            value: row.id,
            label: resourceSafeLabel(row, fallback: 'منبع'),
          ),
    ];
  }

  List<TaxonomyOption> poolOptsFor(int branch) {
    return [
      for (final pool in loadedPools)
        if (branch <= 0 ||
            pool.branchId == null ||
            pool.branchId == branch)
          TaxonomyOption(
            value: pool.id,
            label: pool.name.trim().isEmpty ? 'گروه منابع' : pool.name.trim(),
          ),
    ];
  }

  final branchItems = <(int, String)>[
    (0, 'همه شعب'),
    for (final b in branches)
      if (b.isActive)
        (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
  ];

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'مسدودسازی / مرخصی',
      subtitle: 'بستن بازه برای مشاور، منبع یا گروه منابع',
      icon: Icons.event_busy_outlined,
      width: 600,
      height: 680,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          if (loadedPools.isEmpty && ownerKind == 'resource_group') {
            Future.microtask(() async {
              try {
                final scope =
                    p.Provider.of<CenterProvider>(ctx, listen: false);
                final rows =
                    await ref.read(resourcesRepositoryProvider).listPools(
                          centerId: scope.centerId,
                          regionId: scope.regionId,
                        );
                if (!ctx.mounted) return;
                setLocal(() => loadedPools = rows);
              } catch (_) {}
            });
          }

          List<int> targetResourceIds(int ownerId) {
            if (ownerKind == 'resource') return [ownerId];
            if (ownerKind != 'resource_group') return const [];
            for (final pool in loadedPools) {
              if (pool.id == ownerId) {
                return [
                  for (final rid in pool.resourceIds)
                    if (resources.any(
                      (r) =>
                          r.id == rid &&
                          r.isActive &&
                          !r.nameCorrupted &&
                          !looksCorruptedResourceName(r.name) &&
                          (filterBranchId <= 0 ||
                              r.branchId == null ||
                              r.branchId == filterBranchId),
                    ))
                      rid,
                ];
              }
            }
            return const [];
          }

          List<String> overlapsFor(int ownerId) {
            final windowStart = useRange
                ? DateTime(rangeStart.year, rangeStart.month, rangeStart.day)
                : DateTime(day.year, day.month, day.day, start.hour, start.minute);
            final windowEnd = useRange
                ? DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day, 23, 59)
                : (end ?? start.add(const Duration(minutes: studioSlotMinutes)));
            final notes = <String>[];
            final resourceTargets = targetResourceIds(ownerId).toSet();
            for (final item in appointments) {
              final a = studioParseLocal(item.startAt);
              final b = studioParseLocal(item.endAt);
              if (a == null || b == null) continue;
              if (!studioRangesOverlap(windowStart, windowEnd, a, b)) continue;
              if (ownerKind == 'provider') {
                if (item.providerId != ownerId) continue;
              } else {
                final rid = item.resourceId;
                if (rid == null || !resourceTargets.contains(rid)) continue;
              }
              final who = studioClientName(clients, item.clientId, fallback: item.clientName);
              final what = studioServiceName(services, item.serviceId);
              notes.add('$who — $what — ${CommerceFormat.dateTime(a)}');
            }
            return notes;
          }

          Future<void> submit() async {
            if (busy.value) return;
            final ownerId = ownerPick.isEmpty
                ? null
                : int.tryParse('${ownerPick.first.value}');
            if (ownerId == null) {
              setLocal(() => formError = 'انتخاب مشاور، منبع یا گروه لازم است');
              return;
            }
            final hits = overlapsFor(ownerId);
            if (hits.isNotEmpty && !acknowledged) {
              setLocal(() {
                overlapNotes = hits;
                acknowledged = true;
                formError = 'جلسه‌های هم‌پوشان را ببینید و دوباره تأیید کنید';
              });
              primaryLabel.value = 'تأیید و ثبت';
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
              Future<void> createOne({
                required String type,
                required int id,
              }) async {
                final body = <String, dynamic>{
                  'owner_type': type,
                  'owner_id': id,
                  'kind': 'block',
                  'reason': reasonCtrl.text.trim(),
                  'is_active': true,
                };
                if (useRange) {
                  body['start_date'] = studioIsoDate(rangeStart);
                  body['end_date'] = studioIsoDate(rangeEnd);
                } else {
                  body['date'] = studioIsoDate(day);
                  body['start_time'] = studioHm(start);
                  body['end_time'] =
                      studioHm(end ?? start.add(const Duration(minutes: 30)));
                }
                await ref.read(schedulingRepositoryProvider).createException(
                      body,
                      centerId: scope.centerId,
                      regionId: scope.regionId,
                    );
              }

              if (ownerKind == 'resource_group') {
                final members = targetResourceIds(ownerId);
                if (members.isEmpty) {
                  busy.value = false;
                  setLocal(
                    () => formError =
                        'این گروه عضو فعالی در شعبه انتخاب‌شده ندارد',
                  );
                  return;
                }
                for (final rid in members) {
                  await createOne(type: 'resource', id: rid);
                }
              } else {
                await createOne(type: ownerKind, id: ownerId);
              }
              if (!ctx.mounted) return;
              _popDialog(ctx, true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(() => formError = _dioText(e, 'ثبت مسدودسازی ناموفق بود'));
            }
          }

          submitFn = () {
            submit();
          };

          final choiceIndex = switch (ownerKind) {
            'resource' => 1,
            'resource_group' => 2,
            _ => 0,
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitFieldLabel('برای'),
                AdminChoiceGroup(
                  options: _blockOwnerChoices,
                  value: choiceIndex,
                  onSelected: (i) {
                    setLocal(() {
                      ownerKind = switch (i) {
                        1 => 'resource',
                        2 => 'resource_group',
                        _ => 'provider',
                      };
                      ownerPick = const [];
                      acknowledged = false;
                      overlapNotes = [];
                    });
                    primaryLabel.value = 'ثبت مسدودسازی';
                  },
                ),
                if (ownerKind != 'provider' && branchItems.length > 1) ...[
                  const SizedBox(height: 12),
                  const KitFieldLabel('فیلتر شعبه'),
                  AdminDropdown<int>(
                    value: branchItems.any((e) => e.$1 == filterBranchId)
                        ? filterBranchId
                        : 0,
                    items: branchItems,
                    onChanged: (v) {
                      setLocal(() {
                        filterBranchId = v ?? 0;
                        ownerPick = const [];
                        acknowledged = false;
                        overlapNotes = [];
                      });
                      primaryLabel.value = 'ثبت مسدودسازی';
                    },
                  ),
                ],
                const SizedBox(height: 12),
                AdminOptionPicker(
                  label: switch (ownerKind) {
                    'provider' => 'مشاور',
                    'resource_group' => 'گروه منابع',
                    _ => 'منبع',
                  },
                  hint: 'انتخاب',
                  searchHint: 'نام…',
                  multiple: false,
                  required: true,
                  icon: ownerKind == 'provider'
                      ? Icons.person_outline
                      : Icons.meeting_room_outlined,
                  staticOptions: switch (ownerKind) {
                    'provider' => providerOpts,
                    'resource_group' => poolOptsFor(filterBranchId),
                    _ => resourceOptsFor(filterBranchId),
                  },
                  selected: ownerPick,
                  onChanged: (v) {
                    setLocal(() {
                      ownerPick = v;
                      acknowledged = false;
                    });
                    primaryLabel.value = 'ثبت مسدودسازی';
                  },
                ),
                const SizedBox(height: 8),
                _KitToggleRow(
                  label: 'بازه چندروزه',
                  value: useRange,
                  onChanged: (v) {
                    setLocal(() {
                      useRange = v;
                      acknowledged = false;
                    });
                    primaryLabel.value = 'ثبت مسدودسازی';
                  },
                ),
                if (!useRange)
                  _DateOnlyTile(
                    label: 'تاریخ',
                    value: day,
                    onPick: (v) {
                      setLocal(() {
                        day = v;
                        acknowledged = false;
                      });
                      primaryLabel.value = 'ثبت مسدودسازی';
                    },
                  )
                else ...[
                  _DateOnlyTile(
                    label: 'از تاریخ',
                    value: rangeStart,
                    onPick: (v) => setLocal(() => rangeStart = v),
                  ),
                  const SizedBox(height: 8),
                  _DateOnlyTile(
                    label: 'تا تاریخ',
                    value: rangeEnd,
                    onPick: (v) => setLocal(() => rangeEnd = v),
                  ),
                ],
                const SizedBox(height: 12),
                KitTextField(
                  controller: reasonCtrl,
                  label: 'دلیل',
                  hint: 'مرخصی، تعمیرات، …',
                  icon: Icons.notes_outlined,
                ),
                if (overlapNotes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'جلسه‌های آیندهٔ متأثر',
                    style: AdminText.ts(13, FontWeight.w700, AdminTokens.orange),
                  ),
                  const SizedBox(height: 6),
                  for (final line in overlapNotes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        line,
                        style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
                      ),
                    ),
                ],
                if (formError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    formError!,
                    style: AdminText.ts(AdminText.caption, FontWeight.w600, AdminTokens.red),
                  ),
                ],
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
        ValueListenableBuilder<String>(
          valueListenable: primaryLabel,
          builder: (_, label, _) => AdminPrimaryButton(
            busy: busy,
            label: label,
            icon: Icons.event_busy_outlined,
            onPressed: () => submitFn?.call(),
          ),
        ),
      ],
    );
    return ok == true;
  } finally {
    reasonCtrl.dispose();
    busy.dispose();
    primaryLabel.dispose();
  }
}

Future<bool> showStudioShiftDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ProviderSummary provider,
  required DateTime anchor,
  required List<CalendarAppointmentItem> appointments,
  required List<ClientSummary> clients,
  required List<ServiceData> services,
}) async {
  var tab = 0;
  final dayRows = <({int weekday, String start, String end})>[
    (weekday: 5, start: '09:00', end: '13:00'),
  ];
  var startDate = studioWeekStart(anchor);
  var endDate = startDate.add(const Duration(days: 27));
  var replaceExisting = false;
  var leaveDay = studioDateOnly(anchor);
  var useRange = false;
  var leaveStart = leaveDay;
  var leaveEnd = leaveDay;
  final reasonCtrl = TextEditingController();
  String? formError;
  var overlapNotes = <String>[];
  var acknowledged = false;
  final busy = ValueNotifier(false);
  final primaryLabel = ValueNotifier('اعمال الگو');
  VoidCallback? submitFn;

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'شیفت و مرخصی',
      subtitle: provider.fullName.trim().isEmpty ? 'مشاور' : provider.fullName.trim(),
      icon: Icons.edit_calendar_outlined,
      width: 620,
      height: 620,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> submitTemplate() async {
            if (busy.value) return;
            if (dayRows.isEmpty) {
              setLocal(() => formError = 'حداقل یک روز هفته لازم است');
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).bulkCreateWeeklyShifts(
                {
                  'owner_type': 'provider',
                  'owner_id': provider.id,
                  'start_date': studioIsoDate(startDate),
                  'end_date': studioIsoDate(endDate),
                  'replace_existing': replaceExisting,
                  'days': [
                    for (final row in dayRows)
                      {
                        'weekday': row.weekday,
                        'start_time': row.start,
                        'end_time': row.end,
                      },
                  ],
                },
                centerId: scope.centerId,
                regionId: scope.regionId,
              );
              if (!ctx.mounted) return;
              _popDialog(ctx, true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(() => formError = _dioText(e, 'ثبت الگوی شیفت ناموفق بود'));
            }
          }

          Future<void> submitLeave() async {
            if (busy.value) return;
            final windowStart = useRange ? studioDateOnly(leaveStart) : studioDateOnly(leaveDay);
            final windowEnd = useRange
                ? DateTime(leaveEnd.year, leaveEnd.month, leaveEnd.day, 23, 59)
                : DateTime(leaveDay.year, leaveDay.month, leaveDay.day, 23, 59);
            final hits = <String>[];
            for (final item in appointments) {
              if (item.providerId != provider.id) continue;
              final a = studioParseLocal(item.startAt);
              final b = studioParseLocal(item.endAt);
              if (a == null || b == null) continue;
              if (!studioRangesOverlap(windowStart, windowEnd, a, b)) continue;
              final who = studioClientName(clients, item.clientId, fallback: item.clientName);
              final what = studioServiceName(services, item.serviceId);
              hits.add('$who — $what — ${CommerceFormat.dateTime(a)}');
            }
            if (hits.isNotEmpty && !acknowledged) {
              setLocal(() {
                overlapNotes = hits;
                acknowledged = true;
                formError = 'جلسه‌های هم‌پوشان را ببینید و دوباره تأیید کنید';
              });
              primaryLabel.value = 'تأیید و ثبت مرخصی';
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final scope = p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).createException(
                {
                  'owner_type': 'provider',
                  'owner_id': provider.id,
                  'kind': 'block',
                  if (!useRange) 'date': studioIsoDate(leaveDay),
                  if (useRange) 'start_date': studioIsoDate(leaveStart),
                  if (useRange) 'end_date': studioIsoDate(leaveEnd),
                  'reason': reasonCtrl.text.trim().isEmpty ? 'مرخصی' : reasonCtrl.text.trim(),
                  'is_active': true,
                },
                centerId: scope.centerId,
                regionId: scope.regionId,
              );
              if (!ctx.mounted) return;
              _popDialog(ctx, true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(() => formError = _dioText(e, 'ثبت مرخصی ناموفق بود'));
            }
          }

          submitFn = () {
            if (tab == 0) {
              submitTemplate();
            } else {
              submitLeave();
            }
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _MiniTab(
                      label: 'الگوی هفتگی',
                      selected: tab == 0,
                      onTap: () {
                        setLocal(() => tab = 0);
                        primaryLabel.value = 'اعمال الگو';
                      },
                    ),
                    const SizedBox(width: 8),
                    _MiniTab(
                      label: 'مرخصی / استثنا',
                      selected: tab == 1,
                      onTap: () {
                        setLocal(() => tab = 1);
                        primaryLabel.value =
                            acknowledged ? 'تأیید و ثبت مرخصی' : 'ثبت مرخصی';
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (tab == 0) ...[
                  _DateOnlyTile(
                    label: 'از تاریخ',
                    value: startDate,
                    onPick: (v) => setLocal(() => startDate = v),
                  ),
                  const SizedBox(height: 8),
                  _DateOnlyTile(
                    label: 'تا تاریخ',
                    value: endDate,
                    onPick: (v) => setLocal(() => endDate = v),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'روزهای هفته',
                        style: AdminText.ts(13.5, FontWeight.w700, AdminTokens.ink),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => setLocal(() {
                          dayRows.add((weekday: 0, start: '09:00', end: '17:00'));
                        }),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('افزودن روز'),
                      ),
                    ],
                  ),
                  for (var i = 0; i < dayRows.length; i++) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: AdminDropdown<int>(
                            value: dayRows[i].weekday,
                            items: [
                              for (final row in studioWeekdayLabels) (row.$1, row.$2),
                            ],
                            onChanged: (v) => setLocal(() {
                              dayRows[i] = (
                                weekday: v ?? dayRows[i].weekday,
                                start: dayRows[i].start,
                                end: dayRows[i].end,
                              );
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: AdminDropdown<String>(
                            value: dayRows[i].start,
                            items: [
                              for (var h = 7; h <= 21; h++)
                                for (final m in const [0, 30])
                                  (
                                    '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
                                    studioClock(
                                      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
                                    ),
                                  ),
                            ],
                            onChanged: (v) => setLocal(() {
                              dayRows[i] = (
                                weekday: dayRows[i].weekday,
                                start: v ?? dayRows[i].start,
                                end: dayRows[i].end,
                              );
                            }),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text('تا'),
                        ),
                        Expanded(
                          flex: 2,
                          child: AdminDropdown<String>(
                            value: dayRows[i].end,
                            items: [
                              for (var h = 7; h <= 22; h++)
                                for (final m in const [0, 30])
                                  if (!(h == 22 && m == 30))
                                    (
                                      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
                                      studioClock(
                                        '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
                                      ),
                                    ),
                            ],
                            onChanged: (v) => setLocal(() {
                              dayRows[i] = (
                                weekday: dayRows[i].weekday,
                                start: dayRows[i].start,
                                end: v ?? dayRows[i].end,
                              );
                            }),
                          ),
                        ),
                        IconButton(
                          onPressed: dayRows.length <= 1
                              ? null
                              : () => setLocal(() => dayRows.removeAt(i)),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  _KitToggleRow(
                    label: 'جایگزینی شیفت‌های هم‌پوشان',
                    value: replaceExisting,
                    onChanged: (v) => setLocal(() => replaceExisting = v),
                  ),
                ] else ...[
                  _KitToggleRow(
                    label: 'بازه چندروزه',
                    value: useRange,
                    onChanged: (v) {
                      setLocal(() {
                        useRange = v;
                        acknowledged = false;
                      });
                      if (tab == 1) primaryLabel.value = 'ثبت مرخصی';
                    },
                  ),
                  if (!useRange)
                    _DateOnlyTile(
                      label: 'تاریخ',
                      value: leaveDay,
                      onPick: (v) {
                        setLocal(() {
                          leaveDay = v;
                          acknowledged = false;
                        });
                        if (tab == 1) primaryLabel.value = 'ثبت مرخصی';
                      },
                    )
                  else ...[
                    _DateOnlyTile(
                      label: 'از تاریخ',
                      value: leaveStart,
                      onPick: (v) => setLocal(() => leaveStart = v),
                    ),
                    const SizedBox(height: 8),
                    _DateOnlyTile(
                      label: 'تا تاریخ',
                      value: leaveEnd,
                      onPick: (v) => setLocal(() => leaveEnd = v),
                    ),
                  ],
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: reasonCtrl,
                    label: 'دلیل',
                    hint: 'مرخصی',
                    icon: Icons.notes_outlined,
                  ),
                  if (overlapNotes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'جلسه‌های هم‌پوشان',
                      style: AdminText.ts(13, FontWeight.w700, AdminTokens.orange),
                    ),
                    for (final line in overlapNotes)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          line,
                          style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
                        ),
                      ),
                  ],
                ],
                if (formError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    formError!,
                    style: AdminText.ts(AdminText.caption, FontWeight.w600, AdminTokens.red),
                  ),
                ],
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
        ValueListenableBuilder<String>(
          valueListenable: primaryLabel,
          builder: (_, label, _) => AdminPrimaryButton(
            busy: busy,
            label: label,
            icon: Icons.check_rounded,
            onPressed: () => submitFn?.call(),
          ),
        ),
      ],
    );
    return ok == true;
  } finally {
    reasonCtrl.dispose();
    busy.dispose();
    primaryLabel.dispose();
  }
}

const _kResourceKinds = <(String, String, IconData)>[
  ('room', 'اتاق مشاوره', Icons.meeting_room_outlined),
  ('classroom', 'کلاس / سالن کارگاه', Icons.school_outlined),
  ('equipment', 'تجهیزات مشترک', Icons.devices_other_outlined),
];

const _deliveryModeChoices = <AdminChoice>[
  AdminChoice(
    label: 'حضوری',
    icon: Icons.meeting_room_outlined,
    description: 'در اتاق مرکز',
  ),
  AdminChoice(
    label: 'آنلاین',
    icon: Icons.videocam_outlined,
    description: 'جلسه مجازی',
  ),
];

const _blockOwnerChoices = <AdminChoice>[
  AdminChoice(
    label: 'مشاور',
    icon: Icons.person_outline,
    description: 'مرخصی فرد',
  ),
  AdminChoice(
    label: 'منبع',
    icon: Icons.meeting_room_outlined,
    description: 'اتاق یا تجهیز',
  ),
  AdminChoice(
    label: 'گروه منابع',
    icon: Icons.layers_outlined,
    description: 'همه اعضای گروه',
  ),
];

const _resourceKindChoices = <AdminChoice>[
  AdminChoice(
    label: 'اتاق',
    icon: Icons.meeting_room_outlined,
    description: 'مشاوره',
  ),
  AdminChoice(
    label: 'کلاس',
    icon: Icons.school_outlined,
    description: 'سالن کارگاه',
  ),
  AdminChoice(
    label: 'تجهیز',
    icon: Icons.devices_other_outlined,
    description: 'مشترک',
  ),
];

int _resourceKindIndex(String kind) {
  final i = _kResourceKinds.indexWhere((e) => e.$1 == kind);
  return i < 0 ? 0 : i;
}

const _kRoomCategories = <String>[
  'مشاوره فردی',
  'زوج‌درمانی',
  'کودک و بازی‌درمانی',
  'گروهی',
];

const _kClassroomAmenities = <String>[
  'پروژکتور',
  'سیستم صوتی',
  'تخته وایت‌برد',
];

int? _parseFaInt(String raw) {
  final normalized = raw.trim().replaceAllMapped(RegExp(r'[۰-۹]'), (m) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return '${fa.indexOf(m.group(0)!)}';
  });
  return int.tryParse(normalized);
}

Future<bool> showStudioResourceDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<ResourceTypeData> types,
  required List<BranchData> branches,
  int? branchId,
}) async {
  final nameCtrl = TextEditingController();
  final capacityCtrl = TextEditingController(text: '2');
  final notesCtrl = TextEditingController();
  final assetCodeCtrl = TextEditingController();
  final qtyCtrl = TextEditingController(text: '1');
  final extrasCtrl = TextEditingController();
  var kind = 'room';
  var roomCategory = _kRoomCategories.first;
  final classroomAmenities = <String>{};
  var pickedBranch = branchId ?? studioAllBranches;
  var isActive = true;
  String? formError;
  String? nameError;
  final busy = ValueNotifier(false);
  VoidCallback? submitFn;
  final branchItems = <(int, String)>[
    (studioAllBranches, 'بدون شعبه'),
    for (final b in branches)
      if (b.isActive) (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
  ];

  void applyKindDefaults(String next) {
    kind = next;
    if (next == 'room') {
      capacityCtrl.text = '2';
    } else if (next == 'classroom') {
      capacityCtrl.text = '20';
    } else {
      capacityCtrl.text = '1';
      qtyCtrl.text = '1';
    }
  }

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'منبع جدید',
      subtitle: 'اتاق مشاوره · کلاس / سالن · تجهیزات',
      icon: Icons.add_business_outlined,
      width: 560,
      height: 640,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> submit() async {
            if (busy.value) return;
            final name = nameCtrl.text.trim();
            if (name.isEmpty) {
              setLocal(() {
                nameError = 'نام لازم است';
                formError = 'نام لازم است';
              });
              return;
            }
            final capacity = _parseFaInt(capacityCtrl.text) ??
                (kind == 'classroom' ? 20 : (kind == 'equipment' ? 1 : 2));
            final qty = _parseFaInt(qtyCtrl.text) ?? 1;
            busy.value = true;
            setLocal(() {
              formError = null;
              nameError = null;
            });
            try {
              final scope = resolveAndSyncCenterScope(ctx);
              final attributes = <String, dynamic>{
                if (kind == 'room') 'category': roomCategory,
                if (kind == 'room' && extrasCtrl.text.trim().isNotEmpty)
                  'amenities_text': extrasCtrl.text.trim(),
                if (kind == 'classroom')
                  'amenities': classroomAmenities.toList(),
                if (kind == 'equipment') ...{
                  'asset_code': assetCodeCtrl.text.trim(),
                  'quantity': qty < 1 ? 1 : qty,
                  if (extrasCtrl.text.trim().isNotEmpty)
                    'storage_location': extrasCtrl.text.trim(),
                },
              };
              await ref.read(resourcesRepositoryProvider).createResource(
                {
                  'name': name,
                  'type_code': kind,
                  'capacity': capacity < 1 ? 1 : capacity,
                  if (pickedBranch != studioAllBranches)
                    'branch_id': pickedBranch,
                  'notes': notesCtrl.text.trim(),
                  'is_active': isActive,
                  'attributes': attributes,
                },
                centerId: scope.$1,
                regionId: scope.$2,
              );
              if (!ctx.mounted) return;
              _popDialog(ctx, true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(() => formError = _dioText(e, 'ثبت منبع ناموفق بود'));
            }
          }

          submitFn = () {
            submit();
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitFieldLabel('نوع منبع'),
                AdminChoiceGroup(
                  options: _resourceKindChoices,
                  value: _resourceKindIndex(kind),
                  onSelected: (i) => setLocal(
                    () => applyKindDefaults(_kResourceKinds[i].$1),
                  ),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: nameCtrl,
                  label: kind == 'room'
                      ? 'نام اتاق'
                      : (kind == 'classroom' ? 'نام کلاس/سالن' : 'نام تجهیز'),
                  icon: kind == 'room'
                      ? Icons.meeting_room_outlined
                      : (kind == 'classroom'
                          ? Icons.school_outlined
                          : Icons.devices_other_outlined),
                  required: true,
                  errorText: nameError,
                  onChanged: (_) {
                    if (nameError != null) {
                      setLocal(() {
                        nameError = null;
                        if (formError == 'نام لازم است') formError = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('شعبه'),
                AdminDropdown<int>(
                  value: pickedBranch,
                  items: branchItems,
                  onChanged: (v) =>
                      setLocal(() => pickedBranch = v ?? studioAllBranches),
                ),
                if (kind == 'room') ...[
                  const SizedBox(height: 12),
                  const KitFieldLabel('دسته اتاق'),
                  AdminDropdown<String>(
                    value: roomCategory,
                    items: [for (final c in _kRoomCategories) (c, c)],
                    onChanged: (v) =>
                        setLocal(() => roomCategory = v ?? roomCategory),
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: capacityCtrl,
                    label: 'ظرفیت',
                    hint: 'پیش‌فرض ۲',
                    icon: Icons.groups_outlined,
                    keyboardType: TextInputType.number,
                    suffixText: 'نفر',
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: extrasCtrl,
                    label: 'امکانات',
                    hint: 'مثلاً تهویه، میز شن‌بازی…',
                    icon: Icons.playlist_add_check_outlined,
                    maxLines: 2,
                  ),
                ],
                if (kind == 'classroom') ...[
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: capacityCtrl,
                    label: 'ظرفیت',
                    hint: 'پیش‌فرض ۲۰',
                    icon: Icons.groups_outlined,
                    keyboardType: TextInputType.number,
                    suffixText: 'نفر',
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('امکانات آموزشی'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in _kClassroomAmenities)
                        FilterChip(
                          label: Text(a),
                          selected: classroomAmenities.contains(a),
                          onSelected: (sel) => setLocal(() {
                            if (sel) {
                              classroomAmenities.add(a);
                            } else {
                              classroomAmenities.remove(a);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
                if (kind == 'equipment') ...[
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: assetCodeCtrl,
                    label: 'کد اموال',
                    icon: Icons.qr_code_2_outlined,
                    ltr: true,
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: qtyCtrl,
                    label: 'تعداد',
                    hint: 'پیش‌فرض ۱',
                    icon: Icons.inventory_2_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: extrasCtrl,
                    label: 'توضیحات / محل نگهداری',
                    icon: Icons.place_outlined,
                    maxLines: 2,
                  ),
                ],
                const SizedBox(height: 12),
                KitTextField(
                  controller: notesCtrl,
                  label: 'یادداشت',
                  icon: Icons.edit_note_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                _KitToggleRow(
                  label: 'فعال',
                  value: isActive,
                  onChanged: (v) => setLocal(() => isActive = v),
                ),
                if (formError != null)
                  Text(
                    formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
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
          label: 'ثبت منبع',
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    return ok == true;
  } finally {
    nameCtrl.dispose();
    capacityCtrl.dispose();
    notesCtrl.dispose();
    assetCodeCtrl.dispose();
    qtyCtrl.dispose();
    extrasCtrl.dispose();
    busy.dispose();
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onPick,
    this.icon = Icons.schedule,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPick;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _StudioDateField(
      label: label,
      icon: icon,
      text: CommerceFormat.dateTime(value),
      onTap: () async {
        final picked = await showDialog<DateTime>(
          context: context,
          builder: (_) => JalaliDateTimePickerDialog(
            initial: value,
            includeTime: true,
          ),
        );
        if (picked != null) onPick(picked);
      },
    );
  }
}

class _DateOnlyTile extends StatelessWidget {
  const _DateOnlyTile({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return _StudioDateField(
      label: label,
      icon: Icons.calendar_month_outlined,
      text: DateHelper.toPersianDateShort(value),
      onTap: () async {
        final picked = await showDialog<DateTime>(
          context: context,
          builder: (_) => JalaliDateTimePickerDialog(
            initial: value,
            includeTime: false,
          ),
        );
        if (picked != null) onPick(picked);
      },
    );
  }
}

class _StudioDateField extends StatelessWidget {
  const _StudioDateField({
    required this.label,
    required this.icon,
    required this.text,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label),
        InkWell(
          onTap: onTap,
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.primary500.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, size: 20, color: palette.primary500),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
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
      ],
    );
  }
}

class _KitToggleRow extends StatelessWidget {
  const _KitToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
        ),
      ],
    );
  }
}

class _MiniTab extends StatelessWidget {
  const _MiniTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.bluePale : Colors.transparent,
      borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
            border: Border.all(
              color: selected ? AdminTokens.blue.withValues(alpha: 0.35) : AdminTokens.border,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              FontWeight.w700,
              selected ? AdminTokens.blue : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}
