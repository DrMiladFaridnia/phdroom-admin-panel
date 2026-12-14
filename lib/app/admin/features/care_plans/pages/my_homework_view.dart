import 'package:care_plans/care_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class MyHomeworkView extends ConsumerStatefulWidget {
  const MyHomeworkView({super.key});

  @override
  ConsumerState<MyHomeworkView> createState() => _MyHomeworkViewState();
}

class _MyHomeworkViewState extends ConsumerState<MyHomeworkView> {
  bool _loading = true;
  String? _error;
  List<CareHomework> _rows = const [];
  String _message = '';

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
      final rows = await ref.read(carePlansRepositoryProvider).listMyHomework(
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
        _error = 'خطا در دریافت تکالیف شما';
      });
    }
  }

  Future<void> _markDone(CareHomework hw) async {
    if (hw.planId == null) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(carePlansRepositoryProvider).completeHomework(
            centerId: center.centerId,
            regionId: center.regionId,
            planId: hw.planId!,
            homeworkId: hw.id,
          );
      setState(() => _message = 'انجام تکلیف ثبت شد');
      await _load();
    } catch (_) {
      setState(() => _message = 'ثبت انجام تکلیف ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _rows.where((e) => e.isDone).length;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _rows.isEmpty,
      emptyTitle: CarePlansStrings.emptyHomework,
      emptySubtitle: 'در حال حاضر تکلیفی برای شما ثبت نشده است',
      kpis: [
        AdminKpiData(
          label: CarePlansStrings.myHomeworkTitle,
          value: '${_rows.length}',
          icon: Icons.menu_book_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: CarePlansStrings.doneBadge,
          value: '$doneCount',
          icon: Icons.task_alt_outlined,
          tone: KpiTone.green,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_message.isNotEmpty) ...[
            Text(_message),
            const SizedBox(height: 8),
          ],
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _rows.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final hw = _rows[i];
              return ListTile(
                title: Text(hw.title),
                subtitle: Text(hw.body),
                trailing: hw.isDone
                    ? const Chip(label: Text(CarePlansStrings.doneBadge))
                    : FilledButton(
                        onPressed: () => _markDone(hw),
                        child: const Text(CarePlansStrings.markDone),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
