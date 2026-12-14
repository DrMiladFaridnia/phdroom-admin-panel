import 'dart:typed_data';

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:secure_messaging/secure_messaging.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _msgJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

class SecureMessagingThreadView extends ConsumerStatefulWidget {
  const SecureMessagingThreadView({super.key, required this.threadId});

  final int threadId;

  @override
  ConsumerState<SecureMessagingThreadView> createState() =>
      _SecureMessagingThreadViewState();
}

class _SecureMessagingThreadViewState
    extends ConsumerState<SecureMessagingThreadView> {
  bool _loading = true;
  String? _error;
  SecureThread? _thread;
  List<SecureMessage> _messages = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  final _bodyCtrl = TextEditingController();
  final _attachTitleCtrl = TextEditingController(text: 'پیوست');
  bool _attachmentReady = false;
  int? _lastDocId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _bodyCtrl.dispose();
    _attachTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(canUseMessagingProvider)) {
      setState(() {
        _loading = false;
        _messages = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(secureMessagingRepositoryProvider);
      final thread = await repo.getThread(
        centerId: center.centerId,
        regionId: center.regionId,
        threadId: widget.threadId,
      );
      final msgs = await repo.listMessages(
        centerId: center.centerId,
        regionId: center.regionId,
        threadId: widget.threadId,
      );
      var cases = <ClinicalCaseData>[];
      try {
        cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      var clients = <ClientSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _thread = thread;
        _messages = msgs;
        _cases = cases;
        _clients = clients;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت رشته پیام';
      });
    }
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) {
        return c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim();
      }
    }
    return 'مراجع';
  }

  String _caseLabel(int caseId) {
    for (final c in _cases) {
      if (c.id == caseId) {
        final code = c.code.trim().isEmpty ? 'پرونده' : 'پرونده ${c.code.trim()}';
        return '$code · ${_clientName(c.primaryClientId)}';
      }
    }
    return 'پرونده';
  }

  String _sender(SecureMessage message) {
    final clientId = message.senderClientId;
    if (clientId != null && clientId > 0) return _clientName(clientId);
    return 'مرکز';
  }

  String get _subject {
    final thread = _thread;
    if (thread == null) return SecureMessagingStrings.threadTitle;
    final subject = thread.subject.trim();
    return subject.isEmpty ? 'گفتگو' : subject;
  }

  Future<void> _send() async {
    final body = _bodyCtrl.text.trim();
    if (body.isEmpty && !_attachmentReady) {
      ToastService().showError(context, 'متن پیام یا پیوست لازم است');
      return;
    }
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(secureMessagingRepositoryProvider).sendMessage(
            centerId: center.centerId,
            regionId: center.regionId,
            threadId: widget.threadId,
            body: body,
            documentId: _attachmentReady ? _lastDocId : null,
          );
      _bodyCtrl.clear();
      _attachmentReady = false;
      _lastDocId = null;
      if (!mounted) return;
      ToastService().showSuccess(context, 'پیام ارسال شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ارسال پیام ناموفق بود');
    }
  }

  Future<void> _attachPlaceholder() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final bytes = Uint8List.fromList(
        'secure-messaging-attachment'.codeUnits,
      );
      final doc = await ref.read(secureMessagingRepositoryProvider).uploadDocument(
            centerId: center.centerId,
            regionId: center.regionId,
            threadId: widget.threadId,
            title: _attachTitleCtrl.text.trim().isEmpty
                ? 'پیوست'
                : _attachTitleCtrl.text.trim(),
            bytes: bytes,
            filename: 'note.txt',
            contentType: 'text/plain',
          );
      if (!mounted) return;
      setState(() {
        _lastDocId = doc.id;
        _attachmentReady = true;
      });
      ToastService().showSuccess(context, 'پیوست آماده ارسال است');
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'آپلود پیوست ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canUse = ref.watch(canUseMessagingProvider);
    if (!canUse) {
      return const Scaffold(
        body: Center(child: Text(SecureMessagingStrings.noPermission)),
      );
    }
    final thread = _thread;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: SecureMessagingStrings.threadTitle,
          value: CommerceFormat.qty(_messages.length),
          icon: Icons.chat_bubble_outline,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پرونده',
          value: thread == null ? '—' : _caseLabel(thread.caseId),
          icon: Icons.folder_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'وضعیت',
          value: thread == null
              ? '—'
              : SecureMessagingStrings.threadStatusLabel(thread.status),
          icon: Icons.flag_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: SecureMessagingStrings.inboxTitle,
            icon: Icons.arrow_forward,
            kind: AdminButtonKind.ghost,
            onPressed: () => context.go('/secure-messaging'),
          ),
          Flexible(
            child: Text(
              _subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminCellStyle(bold: true),
            ),
          ),
          AdminButton(
            label: SecureMessagingStrings.refresh,
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (thread != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _caseLabel(thread.caseId),
                style: adminSoftCellStyle(),
              ),
            ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Text(
                      SecureMessagingStrings.emptyMessages,
                      style: adminCellStyle(),
                    ),
                  )
                : ListView.separated(
                    itemCount: _messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final message = _messages[i];
                      final body = message.body.trim().isEmpty
                          ? 'بدون متن'
                          : message.body.trim();
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: AdminTokens.box(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(_sender(message), style: adminSoftCellStyle()),
                            const SizedBox(height: 4),
                            Text(body, style: adminCellStyle()),
                            const SizedBox(height: 4),
                            Text(
                              message.documentId == null
                                  ? _msgJalali(message.sentAt)
                                  : '${_msgJalali(message.sentAt)} · پیوست',
                              style: adminSoftCellStyle(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _bodyCtrl,
            label: SecureMessagingStrings.messageHint,
            icon: Icons.chat_bubble_outline,
            maxLines: 3,
            hint: 'متن پیام را بنویسید',
          ),
          const SizedBox(height: 10),
          KitTextField(
            controller: _attachTitleCtrl,
            label: SecureMessagingStrings.attachTitle,
            icon: Icons.attach_file_outlined,
            hint: 'عنوان پیوست',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AdminButton(
                label: _attachmentReady
                    ? 'پیوست آماده است'
                    : SecureMessagingStrings.attachFile,
                icon: Icons.attach_file_outlined,
                kind: AdminButtonKind.ghost,
                onPressed: _attachPlaceholder,
              ),
              AdminButton(
                label: SecureMessagingStrings.sendMessage,
                icon: Icons.send_rounded,
                onPressed: _send,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
