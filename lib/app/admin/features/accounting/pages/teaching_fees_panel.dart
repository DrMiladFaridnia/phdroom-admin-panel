// GW3-05 · F-04 teaching fee slips on existing settlements menu (no new top menu).

import 'package:accounting/accounting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class TeachingFeesPanel extends ConsumerStatefulWidget {
  const TeachingFeesPanel({super.key});

  @override
  ConsumerState<TeachingFeesPanel> createState() => _TeachingFeesPanelState();
}

class _TeachingFeesPanelState extends ConsumerState<TeachingFeesPanel> {
  bool _loading = true;
  String? _error;
  List<TeachingFeeEntryData> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canViewTeachingFeeProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final items = await ref.read(accountingRepositoryProvider).listTeachingFees(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری فیش حق‌التدریس ناموفق بود';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewTeachingFeeProvider)) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('مجوز مشاهده فیش حق‌التدریس ندارید'),
      );
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_error!),
            const SizedBox(height: 8),
            AdminButton(
              label: 'تلاش دوباره',
              icon: Icons.refresh,
              kind: AdminButtonKind.ghost,
              onPressed: _load,
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('فیش حق‌التدریسی ثبت نشده است'),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('شناسه', flex: 1),
        AdminColumn('مدرس', flex: 1),
        AdminColumn('دوره', flex: 1),
        AdminColumn('گرید', flex: 1),
        AdminColumn('پایه', flex: 2),
        AdminColumn('کسورات غیبت', flex: 2),
        AdminColumn('نهایی', flex: 2),
        AdminColumn('وضعیت', flex: 1),
      ],
      rows: [
        for (final item in _items)
          AdminRowData(
            mobile: [
              AdminMobileField('شناسه', '${item.id}'),
              AdminMobileField('مدرس', '${item.instructorId}'),
              AdminMobileField('دوره', '${item.courseId ?? '-'}'),
              AdminMobileField('گرید', item.gradeCode),
              AdminMobileField('پایه', CommerceFormat.money(item.baseAmount)),
              AdminMobileField(
                'کسورات غیبت',
                CommerceFormat.money(item.absenceDeduction),
              ),
              AdminMobileField('نهایی', CommerceFormat.money(item.finalAmount)),
              AdminMobileField('وضعیت', item.status),
            ],
            cells: [
              Text('${item.id}', style: adminCellStyle()),
              Text('${item.instructorId}', style: adminCellStyle()),
              Text('${item.courseId ?? '-'}', style: adminCellStyle()),
              Text(item.gradeCode, style: adminCellStyle(bold: true)),
              Text(CommerceFormat.money(item.baseAmount), style: adminCellStyle()),
              Text(
                CommerceFormat.money(item.absenceDeduction),
                style: adminCellStyle(),
              ),
              Text(
                CommerceFormat.money(item.finalAmount),
                style: adminCellStyle(bold: true),
              ),
              Text(item.status, style: adminCellStyle()),
            ],
          ),
      ],
    );
  }
}
