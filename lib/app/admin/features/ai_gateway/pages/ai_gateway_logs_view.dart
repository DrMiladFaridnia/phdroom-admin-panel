import 'package:ai_gateway/ai_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class AiGatewayLogsView extends ConsumerStatefulWidget {
  const AiGatewayLogsView({super.key});

  @override
  ConsumerState<AiGatewayLogsView> createState() => _AiGatewayLogsViewState();
}

class _AiGatewayLogsViewState extends ConsumerState<AiGatewayLogsView> {
  bool _loading = true;
  String? _error;
  List<AiCallLogData> _rows = const [];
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
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(aiGatewayRepositoryProvider).listLogs(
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
        _error = AiGatewayStrings.notConfigured;
      });
    }
  }

  String _badge(String status) {
    switch (status) {
      case 'ok':
        return 'SUCCESSFUL';
      case 'blocked':
        return 'BLOCKED';
      case 'error':
        return 'FAILED';
      default:
        return 'PENDING';
    }
  }

  String _faDateTime(String? raw) =>
      CommerceFormat.dateTime(DateTime.tryParse(raw ?? ''));

  List<AiCallLogData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((r) {
      return AiGatewayStrings.templateFa(r.templateCode).contains(q) ||
          AiGatewayStrings.statusLabel(r.status).contains(q) ||
          r.modelName.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageAiGatewayProvider);
    if (!canManage) {
      return const Scaffold(
        body: AdminEmptyState(
          title: 'دسترسی محدود',
          subtitle: 'مجوز مشاهده تاریخچه هوش مصنوعی را ندارید.',
          icon: Icons.lock_outline,
        ),
      );
    }
    final rows = _filtered;
    final ok = _rows.where((e) => e.status == 'ok').length;
    final err = _rows.where((e) => e.status == 'error').length;
    final blocked = _rows.where((e) => e.status == 'blocked').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && rows.isEmpty,
      emptyTitle: AiGatewayStrings.emptyLogs,
      emptySubtitle: AiGatewayStrings.logsTitle,
      kpis: [
        AdminKpiData(
          label: 'کل تماس‌ها',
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
          label: 'خطا',
          value: CommerceFormat.qty(err),
          icon: Icons.error_outline,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'مسدود',
          value: CommerceFormat.qty(blocked),
          icon: Icons.block,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی قالب، مدل یا وضعیت…',
            onChanged: (_) => setState(() {}),
            width: 280,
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
      child: AdminTableBox(
        minRowWidth: 980,
        columns: const [
          AdminColumn('قالب', flex: 3),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('مدل', flex: 2),
          AdminColumn('توکن', flex: 2),
          AdminColumn('تاریخ', flex: 3),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'قالب',
                  '${AiGatewayStrings.templateFa(row.templateCode)} · نسخه ${CommerceFormat.qty(row.templateVersion)}',
                ),
                AdminMobileField(
                  'وضعیت',
                  AiGatewayStrings.statusLabel(row.status),
                ),
                AdminMobileField(
                  'مدل',
                  row.modelName.isEmpty ? '—' : row.modelName,
                ),
                AdminMobileField(
                  'توکن',
                  CommerceFormat.qty(row.promptTokens + row.completionTokens),
                ),
                AdminMobileField('تاریخ', _faDateTime(row.createdAt)),
              ],
              cells: [
                Text(
                  '${AiGatewayStrings.templateFa(row.templateCode)} · نسخه ${CommerceFormat.qty(row.templateVersion)}',
                  style: adminCellStyle(bold: true),
                ),
                CommerceStatusBadge(
                  status: _badge(row.status),
                  label: AiGatewayStrings.statusLabel(row.status),
                ),
                Text(
                  row.modelName.isEmpty ? '—' : row.modelName,
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(row.promptTokens + row.completionTokens),
                  style: adminCellStyle(),
                ),
                Text(_faDateTime(row.createdAt), style: adminCellStyle()),
              ],
            ),
        ],
      ),
    );
  }
}
