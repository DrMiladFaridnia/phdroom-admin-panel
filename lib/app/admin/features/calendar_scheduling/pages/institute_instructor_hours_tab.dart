import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/providers/online_meetings_host.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

const _endpoint = '/api/v1/scheduling/instructor-availability/';
const _weekdays = [
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
  'شنبه',
  'یکشنبه',
];
const _weekOrder = [5, 6, 0, 1, 2, 3, 4];
typedef _Row = Map<String, dynamic>;

List<_Row> _rows(Object? raw) => raw is List
    ? raw.whereType<Map>().map((r) => Map<String, dynamic>.from(r)).toList()
    : const [];
String _fa(Object? value) => (value ?? '').toString().toPersianDigit();
String _hm(Object? raw) {
  final value = (raw ?? '').toString();
  return _fa(value.length > 5 ? value.substring(0, 5) : value);
}

String _iso(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
String _jalali(DateTime date) {
  final j = Jalali.fromDateTime(date);
  return _fa('${j.day} ${j.formatter.mN} ${j.year}');
}

String _displayDate(Object? raw) {
  final value = DateTime.tryParse((raw ?? '').toString());
  return value == null ? '' : _jalali(value);
}

String _problem(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    if (status == 403)
      return 'مجوز مشاهده یا تغییر ساعت کاری مدرس‌ها در این مؤسسه را ندارید.';
    if (status == 401) return 'اعتبار ورود تمام شده؛ دوباره وارد پنل شوید.';
    if (status == 404) return 'ساعت کاری یا مدرس در این مؤسسه در دسترس نیست.';
    final data = error.response?.data;
    if (data is Map) {
      final message =
          data['detail'] ?? data['message'] ?? data.values.firstOrNull;
      if (message is String && message.isNotEmpty) return message;
      if (message is List && message.isNotEmpty && message.first is String)
        return message.first as String;
    }
  }
  return 'عملیات کامل نشد. دوباره تلاش کنید.';
}

/// Institution-level instructor calendars, not the legacy counselor/branch feed.
class InstituteInstructorHoursTab extends ConsumerStatefulWidget {
  const InstituteInstructorHoursTab({super.key, required this.regionId});
  final int regionId;
  @override
  ConsumerState<InstituteInstructorHoursTab> createState() =>
      _InstituteInstructorHoursTabState();
}

