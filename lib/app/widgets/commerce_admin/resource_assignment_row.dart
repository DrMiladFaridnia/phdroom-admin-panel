// Auto resource assignment + in-group override for booking dialogs (dialog_kit).

import 'package:flutter/material.dart';
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// True when a stored name looks like UTF-8 mojibake (`???? ??? UI`).
bool looksCorruptedResourceName(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return true;
  var q = 0;
  for (final cu in t.codeUnits) {
    if (cu == 0x3F /* ? */ || cu == 0xFFFD) q++;
  }
  if (q >= 3 && q * 2 >= t.length) return true;
  // No letter / digit / Persian letter → unusable label.
  final hasReadable = RegExp(
    r'[A-Za-z0-9\u0600-\u06FF]',
  ).hasMatch(t);
  return !hasReadable;
}

/// Safe label for dropdowns — never returns corrupted junk.
String resourceSafeLabel(ResourceData r, {String fallback = 'منبع'}) {
  if (!r.isActive) return fallback;
  if (r.nameCorrupted || looksCorruptedResourceName(r.name)) {
    return fallback;
  }
  final name = r.name.trim();
  return name.isEmpty ? fallback : name;
}

/// Active, non-corrupted resources only.
List<ResourceData> selectableResources(Iterable<ResourceData> rows) {
  return [
    for (final r in rows)
      if (r.isActive &&
          !r.nameCorrupted &&
          !looksCorruptedResourceName(r.name))
        r,
  ];
}

/// Required pool ids from a service definition (or legacy single pool).
List<int> serviceRequiredPoolIds(ServiceData? service) {
  if (service == null) return const [];
  final ids = <int>[
    for (final req in service.resourceRequirements)
      if (req.resourceGroupId > 0) req.resourceGroupId,
  ];
  if (ids.isEmpty) {
    final legacy = service.resourcePoolId;
    if (legacy != null && legacy > 0) ids.add(legacy);
  }
  return ids;
}

/// Pool ids from workshop requirement rows.
List<int> requirementPoolIds(Iterable<Map<String, dynamic>> rows) {
  final ids = <int>[];
  for (final row in rows) {
    final gid = (row['resource_group_id'] as num?)?.toInt() ??
        (row['resource_pool_id'] as num?)?.toInt() ??
        0;
    if (gid > 0) ids.add(gid);
  }
  return ids;
}

/// Members of [poolIds] that are also in [all] (active, branch-aware).
List<ResourceData> membersOfPools({
  required Iterable<ResourceData> all,
  required Iterable<int> poolIds,
  int? branchId,
}) {
  final wanted = poolIds.toSet();
  if (wanted.isEmpty) return const [];
  return [
    for (final r in selectableResources(all))
      if (r.poolIds.any(wanted.contains))
        if (branchId == null ||
            branchId <= 0 ||
            r.branchId == null ||
            r.branchId == branchId)
          r,
  ];
}

/// Resolved assignment state for in-person booking UIs.
class ResourceAssignmentState {
  const ResourceAssignmentState({
    this.resolvedId,
    this.resolvedLabel = '',
    this.freeOptions = const [],
    this.reason,
    this.manualOverride = false,
    this.capacity,
  });

  final int? resolvedId;
  final String resolvedLabel;
  final List<(int, String)> freeOptions;
  final String? reason;
  final bool manualOverride;
  final int? capacity;

  bool get isReady =>
      resolvedId != null && resolvedId! > 0 && reason == null;

  ResourceAssignmentState copyWith({
    int? resolvedId,
    String? resolvedLabel,
    List<(int, String)>? freeOptions,
    String? reason,
    bool clearReason = false,
    bool? manualOverride,
    int? capacity,
    bool clearResolved = false,
  }) {
    return ResourceAssignmentState(
      resolvedId: clearResolved ? null : (resolvedId ?? this.resolvedId),
      resolvedLabel: clearResolved
          ? ''
          : (resolvedLabel ?? this.resolvedLabel),
      freeOptions: freeOptions ?? this.freeOptions,
      reason: clearReason ? null : (reason ?? this.reason),
      manualOverride: manualOverride ?? this.manualOverride,
      capacity: capacity ?? this.capacity,
    );
  }
}

