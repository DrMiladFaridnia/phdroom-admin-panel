// ثبت بازهٔ تعمیر/تعطیلی — ابتدا اثر روی نوبت‌ها، سپس ذخیره.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

/// Local wall-clock ISO (no Z) so the API keeps the operator's clock time.
String resourceLocalIso(DateTime value) {
  final l = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)}'
      'T${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
}

String resourceTimelineKindLabel(ResourceTimelineBlock block) {
  if (block.isUnavailability) return 'تعمیر';
  if (block.isHold) return 'رزرو موقت';
  if (block.isWorkshop) return 'کارگاه';
  if (block.isSession) return 'نوبت';
  return 'رویداد';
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

/// Returns true when a window was created.
Future<bool> showResourceUnavailabilityDialog({
  required BuildContext context,
  required WidgetRef ref,
  required int resourceId,
  required int centerId,
  required int regionId,
}) async {
  DateTime? start;
  DateTime? end;
  var reason = 'maintenance';
  UnavailabilityImpactData? impact;
  var impactReady = false;
  String? errorText;
  final busy = ValueNotifier(false);
  VoidCallback? submitFn;

  const reasons = <(String, String)>[
    ('maintenance', 'تعمیرات'),
    ('closed', 'تعطیل'),
    ('other', 'سایر'),
  ];

  final ok = await showAdminDialog<bool>(
    context,
    title: ResourcesStrings.registerUnavailability,
    subtitle: ResourcesStrings.unavailabilityRange,
    icon: Icons.handyman_outlined,
    width: 560,
    height: 640,
    body: StatefulBuilder(
      builder: (ctx, setLocal) {
        Future<void> pick({required bool isStart}) async {
          final initial = (isStart ? start : end) ??
              DateTime.now().add(const Duration(hours: 1));
          final picked = await showDialog<DateTime>(
            context: ctx,
            builder: (_) => JalaliDateTimePickerDialog(
              initial: initial,
              includeTime: true,
            ),
          );
          if (picked == null) return;
          setLocal(() {
            if (isStart) {
              start = picked;
            } else {
              end = picked;
            }
            impact = null;
            impactReady = false;
            errorText = null;
          });
        }

        submitFn = () async {
          if (busy.value) return;
          final from = start;
          final to = end;
          if (from == null || to == null) {
            setLocal(() => errorText = 'شروع و پایان بازه الزامی است');
            return;
          }
          if (!to.isAfter(from)) {
            setLocal(() => errorText = 'پایان باید بعد از شروع باشد');
            return;
          }
          final repo = ref.read(resourcesRepositoryProvider);
          busy.value = true;
          try {
            if (!impactReady) {
              final preview = await repo.unavailabilityImpact(
                resourceId,
                centerId: centerId,
                regionId: regionId,
                startAt: resourceLocalIso(from),
                endAt: resourceLocalIso(to),
              );
              setLocal(() {
                impact = preview;
                impactReady = true;
                errorText = null;
              });
              return;
            }
            await repo.createUnavailability(
              resourceId,
              {
                'start_at': resourceLocalIso(from),
                'end_at': resourceLocalIso(to),
                'reason': reason,
              },
              centerId: centerId,
              regionId: regionId,
            );
            if (ctx.mounted) {
              Navigator.of(ctx, rootNavigator: true).pop(true);
            }
          } catch (e) {
            setLocal(
              () => errorText = _dioMessage(e, 'ثبت بازهٔ غیرفعال ناموفق بود'),
            );
          } finally {
            busy.value = false;
          }
        };

        Widget dateField(String label, DateTime? value, VoidCallback onTap) {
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
                    color: AdminTokens.card,
                    borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                    border: Border.all(color: AdminTokens.border),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 20,
                        color: AdminTokens.blue,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          value == null
                              ? 'انتخاب تاریخ و ساعت'
                              : CommerceFormat.dateTime(value),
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

        final preview = impact;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              dateField('شروع', start, () => pick(isStart: true)),
              const SizedBox(height: 12),
              dateField('پایان', end, () => pick(isStart: false)),
              const SizedBox(height: 12),
              const KitFieldLabel(ResourcesStrings.unavailabilityReason, required: true),
              AdminDropdown<String>(
                value: reason,
                items: reasons,
                onChanged: (v) => setLocal(() {
                  reason = v ?? reason;
                  impact = null;
                  impactReady = false;
                }),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                KitNotice(
                  title: errorText!,
                  tone: KitNoticeTone.warning,
                ),
              ],
              if (preview != null) ...[
                const SizedBox(height: 14),
                Text(
                  ResourcesStrings.affectedSessions,
                  style: AdminText.ts(
                    13.5,
                    FontWeight.w800,
                    AdminTokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (preview.message.trim().isNotEmpty)
                  KitNotice(
                    title: preview.message.trim(),
                    tone: KitNoticeTone.warning,
                  ),
                if (preview.affectedSessions.isEmpty)
                  Text(
                    'نوبت یا رویدادی در این بازه نیست. برای ثبت، دوباره ذخیره کنید.',
                    style: AdminText.soft,
                  )
                else ...[
                  const SizedBox(height: 8),
                  for (final block in preview.affectedSessions.take(12))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• ${resourceTimelineKindLabel(block)}'
                        '${block.title.trim().isEmpty ? '' : ' — ${block.title.trim()}'}'
                        ' — ${CommerceFormat.dateTime(DateTime.tryParse(block.startAt))}',
                        style: AdminText.soft,
                      ),
                    ),
                  Text(
                    'فهرست را بررسی کنید و برای ثبت دوباره ذخیره را بزنید.',
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w700,
                      AdminTokens.orange,
                    ),
                  ),
                ],
              ],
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
  return ok == true;
}
