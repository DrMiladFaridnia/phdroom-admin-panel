// GW3-08 · درخواست‌های اداری — زیر منوی پشتیبانی موجود (نه منوی تکراری).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/services/services/ghadir_requests/ghadir_requests_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class AdminRequestsView extends StatefulWidget {
  const AdminRequestsView({super.key});

  @override
  State<AdminRequestsView> createState() => _AdminRequestsViewState();
}

class _AdminRequestsViewState extends State<AdminRequestsView> {
  final _service = GhadirRequestsService();
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _error = '';

  ({int centerId, int regionId}) get _scope {
    final c = context.read<CenterProvider>();
    return (centerId: c.centerId, regionId: c.regionId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final rows = await _service.listStaff(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _transition(int id, String toStatus) async {
    final s = _scope;
    await _service.transition(
      id: id,
      centerId: s.centerId,
      regionId: s.regionId,
      toStatus: toStatus,
    );
    await _reload();
  }

  List<Widget> _actionsFor(Map<String, dynamic> row) {
    final id = int.tryParse('${row['id']}') ?? 0;
    final status = '${row['status'] ?? ''}';
    final buttons = <Widget>[];
    void add(String label, String next) {
      buttons.add(
        TextButton(
          onPressed: () => _transition(id, next),
          child: Text(label),
        ),
      );
    }

    switch (status) {
      case 'submitted':
        add('شروع بررسی', 'under_review');
        break;
      case 'under_review':
        add('تأیید', 'approved');
        add('رد', 'rejected');
        break;
      case 'approved':
      case 'rejected':
        add('بستن', 'closed');
        break;
    }
    return buttons;
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'درخواستی نیست',
      onRetry: _reload,
      child: ListView.separated(
        itemCount: _rows.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final row = _rows[i];
          return ListTile(
            title: Text('${row['subject'] ?? ''}'),
            subtitle: Text(
              '${row['request_type_title'] ?? ''} · ${row['customer_name'] ?? ''} · ${row['status'] ?? ''}',
            ),
            trailing: Wrap(children: _actionsFor(row)),
          );
        },
      ),
    );
  }
}
