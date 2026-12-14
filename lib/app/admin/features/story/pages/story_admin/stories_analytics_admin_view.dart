// lib/app/pages/story_admin/stories_analytics_admin_view.dart
//
// «تحلیل استوری‌ها» — شش شاخص کلیدی، صدرجدول بازدید و یک ردیف برای هر استوری
// در پنجرهٔ زمانی انتخابی. سوار بر Admin UI Kit (KPI + Table) و همان دیالوگ
// تحلیلیِ صفحهٔ مدیریت استوری‌ها.
//
// دو قرارداد:
// • هیچ عددی در کلاینت حساب نمی‌شود؛ نرخ‌ها همان درصدِ سرورند و فقط نوار
//   بصری از همان درصد کشیده می‌شود.
// • ردیف تحلیلی تنها کد وضعیت/قلمرو را می‌دهد، پس برچسب فارسی از واژگان
//   سرور (`meta/statuses` و `meta/scopes`) خوانده می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_admin/story_admin_dialogs.dart';

class StoriesAnalyticsAdminView extends StatefulWidget {
  const StoriesAnalyticsAdminView({super.key});

  @override
  State<StoriesAnalyticsAdminView> createState() =>
      _StoriesAnalyticsAdminViewState();
}

class _StoriesAnalyticsAdminViewState extends State<StoriesAnalyticsAdminView> {
  final StoryApiService _api = StoryApiService();

