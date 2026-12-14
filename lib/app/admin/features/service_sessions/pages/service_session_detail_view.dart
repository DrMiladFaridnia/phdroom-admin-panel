import 'package:ai_gateway/ai_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ServiceSessionDetailView extends ConsumerStatefulWidget {
  const ServiceSessionDetailView({super.key, required this.sessionId});

  final int sessionId;

  @override
  ConsumerState<ServiceSessionDetailView> createState() =>
      _ServiceSessionDetailViewState();
}

class _ServiceSessionDetailViewState
    extends ConsumerState<ServiceSessionDetailView> {
  static const _attendanceOptions = <String>[
    'present',
    'late',
    'partial',
    'absent',
  ];

  bool _loading = true;
  String? _error;
  ServiceSessionData? _session;
  final _reasonCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _message = '';
  bool _draftLoading = false;
  String _draftBody = '';
  int? _draftId;

  String? get _reason =>
      _reasonCtrl.text.trim().isEmpty ? null : _reasonCtrl.text.trim();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _apply(ServiceSessionData row) {
    _session = row;
    final body = row.note?.body;
    if (body != null && _noteCtrl.text.isEmpty) {
      _noteCtrl.text = body;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final row = await ref.read(serviceSessionsRepositoryProvider).getSession(
            widget.sessionId,
            centerId: center.centerId,
            regionId: center.regionId,
            reasonCode: _reason,
          );
      if (!mounted) return;
      setState(() {
        _apply(row);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دسترسی یا دریافت جلسه ناموفق بود (برای ناظر reason لازم است)';
      });
    }
  }

  Future<void> _setAttendance(String attendance) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final row =
          await ref.read(serviceSessionsRepositoryProvider).setAttendance(
                widget.sessionId,
                attendance,
                centerId: center.centerId,
                regionId: center.regionId,
                reasonCode: _reason,
              );
      setState(() {
        _apply(row);
        _message = ServiceSessionsStrings.attendanceSaved;
      });
    } catch (_) {
      setState(() => _message = 'ثبت حضور ناموفق بود');
    }
  }

  Future<void> _saveNote() async {
    final body = _noteCtrl.text.trim();
    if (body.isEmpty) {
      setState(() => _message = 'متن یادداشت لازم است');
      return;
    }
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final row = await ref.read(serviceSessionsRepositoryProvider).saveNote(
            widget.sessionId,
            body,
            centerId: center.centerId,
            regionId: center.regionId,
            reasonCode: _reason,
          );
      setState(() {
        _apply(row);
        _message = ServiceSessionsStrings.noteSaved;
      });
    } catch (_) {
      setState(() => _message = 'ثبت یادداشت ناموفق بود');
    }
  }

  Future<void> _generateNoteDraft() async {
    setState(() {
      _draftLoading = true;
      _message = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result =
          await ref.read(aiGatewayFeaturesRepositoryProvider).createSessionNoteDraft(
                sessionId: widget.sessionId,
                freeText: _noteCtrl.text.trim(),
                centerId: center.centerId,
                regionId: center.regionId,
              );
      if (!mounted) return;
      setState(() {
        _draftBody = result.draft.body;
        _draftId = result.draft.id;
        _draftLoading = false;
        _message = AiGatewayStrings.draftNotSaved;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _draftLoading = false;
        _message = AiGatewayStrings.notConfigured;
      });
    }
  }

  Future<void> _approveNoteDraft() async {
    final id = _draftId;
    if (id == null) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(aiGatewayRepositoryProvider).approveDraft(
            id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      // Copy into the note field only — never auto-save SessionNote.
      setState(() {
        if (_draftBody.isNotEmpty) {
          _noteCtrl.text = _draftBody;
        }
        _message = AiGatewayStrings.approve;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = AiGatewayStrings.notConfigured);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageServiceSessionsProvider);
    final canDocument = ref.watch(canDocumentServiceSessionsProvider);
    final canUseAi = ref.watch(canUseAiGatewayProvider);
    final canApproveAi = ref.watch(canApproveAiGatewayProvider);
    final row = _session;
    final editable = row?.isEditable ?? false;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && row == null,
      emptyTitle: 'جلسه یافت نشد',
      emptySubtitle: '',
      kpis: [
        AdminKpiData(
          label: ServiceSessionsStrings.detailTitle,
          value: row == null ? '—' : ServiceSessionsStrings.statusLabel(row.status),
          icon: Icons.event_note_outlined,
          tone: row?.isLocked == true ? KpiTone.green : KpiTone.blue,
        ),
      ],
      child: row == null
          ? const SizedBox.shrink()
          : ListView(
              children: [
                Text('زمان: ${row.startAt}'),
                Text('نوع جلسه: ${ServiceSessionsStrings.modeLabel(row.mode)}'),
                Text('رزرو: ${row.bookingId} · پرونده: ${row.caseId}'),
                Text(
                  'حضور: ${ServiceSessionsStrings.attendanceLabel(row.attendance)}',
                ),
                if (row.isLocked)
                  const Text(ServiceSessionsStrings.lockedLabel),
                const SizedBox(height: 12),
                TextField(
                  controller: _reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'reason_code (ناظر)',
                  ),
                ),
                if (canManage && editable) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final option in _attendanceOptions)
                        OutlinedButton(
                          onPressed: () => _setAttendance(option),
                          child: Text(
                            ServiceSessionsStrings.attendanceLabel(option),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  enabled: canDocument && editable,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'یادداشت جلسه'),
                ),
                if (canDocument && editable)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: _saveNote,
                      child: const Text('ثبت یادداشت'),
                    ),
                  ),
                if (canUseAi) ...[
                  const SizedBox(height: 12),
                  Text(AiGatewayStrings.sessionNoteDraftHint),
                  DraftBanner(
                    body: _draftBody,
                    loading: _draftLoading,
                    onGenerate: _generateNoteDraft,
                    showApprove: canApproveAi && _draftId != null,
                    onApprove: _approveNoteDraft,
                  ),
                  Text(AiGatewayStrings.draftNotSaved),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (canDocument)
                      TextButton(
                        onPressed: () => context.go(
                          '/service-sessions/${widget.sessionId}/lock',
                        ),
                        child: const Text(ServiceSessionsStrings.lockTitle),
                      ),
                    TextButton(
                      onPressed: () => context.go('/clinical-cases/${row.caseId}'),
                      child: const Text('پرونده'),
                    ),
                  ],
                ),
                if (_message.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(_message),
                ],
              ],
            ),
    );
  }
}
