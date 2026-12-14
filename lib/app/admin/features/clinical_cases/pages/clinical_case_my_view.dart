import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// Admin preview of the party my-view payload (client app tree not in workspace).
class ClinicalCaseMyViewPage extends ConsumerStatefulWidget {
  const ClinicalCaseMyViewPage({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<ClinicalCaseMyViewPage> createState() =>
      _ClinicalCaseMyViewPageState();
}

class _ClinicalCaseMyViewPageState
    extends ConsumerState<ClinicalCaseMyViewPage> {
  bool _loading = true;
  String? _error;
  CaseMyViewData? _view;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final view = await ref.read(clinicalCasesRepositoryProvider).myView(
            widget.caseId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _view = view;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'نمای عضو در دسترس نیست (توکن مشتری لازم است یا عضو فعال نیست)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = _view;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && row == null,
      emptyTitle: ClinicalCasesStrings.myViewTitle,
      emptySubtitle: '',
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.myViewTitle,
          value: row?.code ?? '—',
          icon: Icons.visibility_outlined,
          tone: KpiTone.green,
        ),
      ],
      child: row == null
          ? const SizedBox.shrink()
          : ListView(
              children: [
                Text('وضعیت: ${row.status}'),
                Text('نقش شما: ${row.party.role}'),
                Text(
                  row.party.treatable
                      ? 'قابل درمان'
                      : ClinicalCasesStrings.notTreatable,
                ),
                const SizedBox(height: 12),
                Text('یادداشت‌های مجاز (${row.notes.length})'),
                ...row.notes.map(
                  (n) => ListTile(
                    dense: true,
                    title: Text(n.body),
                    subtitle: Text(
                      n.confidential ? 'محرمانه' : 'قابل اشتراک',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('سایر اعضا (بدون جزئیات محرمانه): '
                    '${row.otherParties.map((e) => e.role).join('، ')}'),
              ],
            ),
    );
  }
}