  StoryScope _scope = StoryScope.none;
  StoryMeta? _meta;
  StoryAnalyticsOverview? _overview;
  List<StoryAnalyticsRow> _rows = const [];
  int _days = 30;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final center = context.read<CenterProvider>();
    _scope = StoryScope(centerId: center.centerId, regionId: center.regionId);
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final meta = _meta ?? await _api.meta(_scope);
      if (!meta.analytics.canView) {
        if (!mounted) return;
        setState(() {
          _meta = meta;
          _overview = null;
          _rows = const [];
          _loading = false;
          _error = 'برای این حساب اجازهٔ مشاهدهٔ تحلیل باز نیست.';
        });
        return;
      }
      final overview = await _api.overview(scope: _scope, days: _days);
      final rows = await _api.analyticsRollup(scope: _scope, days: _days);
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _overview = overview;
        _rows = rows;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'خطای ارتباط با سرور';
      });
    }
  }

  Future<void> _open(StoryAnalyticsRow row) async {
    final meta = _meta;
    if (meta == null) return;
    await showStoryAnalyticsDialog(
      context,
      api: _api,
      scope: _scope,
      meta: meta,
      storyId: row.storyId,
      title: row.title,
    );
  }

  AdminKpiData _kpi(
    String label,
    num? value,
    IconData icon,
    KpiTone tone, {
    bool percent = false,
    String? note,
  }) => AdminKpiData(
    label: label,
    value: percent
        ? '${CommerceFormat.qty(value)}٪'
        : CommerceFormat.qty(value),
    icon: icon,
    tone: tone,
    note: note,
  );

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    final overview = _overview;
    final top = overview?.topStories ?? const <StoryLeaderboardRow>[];
    final windowNote = 'آخرین ${CommerceFormat.qty(_days)} روز';
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'داده‌ای در این بازه نیست',
      emptySubtitle: 'پنجرهٔ زمانی را بزرگ‌تر کنید',
      kpis: [
        _kpi(
          'استوری‌ها',
          overview?.stories,
          Icons.article_outlined,
          KpiTone.blue,
          note: windowNote,
        ),
        _kpi('رسش', overview?.reach, Icons.groups_outlined, KpiTone.teal),
        _kpi(
          'بازدید',
          overview?.views,
          Icons.remove_red_eye_outlined,
          KpiTone.purple,
        ),
        _kpi(
          'تکمیل',
          overview?.completions,
          Icons.task_alt_rounded,
          KpiTone.green,
        ),
        _kpi(
          'نرخ تکمیل',
          overview?.completionRate,
          Icons.percent_rounded,
          KpiTone.orange,
          percent: true,
        ),
        _kpi(
          'کلیک فراخوان',
          overview?.ctaClicks,
          Icons.touch_app_outlined,
          KpiTone.pink,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final window = SizedBox(
            width: 170,
            child: AdminDropdown<int>(
              value: _days,
              items: [
                for (final days in kStoryAnalyticsWindows)
                  (days, 'آخرین ${CommerceFormat.qty(days)} روز'),
              ],
              onChanged: (v) {
                setState(() => _days = v ?? _days);
                unawaited(_load());
              },
            ),
          );
          final refresh = AdminButton(
            label: 'تازه‌سازی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [window, refresh]
                : [window, const Spacer(), refresh],
          );
        },
      ),
      child: meta == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (top.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'پردیدارترین در این بازه',
                      style: AdminText.header,
                    ),
                  ),
                  SizedBox(
                    height: 190,
                    child: AdminTableBox(
                      minRowWidth: 620,
                      columns: const [
                        AdminColumn('عنوان', flex: 5),
                        AdminColumn(
                          'بازدید',
                          flex: 2,
                          alignment: AlignmentDirectional.centerEnd,
                        ),
                        AdminColumn(
                          'بیننده',
                          flex: 2,
                          alignment: AlignmentDirectional.centerEnd,
                        ),
                      ],
                      rows: [
                        for (final entry in top)
                          AdminRowData(
                            dense: true,
                            onTap: () => _openById(entry.storyId, entry.title),
                            mobile: [
                              AdminMobileField('عنوان', entry.title),
                              AdminMobileField(
                                'بازدید',
                                CommerceFormat.qty(entry.views),
                              ),
                            ],
                            cells: [
                              Text(
                                entry.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: adminCellStyle(bold: true),
                              ),
                              _numCell(entry.views, bold: true),
                              _numCell(entry.viewers),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Expanded(
                  child: AdminTableBox(
                    minRowWidth: 1360,
                    columns: const [
                      AdminColumn('عنوان', flex: 4),
                      AdminColumn(
                        'وضعیت',
                        flex: 2,
                        alignment: AlignmentDirectional.center,
                      ),
                      AdminColumn('قلمرو', flex: 2),
                      AdminColumn(
                        'رسش',
                        flex: 1,
                        alignment: AlignmentDirectional.centerEnd,
                      ),
                      AdminColumn(
                        'بازدید',
                        flex: 1,
                        alignment: AlignmentDirectional.centerEnd,
                      ),
                      AdminColumn(
                        'تکمیل',
                        flex: 1,
                        alignment: AlignmentDirectional.centerEnd,
                      ),
                      AdminColumn(
                        'کلیک',
                        flex: 1,
                        alignment: AlignmentDirectional.centerEnd,
                      ),
                      AdminColumn(
                        'نرخ تکمیل',
                        flex: 3,
                        alignment: AlignmentDirectional.centerEnd,
                      ),
                    ],
                    rows: [
                      for (final row in _rows)
                        AdminRowData(
                          onTap: () => _open(row),
                          mobile: [
                            AdminMobileField('عنوان', row.title),
                            AdminMobileField(
                              'وضعیت',
                              CommerceStatusBadge(
                                status: row.effectiveStatus,
                                label: meta.labelFor(meta.statuses, row.status),
                              ),
                            ),
                            AdminMobileField(
                              'بازدید',
                              CommerceFormat.qty(row.views),
                            ),
                            AdminMobileField(
                              'نرخ تکمیل',
                              '${CommerceFormat.qty(row.completionRate)}٪',
                            ),
                          ],
                          cells: [
                            Text(
                              row.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: adminCellStyle(bold: true),
                            ),
                            CommerceStatusBadge(
                              status: row.effectiveStatus,
                              label: meta.labelFor(meta.statuses, row.status),
                            ),
                            Text(
                              meta.labelFor(meta.scopes, row.scope),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: adminCellStyle(),
                            ),
                            _numCell(row.reach),
                            _numCell(row.views, bold: true),
                            _numCell(row.completions),
                            _numCell(row.ctaClicks),
                            _rateCell(row.completionRate),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _openById(int storyId, String title) async {
    final meta = _meta;
    if (meta == null) return;
    await showStoryAnalyticsDialog(
      context,
      api: _api,
      scope: _scope,
      meta: meta,
      storyId: storyId,
      title: title,
    );
  }

  Widget _numCell(num value, {bool bold = false}) => Text(
    CommerceFormat.qty(value),
    textAlign: TextAlign.end,
    style: adminCellStyle(bold: bold),
  );

  /// نوار + عدد. طول نوار از همان درصدِ سرور می‌آید (۰..۱۰۰ → ۰..۱) و هیچ
  /// شمارشی دوباره در کلاینت انجام نمی‌شود.
  Widget _rateCell(double rate) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 8,
              child: LinearProgressIndicator(
                value: (rate / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AdminTokens.border,
                color: AdminTokens.blue,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 56,
          child: Text(
            '${CommerceFormat.qty(rate)}٪',
            textAlign: TextAlign.end,
            style: adminCellStyle(bold: true),
          ),
        ),
      ],
    );
  }
}
