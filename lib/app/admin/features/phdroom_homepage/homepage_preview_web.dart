import 'dart:async';
import 'dart:convert';
// ignore: deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class HomepagePreview extends StatefulWidget {
  const HomepagePreview({
    required this.fields,
    required this.onSelect,
    super.key,
  });

  final Map<String, String> fields;
  final ValueChanged<String> onSelect;

  @override
  State<HomepagePreview> createState() => _HomepagePreviewState();
}

class _HomepagePreviewState extends State<HomepagePreview> {
  static int _nextView = 0;
  late final String _viewType;
  late final html.IFrameElement _frame;
  late final String _origin;
  StreamSubscription<html.MessageEvent>? _messages;
  bool _ready = false;
  bool _handshakeStarted = false;
  bool _linkTesting = false;
  int _nextRevision = 0;
  int? _pendingRevision;
  String? _selected;
  Map<String, String> _lastFields = {};

  @override
  void initState() {
    super.initState();
    _viewType = 'phdroom-homepage-preview-' + (_nextView++).toString();
    final location = Uri.base;
    final hostname = location.host.split(':').first;
    final local = hostname == 'localhost' || hostname == '127.0.0.1';
    final previewBase = const String.fromEnvironment(
      'PHDROOM_HOMEPAGE_PREVIEW_URL',
    );
    final url = previewBase.isNotEmpty
        ? Uri.parse(previewBase)
        : Uri(
            scheme: local ? 'http' : 'https',
            host: local ? '127.0.0.1' : 'phdroom.ir',
            port: local ? 18108 : null,
          );
    _origin = url.origin;
    final previewUri = url.replace(
      queryParameters: {
        ...url.queryParameters,
        'phdroom-editor-preview': '1',
        'phdroom-editor-origin': location.origin,
      },
    );
    _frame = html.IFrameElement()
      ..src = previewUri.toString()
      ..title = 'پیش‌نمایش واقعی صفحهٔ اصلی پی‌اچ‌دی روم'
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.backgroundColor = '#fff';
    _frame.setAttribute(
      'sandbox',
      'allow-scripts allow-same-origin allow-forms allow-popups',
    );
    _frame.referrerPolicy = 'strict-origin-when-cross-origin';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int _) => _frame,
    );
    _messages = html.window.onMessage.listen(_onMessage);
  }

  @override
  void didUpdateWidget(covariant HomepagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready) _sendFields();
  }

  void _onMessage(html.MessageEvent event) {
    if (event.source != _frame.contentWindow || event.origin != _origin) return;
    final data = event.data;
    if (data is! Map || data['type'] != 'phdroom-homepage-editor') return;
    if (data['action'] == 'ready') {
      if (_handshakeStarted) return;
      _handshakeStarted = true;
      _ready = true;
      _sendFields(full: true);
    } else if (data['action'] == 'ack' &&
        data['revision'] == _pendingRevision) {
      _pendingRevision = null;
      _linkTest(_linkTesting);
      _sendFields();
    } else if (data['action'] == 'select' && data['key'] is String) {
      final key = data['key'] as String;
      _selected = key;
      widget.onSelect(key);
      if (mounted) setState(() {});
    }
  }

  void _sendFields({bool full = false}) {
    if (!_ready || _pendingRevision != null) return;
    final fields = full
        ? Map<String, String>.from(widget.fields)
        : Map<String, String>.fromEntries(
            widget.fields.entries.where(
              (entry) => _lastFields[entry.key] != entry.value,
            ),
          );
    if (fields.isEmpty) return;
    _lastFields = Map<String, String>.from(widget.fields);
    final revision = ++_nextRevision;
    _pendingRevision = revision;
    _frame.contentWindow?.postMessage(
      jsonDecode(
        jsonEncode({
          'type': 'phdroom-homepage-editor',
          'action': 'set-fields',
          'revision': revision,
          'fields': fields,
        }),
      ),
      _origin,
    );
  }

  void _linkTest(bool enabled) {
    _frame.contentWindow?.postMessage({
      'type': 'phdroom-homepage-editor',
      'action': 'link-test',
      'enabled': enabled,
    }, _origin);
  }

  @override
  void dispose() {
    _messages?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          widget.fields['metrics.mode'] == 'fallback'
              ? 'حالت فعال: مقادیر پیش‌فرض CMS · منبع زنده: /api/v1/subscriptions/public/summary/'
              : 'حالت فعال: دادهٔ زنده از /api/v1/subscriptions/public/summary/ · در نبود داده، پیش‌فرض CMS',
          textDirection: TextDirection.rtl,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            const Expanded(child: Text('برای انتخاب، روی بخش دلخواه بزنید')),
            PopupMenuButton<String>(
              tooltip: 'اندازهٔ پیش‌نمایش',
              icon: const Icon(Icons.devices_outlined),
              onSelected: (width) {
                _frame.style.width = width;
                _frame.style.maxWidth = '100%';
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: '390px', child: Text('موبایل')),
                PopupMenuItem(value: '768px', child: Text('تبلت')),
                PopupMenuItem(value: '100%', child: Text('دسکتاپ')),
              ],
            ),
            IconButton(
              tooltip: _linkTesting ? 'پایان آزمودن لینک‌ها' : 'آزمودن لینک‌ها',
              onPressed: () async {
                if (_linkTesting) {
                  setState(() => _linkTesting = false);
                  _linkTest(false);
                  return;
                }
                final enabled = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('آزمودن پیوندها'),
                    content: const Text(
                      'حالت آزمودن لینک‌ها یک بار برای پیش‌نمایش فعال است.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('بستن'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('فعال‌کردن'),
                      ),
                    ],
                  ),
                );
                if (enabled != null) {
                  setState(() => _linkTesting = enabled);
                  _linkTest(enabled);
                }
              },
              icon: Icon(
                _linkTesting ? Icons.edit_outlined : Icons.open_in_new,
              ),
            ),
          ],
        ),
      ),
      if (_selected != null)
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text('انتخاب‌شده: $_selected'),
          ),
        ),
      Expanded(child: HtmlElementView(viewType: _viewType)),
    ],
  );
}
