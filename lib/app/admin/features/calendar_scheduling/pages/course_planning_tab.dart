// GW3-06 · برنامه‌ریزی درسی و مدیریت جلسات دوره‌ها.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
  const CoursePlanningTab({super.key, this.branchId, this.courseId,
    this.dedicated = false});
  final int? branchId, courseId;
  final bool dedicated;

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

  String? _observedScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final center = p.Provider.of<CenterProvider>(context);
    final next = '${center.centerId}/${center.regionId}';
    if (_observedScope == next) return;
    _observedScope = next;
    _loadVersion++;
    _loadedScope = null;
    _meetings = [];
    _offerings = [];
    _terms = [];
    _courses = [];
    _instructors = [];
    _loading = true;
    _error = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _observedScope == next) _load();
    });
  }

  Map<String, int> get _scope {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return {'center_id': center.centerId, 'region_id': center.regionId};
  }

  int _loadVersion = 0;
  Map<String, int>? _loadedScope;

  bool _canMutate(Map<String, int> scope) =>
      mounted && _scope.toString() == scope.toString() &&
      _loadedScope.toString() == scope.toString() &&
      ref.canAction(CoursePlanningActions.manage);


  List<Map<String, dynamic>> get _visibleOfferings => [
    for (final offering in _offerings)
      if (widget.courseId == null ||
          int.tryParse('${offering['course_id']}') == widget.courseId)
        offering,
  ];

  List<Map<String, dynamic>> get _visibleMeetings => [
    for (final meeting in _meetings)
      if (widget.courseId == null ||
          int.tryParse('${meeting['course_id']}') == widget.courseId ||
          _visibleOfferings.any((o) => '${o['id']}' == '${meeting['offering']}'))
        meeting,
  ];

  Future<void> _load() async {
    if (!mounted) return;
    final version = ++_loadVersion;
    final scope = Map<String, int>.of(_scope);
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        _dio.get('/api/v1/scheduling/course-meetings/', queryParameters: scope),
        _dio.get('/api/v1/scheduling/course-planning/offerings/', queryParameters: scope),
        _dio.get('/api/v1/scheduling/course-planning/terms/', queryParameters: scope),
        _dio.get('/api/course/courses/', queryParameters: {...scope, 'page_size': 200}),
        _dio.get('/api/v1/profiles/instructors/', queryParameters: {...scope, 'status': 'active'}),
      ]);
      if (!mounted || version != _loadVersion || _scope.toString() != scope.toString()) return;
      setState(() {
        _loadedScope = scope;
        _meetings = apiListPayload(results[0].data);
        _offerings = apiListPayload(results[1].data);
        _terms = apiListPayload(results[2].data);
        _courses = apiListPayload(results[3].data);
        _instructors = apiListPayload(results[4].data);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || version != _loadVersion || _scope.toString() != scope.toString()) return;
      setState(() { _loading = false; _error = 'دریافت اطلاعات ناموفق بود'; });
    }
  }

  static const _guestClientOrigin = String.fromEnvironment('PHDROOM_GUEST_CLIENT_ORIGIN');
  Uri? _guestOrigin() {
    final url = Uri.tryParse(_guestClientOrigin);
    if (url == null || url.scheme != 'https' || url.host.isEmpty ||
        url.userInfo.isNotEmpty || url.hasQuery || url.hasFragment ||
        (url.path.isNotEmpty && url.path != '/')) return null;
    return url;
  }

  Map<String, dynamic> _guestData(dynamic response) {
    final body = response is Map ? response['data'] : null;
    if (body is! Map) throw const FormatException('Guest invite response');
    return Map<String, dynamic>.from(body);
  }

  Future<void> _guestSettings(String kind, Object? key, {bool enable = false}) async {
    final id = int.tryParse('$key');
    final origin = _guestOrigin();
    if (id == null || id < 1 || origin == null || !mounted) {
      if (mounted) ToastService().showError(context, 'نشانی معتبر برنامهٔ مهمان تنظیم نشده است.');
      return;
    }
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
    final path = '/api/v1/online-meetings/academic-guests/$kind/$id/';
    try {
      final status = _guestData((await _dio.get(path, queryParameters: scope)).data);
      if (!mounted || _scope.toString() != scope.toString()) return;
      var enabled = status['enabled'] == true;
      String? link;
      var busy = false;
      String? error;
      if (enable && !enabled) {
        try {
          final result = _guestData((await _dio.post(path, queryParameters: scope,
            data: {'operation': 'rotate'})).data);
          final token = result['token'];
          if (result['enabled'] != true || token is! String || !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
            throw const FormatException('Guest token');
          }
          enabled = true;
          link = origin.replace(path: '/', fragment: '/guest/$token').toString();
        } catch (_) {
          error = 'رکورد ذخیره شد؛ فعال‌سازی مهمان تأیید نشد. دوباره تلاش کنید.';
        }
      }
      if (!mounted || _scope.toString() != scope.toString()) return;
      await showDialog<void>(context: context, barrierDismissible: false,
        builder: (dialog) => StatefulBuilder(builder: (context, update) {
          Future<void> change(String operation) async {
            if (busy || _scope.toString() != scope.toString()) return;
            update(() { busy = true; error = null; });
            try {
              final result = _guestData((await _dio.post(path, queryParameters: scope,
                data: {'operation': operation})).data);
              if (!context.mounted) return;
              final token = result['token'];
              if (operation == 'rotate' &&
                  (token is! String || !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token))) {
                throw const FormatException('Guest token');
              }
              if (result['enabled'] != (operation == 'rotate')) throw const FormatException('Guest state');
              update(() {
                enabled = operation == 'rotate';
                link = enabled ? origin.replace(path: '/', fragment: '/guest/$token').toString() : null;
              });
            } catch (_) {
              if (context.mounted) update(() => error = 'تغییر تأیید نشد؛ دوباره تلاش کنید.');
            } finally { if (context.mounted) update(() => busy = false); }
          }
          return AlertDialog(
            title: const Text('ورود مهمان'),
            content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(enabled ? 'ورود مهمان فعال است. ساخت پیوند تازه، پیوند قبلی را باطل می‌کند.' :
                enable ? 'برای فعال‌کردن مهمان، پیوند ورود را بسازید.' : 'ورود مهمان غیرفعال است.'),
              if (link != null) ...[
                const SizedBox(height: 10), SelectableText(link!),
                TextButton.icon(onPressed: busy ? null : () => Clipboard.setData(ClipboardData(text: link!)),
                  icon: const Icon(Icons.copy), label: const Text('کپی پیوند')),
              ],
              if (error != null) Text(error!),
              if (busy) const LinearProgressIndicator(),
            ])),
            actions: [
              if (enabled) TextButton(onPressed: busy ? null : () => change('revoke'), child: const Text('لغو دسترسی مهمان')),
              FilledButton(onPressed: busy ? null : () => change('rotate'), child: Text(enabled ? 'ساخت پیوند تازه' : 'فعال‌سازی و ساخت پیوند')),
              TextButton(onPressed: busy ? null : () => Navigator.pop(dialog), child: const Text('بستن')),
            ],
          );
        }));
    } catch (_) {
      if (mounted) ToastService().showError(context, 'مدیریت پیوند تأیید نشد؛ از گزینهٔ پیوند مهمان همان ردیف دوباره تلاش کنید.');
    }
  }

  Future<void> _createTerm() async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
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
    if (save != true || !_canMutate(scope)) return;
    try {
      await _dio.post('/api/v1/scheduling/course-planning/terms/', queryParameters: scope, data: {
        'code': code.text.trim(), 'title_fa': title.text.trim(), 'starts_on': start.text.trim(), 'ends_on': end.text.trim(), 'status': 'active',
      });
      if (mounted) { ToastService().showSuccess(context, 'بازهٔ آموزشی فعال شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'ثبت بازهٔ آموزشی انجام نشد: $e'); }
  }

  Future<void> _createOffering() async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
    final availableCourses = _courses.where((row) =>
      (widget.courseId == null || int.tryParse('${row['id']}') == widget.courseId) &&
      row['is_published'] != false && row['is_active'] != false).toList();
    if (_terms.isEmpty || availableCourses.isEmpty) {
      ToastService().showError(context, 'برای برنامه‌ریزی دوره، ابتدا بازهٔ آموزشی و دوره را تعریف کنید.');
      return;
    }
    int? termId = int.tryParse('${_terms.first['id']}');
    int? courseId = int.tryParse('${availableCourses.first['id']}');
    final capacity = TextEditingController(text: '30');
    int? instructorUserId;
    bool allowGuest = false;
    final save = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (context, setDialog) => AlertDialog(
      title: const Text('ایجاد ارائهٔ دوره'),
      content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(value: termId, decoration: const InputDecoration(labelText: 'بازهٔ آموزشی'), items: _terms.map((e) => DropdownMenuItem(value: int.tryParse('${e['id']}'), child: Text('${e['title_fa'] ?? e['code']}'))).toList(), onChanged: (v) => setDialog(() => termId = v)),
        DropdownButtonFormField<int>(value: courseId, decoration: const InputDecoration(labelText: 'دورهٔ منتشرشده'), items: availableCourses.map((e) => DropdownMenuItem(value: int.tryParse('${e['id']}'), child: Text('${e['title'] ?? e['title_fa'] ?? 'دوره'}'))).toList(), onChanged: (v) => setDialog(() => courseId = v)),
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
        if (_guestOrigin() != null) CheckboxListTile(value: allowGuest, onChanged: (value) => setDialog(() => allowGuest = value == true), title: const Text('اجازه ورود مهمان')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('انتشار ارائه'))],
    )));
    if (save != true || !_canMutate(scope)) return;
    if (termId == null || courseId == null) { ToastService().showError(context, 'بازهٔ آموزشی و دوره را انتخاب کنید.'); return; }
    final course = _courses.firstWhere((e) => '${e['id']}' == '$courseId');
    try {
      final created = await _dio.post('/api/v1/scheduling/course-planning/offerings/', queryParameters: scope, data: {
        'term': termId, 'course_id': courseId, 'title_fa': course['title'] ?? course['title_fa'] ?? '',
        'capacity': int.tryParse(capacity.text) ?? 30, 'status': 'published',
        'delivery_mode': 'online',
        if (instructorUserId != null) 'primary_instructor_id': instructorUserId,
      });
      if (mounted) {
        ToastService().showSuccess(context, 'ارائه منتشر شد');
        await _load();
        if (allowGuest && mounted && _canMutate(scope)) {
          final id = created.data is Map && created.data['data'] is Map ? created.data['data']['id'] : null;
          await _guestSettings('class', id, enable: true);
        }
      }
    } catch (e) { if (mounted) ToastService().showError(context, 'ایجاد ارائه انجام نشد: $e'); }
  }

  Future<void> _createMeeting() async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
    final availableOfferings = _visibleOfferings.where((row) =>
      row['status'] == 'published').toList();
    if (availableOfferings.isEmpty) {
      ToastService().showError(context, 'ابتدا یک دوره منتشرشده و ارائهٔ فعال برای آن تعریف کنید.');
      return;
    }
    int? offeringId = int.tryParse('${availableOfferings.first['id']}');
    final topic = TextEditingController();
    final description = TextEditingController();
    final duration = TextEditingController(text: '60');
    DateTime starts = DateTime.now().add(const Duration(hours: 1));
    bool allowGuest = false;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('تعریف جلسهٔ دوره'),
        content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<int>(value: offeringId, decoration: const InputDecoration(labelText: 'دوره'),
            items: availableOfferings.map((o) => DropdownMenuItem(value: int.tryParse('${o['id']}'), child: Text('${o['title_fa'] ?? 'دوره'} · #${o['course_id'] ?? '—'}'))).toList(),
            onChanged: (v) => setDialog(() => offeringId = v)),
          TextField(controller: topic, decoration: const InputDecoration(labelText: 'عنوان جلسه')),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'توضیحات')),
          TextField(controller: duration, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مدت (دقیقه)')),
          if (_guestOrigin() != null) CheckboxListTile(value: allowGuest, onChanged: (value) => setDialog(() => allowGuest = value == true), title: const Text('اجازه ورود مهمان')),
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
    if (saved != true || !_canMutate(scope)) return;
    if (offeringId == null || topic.text.trim().isEmpty || (int.tryParse(duration.text) ?? 0) < 1) {
      ToastService().showError(context, 'دوره، عنوان و مدت معتبر را وارد کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      final created = await _dio.post('/api/v1/scheduling/course-meetings/', queryParameters: scope, data: {
        'offering': offeringId, 'topic': topic.text.trim(), 'description': description.text.trim(),
        'starts_at': starts.toUtc().toIso8601String(), 'duration_minutes': int.parse(duration.text),
      });
      if (!mounted) return;
      ToastService().showSuccess(context, 'جلسه ثبت شد');
      await _load();
      if (allowGuest && mounted && _canMutate(scope)) {
        final id = created.data is Map && created.data['data'] is Map ? created.data['data']['id'] : null;
        await _guestSettings('session', id, enable: true);
      }
    } catch (e) {
      if (mounted) ToastService().showError(context, 'ثبت جلسه انجام نشد: $e');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _cancel(Map<String, dynamic> row) async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('لغو جلسه'), content: Text('جلسهٔ «${row['topic'] ?? ''}» لغو شود؟'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('بازگشت')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('لغو جلسه'))],
    ));
    if (yes != true || !_canMutate(scope)) return;
    try {
      await _dio.delete('/api/v1/scheduling/course-meetings/${row['id']}/', queryParameters: scope);
      if (mounted) { ToastService().showSuccess(context, 'جلسه لغو شد'); await _load(); }
    } catch (e) { if (mounted) ToastService().showError(context, 'لغو جلسه انجام نشد: $e'); }
  }

  Future<void> _transition(Map<String, dynamic> row, String action) async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
    try {
      await _dio.post('/api/v1/scheduling/course-meetings/${row['id']}/$action/', queryParameters: scope);
      if (mounted) {
        ToastService().showSuccess(context, action == 'start' ? 'جلسه شروع شد' : 'جلسه پایان یافت');
        await _load();
      }
    } catch (e) {
      if (mounted) ToastService().showError(context, 'تغییر وضعیت جلسه انجام نشد: $e');
    }
  }

  Future<void> _editMeeting(Map<String, dynamic> row) async {
    if (!mounted || _loading || _saving) return;
    final scope = Map<String, int>.of(_scope);
    if (!_canMutate(scope)) return;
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
    if (save != true || !_canMutate(scope)) return;
    final minutes = int.tryParse(duration.text);
    if (topic.text.trim().isEmpty || minutes == null || minutes < 1 || minutes > 600) {
      ToastService().showError(context, 'عنوان و مدت معتبر بین ۱ تا ۶۰۰ دقیقه وارد کنید.');
      return;
    }
    try {
      await _dio.patch('/api/v1/scheduling/course-meetings/${row['id']}/', queryParameters: scope, data: {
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
    final canManage = !_loading && _error == null && _canMutate(_scope);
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
                        Text(widget.courseId == null ? 'کلاس‌ها و جلسات دوره‌ها' : 'کلاس‌ها و جلسات این دوره', style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink)),
                        const SizedBox(height: 4),
                        Text('دوره‌ها و جلسه‌های این مؤسسه؛ اتاق آنلاین هنگام ورود استاد در محیط اصلی پی‌اچ‌دی روم آماده می‌شود.', style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted)),
                      ],
                    ),
                  ),
                  if (!widget.dedicated)
                    IconButton(tooltip: 'فضای مدیریت کلاس‌ها و جلسات',
                      onPressed: () => context.push('/calendar-scheduling/academics'),
                      icon: const Icon(Icons.open_in_new)),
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
                  if (canManage && _guestOrigin() != null && _visibleOfferings.isNotEmpty)
                    PopupMenuButton<int>(
                      tooltip: 'پیوند مهمان کلاس',
                      onSelected: (id) => _guestSettings('class', id),
                      itemBuilder: (_) => [
                        for (final row in _visibleOfferings)
                          if (row['status'] == 'published' && int.tryParse('${row['id']}') != null)
                            PopupMenuItem(value: int.parse('${row['id']}'), child: Text('${row['title_fa'] ?? row['id']}')),
                      ],
                      icon: const Icon(Icons.link),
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
            if (widget.dedicated && !_loading && _error == null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminTokens.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('کلاس‌ها و ارائه‌های آموزشی',
                    style: AdminText.ts(14, FontWeight.w800, AdminTokens.ink)),
                  if (_visibleOfferings.isEmpty)
                    const Padding(padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('هنوز کلاسی تعریف نشده است.')),
                  if (_visibleOfferings.isNotEmpty)
                    ConstrainedBox(constraints: const BoxConstraints(maxHeight: 160),
                      child: ListView.separated(shrinkWrap: true,
                        itemCount: _visibleOfferings.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = _visibleOfferings[i];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.school_outlined),
                            title: Text('${row['title_fa'] ?? 'کلاس'}'),
                            subtitle: Text('دوره #${row['course_id'] ?? '—'} · کلاس #${row['id']}'),
                            trailing: Text(row['status'] == 'published'
                              ? 'منتشرشده' : 'منتشرنشده'),
                          );
                        })),
                ]),
              ),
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
                        : _visibleMeetings.isEmpty
                            ? const Center(child: Text('هنوز جلسه‌ای برای دوره‌های این مؤسسه تعریف نشده است.'))
                            : ListView.separated(
                                itemCount: _visibleMeetings.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final row = _visibleMeetings[index];
                                  final start = DateTime.tryParse('${row['starts_at'] ?? ''}')?.toLocal();
                                  final status = switch (row['status']) {
                                    'live' => 'در حال برگزاری',
                                    'ended' => 'پایان‌یافته',
                                    'cancelled' => 'لغوشده',
                                    _ => 'زمان‌بندی‌شده',
                                  };
                                  final actions = <Widget>[];
                                  if (canManage && _guestOrigin() != null && (row['status'] == 'scheduled' || row['status'] == 'live')) {
                                    actions.add(IconButton(tooltip: 'پیوند مهمان جلسه', onPressed: () => _guestSettings('session', row['id']), icon: const Icon(Icons.link)));
                                  }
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
