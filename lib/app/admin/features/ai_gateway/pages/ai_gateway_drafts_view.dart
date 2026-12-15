import 'package:ai_gateway/ai_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class AiGatewayDraftsView extends ConsumerStatefulWidget {
  const AiGatewayDraftsView({super.key});

  @override
  ConsumerState<AiGatewayDraftsView> createState() =>
      _AiGatewayDraftsViewState();
}

class _AiGatewayDraftsViewState extends ConsumerState<AiGatewayDraftsView> {
  bool _loading = true;
  String? _error;
  List<AiDraftData> _rows = const [];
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
      final rows = await ref.read(aiGatewayRepositoryProvider).listDrafts(
            pendingOnly: true,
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

  String _targetLabel(AiDraftData row) =>
      'هدف: ${AiGatewayStrings.targetTypeFa(row.targetType)}';

  String _bodyPreview(String body) {
    final t = body.trim();
    if (t.isEmpty) return 'بدون متن';
    if (t.startsWith('{') || t.startsWith('[')) return 'متن ساختاریافته';
    if (t.length <= 100) return t;
    return '${t.substring(0, 100)}…';
  }

  List<AiDraftData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((row) {
      return _targetLabel(row).contains(q) ||
          AiGatewayStrings.templateFa(row.templateCode ?? '').contains(q) ||
          _bodyPreview(row.body).contains(q);
    }).toList();
  }

  Future<void> _approve(AiDraftData row) async {
    final isLetter = row.targetType == 'letter_draft';
    final result = await showAdminConfirm(
      context,
      title: 'تأیید پیش‌نویس',
      message: isLetter
          ? 'پیش‌نویس متن نامه تأیید و روی نامهٔ پیش‌نویس اعمال شود؟ بدون تأیید انسانی اعمال نمی‌شود.'
          : 'پیش‌نویس ${_targetLabel(row)} تأیید شود؟ این متن بدون تأیید انسانی ذخیره/منتشر نمی‌شود.',
      confirmLabel:
          isLetter ? AiGatewayStrings.apply : AiGatewayStrings.approve,
      icon: Icons.fact_check_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(aiGatewayRepositoryProvider);
      await repo.approveDraft(
        row.id,
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (isLetter) {
        await repo.applyDraft(
          row.id,
          centerId: center.centerId,
          regionId: center.regionId,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        isLetter ? 'پیش‌نویس تأیید و روی نامه اعمال شد' : 'پیش‌نویس تأیید شد',
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, AiGatewayStrings.notConfigured);
    }
  }

  Future<void> _preview(AiDraftData row) async {
    final raw = row.body.trim();
    final structured = raw.startsWith('{') || raw.startsWith('[');
    await showAdminDialog<void>(
      context,
      title: 'متن پیش‌نویس',
      subtitle: _targetLabel(row),
      icon: Icons.notes_outlined,
      width: 560,
      height: 480,
      body: SingleChildScrollView(
        child: Text(
          structured || raw.isEmpty
              ? 'متن ساختاریافته است و به‌صورت خام نمایش داده نمی‌شود.'
              : raw,
          style: adminCellStyle(),
        ),
      ),
      actions: [
        AdminButton(
          label: 'بستن',
          kind: AdminButtonKind.ghost,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canUse = ref.watch(canUseAiGatewayProvider);
    final canApprove = ref.watch(canApproveAiGatewayProvider);
    if (!canUse && !canApprove) {
      return const Scaffold(
        body: AdminEmptyState(
          title: 'دسترسی محدود',
          subtitle: 'مجوز مشاهده یا تأیید پیش‌نویس را ندارید.',
          icon: Icons.lock_outline,
        ),
      );
    }
    final rows = _filtered;
    final withTemplate =
        _rows.where((e) => (e.templateCode ?? '').trim().isNotEmpty).length;
    final withoutTemplate = _rows.length - withTemplate;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && rows.isEmpty,
      emptyTitle: AiGatewayStrings.emptyDrafts,
      emptySubtitle: AiGatewayStrings.draftsTitle,
      kpis: [
        AdminKpiData(
          label: 'در صف تأیید',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.fact_check_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'با قالب',
          value: CommerceFormat.qty(withTemplate),
          icon: Icons.article_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'بدون قالب',
          value: CommerceFormat.qty(withoutTemplate),
          icon: Icons.notes_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی هدف یا قالب…',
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
          AdminColumn('قالب', flex: 2),
          AdminColumn('هدف', flex: 2),
          AdminColumn('پیش‌نمایش متن', flex: 4),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'قالب',
                  AiGatewayStrings.templateFa(row.templateCode ?? ''),
                ),
                AdminMobileField('هدف', _targetLabel(row)),
                AdminMobileField('متن', _bodyPreview(row.body)),
                AdminMobileField('وضعیت', 'در انتظار تأیید'),
              ],
              cells: [
                Text(
                  AiGatewayStrings.templateFa(row.templateCode ?? ''),
                  style: adminCellStyle(bold: true),
                ),
                Text(_targetLabel(row), style: adminCellStyle()),
                Text(_bodyPreview(row.body), style: adminCellStyle()),
                const CommerceStatusBadge(
                  status: 'PENDING',
                  label: 'در انتظار تأیید',
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'مشاهده',
                      onTap: () => _preview(row),
                    ),
                    if (canApprove) ...[
                      const SizedBox(width: 8),
                      AdminRowActionIcon(
                        icon: Icons.task_alt_outlined,
                        tooltip: AiGatewayStrings.approve,
                        onTap: () => _approve(row),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
