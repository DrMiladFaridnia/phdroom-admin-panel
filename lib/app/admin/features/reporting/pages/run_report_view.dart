import 'package:ai_gateway/ai_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:reporting/reporting.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class RunReportView extends ConsumerStatefulWidget {
  const RunReportView({super.key});

  @override
  ConsumerState<RunReportView> createState() => _RunReportViewState();
}

class _RunReportViewState extends ConsumerState<RunReportView> {
  bool _loading = true;
  bool _running = false;
  String? _error;
  List<ReportDefinitionData> _defs = const [];
  ReportRunData? _lastRun;
  bool _draftLoading = false;
  String _draftBody = '';
  int? _draftId;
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
        _defs = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final defs = await ref.read(reportingRepositoryProvider).listDefinitions(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _defs = defs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت تعاریف گزارش';
      });
    }
  }

  String _levelFa(String level) {
    switch (level) {
      case 'aggregate':
      case '':
        return 'تجمیعی';
      case 'detail':
      case 'row':
      case 'individual':
        return 'جزئی';
      case 'center':
        return 'مرکز';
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
      case 'pending':
        return 'در انتظار';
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

  String _faDateTime(String raw) =>
      CommerceFormat.dateTime(DateTime.tryParse(raw));

  String _summary(ReportRunData run) =>
      '${CommerceFormat.qty(run.rowCount)} ردیف · ${_statusFa(run.status)}';

  String _safeDraft(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '';
    if (t.startsWith('{') || t.startsWith('[')) return '';
    return t;
  }

  List<ReportDefinitionData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _defs;
    return _defs
        .where((d) => d.title.contains(q) || _levelFa(d.dataLevel).contains(q))
        .toList();
  }

  Future<void> _run(ReportDefinitionData def, {required String format}) async {
    if (!ref.read(canExportReportingProvider) && format != 'preview') {
      ToastService().showError(context, 'مجوز خروجی گزارش را ندارید.');
      return;
    }
    setState(() => _running = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final run = await ref.read(reportingRepositoryProvider).createRun(
            centerId: center.centerId,
            regionId: center.regionId,
            body: {
              'definition_id': def.id,
              'export_format': format,
              'filters': <String, dynamic>{},
            },
          );
      if (!mounted) return;
      setState(() {
        _lastRun = run;
        _running = false;
      });
      ToastService().showSuccess(
        context,
        format == 'preview' ? 'پیش‌نمایش آماده شد' : 'خروجی گزارش آماده شد',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _running = false);
      ToastService().showError(context, 'اجرای گزارش ناموفق بود');
    }
  }

  Future<void> _generateNarrative({int? definitionId}) async {
    setState(() => _draftLoading = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result = await ref
          .read(aiGatewayFeaturesRepositoryProvider)
          .createReportNarrative(
            definitionId: definitionId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _draftBody = _safeDraft(result.draft.body);
        _draftId = result.draft.id;
        _draftLoading = false;
      });
      ToastService().showSuccess(context, 'پیش‌نویس آماده بررسی است');
    } catch (_) {
      if (!mounted) return;
      setState(() => _draftLoading = false);
      ToastService().showError(context, AiGatewayStrings.notConfigured);
    }
  }

  Future<void> _approveNarrative() async {
    final id = _draftId;
    if (id == null) return;
    final result = await showAdminConfirm(
      context,
      title: 'تأیید پیش‌نویس',
      message: AiGatewayStrings.draftNotSaved,
      confirmLabel: AiGatewayStrings.approve,
      icon: Icons.fact_check_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(aiGatewayRepositoryProvider).approveDraft(
            id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پیش‌نویس تأیید شد');
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, AiGatewayStrings.notConfigured);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewReportingProvider);
    final canExport = ref.watch(canExportReportingProvider);
    final canUseAi = ref.watch(canUseAiGatewayProvider);
    final canApproveAi = ref.watch(canApproveAiGatewayProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده گزارش را ندارید.')),
      );
    }
    final rows = _filtered;
    final last = _lastRun;
    final when = last == null
        ? ''
        : (last.finishedAt.isNotEmpty ? last.finishedAt : last.startedAt);

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: ReportingStrings.emptyTitle,
      emptySubtitle: ReportingStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: ReportingStrings.definitions,
          value: CommerceFormat.qty(_defs.length),
          icon: Icons.list_alt_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'آخرین اجرا',
          value: last == null ? '—' : _summary(last),
          icon: Icons.play_circle_outline,
          tone: last == null
              ? KpiTone.orange
              : (last.isSucceeded ? KpiTone.green : KpiTone.orange),
        ),
        AdminKpiData(
          label: 'وضعیت',
          value: last == null ? '—' : _statusFa(last.status),
          icon: Icons.flag_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'زمان',
          value: last == null ? '—' : _faDateTime(when),
          icon: Icons.schedule_outlined,
          tone: KpiTone.teal,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی عنوان گزارش…',
            onChanged: (_) => setState(() {}),
            width: 260,
          ),
          if (canUseAi)
            AdminButton(
              label: _draftLoading
                  ? AiGatewayStrings.draftWorking
                  : AiGatewayStrings.smartDraftAction,
              icon: Icons.auto_awesome_outlined,
              onPressed: _draftLoading ? null : () => _generateNarrative(),
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() {});
              _load();
            },
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (last != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Text('آخرین اجرا', style: adminCellStyle(bold: true)),
                  const SizedBox(width: 10),
                  CommerceStatusBadge(
                    status: _badge(last.status),
                    label: _statusFa(last.status),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_summary(last), style: adminCellStyle()),
                  ),
                  Text(_faDateTime(when), style: adminCellStyle()),
                ],
              ),
            ),
          if (_draftBody.isNotEmpty) ...[
            Text(
              AiGatewayStrings.reportNarrativeHint,
              style: adminCellStyle(color: AdminTokens.muted),
            ),
            const SizedBox(height: 6),
            Text(AiGatewayStrings.draftLabel, style: adminCellStyle(bold: true)),
            const SizedBox(height: 4),
            Text(_draftBody, style: adminCellStyle()),
            const SizedBox(height: 4),
            Text(
              AiGatewayStrings.draftNotSaved,
              style: adminCellStyle(color: AdminTokens.muted),
            ),
            if (canApproveAi && _draftId != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AdminButton(
                  label: AiGatewayStrings.approve,
                  icon: Icons.fact_check_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: _approveNarrative,
                ),
              ),
            ],
            const SizedBox(height: 12),
          ],
          Expanded(
            child: AdminTableBox(
              minRowWidth: 860,
              columns: const [
                AdminColumn('عنوان', flex: 4),
                AdminColumn('سطح داده', flex: 2),
                AdminColumn(
                  'عملیات',
                  flex: 2,
                  alignment: AlignmentDirectional.center,
                ),
              ],
              rows: [
                for (final def in rows)
                  AdminRowData(
                    mobile: [
                      AdminMobileField(
                        'عنوان',
                        def.title.isEmpty ? 'گزارش' : def.title,
                      ),
                      AdminMobileField('سطح داده', _levelFa(def.dataLevel)),
                    ],
                    cells: [
                      Text(
                        def.title.isEmpty ? 'گزارش' : def.title,
                        style: adminCellStyle(bold: true),
                      ),
                      Text(_levelFa(def.dataLevel), style: adminCellStyle()),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AdminRowActionIcon(
                            icon: Icons.visibility_outlined,
                            tooltip: 'پیش‌نمایش',
                            enabled: !_running,
                            onTap: _running
                                ? null
                                : () => _run(def, format: 'preview'),
                          ),
                          if (canExport) ...[
                            const SizedBox(width: 8),
                            AdminRowActionIcon(
                              icon: Icons.download_outlined,
                              tooltip: 'خروجی',
                              enabled: !_running,
                              onTap: _running
                                  ? null
                                  : () => _run(def, format: 'xlsx'),
                            ),
                          ],
                          if (canUseAi) ...[
                            const SizedBox(width: 8),
                            AdminRowActionIcon(
                              icon: Icons.auto_awesome_outlined,
                              tooltip: AiGatewayStrings.smartDraftAction,
                              enabled: !_draftLoading,
                              onTap: _draftLoading
                                  ? null
                                  : () => _generateNarrative(
                                        definitionId: def.id,
                                      ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