/// Build assignment from free API results + known catalog rows.
ResourceAssignmentState buildResourceAssignment({
  required List<ResourceData> free,
  required List<ResourceData> catalog,
  int? preferredId,
  bool keepManual = false,
}) {
  final usable = selectableResources(free);
  if (usable.isEmpty) {
    return const ResourceAssignmentState(
      reason: 'هیچ عضو آزادی در گروه منابع الزامی این بازه یافت نشد',
    );
  }
  final options = <(int, String)>[
    for (final r in usable) (r.id, resourceSafeLabel(r, fallback: 'اتاق')),
  ];
  ResourceData? pick;
  if (preferredId != null && preferredId > 0) {
    for (final r in usable) {
      if (r.id == preferredId) {
        pick = r;
        break;
      }
    }
  }
  pick ??= usable.first;
  final label = resourceSafeLabel(pick, fallback: 'اتاق');
  return ResourceAssignmentState(
    resolvedId: pick.id,
    resolvedLabel: label,
    freeOptions: options,
    manualOverride: keepManual && preferredId == pick.id,
    capacity: pick.capacity > 0 ? pick.capacity : null,
  );
}

/// dialog_kit row: «منبع: خودکار — …» + «تغییر» override menu.
class ResourceAssignmentRow extends StatelessWidget {
  const ResourceAssignmentRow({
    super.key,
    required this.state,
    required this.onOverride,
    this.onClearOverride,
    this.showCapacity = false,
  });

  final ResourceAssignmentState state;
  final ValueChanged<int> onOverride;
  final VoidCallback? onClearOverride;
  final bool showCapacity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reason = state.reason;
    if (reason != null && reason.isNotEmpty) {
      return KitNotice(
        tone: KitNoticeTone.danger,
        title: reason,
      );
    }
    final id = state.resolvedId;
    if (id == null || id <= 0) {
      return const SizedBox.shrink();
    }
    final prefix = state.manualOverride ? 'منبع' : 'منبع: خودکار';
    final label = state.resolvedLabel.trim().isEmpty
        ? 'اتاق'
        : state.resolvedLabel.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.primary500.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(DialogKit.cardRadius),
            border: Border.all(
              color: palette.primary500.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.meeting_room_outlined,
                size: 18,
                color: palette.primary500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$prefix — $label',
                  style: AdminText.ts(
                    13,
                    FontWeight.w700,
                    AdminTokens.ink,
                  ),
                ),
              ),
              if (state.freeOptions.length > 1)
                TextButton(
                  onPressed: () => _openOverride(context),
                  style: TextButton.styleFrom(
                    foregroundColor: palette.primary500,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'تغییر',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: palette.primary500,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (showCapacity && state.capacity != null && state.capacity! > 0) ...[
          const SizedBox(height: 8),
          Text(
            'ظرفیت: ${NumberHelper.toPersian(state.capacity!)} نفر',
            style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
          ),
        ],
      ],
    );
  }

  Future<void> _openOverride(BuildContext context) async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text(
                    'اعضای آزاد گروه منابع',
                    style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink),
                  ),
                ),
                for (final opt in state.freeOptions)
                  ListTile(
                    title: Text(
                      opt.$2,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: opt.$1 == state.resolvedId
                        ? Icon(
                            Icons.check_rounded,
                            color: context.palette.primary500,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, opt.$1),
                  ),
                if (onClearOverride != null && state.manualOverride)
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: Text(
                      'بازگشت به تخصیص خودکار',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onClearOverride!();
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (chosen != null && chosen > 0) onOverride(chosen);
  }
}
