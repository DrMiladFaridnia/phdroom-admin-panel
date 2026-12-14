// پیشنهادهای بهبود چینش — نوار حرارت گلوگاه، کارت‌های what-if، بار مشاوران.
// dialog_kit + AdminTokens؛ دروازه: scheduling.plan.suggest

import 'package:access_actions/access_actions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

void _pop(BuildContext ctx, [bool ok = false]) {
  Navigator.of(ctx, rootNavigator: true).pop(ok);
}

const _weekdayFa = <String>[
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
  'شنبه',
  'یکشنبه',
];

const _satFirstWeekdays = <String>[
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

/// پنل پیشنهادهای بهبود چینش — با runId یا بازهٔ تاریخ.
class PlanningSuggestionsPanel extends ConsumerStatefulWidget {
  const PlanningSuggestionsPanel({
    super.key,
    this.runId,
    this.branchId,
    this.dateFrom,
    this.dateTo,
    this.embedded = false,
    this.onApplied,
  });

  final int? runId;
  final int? branchId;
  final String? dateFrom;
  final String? dateTo;
  final bool embedded;
  final VoidCallback? onApplied;

  @override
  ConsumerState<PlanningSuggestionsPanel> createState() =>
      _PlanningSuggestionsPanelState();
}

class _PlanningSuggestionsPanelState
    extends ConsumerState<PlanningSuggestionsPanel> {
  bool _loading = false;
  String? _error;
  String? _errorId;
  PlanningSuggestionsResult? _result;
  int _heatMode = 0; // 0=providers, 1=resource groups

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(refresh: true);
    });
  }

  @override
  void didUpdateWidget(covariant PlanningSuggestionsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.runId != widget.runId ||
        oldWidget.branchId != widget.branchId ||
        oldWidget.dateFrom != widget.dateFrom ||
        oldWidget.dateTo != widget.dateTo) {
      _load(refresh: true);
    }
  }

  CenterProvider get _scope =>
      p.Provider.of<CenterProvider>(context, listen: false);

  void _logBackendErrorId(String? id, Object error) {
    if (id == null || id.isEmpty) return;
    // ignore: avoid_print
    print('planning_suggestions backend error_id=$id detail=$error');
  }

  String? _extractErrorId(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final top = data['error_id'] ?? data['errors'];
        if (top is String && top.trim().isNotEmpty) return top.trim();
        if (top is Map) {
          final nested = top['error_id'];
          if (nested != null && nested.toString().trim().isNotEmpty) {
            return nested.toString().trim();
          }
        }
      }
      final field = error.fieldErrors?['error_id'];
      if (field is List && field.isNotEmpty) {
        return field.first.toString();
      }
      if (field is String && field.trim().isNotEmpty) return field.trim();
    }
    return null;
  }

  Future<void> _load({bool refresh = false}) async {
    if (!ref.readCanAction(SchedulingActions.planSuggest)) {
      setState(() {
        _error = 'مجوز پیشنهاد بهبود برنامه را ندارید';
        _errorId = null;
        _result = null;
        _loading = false;
      });
      return;
    }
    if (widget.runId == null &&
        (widget.dateFrom == null || widget.dateTo == null)) {
      setState(() {
        _error = 'بازهٔ تاریخ یا شناسهٔ اجرای برنامه‌ریزی لازم است';
        _errorId = null;
        _result = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _errorId = null;
    });
    try {
      final scope = _scope;
      final result =
          await ref.read(schedulingRepositoryProvider).listPlanningSuggestions(
                centerId: scope.centerId,
                regionId: scope.regionId,
                runId: widget.runId,
                branchId: widget.branchId,
                dateFrom: widget.dateFrom,
                dateTo: widget.dateTo,
                refresh: refresh,
              );
      if (!mounted) return;
      if (result.errorId != null && result.errorId!.isNotEmpty) {
        _logBackendErrorId(result.errorId, 'soft-fallback');
      }
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final id = _extractErrorId(e);
      _logBackendErrorId(id, e);
      setState(() {
        _loading = false;
        _errorId = id;
        _error = _dioText(
          e,
          id == null
              ? 'بارگذاری پیشنهادهای بهبود چینش ناموفق بود'
              : 'بارگذاری پیشنهادهای بهبود چینش ناموفق بود (کد خطا: $id)',
        );
      });
    }
  }

  Future<void> _preview(PlanningSuggestionData s) async {
    await showAdminDialog<void>(
      context,
      title: 'پیش‌نمایش تغییر',
      subtitle: 'تفاوت شبیه‌سازی‌شده با وضعیت فعلی',
      icon: Icons.preview_outlined,
      width: 640,
      height: 520,
      body: _PreviewDiffBody(suggestion: s),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => _pop(context),
        ),
      ],
    );
  }

  Future<void> _apply(PlanningSuggestionData s) async {
    if (!ref.readCanAction(SchedulingActions.planSuggest)) {
      ToastService().showError(context, 'مجوز اعمال پیشنهاد را ندارید');
      return;
    }
    final changes = _changeLines(s);
    final confirm = await showAdminDialog<bool>(
      context,
      title: 'اعمال پیشنهاد',
      subtitle: 'پیش‌نویس تغییر ثبت می‌شود؛ اعمال زنده پس از تأیید مدیر',
      icon: Icons.playlist_add_check_rounded,
      width: 520,
      height: 420,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.explanationFa,
                style: AdminText.ts(13.5, FontWeight.w700, AdminTokens.ink),
              ),
              const SizedBox(height: 12),
              Text(
                'مواردی که تغییر می‌کنند:',
                style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.muted),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: changes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminTokens.hoverPale,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AdminTokens.border),
                      ),
                      child: Text(
                        changes[i],
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w600,
                          AdminTokens.ink,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => _pop(context, false),
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'اعمال',
          icon: Icons.check_rounded,
          onPressed: () => _pop(context, true),
        ),
      ],
    );
    if (confirm != true || !mounted) return;
    try {
      final scope = _scope;
      final applied = await ref
          .read(schedulingRepositoryProvider)
          .applyPlanningSuggestion(
            s.id,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        applied.offerRerun
            ? 'پیش‌نویس تغییر ثبت شد؛ پس از تأیید می‌توانید برنامه را دوباره اجرا کنید'
            : 'پیش‌نویس تغییر ثبت شد',
      );
      widget.onApplied?.call();
      await _load(refresh: true);
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, _dioText(e, 'اعمال پیشنهاد ناموفق بود'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSuggest = ref.canAction(SchedulingActions.planSuggest);
    if (!canSuggest) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Text(
            'مجوز پیشنهاد بهبود برنامه را ندارید',
            style: AdminText.ts(13, FontWeight.w700, AdminTokens.muted),
          ),
        ),
      );
    }

    final bottlenecks = _result?.bottlenecks ?? const <String, dynamic>{};
    final suggestions = _result?.suggestions ?? const <PlanningSuggestionData>[];
    final heatProviders = _asMapList(bottlenecks['heat_providers']);
    final heatGroups = _asMapList(bottlenecks['heat_resource_groups']);
    final providerLoad = _asMapList(bottlenecks['provider_load']);
    // Fallback: if heat missing, synthesize light strip from time_windows.
    final heatFallback = heatProviders.isEmpty && heatGroups.isEmpty
        ? _asMapList(bottlenecks['time_windows'])
        : const <Map<String, dynamic>>[];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.embedded)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'پیشنهادهای بهبود چینش',
                      style: AdminText.ts(
                        15,
                        FontWeight.w800,
                        AdminTokens.ink,
                      ),
                    ),
                  ),
                  KitSecondaryButton(
                    label: 'بروزرسانی',
                    icon: Icons.refresh_rounded,
                    onPressed: _loading ? null : () => _load(refresh: true),
                  ),
                ],
              ),
            ),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              decoration: BoxDecoration(
                color: AdminTokens.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AdminTokens.red.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _error!,
                    style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.red),
                  ),
                  if (_errorId != null && _errorId!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'شناسه خطا: $_errorId',
                      style: AdminText.ts(
                        11,
                        FontWeight.w600,
                        AdminTokens.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: KitSecondaryButton(
                      label: 'تلاش دوباره',
                      icon: Icons.refresh_rounded,
                      onPressed: _loading ? null : () => _load(refresh: true),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (_loading && _result == null)
            const Expanded(
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_error != null && _result == null)
            const Expanded(child: SizedBox.shrink())
          else
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _HeatSection(
                    mode: _heatMode,
                    onMode: (m) => setState(() => _heatMode = m),
                    providers: heatProviders,
                    groups: heatGroups,
                    fallbackWindows: heatFallback,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'پیشنهادها',
                    style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                  ),
                  const SizedBox(height: 8),
                  if (suggestions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AdminTokens.hoverPale,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminTokens.border),
                      ),
                      child: Text(
                        (_result?.emptyReason.trim().isNotEmpty == true)
                            ? _result!.emptyReason
                            : 'پیشنهادی یافت نشد',
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    )
                  else
                    for (final s in suggestions) ...[
                      _SuggestionCard(
                        suggestion: s,
                        onPreview: () => _preview(s),
                        onApply: s.isProposed ? () => _apply(s) : null,
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 16),
                  _ConsultantsSection(rows: providerLoad),
                  const SizedBox(height: 12),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

List<Map<String, dynamic>> _asMapList(dynamic raw) {
  if (raw is! List) return const [];
  return [
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

int _asInt(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String _asStr(dynamic v, [String fallback = '']) {
  final t = v?.toString();
  if (t == null || t.isEmpty) return fallback;
  return t;
}

List<String> _changeLines(PlanningSuggestionData s) {
  final p = s.payload;
  final lines = <String>[];
  switch (s.changeType) {
    case 'add_shift':
      lines.add(
        'افزودن شیفت ${_weekdayLabel(p['weekday'])} '
        '${_faTime(p['start_time'])}–${_faTime(p['end_time'])} '
        'برای ${_providerHint(p)}',
      );
    case 'extend_shift':
      lines.add(
        'تمدید شیفت ${_weekdayLabel(p['weekday'])} به '
        '${_faTime(p['start_time'])}–${_faTime(p['end_time'])} '
        'برای ${_providerHint(p)}',
      );
    case 'move_shift':
      lines.add(
        'جابجایی شیفت ${_weekdayLabel(p['weekday'])} '
        'به ${_faTime(p['start_time'])}–${_faTime(p['end_time'])}',
      );
    case 'add_resource_to_group':
      lines.add(
        'افزودن منبع «${_asStr(p['resource_name'], 'منبع')}» '
        'به گروه «${_asStr(p['group_name'], 'گروه')}»',
      );
    case 'enable_online':
      lines.add('فعال‌سازی حالت آنلاین برای درخواست برنامه‌ریزی');
    case 'widen_window':
      lines.add('گسترش بازهٔ زمانی ترجیحی مراجع');
    case 'assign_alt_provider':
      lines.add('تخصیص مشاور جایگزین به درخواست');
    case 'rebalance':
      final n = (p['planning_request_ids'] is List)
          ? (p['planning_request_ids'] as List).length
          : 0;
      lines.add(
        'برداشتن ترجیح مشاور از ${studioFaNum(n)} درخواست چیده‌نشده '
        'برای تعادل بار',
      );
    case 'reduce_fragmentation':
      lines.add(
        'فشرده‌سازی شیفت ${_providerHint(p)} از '
        '${_faTime(p['previous_start_time'])}–${_faTime(p['previous_end_time'])} '
        'به ${_faTime(p['start_time'])}–${_faTime(p['end_time'])}',
      );
    default:
      lines.add('اعمال تغییر «${s.changeType}»');
  }
  if (s.placedDelta != 0) {
    lines.add(
      'تأثیر شبیه‌سازی: ${s.placedDelta > 0 ? '+' : ''}'
      '${studioFaNum(s.placedDelta)} چیده‌شده '
      '(${studioFaNum(s.placedBefore)} → ${studioFaNum(s.placedAfter)})',
    );
  }
  if (s.utilizationBefore != s.utilizationAfter) {
    lines.add(
      'استفاده ظرفیت: ${studioFaNum(s.utilizationBefore.round())}٪ → '
      '${studioFaNum(s.utilizationAfter.round())}٪',
    );
  }
  return lines;
}

String _weekdayLabel(dynamic weekday) {
  final i = _asInt(weekday, -1);
  if (i < 0 || i > 6) return 'روز';
  return _weekdayFa[i];
}

String _faTime(dynamic raw) {
  final t = _asStr(raw);
  if (t.isEmpty) return '—';
  final parts = t.split(':');
  if (parts.length < 2) {
    final n = int.tryParse(t);
    return n == null ? t : studioFaNum(n);
  }
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  return '${studioFaNum(h).padLeft(2, '۰')}:'
      '${studioFaNum(m).padLeft(2, '۰')}';
}

String _providerHint(Map<String, dynamic> p) {
  final id = _asInt(p['provider_id']);
  if (id <= 0) return 'مشاور';
  return 'مشاور ${studioFaNum(id)}';
}

// ---------------------------------------------------------------------------
// Heat strip
// ---------------------------------------------------------------------------

class _HeatSection extends StatelessWidget {
  const _HeatSection({
    required this.mode,
    required this.onMode,
    required this.providers,
    required this.groups,
    required this.fallbackWindows,
  });

  final int mode;
  final ValueChanged<int> onMode;
  final List<Map<String, dynamic>> providers;
  final List<Map<String, dynamic>> groups;
  final List<Map<String, dynamic>> fallbackWindows;

  @override
  Widget build(BuildContext context) {
    final rows = mode == 0 ? providers : groups;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'نوار حرارت گلوگاه',
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              _SegChip(
                label: 'مشاوران',
                active: mode == 0,
                onTap: () => onMode(0),
              ),
              const SizedBox(width: 6),
              _SegChip(
                label: 'گروه منابع',
                active: mode == 1,
                onTap: () => onMode(1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty && fallbackWindows.isEmpty)
            Text(
              'برای این بازه نوار حرارت خالی است — دادهٔ شیفت/جلسه نیست',
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            )
          else if (rows.isEmpty)
            _FallbackHeatStrip(windows: fallbackWindows)
          else
            for (final row in rows.take(6)) ...[
              _HeatStripRow(
                label: mode == 0
                    ? _asStr(row['label'], 'مشاور')
                    : _asStr(row['name'], 'گروه'),
                cells: _asMapList(row['cells']),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'راهنما',
                style: AdminText.ts(10.5, FontWeight.w700, AdminTokens.muted),
              ),
              const SizedBox(width: 8),
              Text(
                'کم',
                style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
              ),
              const SizedBox(width: 6),
              for (final u in [0, 10, 35, 60, 85, 100]) ...[
                Container(
                  width: 18,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: _heatColor(u),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: AdminTokens.border.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Text(
                'زیاد',
                style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegChip extends StatelessWidget {
  const _SegChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AdminTokens.bluePale : AdminTokens.hoverPale,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: AdminText.ts(
              11.5,
              FontWeight.w700,
              active ? AdminTokens.blue : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}

Color _heatColor(int util) {
  if (util >= 90) return AdminTokens.red.withValues(alpha: 0.85);
  if (util >= 70) return AdminTokens.orange.withValues(alpha: 0.8);
  if (util >= 40) return AdminTokens.blue.withValues(alpha: 0.55);
  if (util > 0) return AdminTokens.green.withValues(alpha: 0.45);
  return AdminTokens.border;
}

class _HeatStripRow extends StatelessWidget {
  const _HeatStripRow({required this.label, required this.cells});

  final String label;
  final List<Map<String, dynamic>> cells;

  @override
  Widget build(BuildContext context) {
    // Group by date for a compact day×hour strip.
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final c in cells) {
      final d = _asStr(c['date']);
      if (d.isEmpty) continue;
      byDay.putIfAbsent(d, () => []).add(c);
    }
    final days = byDay.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(12, FontWeight.w700, AdminTokens.ink),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final day in days) ...[
                _DayHeatBlock(
                  dateIso: day,
                  cells: byDay[day]!,
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DayHeatBlock extends StatelessWidget {
  const _DayHeatBlock({required this.dateIso, required this.cells});

  final String dateIso;
  final List<Map<String, dynamic>> cells;

  @override
  Widget build(BuildContext context) {
    final byHour = <int, int>{};
    for (final c in cells) {
      byHour[_asInt(c['hour'])] = _asInt(c['utilization_percent']);
    }
    final hours = byHour.keys.toList()..sort();
    final dt = DateHelper.parseApi(dateIso)?.toLocal();
    final short = dt == null
        ? '—'
        : _satFirstWeekdays[_dartWeekdayToSatIndex(dt.weekday)];

    return Column(
      children: [
        Text(
          short,
          style: AdminText.ts(10, FontWeight.w700, AdminTokens.muted),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            for (final h
                in (hours.isEmpty ? List.generate(8, (i) => 9 + i) : hours))
              Tooltip(
                message:
                    '${studioFaNum(h)}:۰۰ · ${studioFaNum(byHour[h] ?? 0)}٪',
                child: Container(
                  width: 12,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: _heatColor(byHour[h] ?? 0),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: AdminTokens.border.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Dart weekday Mon=1..Sun=7 → Sat-first index (شنبه=0 … جمعه=6).
int _dartWeekdayToSatIndex(int weekday) {
  if (weekday == 6) return 0;
  if (weekday == 7) return 1;
  return weekday + 1;
}

class _FallbackHeatStrip extends StatelessWidget {
  const _FallbackHeatStrip({required this.windows});

  final List<Map<String, dynamic>> windows;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final w in windows.take(24))
          Tooltip(
            message:
                '${_asStr(w['date'])} ${studioFaNum(_asInt(w['hour']))}:۰۰',
            child: Container(
              width: 16,
              height: 22,
              decoration: BoxDecoration(
                color: _heatColor(_asInt(w['utilization_percent'])),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Suggestion cards
// ---------------------------------------------------------------------------

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.onPreview,
    required this.onApply,
  });

  final PlanningSuggestionData suggestion;
  final VoidCallback onPreview;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final icon = switch (suggestion.target) {
      PlanningSuggestionTarget.provider => Icons.psychology_alt_outlined,
      PlanningSuggestionTarget.resource => Icons.meeting_room_outlined,
      PlanningSuggestionTarget.client => Icons.person_outline_rounded,
    };
    final tint = switch (suggestion.target) {
      PlanningSuggestionTarget.provider => AdminTokens.blue,
      PlanningSuggestionTarget.resource => AdminTokens.teal,
      PlanningSuggestionTarget.client => AdminTokens.purple,
    };
    final typeLabel = switch (suggestion.target) {
      PlanningSuggestionTarget.provider => 'مشاور',
      PlanningSuggestionTarget.resource => 'منبع',
      PlanningSuggestionTarget.client => 'مراجع',
    };

    final chips = <String>[];
    if (suggestion.placedDelta != 0) {
      chips.add(
        '${suggestion.placedDelta > 0 ? '+' : ''}'
        '${studioFaNum(suggestion.placedDelta)} چیده‌شده',
      );
    }
    if (suggestion.utilizationBefore != suggestion.utilizationAfter) {
      final utilLabel =
          suggestion.target == PlanningSuggestionTarget.resource
              ? 'استفاده اتاق‌ها'
              : 'استفاده ظرفیت';
      chips.add(
        '$utilLabel ${studioFaNum(suggestion.utilizationBefore.round())}٪'
        ' → ${studioFaNum(suggestion.utilizationAfter.round())}٪',
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      typeLabel,
                      style: AdminText.ts(11, FontWeight.w700, tint),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      suggestion.explanationFa,
                      style: AdminText.ts(
                        13,
                        FontWeight.w700,
                        AdminTokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTokens.greenPale,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AdminTokens.green.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      c,
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w700,
                        AdminTokens.green,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              KitSecondaryButton(
                label: 'پیش‌نمایش',
                icon: Icons.preview_outlined,
                width: 0,
                height: 40,
                fontSize: 12.5,
                onPressed: onPreview,
              ),
              const SizedBox(width: 8),
              if (onApply != null)
                KitPrimaryButton(
                  label: 'اعمال',
                  icon: Icons.check_rounded,
                  width: 0,
                  height: 40,
                  fontSize: 12.5,
                  onPressed: onApply,
                )
              else
                Text(
                  'اعمال‌شده (در انتظار تأیید)',
                  style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Consultants section
// ---------------------------------------------------------------------------

class _ConsultantsSection extends StatelessWidget {
  const _ConsultantsSection({required this.rows});

  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'برای مشاوران',
            style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'تعادل بار، فاصله‌های خالی و روزهای پرتراکم',
            style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text(
              'داده‌ای برای بار مشاوران نیست',
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            )
          else
            for (final row in rows) ...[
              _ProviderLoadRow(row: row),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _ProviderLoadRow extends StatelessWidget {
  const _ProviderLoadRow({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final util = _asInt(row['utilization_percent']);
    final gaps = _asInt(row['gap_minutes_total']);
    final gapCount = _asInt(row['gap_count']);
    final sessions = _asInt(row['session_count']);
    final hoursRaw = row['placed_hours'];
    final hoursNum = hoursRaw is num
        ? hoursRaw.toDouble()
        : _asInt(row['placed_minutes']) / 60.0;
    final hoursLabel = studioFaNum(
      hoursNum == hoursNum.roundToDouble()
          ? hoursNum.toInt()
          : double.parse(hoursNum.toStringAsFixed(1)),
    );
    final busiest = _asStr(row['busiest_day']);
    final hot = row['overloaded_days'] ?? row['hot_days'];
    final hotDays = hot is List
        ? [for (final d in hot) _asStr(d)].where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final barColor = util >= 90
        ? AdminTokens.red
        : util >= 70
            ? AdminTokens.orange
            : AdminTokens.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _asStr(row['label'], 'مشاور'),
                style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
              ),
            ),
            Text(
              '${studioFaNum(util)}٪',
              style: AdminText.ts(12.5, FontWeight.w800, barColor),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (util.clamp(0, 100)) / 100.0,
            minHeight: 8,
            backgroundColor: AdminTokens.hoverPale,
            color: barColor,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'جلسات: ${studioFaNum(sessions)} · ساعت: $hoursLabel',
              style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
            ),
            if (gapCount > 0)
              Text(
                'فاصله خالی: ${studioFaNum(gapCount)} مورد · ${studioFaNum(gaps)} دقیقه',
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
              ),
            if (busiest.isNotEmpty)
              Text(
                'پررفت‌وآمدترین روز: ${_faDateShort(busiest)}'
                '${_asInt(row['busiest_day_sessions']) > 0 ? ' (${studioFaNum(_asInt(row['busiest_day_sessions']))} جلسه)' : ''}',
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.blue),
              )
            else if (hotDays.isNotEmpty)
              Text(
                'روز پرتراکم: ${hotDays.take(3).map(_faDateShort).join('، ')}',
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.orange),
              ),
          ],
        ),
      ],
    );
  }
}

String _faDateShort(String iso) {
  final dt = DateHelper.parseApi(iso)?.toLocal();
  if (dt == null) return iso;
  return DateHelper.toPersianDateShort(dt);
}

// ---------------------------------------------------------------------------
// Preview body
// ---------------------------------------------------------------------------

class _PreviewDiffBody extends StatelessWidget {
  const _PreviewDiffBody({required this.suggestion});

  final PlanningSuggestionData suggestion;

  @override
  Widget build(BuildContext context) {
    final diff = suggestion.placementDiff;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _miniChip(
                  'چیده',
                  '${studioFaNum(suggestion.placedBefore)} → ${studioFaNum(suggestion.placedAfter)}',
                  AdminTokens.green,
                ),
                _miniChip(
                  'استفاده',
                  '${studioFaNum(suggestion.utilizationBefore.round())}٪ → '
                      '${studioFaNum(suggestion.utilizationAfter.round())}٪',
                  AdminTokens.blue,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'تفاوت شبکهٔ شبیه‌سازی‌شده',
              style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: diff.isEmpty
                  ? Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AdminTokens.hoverPale,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AdminTokens.border),
                      ),
                      child: Text(
                        'تغییر مکانی جلسه‌ای در شبیه‌سازی ثبت نشده؛ '
                        'اثر عمدتاً روی ظرفیت است.',
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: diff.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final row = diff[i];
                        final kind = _asStr(row['kind'], 'moved');
                        final before = row['before'] is Map
                            ? Map<String, dynamic>.from(row['before'] as Map)
                            : null;
                        final after = row['after'] is Map
                            ? Map<String, dynamic>.from(row['after'] as Map)
                            : null;
                        final color = switch (kind) {
                          'added' => AdminTokens.green,
                          'removed' => AdminTokens.red,
                          _ => AdminTokens.blue,
                        };
                        final kindFa = switch (kind) {
                          'added' => 'افزوده',
                          'removed' => 'حذف',
                          _ => 'جابجا',
                        };
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: color.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                kindFa,
                                style: AdminText.ts(
                                  11.5,
                                  FontWeight.w800,
                                  color,
                                ),
                              ),
                              if (before != null)
                                Text(
                                  'قبل: ${_slotLabel(before)}',
                                  style: AdminText.ts(
                                    12,
                                    FontWeight.w600,
                                    AdminTokens.muted,
                                  ),
                                ),
                              if (after != null)
                                Text(
                                  'بعد: ${_slotLabel(after)}',
                                  style: AdminText.ts(
                                    12,
                                    FontWeight.w700,
                                    AdminTokens.ink,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$label $value',
        style: AdminText.ts(12, FontWeight.w700, color),
      ),
    );
  }

  String _slotLabel(Map<String, dynamic> slot) {
    final start = _asStr(slot['start_at']);
    final end = _asStr(slot['end_at']);
    final pid = _asInt(slot['provider_id']);
    final startFa = start.isEmpty ? '—' : _isoLocalFa(start);
    final endFa = end.isEmpty ? '' : _isoLocalFa(end, timeOnly: true);
    final provider = pid > 0 ? ' · مشاور ${studioFaNum(pid)}' : '';
    return '$startFa${endFa.isEmpty ? '' : '–$endFa'}$provider';
  }

  String _isoLocalFa(String iso, {bool timeOnly = false}) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final hm =
        '${studioFaNum(dt.hour).padLeft(2, '۰')}:${studioFaNum(dt.minute).padLeft(2, '۰')}';
    if (timeOnly) return hm;
    return '${DateHelper.toPersianDateShort(dt)} $hm';
  }
}