class _InstituteInstructorHoursTabState
    extends ConsumerState<InstituteInstructorHoursTab> {
  List<_Row> _instructors = const [], _shifts = const [], _blocks = const [];
  int? _selected;
  int _revision = 0;
  bool _loading = true, _saving = false, _canManage = false;
  String? _error;
  Map<String, int> get _scope => {
    'center_id': -1,
    'region_id': widget.regionId,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int? instructor}) async {
    final revision = ++_revision;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await hostOnlineMeetingsDio.get<dynamic>(
        _endpoint,
        queryParameters: {
          ..._scope,
          if (instructor != null) 'instructor_profile_id': instructor,
        },
      );
      if (!mounted || revision != _revision) return;
      final data = (response.data as Map)['data'] as Map;
      final instructors = _rows(data['instructors'])
          .where((r) => r['id'] is int)
          .toList();
      final selected = instructors.any((r) => r['id'] == instructor)
          ? instructor
          : instructors.firstOrNull?['id'] as int?;
      setState(() {
        _instructors = instructors;
        _selected = selected;
        _canManage = data['can_manage'] == true;
        _shifts = instructor == selected ? _rows(data['shifts']) : const [];
        _blocks = instructor == selected ? _rows(data['blocks']) : const [];
      });
      if (selected != null && selected != instructor) {
        await _load(instructor: selected);
      }
    } catch (e) {
      if (mounted && revision == _revision) {
        setState(() {
          _error = _problem(e);
          _canManage = false;
          _instructors = _shifts = _blocks = const [];
        });
      }
    } finally {
      if (mounted && revision == _revision) setState(() => _loading = false);
    }
  }

  Future<void> _create({required bool block, int? weekday}) async {
    final instructor = _selected;
    if (!_canManage || _saving || _loading || instructor == null) return;
    final result = await showDialog<_Row>(
      context: context,
      builder: (_) => _HoursDialog(block: block, weekday: weekday),
    );
    if (!mounted || result == null || _selected != instructor || !_canManage)
      return;
    await _write(
      () => hostOnlineMeetingsDio.post<dynamic>(
        _endpoint,
        queryParameters: _scope,
        data: {'instructor_profile_id': instructor, ...result},
      ),
    );
  }

  Future<void> _delete(_Row row, {required bool block}) async {
    final id = row['id'];
    if (!_canManage || _saving || _loading || id is! int) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(block ? 'حذف زمان غیرکاری' : 'حذف ساعت کاری'),
        content: const Text(
          'این بازه از تقویم مدرس حذف شود؟ جلسه‌های ثبت‌شده تغییر نمی‌کنند.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف بازه'),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true || !_canManage) return;
    await _write(
      () => hostOnlineMeetingsDio.delete<dynamic>(
        '$_endpoint$id/',
        queryParameters: {..._scope, 'kind': block ? 'block' : 'shift'},
      ),
    );
  }

  Future<void> _write(Future<Response<dynamic>> Function() action) async {
    if (_saving || _loading) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ref.read(calendarSyncProvider.notifier).bump();
      await _load(instructor: _selected);
    } catch (e) {
      if (mounted) setState(() => _error = _problem(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _rule(_Row row, {required bool block}) {
    final from = _displayDate(row['date'] ?? row['start_date']);
    final to = _displayDate(row['end_date']);
    final clock = row['start_time'] == null
        ? 'تمام روز'
        : '${_hm(row['start_time'])} تا ${_hm(row['end_time'])}';
    final days = to.isNotEmpty && to != from
        ? '${from.isEmpty ? 'تا' : '$from تا'} $to'
        : from;
    final reason = (row['reason'] ?? '').toString();
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(block && days.isNotEmpty ? days : clock),
      subtitle: block
          ? Text(reason.isEmpty ? clock : '$clock • $reason')
          : (days.isEmpty ? null : Text(days)),
      trailing: _canManage
          ? IconButton(
              tooltip: 'حذف بازه',
              onPressed: _loading || _saving
                  ? null
                  : () => _delete(row, block: block),
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = _canManage && !_loading && !_saving && _selected != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('تقویم ساعت کاری مدرس‌ها', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text(
          'زمان‌های کاری هفتگی و روزها یا ساعت‌های غیرکاری هر مدرس در برنامه‌ریزی درس بررسی می‌شوند. ساعت‌ها به وقت تهران هستند.',
        ),
        const SizedBox(height: 14),
        if (_loading || _saving) const LinearProgressIndicator(),
        if (_error case final message?)
          Card(
            color: theme.colorScheme.errorContainer,
            child: ListTile(
              title: Text(
                message,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
              trailing: IconButton(
                tooltip: 'تلاش دوباره',
                onPressed: _loading || _saving
                    ? null
                    : () => _load(instructor: _selected),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        if (_instructors.isNotEmpty)
          DropdownButtonFormField<int>(
            key: ValueKey(_selected),
            initialValue: _selected,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'انتخاب مدرس',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            items: [
              for (final row in _instructors)
                DropdownMenuItem(
                  value: row['id'] as int,
                  child: Text(
                    '${row['full_name'] ?? ''}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _loading || _saving
                ? null
                : (id) {
                    if (id != null && id != _selected) _load(instructor: id);
                  },
          )
        else if (!_loading && _error == null)
          const Text('هنوز مدرس فعالی در این مؤسسه پیدا نشد.'),
        if (_selected != null && !_loading && _instructors.isNotEmpty) ...[
          const SizedBox(height: 16),
          if (!_canManage)
            const Text('فقط مشاهده؛ اجازهٔ تغییر این تقویم را ندارید.'),
          Text('ساعت کاری هفتگی', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          if (_shifts.isEmpty)
            const Text('هنوز ساعت کاری ثبت نشده؛ محدودیت هفتگی اعمال نمی‌شود.'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 940
                  ? 4
                  : c.maxWidth >= 620
                  ? 3
                  : c.maxWidth >= 420
                  ? 2
                  : 1;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final day in _weekOrder)
                    SizedBox(
                      width: (c.maxWidth - (columns - 1) * 8) / columns,
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ListTile(
                              dense: true,
                              title: Text(
                                _weekdays[day],
                                style: theme.textTheme.titleSmall,
                              ),
                              trailing: _canManage
                                  ? IconButton(
                                      tooltip:
                                          'افزودن ساعت کاری به ${_weekdays[day]}',
                                      onPressed: enabled
                                          ? () => _create(
                                              block: false,
                                              weekday: day,
                                            )
                                          : null,
                                      icon: const Icon(Icons.add, size: 20),
                                    )
                                  : null,
                            ),
                            for (final row in _shifts.where(
                              (r) => r['weekday'] == day,
                            ))
                              _rule(row, block: false),
                            if (!_shifts.any((r) => r['weekday'] == day))
                              const Padding(
                                padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
                                child: Text('بدون بازهٔ ثبت‌شده'),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                'عدم‌حضور در تاریخ مشخص',
                style: theme.textTheme.titleMedium,
              ),
              if (_canManage)
                FilledButton.tonalIcon(
                  onPressed: enabled ? () => _create(block: true) : null,
                  icon: const Icon(Icons.event_busy_outlined),
                  label: const Text('ثبت زمان غیرکاری'),
                ),
            ],
          ),
          if (_blocks.isEmpty) const Text('زمان غیرکاری ثبت نشده است.'),
          for (final row in _blocks) Card(child: _rule(row, block: true)),
        ],
      ],
    );
  }
}

class _HoursDialog extends StatefulWidget {
  const _HoursDialog({required this.block, this.weekday});
  final bool block;
  final int? weekday;
  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  late DateTime _date = DateTime.now().toUtc().add(
    const Duration(hours: 3, minutes: 30),
  );
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 16, minute: 0);
  bool _allDay = true;
  String? _error;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String _clock(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final value = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: DateTime(_date.year, _date.month, _date.day),
        includeTime: false,
        title: 'تاریخ زمان غیرکاری',
      ),
    );
    if (mounted && value != null) setState(() => _date = value);
  }

  Future<void> _pickTime({required bool start}) async {
    final value = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || value == null) return;
    setState(() {
      if (start) {
        _start = value;
      } else {
        _end = value;
      }
      _error = null;
    });
  }

  void _confirm() {
    final timed = !widget.block || !_allDay;
    if (timed && _clock(_start).compareTo(_clock(_end)) >= 0) {
      setState(
        () => _error = 'ساعت پایان باید بعد از ساعت شروع و در همان روز باشد.',
      );
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'kind': widget.block ? 'block' : 'shift',
      if (!widget.block) 'weekday': widget.weekday,
      if (widget.block) 'date': _iso(_date),
      if (timed) 'start_time': _clock(_start),
      if (timed) 'end_time': _clock(_end),
      if (widget.block && _reason.text.trim().isNotEmpty)
        'reason': _reason.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.block
          ? 'ثبت زمان غیرکاری'
          : 'ساعت کاری ${_weekdays[widget.weekday!]}',
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.block) ...[
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_jalali(_date)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تمام روز'),
              value: _allDay,
              onChanged: (value) => setState(() {
                _allDay = value;
                _error = null;
              }),
            ),
          ],
          if (!widget.block || !_allDay)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _pickTime(start: true),
                  child: Text('شروع: ${_fa(_clock(_start))}'),
                ),
                OutlinedButton(
                  onPressed: () => _pickTime(start: false),
                  child: Text('پایان: ${_fa(_clock(_end))}'),
                ),
              ],
            ),
          if (widget.block)
            TextField(
              controller: _reason,
              maxLength: 180,
              decoration: const InputDecoration(labelText: 'دلیل (اختیاری)'),
            ),
          if (_error case final message?)
            Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('انصراف'),
      ),
      FilledButton(onPressed: _confirm, child: const Text('ثبت بازه')),
    ],
  );
}
