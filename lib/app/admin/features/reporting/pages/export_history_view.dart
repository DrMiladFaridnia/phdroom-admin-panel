import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:reporting/reporting.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class ExportHistoryView extends ConsumerStatefulWidget {
  const ExportHistoryView({super.key});

  @override
  ConsumerState<ExportHistoryView> createState() => _ExportHistoryViewState();
}

class _ExportHistoryViewState extends ConsumerState<ExportHistoryView> {
  bool _loading = true;
  String? _error;
  List<ReportRunData> _rows = const [];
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
    if (!ref.read(canViewReportingProvider)) {
      setState(() {
        _loading = false;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(reportingRepositoryProvider).listRuns(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت تاریخچه خروجی';
      });
    }
  }

  String _formatFa(String f) {
    switch (f) {
      case 'xlsx':
        return 'اکسل';
      case 'pdf':
        return 'پی‌دی‌اف';
      case 'preview':
        return 'پیش‌نمایش';
      case 'csv':
        return 'سی‌اس‌وی';
      case 'json':
        return 'داده';
      default:
        return 'سایر';
    }
  }

  String _statusFa(String s) {
    switch (s) {
      case 'succeeded':
        return 'موفق';
      case 'failed':
        return 'ناموفق';
      case 'running':
        return 'در حال اجرا';
      case 'queued':
        return 'در صف';
      default:
        return 'نامشخص';
    }
  }

  String _badge(String s) {
    switch (s) {
      case 'succeeded':
        return 'SUCCESSFUL';
      case 'failed':
        return 'FAILED';
      case 'running':
        return 'PROCESSING';
      default:
        return 'PENDING';
    }
  }

  String _faDate(String raw) =>
      CommerceFormat.dateTime(DateTime.tryParse(raw));

  List<ReportRunData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((r) {
      final title = r.definitionTitle.isEmpty ? 'گزارش' : r.definitionTitle;
      return title.contains(q) ||
          _formatFa(r.exportFormat).contains(q) ||
          _statusFa(r.status).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewReportingProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده گزارش را ندارید.')),
      );
    }
    final rows = _filtered;
    final ok = _rows.where((r) => r.isSucceeded).length;
    final failed = _rows.where((r) => r.isFailed).length;
    final waiting = _rows.length - ok - failed;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: ReportingStrings.emptyTitle,
      emptySubtitle: ReportingStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: ReportingStrings.runs,
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.history,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'موفق',
          value: CommerceFormat.qty(ok),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'ناموفق',
          value: CommerceFormat.qty(failed),
          icon: Icons.error_outline,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(waiting),
          icon: Icons.hourglass_empty,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی عنوان گزارش…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              _load();
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('قالب', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('تعداد', flex: 2),
          AdminColumn('تاریخ شمسی', flex: 3),
        ],
        rows: [
          for (final run in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'عنوان',
                  run.definitionTitle.isEmpty ? 'گزارش' : run.definitionTitle,
                ),
                AdminMobileField('قالب', _formatFa(run.exportFormat)),
                AdminMobileField('وضعیت', _statusFa(run.status)),
                AdminMobileField('تعداد', CommerceFormat.qty(run.rowCount)),
                AdminMobileField(
                  'تاریخ شمسی',
                  run.finishedAt.isNotEmpty
                      ? _faDate(run.finishedAt)
                      : _faDate(run.startedAt),
                ),
              ],
              cells: [
                Text(
                  run.definitionTitle.isEmpty ? 'گزارش' : run.definitionTitle,
                  style: adminCellStyle(bold: true),
                ),
                Text(_formatFa(run.exportFormat), style: adminCellStyle()),
                CommerceStatusBadge(
                  status: _badge(run.status),
                  label: _statusFa(run.status),
                ),
                Text(CommerceFormat.qty(run.rowCount), style: adminCellStyle()),
                Text(
                  run.finishedAt.isNotEmpty
                      ? _faDate(run.finishedAt)
                      : _faDate(run.startedAt),
                  style: adminCellStyle(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
