// جزئیات منبع: جدول هفته + بازه‌های تعمیر/غیرفعال.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/resources/pages/resource_unavailability_dialog.dart';

class ResourceDetailPanel extends ConsumerStatefulWidget {
  const ResourceDetailPanel({
    super.key,
    required this.resource,
    required this.centerId,
    required this.regionId,
    required this.canManage,
    required this.typeLabel,
    required this.branchLabel,
    required this.groupNames,
    this.onMutated,
  });

  final ResourceData resource;
  final int centerId;
  final int regionId;
  final bool canManage;
  final String typeLabel;
  final String branchLabel;
  final List<String> groupNames;
  final VoidCallback? onMutated;

  @override
  ConsumerState<ResourceDetailPanel> createState() =>
      _ResourceDetailPanelState();
}

class _ResourceDetailPanelState extends ConsumerState<ResourceDetailPanel> {
  bool _loading = true;
  String? _error;
  ResourceTimelineData? _timeline;
  List<ResourceUnavailabilityData> _windows = const [];
  late DateTime _weekAnchor;

  @override
  void initState() {
    super.initState();
    _weekAnchor = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  ({DateTime start, DateTime end}) _weekBounds(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    var delta = start.weekday - DateTime.saturday;
    delta %= 7;
    if (delta < 0) delta += 7;
    final weekStart = start.subtract(Duration(days: delta));
    return (start: weekStart, end: weekStart.add(const Duration(days: 7)));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final bounds = _weekBounds(_weekAnchor);
    try {
      final repo = ref.read(resourcesRepositoryProvider);
      final timeline = await repo.resourceTimeline(
        widget.resource.id,
        centerId: widget.centerId,
        regionId: widget.regionId,
        startAt: resourceLocalIso(bounds.start),
        endAt: resourceLocalIso(bounds.end),
      );
      final windows = await repo.listUnavailability(
        widget.resource.id,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      setState(() {
        _timeline = timeline;
        _windows = windows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت جدول هفته';
      });
    }
  }

  Future<void> _register() async {
    if (!widget.canManage) return;
    final saved = await showResourceUnavailabilityDialog(
      context: context,
      ref: ref,
      resourceId: widget.resource.id,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!saved || !mounted) return;
    widget.onMutated?.call();
    ToastService().showSuccess(context, 'بازه ثبت شد');
    await _load();
  }

  Future<void> _deleteWindow(ResourceUnavailabilityData row) async {
    if (!widget.canManage) return;
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ResourcesStrings.delete,
      subtitle: 'این بازه از تقویم منبع برداشته می‌شود',
      icon: Icons.delete_outline,
      width: 460,
      height: 260,
      body: Text(
        '${CommerceFormat.dateTime(DateTime.tryParse(row.startAt))}'
        ' تا ${CommerceFormat.dateTime(DateTime.tryParse(row.endAt))}',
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
    try {
      await ref.read(resourcesRepositoryProvider).deleteUnavailability(
            widget.resource.id,
            row.id,
            centerId: widget.centerId,
            regionId: widget.regionId,
          );
      if (!mounted) return;
      widget.onMutated?.call();
      ToastService().showSuccess(context, 'حذف شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'حذف بازه ناموفق بود');
    }
  }

  Widget _chip(String label, Color color) {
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

  Color _kindColor(ResourceTimelineBlock block) {
    if (block.isUnavailability) return AdminTokens.red;
    if (block.isHold) return AdminTokens.orange;
    if (block.isWorkshop) return AdminTokens.purple;
    return AdminTokens.blue;
  }

  String _dayKey(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    final l = dt.toLocal();
    return '${l.year}-${l.month}-${l.day}';
  }

  String _dayTitle(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return CommerceFormat.date(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _weekBounds(_weekAnchor);
    final blocks = _timeline?.blocks ?? const <ResourceTimelineBlock>[];
    final days = <String, List<ResourceTimelineBlock>>{};
    for (final block in blocks) {
      days.putIfAbsent(_dayKey(block.startAt), () => []).add(block);
    }
    final dayKeys = days.keys.toList()..sort();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _chip(widget.typeLabel, AdminTokens.blue),
              _chip(widget.branchLabel, AdminTokens.teal),
              _chip(
                '${ResourcesStrings.capacity}: ${widget.resource.capacity}',
                AdminTokens.ink,
              ),
              _chip(
                widget.resource.isActive
                    ? ResourcesStrings.active
                    : ResourcesStrings.inactive,
                widget.resource.isActive ? AdminTokens.green : AdminTokens.muted,
              ),
              for (final name in widget.groupNames)
                _chip(name, AdminTokens.purple),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              AdminRowActionIcon(
                icon: Icons.chevron_right_rounded,
                tooltip: 'هفته قبل',
                onTap: () {
                  setState(() {
                    _weekAnchor = _weekAnchor.subtract(const Duration(days: 7));
                  });
                  _load();
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${ResourcesStrings.weekTimeline}: '
                  '${CommerceFormat.date(bounds.start)} تا '
                  '${CommerceFormat.date(bounds.end.subtract(const Duration(days: 1)))}',
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              const SizedBox(width: 8),
              AdminRowActionIcon(
                icon: Icons.chevron_left_rounded,
                tooltip: 'هفته بعد',
                onTap: () {
                  setState(() {
                    _weekAnchor = _weekAnchor.add(const Duration(days: 7));
                  });
                  _load();
                },
              ),
            ],
          ),
          if (_timeline != null) ...[
            const SizedBox(height: 8),
            Text(
              '${ResourcesStrings.weekUsage}: ${_timeline!.usagePercent}%',
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w700,
                AdminTokens.muted,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.canManage)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AdminButton(
                label: ResourcesStrings.registerUnavailability,
                icon: Icons.handyman_outlined,
                kind: AdminButtonKind.ghost,
                onPressed: _register,
              ),
            ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            )
          else if (_error != null)
            KitNotice(title: _error!, tone: KitNoticeTone.warning)
          else if (dayKeys.isEmpty)
            Text('در این هفته موردی ثبت نشده است.', style: AdminText.soft)
          else
            for (final key in dayKeys) ...[
              Text(
                _dayTitle(days[key]!.first.startAt),
                style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
              ),
              const SizedBox(height: 6),
              for (final block in days[key]!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _kindColor(block).withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                      border: Border.all(
                        color: _kindColor(block).withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        _chip(
                          resourceTimelineKindLabel(block),
                          _kindColor(block),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            [
                              if (block.title.trim().isNotEmpty)
                                block.title.trim(),
                              '${CommerceFormat.time(DateTime.tryParse(block.startAt))}'
                                  ' – ${CommerceFormat.time(DateTime.tryParse(block.endAt))}',
                            ].join(' · '),
                            style: adminCellStyle(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          if (_windows.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              ResourcesStrings.registerUnavailability,
              style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
            ),
            const SizedBox(height: 8),
            for (final row in _windows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_reasonLabel(row.reason)} · '
                        '${CommerceFormat.dateTime(DateTime.tryParse(row.startAt))}'
                        ' تا ${CommerceFormat.dateTime(DateTime.tryParse(row.endAt))}',
                        style: AdminText.soft,
                      ),
                    ),
                    if (widget.canManage)
                      AdminRowActionIcon(
                        icon: Icons.delete_outline,
                        tooltip: ResourcesStrings.delete,
                        isDelete: true,
                        onTap: () => _deleteWindow(row),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _reasonLabel(String reason) {
    return switch (reason) {
      'closed' => 'تعطیل',
      'other' => 'سایر',
      _ => 'تعمیرات',
    };
  }
}
