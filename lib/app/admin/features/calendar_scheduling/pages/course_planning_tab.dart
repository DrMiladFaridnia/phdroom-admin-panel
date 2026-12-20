// GW3-06 · برنامه‌ریزی درسی و مدیریت جلسات دوره‌ها.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:access_actions/access_actions.dart';
import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

class CoursePlanningTab extends ConsumerStatefulWidget {
  const CoursePlanningTab({super.key, this.branchId});
  final int? branchId;

  @override
  ConsumerState<CoursePlanningTab> createState() => _CoursePlanningTabState();
}

class _CoursePlanningTabState extends ConsumerState<CoursePlanningTab> {
  final _dio = ApiClient().dio;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _meetings = [];
  List<Map<String, dynamic>> _offerings = [];
  List<Map<String, dynamic>> _terms = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _instructors = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Map<String, int> get _scope {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return {'center_id': center.centerId, 'region_id': center.regionId};
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        _dio.get('/api/v1/scheduling/course-meetings/', queryParameters: _scope),
        _dio.get('/api/v1/scheduling/course-planning/offerings/', queryParameters: _scope),
        _dio.get('/api/v1/scheduling/course-planning/terms/', queryParameters: _scope),
        _dio.get('/api/course/courses/', queryParameters: {..._scope, 'page_size': 200}),
        _dio.get('/api/v1/profiles/instructors/', queryParameters: {..._scope, 'status': 'active'}),
      ]);
      if (!mounted) return;
      setState(() {
        _meetings = apiListPayload(results[0].data);
        _offerings = apiListPayload(results[1].data);
        _terms = apiListPayload(results[2].data);
        _courses = apiListPayload(results[3].data);
        _instructors = apiListPayload(results[4].data);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _createTerm() async {
    final code = TextEditingController();
    final title = TextEditingController();
    final start = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final end = TextEditingController(text: DateTime.now().add(const Duration(days: 120)).toIso8601String().substring(0, 10));
    final save = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('تعریف بازهٔ آموزشی'),
      content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: code, decoration: const InputDecoration(labelText: 'کد بازه')),
        TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان بازه')),
        TextField(controller: start, decoration: const InputDecoration(labelText: 'شروع بازه (YYYY-MM-DD)')),
        TextField(controller: end, decoration: const InputDecoration(labelText: 'پایان بازه (YYYY-MM-DD)')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ثبت بازه'))],
    ));
    if (save != true || !mounted) return;
    try {
      await _dio.post('/api/v1/scheduling/course-planning/terms/', queryParameters: _scope, data: {
        'code': code.text.trim(), 'title_fa': title.text.trim(), 'starts_on': start.text.trim(), 'ends_on': end.text.trim(), 'status': 'active',
      });
      if (mounted) { ToastService().showSuccess(context, 'بازهٔ آموزشی فعال شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'ثبت بازهٔ آموزشی انجام نشد: $e'); }
  }

  Future<void> _createOffering() async {
    if (_terms.isEmpty || _courses.isEmpty) {
      ToastService().showError(context, 'برای برنامه‌ریزی دوره، ابتدا بازهٔ آموزشی و دوره را تعریف کنید.');
      return;
    }
    int? termId = int.tryParse('${_terms.first['id']}');
    int? courseId = int.tryParse('${_courses.first['id']}');
    final capacity = TextEditingController(text: '30');
    int? instructorUserId;
    final save = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (context, setDialog) => AlertDialog(
      title: const Text('ایجاد ارائهٔ دوره'),
      content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(value: termId, decoration: const InputDecoration(labelText: 'بازهٔ آموزشی'), items: _terms.map((e) => DropdownMenuItem(value: int.tryParse('${e['id']}'), child: Text('${e['title_fa'] ?? e['code']}'))).toList(), onChanged: (v) => setDialog(() => termId = v)),
        DropdownButtonFormField<int>(value: courseId, decoration: const InputDecoration(labelText: 'دورهٔ منتشرشده'), items: _courses.where((e) => e['is_published'] != false && e['is_active'] != false).map((e) => DropdownMenuItem(value: int.tryParse('${e['id']}'), child: Text('${e['title'] ?? e['title_fa'] ?? 'دوره'}'))).toList(), onChanged: (v) => setDialog(() => courseId = v)),
        TextField(controller: capacity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ظرفیت دانشجو')),
        DropdownButtonFormField<int>(
          value: instructorUserId,
          decoration: const InputDecoration(labelText: 'استاد مسئول (اختیاری)'),
          items: [
            const DropdownMenuItem<int>(value: null, child: Text('بدون استاد مسئول')),
            ..._instructors.map((row) => DropdownMenuItem<int>(
              value: int.tryParse('${row['user_id']}'),
              child: Text('${row['full_name'] ?? row['username'] ?? 'استاد'}'),
            )),
          ],
          onChanged: (value) => setDialog(() => instructorUserId = value),
        ),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('انتشار ارائه'))],
    )));
    if (save != true || !mounted) return;
    if (termId == null || courseId == null) { ToastService().showError(context, 'بازهٔ آموزشی و دوره را انتخاب کنید.'); return; }
    final course = _courses.firstWhere((e) => '${e['id']}' == '$courseId');
    try {
      await _dio.post('/api/v1/scheduling/course-planning/offerings/', queryParameters: _scope, data: {
        'term': termId, 'course_id': courseId, 'title_fa': course['title'] ?? course['title_fa'] ?? '',
        'capacity': int.tryParse(capacity.text) ?? 30, 'status': 'published',
        'delivery_mode': 'online',
        if (instructorUserId != null) 'primary_instructor_id': instructorUserId,
      });
      if (mounted) { ToastService().showSuccess(context, 'ارائه منتشر شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'ایجاد ارائه انجام نشد: $e'); }
  }

  Future<void> _createMeeting() async {
    if (_offerings.isEmpty) {
      ToastService().showError(context, 'ابتدا یک دوره منتشرشده و ارائهٔ فعال برای آن تعریف کنید.');
      return;
    }
    int? offeringId = int.tryParse('${_offerings.first['id']}');
    final topic = TextEditingController();
    final description = TextEditingController();
    final duration = TextEditingController(text: '60');
    DateTime starts = DateTime.now().add(const Duration(hours: 1));
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('تعریف جلسهٔ دوره'),
        content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<int>(value: offeringId, decoration: const InputDecoration(labelText: 'دوره'),
            items: _offerings.map((o) => DropdownMenuItem(value: int.tryParse('${o['id']}'), child: Text('${o['title_fa'] ?? 'دوره'} · #${o['course_id'] ?? '—'}'))).toList(),
            onChanged: (v) => setDialog(() => offeringId = v)),
          TextField(controller: topic, decoration: const InputDecoration(labelText: 'عنوان جلسه')),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'توضیحات')),
          TextField(controller: duration, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مدت (دقیقه)')),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () async {
            final day = await showDatePicker(context: context, initialDate: starts, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 730)));
            if (day == null || !context.mounted) return;
            final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(starts));
            if (time != null) setDialog(() => starts = DateTime(day.year, day.month, day.day, time.hour, time.minute));
          }, icon: const Icon(Icons.schedule), label: Text('زمان شروع: ${MaterialLocalizations.of(context).formatMediumDate(starts)} ${TimeOfDay.fromDateTime(starts).format(context)}')),
        ]))),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ثبت جلسه'))],
      ),
    ));
    if (saved != true || !mounted) return;
    if (offeringId == null || topic.text.trim().isEmpty || (int.tryParse(duration.text) ?? 0) < 1) {
      ToastService().showError(context, 'دوره، عنوان و مدت معتبر را وارد کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _dio.post('/api/v1/scheduling/course-meetings/', queryParameters: _scope, data: {
        'offering': offeringId, 'topic': topic.text.trim(), 'description': description.text.trim(),
        'starts_at': starts.toUtc().toIso8601String(), 'duration_minutes': int.parse(duration.text),
      });
      if (!mounted) return;
      ToastService().showSuccess(context, 'جلسه ثبت شد');
      await _load();
    } catch (e) {
      if (mounted) ToastService().showError(context, 'ثبت جلسه انجام نشد: $e');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _cancel(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('لغو جلسه'), content: Text('جلسهٔ «${row['topic'] ?? ''}» لغو شود؟'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('بازگشت')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('لغو جلسه'))],
    ));
    if (yes != true) return;
    try {
      await _dio.delete('/api/v1/scheduling/course-meetings/${row['id']}/', queryParameters: _scope);
      if (mounted) { ToastService().showSuccess(context, 'جلسه لغو شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'لغو جلسه انجام نشد: $e'); }
  }

  Future<void> _transition(Map<String, dynamic> row, String action) async {
    try {
      await _dio.post('/api/v1/scheduling/course-meetings/${row['id']}/$action/', queryParameters: _scope);
      if (mounted) {
        ToastService().showSuccess(context, action == 'start' ? 'جلسه شروع شد' : 'جلسه پایان یافت');
        await _load();
      }
    } catch (e) {
      if (mounted) ToastService().showError(context, 'تغییر وضعیت جلسه انجام نشد: $e');
    }
  }

  Future<void> _editMeeting(Map<String, dynamic> row) async {
    final topic = TextEditingController(text: '${row['topic'] ?? ''}');
    final description = TextEditingController(text: '${row['description'] ?? ''}');
    final duration = TextEditingController(text: '${row['duration_minutes'] ?? 60}');
    DateTime starts = DateTime.tryParse('${row['starts_at'] ?? ''}')?.toLocal() ?? DateTime.now();
    final save = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('ویرایش جلسه'),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: topic, decoration: const InputDecoration(labelText: 'عنوان جلسه')),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'توضیحات')),
          TextField(controller: duration, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مدت (دقیقه)')),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () async {
            final day = await showDatePicker(context: context, initialDate: starts, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 730)));
            if (day == null || !context.mounted) return;
            final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(starts));
            if (time != null) setDialog(() => starts = DateTime(day.year, day.month, day.day, time.hour, time.minute));
          }, icon: const Icon(Icons.schedule), label: Text('زمان شروع: ${MaterialLocalizations.of(context).formatMediumDate(starts)} ${TimeOfDay.fromDateTime(starts).format(context)}')),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ذخیره'))],
      ),
    ));
    if (save != true || !mounted) return;
    final minutes = int.tryParse(duration.text);
    if (topic.text.trim().isEmpty || minutes == null || minutes < 1 || minutes > 600) {
      ToastService().showError(context, 'عنوان و مدت معتبر بین ۱ تا ۶۰۰ دقیقه وارد کنید.');
      return;
    }
    try {
      await _dio.patch('/api/v1/scheduling/course-meetings/${row['id']}/', queryParameters: _scope, data: {
        'topic': topic.text.trim(), 'description': description.text.trim(),
        'starts_at': starts.toUtc().toIso8601String(), 'duration_minutes': minutes,
      });
      if (mounted) { ToastService().showSuccess(context, 'جلسه ویرایش شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'ویرایش جلسه انجام نشد: $e'); }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.canAnyAction([
      CoursePlanningActions.view,
      CoursePlanningActions.manage,
      CoursePlanningActions.suggest,
    ]);
    final canManage = ref.canAction(CoursePlanningActions.manage);
    if (!canView) {
      return const Center(child: Text('مجوز برنامه‌ریزی درسی را ندارید'));
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminTokens.border),
                boxShadow: StudioVisuals.shadowSoft,
              ),
              child: Row(
                children: [
                  Icon(Icons.school_outlined, color: AdminTokens.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('کلاس‌ها و جلسات دوره‌ها', style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink)),
                        const SizedBox(height: 4),
                        Text('دوره‌ها و جلسه‌های این مؤسسه؛ اتاق آنلاین هنگام ورود استاد در محیط اصلی پی‌اچ‌دی روم آماده می‌شود.', style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
                  if (canManage)
                    PopupMenuButton<String>(
                      tooltip: 'آماده‌سازی آموزشی',
                      onSelected: (value) => value == 'term' ? _createTerm() : _createOffering(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'term', child: Text('تعریف بازهٔ آموزشی')),
                        PopupMenuItem(value: 'offering', child: Text('ایجاد ارائهٔ دوره')),
                      ],
                      child: const Padding(padding: EdgeInsets.all(10), child: Icon(Icons.tune)),
                    ),
                  if (canManage)
                    FilledButton.icon(
                      onPressed: _saving ? null : _createMeeting,
                      icon: const Icon(Icons.add),
                      label: const Text('تعریف جلسه'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('دریافت جلسات با خطا روبه‌رو شد'),
                                TextButton(onPressed: _load, child: const Text('تلاش دوباره')),
                              ],
                            ),
                          )
                        : _meetings.isEmpty
                            ? const Center(child: Text('هنوز جلسه‌ای برای دوره‌های این مؤسسه تعریف نشده است.'))
                            : ListView.separated(
                                itemCount: _meetings.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final row = _meetings[index];
                                  final start = DateTime.tryParse('${row['starts_at'] ?? ''}')?.toLocal();
                                  final status = switch (row['status']) {
                                    'live' => 'در حال برگزاری',
                                    'ended' => 'پایان‌یافته',
                                    'cancelled' => 'لغوشده',
                                    _ => 'زمان‌بندی‌شده',
                                  };
                                  final actions = <Widget>[];
                                  if (canManage && row['status'] == 'scheduled') {
                                    actions.add(IconButton(tooltip: 'ویرایش جلسه', onPressed: () => _editMeeting(row), icon: const Icon(Icons.edit_calendar_outlined)));
                                    actions.add(IconButton(tooltip: 'شروع جلسه', onPressed: () => _transition(row, 'start'), icon: const Icon(Icons.play_circle_outline)));
                                    actions.add(IconButton(tooltip: 'لغو جلسه', onPressed: () => _cancel(row), icon: const Icon(Icons.event_busy_outlined)));
                                  } else if (canManage && row['status'] == 'live') {
                                    actions.add(IconButton(tooltip: 'پایان جلسه', onPressed: () => _transition(row, 'end'), icon: const Icon(Icons.stop_circle_outlined)));
                                  }
                                  final when = start == null
                                      ? 'زمان نامشخص'
                                      : '${MaterialLocalizations.of(context).formatMediumDate(start)} ${TimeOfDay.fromDateTime(start).format(context)}';
                                  return ListTile(
                                    leading: const Icon(Icons.video_camera_front_outlined),
                                    title: Text('${row['topic'] ?? 'جلسه'}'),
                                    subtitle: Text('دوره #${row['course_id'] ?? '—'}  ·  $when  ·  $status'),
                                    trailing: actions.isEmpty
                                        ? null
                                        : Row(mainAxisSize: MainAxisSize.min, children: actions),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
