import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'homepage_preview.dart';

/// The backend is the source of truth for the field registry and the owner's
/// global role. This editor never publishes changes implicitly.
class PhdRoomHomepageEditor extends StatefulWidget {
  const PhdRoomHomepageEditor({super.key});
  static const menuUrl = '/phdroom/homepage';

  @override
  State<PhdRoomHomepageEditor> createState() => _PhdRoomHomepageEditorState();
}

class _PhdRoomHomepageEditorState extends State<PhdRoomHomepageEditor> {
  static const _url = '/api/v1/phdroom-home/owner/';
  final _api = ApiClient().dio;
  final _schema = <String, Map<String, dynamic>>{};
  final _fields = <String, String>{};
  final _persisted = <String, String>{};
  List<Map<String, dynamic>> _history = [];
  int _version = 0;
  int _published = 0;
  int _generation = 0;
  bool _busy = false;
  bool _hasDraft = false;
  String? _error;
  String? _group;
  String? _selectedKey;
  bool get _dirty => _fields.entries.any((e) => _persisted[e.key] != e.value);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is! Map) throw const FormatException('پاسخ سرور معتبر نیست');
    return Map<String, dynamic>.from(value);
  }

  void _accept(dynamic payload, {bool replace = true}) {
    final data = _map(payload);
    if (data['schema_version'] != 1) {
      throw const FormatException('نسخهٔ محتوای سایت پشتیبانی نمی‌شود');
    }
    final schema = _map(data['schema']);
    final fields = _map(data['fields']);
    _schema
      ..clear()
      ..addAll(schema.map((key, value) => MapEntry(key, _map(value))));
    _persisted
      ..clear()
      ..addAll(fields.map((key, value) => MapEntry(key, value as String)));
    if (replace) {
      _fields
        ..clear()
        ..addAll(_persisted);
      _generation++;
    }
    _version = data['version'] as int;
    _published = data['published_version'] as int;
    _hasDraft = data['has_unpublished_changes'] == true;
    _history = (data['history'] as List).map(_map).toList();
    _group ??= _schema.values.first['group'] as String;
  }

  String _message(Object error) {
    if (error is DioException) {
      if (error.response?.statusCode == 409) {
        return 'نسخهٔ جدیدتری ذخیره شده است. پیش از تلاش مجدد صفحه را تازه‌سازی کنید.';
      }
      if ([401, 403, 404].contains(error.response?.statusCode)) {
        return 'این بخش فقط برای مالک پی‌اچ‌دی روم با مجوز مدیریت محتوا فعال است.';
      }
      final data = error.response?.data;
      if (data is Map && data.isNotEmpty) {
        final first = data.entries.first;
        final label = _schema[first.key]?['label'] ?? '';
        return '$label ${first.value}';
      }
      return 'ارتباط با سرور برقرار نشد. دوباره تلاش کنید.';
    }
    return error.toString();
  }

  Future<void> _perform(Future<void> Function() task) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _perform(() async {
    final response = await _api.get(_url);
    if (mounted) setState(() => _accept(response.data));
  });

  Future<void> _save() => _perform(() async {
    // Each image has its own request; never create a huge proxy-bound body.
    final changes = Map<String, String>.fromEntries(
      _fields.entries.where((e) => _persisted[e.key] != e.value),
    );
    final text = <String, String>{};
    final batches = <Map<String, String>>[];
    for (final entry in changes.entries) {
      if (_schema[entry.key]?['kind'] == 'image') {
        batches.add({entry.key: entry.value});
      } else {
        text[entry.key] = entry.value;
      }
    }
    if (text.isNotEmpty) batches.insert(0, text);
    for (final batch in batches) {
      final response = await _api.post(
        _url,
        data: {'operation': 'save', 'version': _version, 'changes': batch},
      );
      if (!mounted) return;
      setState(() => _accept(response.data, replace: false));
    }
    if (mounted) _toast('پیش‌نویس ذخیره شد؛ هنوز منتشر نشده است.');
  });

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _confirm(String title, String detail) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأیید'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _publish() async {
    if (!await _confirm(
          'انتشار صفحهٔ اصلی',
          'این پیش‌نویس جایگزین محتوای عمومی سایت خواهد شد. ادامه می‌دهید؟',
        ) ||
        !mounted)
      return;
    await _perform(() async {
      final response = await _api.post(
        _url,
        data: {'operation': 'publish', 'version': _version},
      );
      if (!mounted) return;
      setState(() => _accept(response.data));
      _toast('نسخهٔ جدید منتشر شد.');
    });
  }

  Future<void> _rollback(int version) async {
    if (!await _confirm(
          'بازگشت به نسخهٔ $version',
          'محتوای این نسخه به صورت یک انتشار جدید ثبت خواهد شد و پیش‌نویس فعلی جایگزین می‌شود.',
        ) ||
        !mounted)
      return;
    await _perform(() async {
      final response = await _api.post(
        _url,
        data: {
          'operation': 'rollback',
          'version': _version,
          'target_version': version,
        },
      );
      if (!mounted) return;
      setState(() => _accept(response.data));
      _toast('نسخهٔ پیشین دوباره منتشر شد.');
    });
  }

  Future<void> _pick(String key) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final format = _imageFormat(bytes);
      if (format == null)
        throw const FormatException('فقط PNG، JPEG و WebP پذیرفته می‌شود');
      final value = 'data:image/$format;base64,${base64Encode(bytes)}';
      final limit = _schema[key]!['max_length'] as int;
      if (value.length > limit)
        throw const FormatException(
          'تصویر بزرگ است؛ تصویر کوچک‌تری انتخاب کنید.',
        );
      if (mounted)
        setState(() {
          _fields[key] = value;
          _error = null;
        });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  String? _imageFormat(Uint8List bytes) {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) return 'jpeg';
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47)
      return 'png';
    if (String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP')
      return 'webp';
    return null;
  }

  Widget _image(String value) {
    if (value.isEmpty)
      return const Text('تصویر اصلی طراحی سایت استفاده می‌شود.');
    try {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          base64Decode(value.split(',').last),
          height: 160,
          width: double.infinity,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              const Text('پیش‌نمایش تصویر ممکن نیست.'),
        ),
      );
    } catch (_) {
      return const Text('پیش‌نمایش تصویر ممکن نیست.');
    }
  }

  Widget _field(String key, Map<String, dynamic> spec) {
    final label = spec['label'] as String;
    final value = _fields[key] ?? '';
    if (key == 'hero.transition') {
      return _choiceField(key, label, const {
        'cinematic': 'حرکت سینمایی',
        'fade': 'محو و ظاهرشدن',
      });
    }
    if (key == 'hero.animation.mode') {
      return _choiceField(key, label, const {
        'automatic': 'چرخش خودکار',
        'paused': 'مکث',
      });
    }
    if (key == 'metrics.mode') {
      return _choiceField(key, label, const {
        'live': 'دادهٔ زنده',
        'fallback': 'مقادیر پیش‌فرض',
      });
    }
    if (key == 'hero.order' || key == 'tour.order' || key == 'faq.order') {
      final order = _orderSlots(key);
      final first = key == 'faq.order' ? 1 : 0;
      final nameFor = key == 'hero.order'
          ? (int slot) => _fields['hero.$slot.label'] ?? 'اسلاید ${slot + 1}'
          : key == 'tour.order'
          ? (int slot) => _fields['tour.$slot.title'] ?? 'بخش ${slot + 1}'
          : (int slot) => _fields['faq.$slot.question'] ?? 'پرسش $slot';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (var position = 0; position < order.length; position++)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${position + 1}')),
                title: Text(nameFor(order[position])),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: 'انتقال به بالا',
                      onPressed: _busy || position == 0
                          ? null
                          : () => _moveOrder(key, order[position], -1),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'انتقال به پایین',
                      onPressed: _busy || position == order.length - 1
                          ? null
                          : () => _moveOrder(key, order[position], 1),
                      icon: const Icon(Icons.arrow_downward),
                    ),
                    IconButton(
                      tooltip: 'حذف از نمایش',
                      onPressed: _busy || order.length == 1
                          ? null
                          : () => _setOrderVisible(key, order[position], false),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ),
            ),
          for (var slide = first; slide < first + 5; slide++)
            if (!order.contains(slide))
              ListTile(
                title: Text(nameFor(slide)),
                subtitle: const Text('در پیش‌نمایش پنهان است'),
                trailing: IconButton(
                  tooltip: 'افزودن به نمایش',
                  onPressed: _busy
                      ? null
                      : () => _setOrderVisible(key, slide, true),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ),
        ],
      );
    }
    if (key.startsWith('hero.') && key.endsWith('.accent')) {
      return _accentField(key, label, value);
    }
    if (spec['kind'] == 'image') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            const SizedBox(height: 8),
            _image(value),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(key),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('انتخاب تصویر'),
                ),
                TextButton(
                  onPressed: _busy || value.isEmpty
                      ? null
                      : () => setState(() => _fields[key] = ''),
                  child: const Text('بازگشت به تصویر اصلی'),
                ),
              ],
            ),
          ],
        ),
      );
    }
    final limit = spec['max_length'] as int;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey('$key-$_generation'),
        enabled: !_busy,
        keyboardType:
            key == 'hero.interval_ms' || key.startsWith('metrics.fallback.')
            ? TextInputType.number
            : TextInputType.text,
        initialValue: value,
        maxLength: limit,
        maxLines: limit > 200 ? 4 : 1,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onChanged: (value) => setState(() => _fields[key] = value),
      ),
    );
  }

  void _selectField(String key) {
    final spec = _schema[key];
    if (spec == null) return;
    setState(() {
      _group = spec['group'] as String;
      _selectedKey = key;
    });
  }

  List<int> _orderSlots(String key) {
    final first = key == 'faq.order' ? 1 : 0;
    final fallback = List<int>.generate(5, (index) => first + index);
    final parsed = (_fields[key] ?? fallback.join(','))
        .split(',')
        .map(int.tryParse)
        .toList();
    if (parsed.isEmpty ||
        parsed.length > 5 ||
        parsed.any((item) => item == null)) {
      return fallback;
    }
    final order = parsed.cast<int>();
    return order.toSet().length == order.length &&
            order.every((item) => item >= first && item < first + 5)
        ? order
        : fallback;
  }

  void _setOrderVisible(String key, int slot, bool visible) {
    final order = _orderSlots(key);
    if (visible && !order.contains(slot)) {
      order.add(slot);
    } else if (!visible && order.length > 1) {
      order.remove(slot);
    }
    setState(() => _fields[key] = order.join(','));
  }

  void _moveOrder(String key, int slot, int step) {
    final order = _orderSlots(key);
    final position = order.indexOf(slot);
    final destination = (position + step).clamp(0, order.length - 1);
    if (position == destination) return;
    order.removeAt(position);
    order.insert(destination, slot);
    setState(() => _fields[key] = order.join(','));
  }

  Widget _accentField(String key, String label, String value) {
    const palette = [
      '#5ebaff',
      '#71dbff',
      '#c29aff',
      '#52efd6',
      '#ffb964',
      '#ffffff',
      '#222b45',
      '#f06a77',
    ];
    final valid = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value);
    final color = valid
        ? Color(int.parse(value.substring(1), radix: 16) | 0xff000000)
        : Colors.transparent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey('$key-$_generation'),
        enabled: !_busy,
        initialValue: value,
        maxLength: 7,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          prefixIcon: Icon(Icons.circle, color: color),
          suffixIcon: IconButton(
            tooltip: 'انتخاب رنگ',
            onPressed: _busy
                ? null
                : () async {
                    final selected = await showDialog<String>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(label),
                        content: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hex in palette)
                              IconButton(
                                tooltip: hex,
                                onPressed: () => Navigator.pop(context, hex),
                                icon: Icon(
                                  Icons.circle,
                                  color: Color(
                                    int.parse(hex.substring(1), radix: 16) |
                                        0xff000000,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) {
                      setState(() => _fields[key] = selected);
                    }
                  },
            icon: const Icon(Icons.palette_outlined),
          ),
        ),
        onChanged: (next) => setState(() => _fields[key] = next),
      ),
    );
  }

  Widget _choiceField(String key, String label, Map<String, String> choices) {
    final value = _fields[key] ?? choices.keys.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
          SegmentedButton<String>(
            segments: [
              for (final entry in choices.entries)
                ButtonSegment(value: entry.key, label: Text(entry.value)),
            ],
            selected: {choices.containsKey(value) ? value : choices.keys.first},
            onSelectionChanged: _busy
                ? null
                : (selected) => setState(() => _fields[key] = selected.first),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _schema.values.map((e) => e['group'] as String).toSet();
    final entries = _schema.entries
        .where(
          (e) =>
              e.value['group'] == _group &&
              (_selectedKey == null || e.key == _selectedKey),
        )
        .toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'مدیریت صفحه اصلی پی‌اچ‌دی روم',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'نسخهٔ منتشرشده: $_published  |  ${_dirty
                    ? "تغییرات ذخیره‌نشده"
                    : _hasDraft
                    ? "پیش‌نویس منتشرنشده"
                    : "بدون تغییر منتشرنشده"}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy || !_dirty ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('ذخیره پیش‌نویس'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _busy || _dirty || !_hasDraft ? null : _publish,
                    icon: const Icon(Icons.publish),
                    label: const Text('انتشار'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!_dirty ||
                                await _confirm(
                                  'تازه‌سازی',
                                  'تغییرات ذخیره‌نشده کنار گذاشته می‌شوند.',
                                )) {
                              if (mounted) await _load();
                            }
                          },
                    icon: const Icon(Icons.refresh),
                    label: const Text('تازه‌سازی'),
                  ),
                ],
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (groups.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final group in groups)
                      ChoiceChip(
                        label: Text(group),
                        selected: _group == group,
                        onSelected: _busy
                            ? null
                            : (_) => setState(() {
                                _group = group;
                                _selectedKey = null;
                              }),
                      ),
                  ],
                ),
                if (_selectedKey != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _selectedKey = null),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('نمایش همهٔ کنترل‌های این بخش'),
                    ),
                  ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final editor = Column(
                      children: [
                        for (final entry in entries)
                          _field(entry.key, entry.value),
                      ],
                    );
                    final preview = SizedBox(
                      height: 650,
                      child: HomepagePreview(
                        fields: _fields,
                        onSelect: _selectField,
                      ),
                    );
                    return constraints.maxWidth >= 900
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: editor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(flex: 3, child: Card(child: preview)),
                            ],
                          )
                        : Column(
                            children: [
                              Card(child: preview),
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: editor,
                                ),
                              ),
                            ],
                          );
                  },
                ),
                const Divider(),
                Text(
                  'تاریخچهٔ انتشار',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                ListTile(
                  title: const Text('نسخهٔ اصلی طراحی سایت'),
                  trailing: TextButton(
                    onPressed: _busy || _published == 0
                        ? null
                        : () => _rollback(0),
                    child: const Text('بازگردانی'),
                  ),
                ),
                for (final item in _history)
                  ListTile(
                    title: Text('نسخهٔ ${item['version']}'),
                    subtitle: Text('${item['published_at']}'),
                    trailing: TextButton(
                      onPressed: _busy || item['version'] == _published
                          ? null
                          : () => _rollback(item['version'] as int),
                      child: const Text('بازگردانی'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
