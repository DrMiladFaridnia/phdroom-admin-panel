import 'package:care_plans/care_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class TherapistHomeworkListView extends ConsumerStatefulWidget {
  const TherapistHomeworkListView({super.key});

  @override
  ConsumerState<TherapistHomeworkListView> createState() =>
      _TherapistHomeworkListViewState();
}

class _TherapistHomeworkListViewState
    extends ConsumerState<TherapistHomeworkListView> {
  bool _loading = true;
  String? _error;
  String _statusFilter = '';
  List<CareHomework> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canViewCarePlansProvider)) {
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
      final rows = await ref
          .read(carePlansRepositoryProvider)
          .listTherapistHomework(
            centerId: center.centerId,
            regionId: center.regionId,
            status: _statusFilter.isEmpty ? null : _statusFilter,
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
        _error = 'خطا در دریافت فهرست تکالیف درمانگر';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewCarePlansProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده تکالیف را ندارید.')),
      );
    }
    final doneCount = _rows.where((e) => e.isDone).length;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _rows.isEmpty,
      emptyTitle: CarePlansStrings.emptyHomework,
      emptySubtitle: 'تکلیفی با این فیلتر یافت نشد',
      kpis: [
        AdminKpiData(
          label: CarePlansStrings.therapistHomeworkTitle,
          value: '${_rows.length}',
          icon: Icons.list_alt_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: CarePlansStrings.doneBadge,
          value: '$doneCount',
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('همه'),
                selected: _statusFilter.isEmpty,
                onSelected: (_) {
                  setState(() => _statusFilter = '');
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text(CarePlansStrings.assignedBadge),
                selected: _statusFilter == 'assigned',
                onSelected: (_) {
                  setState(() => _statusFilter = 'assigned');
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text(CarePlansStrings.doneBadge),
                selected: _statusFilter == 'done',
                onSelected: (_) {
                  setState(() => _statusFilter = 'done');
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _rows.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final hw = _rows[i];
              return ListTile(
                title: Text(hw.title),
                subtitle: Text(
                  '${hw.body}'
                  '${hw.planId != null ? ' · برنامه #${hw.planId}' : ''}'
                  ' · ${hw.visibleToClient ? CarePlansStrings.visibleToClient : CarePlansStrings.clinicalPrivate}',
                ),
                trailing: Chip(
                  label: Text(CarePlansStrings.homeworkStatusLabel(hw.status)),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
