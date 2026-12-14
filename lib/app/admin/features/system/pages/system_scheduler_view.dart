// Admin · زمان‌بند سیستم + شیفت متخصصان — KPI + فیلتر + جدول Admin Kit.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/provider_shifts_panel.dart';

class SystemSchedulerView extends StatefulWidget {
  const SystemSchedulerView({super.key});

  @override
  State<SystemSchedulerView> createState() => _SystemSchedulerViewState();
}

class _SystemSchedulerViewState extends State<SystemSchedulerView> {
  final _service = SystemCoreService();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  String _error = '';
  List<SchedulerJobModel> _jobs = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  String _statusFilter = 'همه';
  int _section = 0; // 0 = system jobs, 1 = provider shifts

  bool get _viewerIsManager {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.isSuperuser == true) return true;
    return auth.roles.any((role) => role.code == 'manager');
  }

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
    if (!_viewerIsManager) {
      setState(() {
        _loading = false;
        _error = '';
        _jobs = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await _service.getSchedulerJobs(page: _page);
      if (!mounted) return;
      if (result['success'] == true) {
        final raw = (result['results'] as List? ?? [])
            .whereType<Map>()
            .map((e) => SchedulerJobModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        setState(() {
          _jobs = raw;
          _total = (result['count'] as num?)?.toInt() ?? raw.length;
          _pages = (result['totalPages'] as num?)?.toInt() ?? 1;
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
          _error = '${result['error'] ?? 'خطا در دریافت کارها'}';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت زمان‌بند';
      });
    }
  }

  List<SchedulerJobModel> get _filtered {
    final q = _searchCtrl.text.trim();
    return _jobs.where((j) {
      if (_statusFilter != 'همه' && j.statusDisplay != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return j.jobTypeDisplay.contains(q) ||
          j.statusDisplay.contains(q) ||
          j.priorityDisplay.contains(q);
    }).toList();
  }

  String _jalali(String raw) {
    final dt = DateHelper.parseApi(raw);
    if (dt == null) return raw.isEmpty ? '—' : raw;
    return CommerceFormat.dateTime(dt);
  }

  (Color, Color) _statusColors(String label) {
    final s = label.toLowerCase();
    if (s.contains('موفق') || s.contains('done') || s.contains('success')) {
      return (AdminTokens.greenPale, AdminTokens.green);
    }
    if (s.contains('انتظار') || s.contains('pending') || s.contains('queued')) {
      return (AdminTokens.bluePale, AdminTokens.blue);
    }
    if (s.contains('اجرا') || s.contains('running')) {
      return (AdminTokens.orangePale, AdminTokens.orange);
    }
    if (s.contains('خطا') || s.contains('fail') || s.contains('لغو')) {
      return (AdminTokens.redPale, AdminTokens.red);
    }
    return (AdminTokens.border, AdminTokens.muted);
  }

  Future<void> _retry(SchedulerJobModel job) async {
    final r = await showAdminConfirm(
      context,
      title: 'تلاش مجدد',
      message: 'کار «${job.jobTypeDisplay}» دوباره در صف اجرا قرار گیرد؟',
      confirmLabel: 'تلاش مجدد',
      icon: Icons.refresh_rounded,
    );
    if (!r.confirmed) return;
    final res = await _service.retryJob(job.id);
    if (!mounted) return;
    if (res['success'] == true) {
      ToastService().showSuccess(context, 'در صف تلاش مجدد قرار گرفت');
      await _load();
    } else {
      ToastService().showError(context, '${res['error'] ?? 'ناموفق'}');
    }
  }

  Future<void> _cancel(SchedulerJobModel job) async {
    final r = await showAdminConfirm(
      context,
      title: 'لغو کار',
      message: 'کار «${job.jobTypeDisplay}» لغو شود؟',
      confirmLabel: 'لغو',
      danger: true,
      icon: Icons.cancel_outlined,
    );
    if (!r.confirmed) return;
    final res = await _service.cancelJob(job.id);
    if (!mounted) return;
    if (res['success'] == true) {
      ToastService().showSuccess(context, 'کار لغو شد');
      await _load();
    } else {
      ToastService().showError(context, '${res['error'] ?? 'ناموفق'}');
    }
  }

  Future<void> _executeAll() async {
    final r = await showAdminConfirm(
      context,
      title: 'اجرای فوری صف',
      message: 'همهٔ کارهای در انتظار همین حالا اجرا شوند؟',
      confirmLabel: 'اجرا کن',
      icon: Icons.play_arrow_rounded,
    );
    if (!r.confirmed) return;
    final res = await _service.executeAllPendingJobs();
    if (!mounted) return;
    if (res['success'] == true) {
      ToastService().showSuccess(context, 'اجرای صف آغاز شد');
      await _load();
    } else {
      ToastService().showError(context, '${res['error'] ?? 'ناموفق'}');
    }
  }

  Future<void> _showJobDetails(SchedulerJobModel job) async {
    await showAdminDialog<void>(
      context,
      title: job.jobTypeDisplay.isEmpty ? 'جزئیات کار' : job.jobTypeDisplay,
      subtitle: 'وضعیت: ${job.statusDisplay} · اولویت: ${job.priorityDisplay}',
      icon: Icons.schedule_outlined,
      width: 560,
      height: 420,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _detailRow('زمان اجرا', _jalali(job.executeAt)),
            _detailRow(
              'زمان انجام',
              job.executedAt == null || job.executedAt!.isEmpty
                  ? '—'
                  : _jalali(job.executedAt!),
            ),
            _detailRow('تلاش', '${job.retryCount} از ${job.maxRetries}'),
            _detailRow('ایجاد', _jalali(job.createdAt)),
            if (job.lastError != null && job.lastError!.trim().isNotEmpty)
              _detailRow('آخرین خطا', job.lastError!),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AdminText.headerHelp),
          const SizedBox(height: 4),
          Text(value, style: adminCellStyle(bold: true)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_viewerIsManager) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ زمان‌بند را ندارید.')),
      );
    }

    if (_section == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('کارهای سیستم'),
                  selected: false,
                  onSelected: (_) => setState(() => _section = 0),
                ),
                ChoiceChip(
                  label: const Text('شیفت متخصصان'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
          const Expanded(child: ProviderShiftsPanel()),
        ],
      );
    }

    final rows = _filtered;
    final pending = _jobs
        .where((j) =>
            j.statusDisplay.contains('انتظار') ||
            j.statusDisplay.toLowerCase().contains('pending'))
        .length;
    final failed = _jobs
        .where((j) =>
            j.statusDisplay.contains('خطا') ||
            j.statusDisplay.toLowerCase().contains('fail'))
        .length;
    final done = _jobs
        .where((j) =>
            j.statusDisplay.contains('موفق') ||
            j.statusDisplay.toLowerCase().contains('done') ||
            j.statusDisplay.toLowerCase().contains('success'))
        .length;

    final statusOptions = <String>{
      'همه',
      for (final j in _jobs)
        if (j.statusDisplay.isNotEmpty) j.statusDisplay,
    }.toList();

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'کاری در صف نیست',
      emptySubtitle: 'هنوز کاری برای زمان‌بند ثبت نشده است',
      kpis: [
        AdminKpiData(
          label: 'کل کارها',
          value: CommerceFormat.qty(_total),
          icon: Icons.schedule_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'موفق',
          value: CommerceFormat.qty(done),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'ناموفق',
          value: CommerceFormat.qty(failed),
          icon: Icons.error_outline,
          tone: KpiTone.red,
        ),
      ],
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('کارهای سیستم'),
                selected: true,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('شیفت متخصصان'),
                selected: false,
                onSelected: (_) => setState(() => _section = 1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AdminFilterBar(
            narrow: true,
            children: [
              AdminSearchField(
                controller: _searchCtrl,
                hint: 'جستجو بر اساس نوع یا وضعیت…',
                onChanged: (_) => setState(() {}),
                width: 280,
              ),
              SizedBox(
                width: 160,
                child: AdminDropdown<String>(
                  value: statusOptions.contains(_statusFilter)
                      ? _statusFilter
                      : 'همه',
                  items: [
                    for (final s in statusOptions)
                      (s, s == 'همه' ? 'همه وضعیت‌ها' : s),
                  ],
                  onChanged: (v) =>
                      setState(() => _statusFilter = v ?? 'همه'),
                ),
              ),
              AdminButton(
                label: 'پاک کردن',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: () => setState(() {
                  _searchCtrl.clear();
                  _statusFilter = 'همه';
                }),
              ),
              AdminButton(
                label: 'اجرای صف',
                icon: Icons.play_arrow_rounded,
                onPressed: _executeAll,
              ),
            ],
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: AdminTableBox(
              columns: const [
                AdminColumn('نوع کار', flex: 2),
                AdminColumn('وضعیت', flex: 1),
                AdminColumn('اولویت', flex: 1),
                AdminColumn('زمان اجرا', flex: 2),
                AdminColumn('تلاش', flex: 1),
                AdminColumn(
                  'عملیات',
                  flex: 1,
                  alignment: AlignmentDirectional.center,
                ),
              ],
              rows: [
                for (final job in rows)
                  AdminRowData(
                    mobile: [
                      AdminMobileField('نوع', job.jobTypeDisplay),
                      AdminMobileField('وضعیت', job.statusDisplay),
                      AdminMobileField('زمان', _jalali(job.executeAt)),
                      AdminMobileField(
                        'تلاش',
                        '${job.retryCount}/${job.maxRetries}',
                      ),
                    ],
                    cells: [
                      Text(
                        job.jobTypeDisplay.isEmpty ? '—' : job.jobTypeDisplay,
                        style: adminCellStyle(bold: true),
                      ),
                      Builder(
                        builder: (_) {
                          final (bg, fg) = _statusColors(job.statusDisplay);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              job.statusDisplay.isEmpty
                                  ? '—'
                                  : job.statusDisplay,
                              style: AdminText.ts(
                                AdminText.caption,
                                FontWeight.w600,
                                fg,
                              ),
                            ),
                          );
                        },
                      ),
                      Text(
                        job.priorityDisplay.isEmpty
                            ? '—'
                            : job.priorityDisplay,
                        style: adminCellStyle(),
                      ),
                      Text(_jalali(job.executeAt), style: adminCellStyle()),
                      Text(
                        '${job.retryCount}/${job.maxRetries}',
                        style: adminCellStyle(),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AdminRowActionIcon(
                            icon: Icons.visibility_outlined,
                            tooltip: 'جزئیات',
                            onTap: () => _showJobDetails(job),
                          ),
                          AdminRowActionIcon(
                            icon: Icons.refresh_rounded,
                            tooltip: 'تلاش مجدد',
                            onTap: () => _retry(job),
                          ),
                          AdminRowActionIcon(
                            icon: Icons.cancel_outlined,
                            tooltip: 'لغو',
                            onTap: () => _cancel(job),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (_pages > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AdminButton(
                  label: 'قبلی',
                  icon: Icons.chevron_right,
                  kind: AdminButtonKind.ghost,
                  onPressed: _page <= 1
                      ? null
                      : () {
                          setState(() => _page -= 1);
                          _load();
                        },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'صفحه ${CommerceFormat.qty(_page)} از ${CommerceFormat.qty(_pages)}',
                    style: adminCellStyle(),
                  ),
                ),
                AdminButton(
                  label: 'بعدی',
                  icon: Icons.chevron_left,
                  kind: AdminButtonKind.ghost,
                  onPressed: _page >= _pages
                      ? null
                      : () {
                          setState(() => _page += 1);
                          _load();
                        },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
