// GW2-01 · پیکربندی geofence روی صفحه موجود مدیریت دوره (بدون منوی تازه)
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/course/services/lms_execution_api_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

Future<void> showCourseGeofenceDialog(
  BuildContext context, {
  required int courseId,
  required String courseTitle,
}) {
  return showAdminDialog<void>(
    context,
    title: 'محدوده حضور (geofence)',
    subtitle: courseTitle,
    icon: Icons.location_on_outlined,
    width: 520,
    height: 560,
    body: _GeofenceBody(courseId: courseId),
    actions: const [],
  );
}

class _GeofenceBody extends StatefulWidget {
  const _GeofenceBody({required this.courseId});

  final int courseId;

  @override
  State<_GeofenceBody> createState() => _GeofenceBodyState();
}

class _GeofenceBodyState extends State<_GeofenceBody> {
  final _api = LmsExecutionApiService();
  final _title = TextEditingController(text: 'کلاس حضوری');
  final _lat = TextEditingController(text: '35.7000000');
  final _lng = TextEditingController(text: '51.4000000');
  final _radius = TextEditingController(text: '100');
  List<dynamic> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _title.dispose();
    _lat.dispose();
    _lng.dispose();
    _radius.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    final res = await _api.listGeofences(courseId: widget.courseId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _rows = res['success'] == true ? (res['data'] as List? ?? const []) : const [];
    });
  }

  Future<void> _create() async {
    final res = await _api.createGeofence({
      'course': widget.courseId,
      'title': _title.text.trim(),
      'lat': _lat.text.trim(),
      'lng': _lng.text.trim(),
      'radius_m': int.tryParse(_radius.text.trim()) ?? 100,
      'is_active': true,
    });
    if (!mounted) return;
    if (res['success'] == true) {
      ToastService().showSuccess(context, 'محدوده حضور ذخیره شد');
      await _reload();
    } else {
      ToastService().showError(context, '${res['error'] ?? 'خطا'}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitTextField(
              controller: _title,
              label: 'عنوان',
            ),
            const SizedBox(height: 8),
            KitTextField(
              controller: _lat,
              label: 'عرض جغرافیایی',
            ),
            const SizedBox(height: 8),
            KitTextField(
              controller: _lng,
              label: 'طول جغرافیایی',
            ),
            const SizedBox(height: 8),
            KitTextField(
              controller: _radius,
              label: 'شعاع (متر)',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: KitPrimaryButton(
                label: 'ثبت محدوده',
                icon: Icons.add_location_alt_outlined,
                onPressed: _create,
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_rows.isEmpty)
              Text('محدوده‌ای ثبت نشده است.', style: TextStyle(color: AdminTokens.muted))
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final row = _rows[i];
                    if (row is! Map) return const SizedBox.shrink();
                    return ListTile(
                      dense: true,
                      title: Text('${row['title'] ?? ''}'),
                      subtitle: Text(
                        '${row['lat']} , ${row['lng']} — ${row['radius_m']}m',
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
