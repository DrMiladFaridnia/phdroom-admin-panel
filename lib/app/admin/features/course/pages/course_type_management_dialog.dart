// مدیریت انواع دوره — KitModal / MobileDialogSheet

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

Future<void> showCourseTypeManagementDialog(BuildContext context) {
  return showAdminDialog<void>(
    context,
    title: 'مدیریت انواع دوره',
    icon: Icons.tune_rounded,
    width: 640,
    height: 600,
    body: const _TypeManagerBody(),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _TypeManagerBody extends StatefulWidget {
  const _TypeManagerBody();

  @override
  State<_TypeManagerBody> createState() => _TypeManagerBodyState();
}

class _TypeManagerBodyState extends State<_TypeManagerBody> {
  final _service = CourseService();
  List<CourseType> _types = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final center = Provider.of<CenterProvider>(context, listen: false);
    final r = await _service.getAllCourseTypes(
      centerId: center.centerId,
      regionId: center.regionId,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r['success'] == true && r['data'] is List) {
        _types = List<CourseType>.from(r['data'] as List);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_types.isEmpty) {
      return const Center(child: Text('نوع دوره‌ای ثبت نشده است'));
    }
    return ListView.separated(
      itemCount: _types.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final t = _types[i];
        return ListTile(
          title: Text(t.title),
          subtitle: Text(t.type.isEmpty ? t.code : t.type),
        );
      },
    );
  }
}
