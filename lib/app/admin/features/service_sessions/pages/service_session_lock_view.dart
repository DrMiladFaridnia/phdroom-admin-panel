import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ServiceSessionLockView extends ConsumerStatefulWidget {
  const ServiceSessionLockView({super.key, required this.sessionId});

  final int sessionId;

  @override
  ConsumerState<ServiceSessionLockView> createState() =>
      _ServiceSessionLockViewState();
}

class _ServiceSessionLockViewState extends ConsumerState<ServiceSessionLockView> {
  bool _loading = true;
  String? _error;
  ServiceSessionData? _session;
  final _reasonCtrl = TextEditingController();
  String _message = '';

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
    super.dispose();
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
        _session = row;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دسترسی یا دریافت جلسه ناموفق بود';
      });
    }
  }

  Future<void> _lock() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final row = await ref.read(serviceSessionsRepositoryProvider).lock(
            widget.sessionId,
            centerId: center.centerId,
            regionId: center.regionId,
            reasonCode: _reason,
          );
      setState(() {
        _session = row;
        _message = ServiceSessionsStrings.sessionLocked;
      });
    } catch (_) {
      setState(() => _message = 'قفل جلسه ناموفق بود (ابتدا یادداشت ثبت شود)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canDocument = ref.watch(canDocumentServiceSessionsProvider);
    final row = _session;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && row == null,
      emptyTitle: 'جلسه یافت نشد',
      emptySubtitle: '',
      kpis: [
        AdminKpiData(
          label: ServiceSessionsStrings.lockTitle,
          value: row == null ? '—' : ServiceSessionsStrings.statusLabel(row.status),
          icon: Icons.lock_outline,
          tone: row?.isLocked == true ? KpiTone.green : KpiTone.blue,
        ),
      ],
      child: row == null
          ? const SizedBox.shrink()
          : ListView(
              children: [
                Text('وضعیت: ${ServiceSessionsStrings.statusLabel(row.status)}'),
                Text(
                  row.hasNote
                      ? 'یادداشت جلسه ثبت شده است'
                      : 'یادداشت جلسه هنوز ثبت نشده است',
                ),
                if (row.lockedAt != null) Text('زمان قفل: ${row.lockedAt}'),
                const SizedBox(height: 12),
                TextField(
                  controller: _reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'reason_code (ناظر)',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (canDocument && row.isEditable)
                      FilledButton(
                        onPressed: row.hasNote ? _lock : null,
                        child: const Text('قفل جلسه'),
                      ),
                    TextButton(
                      onPressed: () =>
                          context.go('/service-sessions/${widget.sessionId}'),
                      child: const Text(ServiceSessionsStrings.detailTitle),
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
