import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;
import 'package:support_center/support_center.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _ticketJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: AdminText.ts(AdminText.caption, FontWeight.w600, fg),
      ),
    );
  }
}

(Color, Color) _statusColors(String status) {
  switch (status) {
    case 'open':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'pending':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'resolved':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'closed':
      return (AdminTokens.border, AdminTokens.muted);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

(Color, Color) _queueColors(String queue) {
  switch (queue) {
    case 'billing':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'technical':
      return (AdminTokens.purplePale, AdminTokens.purple);
    case 'clinical_admin':
      return (AdminTokens.tealPale, AdminTokens.teal);
    default:
      return (AdminTokens.bluePale, AdminTokens.blue);
  }
}

class CenterTicketDetailView extends ConsumerStatefulWidget {
  const CenterTicketDetailView({super.key, required this.ticketId});

  final int ticketId;

  @override
  ConsumerState<CenterTicketDetailView> createState() =>
      _CenterTicketDetailViewState();
}

class _CenterTicketDetailViewState extends ConsumerState<CenterTicketDetailView> {
  bool _loading = true;
  String? _error;
  TenantTicket? _ticket;
  List<TenantTicketMessage> _messages = const [];
  String _status = 'open';
  bool _internal = false;

  final _replyCtrl = TextEditingController();

  static const _knownStatuses = ['open', 'pending', 'resolved', 'closed'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(canManageTenantSupportProvider)) {
      setState(() {
        _loading = false;
        _ticket = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(supportCenterRepositoryProvider);
      final ticket = await repo.getTicket(
        centerId: center.centerId,
        regionId: center.regionId,
        ticketId: widget.ticketId,
      );
      final msgs = await repo.listMessages(
        centerId: center.centerId,
        regionId: center.regionId,
        ticketId: widget.ticketId,
      );
      if (!mounted) return;
      setState(() {
        _ticket = ticket;
        _status = ticket.status;
        _messages = msgs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری جزئیات تیکت ناموفق بود';
      });
    }
  }

  List<(String, String)> get _statusItems {
    const base = <(String, String)>[
      ('open', 'باز'),
      ('pending', 'در انتظار'),
      ('resolved', 'حل‌شده'),
      ('closed', 'بسته'),
    ];
    if (_knownStatuses.contains(_status)) return base;
    return [
      ...base,
      (_status, SupportCenterStrings.statusLabelOf(_status)),
    ];
  }

  Future<void> _updateStatus() async {
    final ticket = _ticket;
    if (ticket == null) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final updated =
          await ref.read(supportCenterRepositoryProvider).updateTicket(
                centerId: center.centerId,
                regionId: center.regionId,
                ticketId: ticket.id,
                status: _status,
              );
      if (!mounted) return;
      setState(() => _ticket = updated);
      ToastService().showSuccess(context, 'وضعیت به‌روز شد');
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'به‌روزرسانی وضعیت ناموفق بود');
    }
  }

  Future<void> _sendReply() async {
    final body = _replyCtrl.text.trim();
    if (body.isEmpty) {
      ToastService().showError(context, 'متن پاسخ الزامی است');
      return;
    }
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(supportCenterRepositoryProvider).sendMessage(
            centerId: center.centerId,
            regionId: center.regionId,
            ticketId: widget.ticketId,
            body: body,
            isInternal: _internal,
          );
      _replyCtrl.clear();
      if (!mounted) return;
      ToastService().showSuccess(context, 'پاسخ ثبت شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ارسال پاسخ ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageTenantSupportProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text(SupportCenterStrings.noPermission)),
      );
    }
    final ticket = _ticket;
    final subject = ticket == null || ticket.subject.trim().isEmpty
        ? SupportCenterStrings.detailTitle
        : ticket.subject.trim();
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: ticket == null && !_loading && _error == null,
      emptyTitle: SupportCenterStrings.emptyTickets,
      kpis: [
        AdminKpiData(
          label: SupportCenterStrings.queueLabel,
          value: ticket == null
              ? '—'
              : SupportCenterStrings.queueLabelOf(ticket.queue),
          icon: Icons.inbox_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: SupportCenterStrings.statusLabel,
          value: ticket == null
              ? '—'
              : SupportCenterStrings.statusLabelOf(ticket.status),
          icon: Icons.flag_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پیام‌ها',
          value: CommerceFormat.qty(_messages.length),
          icon: Icons.chat_bubble_outline,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: SupportCenterStrings.inboxTitle,
            icon: Icons.arrow_forward,
            kind: AdminButtonKind.ghost,
            onPressed: () => context.go('/support/center/tickets'),
          ),
          Flexible(
            child: Text(
              subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminCellStyle(bold: true),
            ),
          ),
          AdminButton(
            label: SupportCenterStrings.refresh,
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
        ],
      ),
      child: ticket == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Pill(
                      label: SupportCenterStrings.queueLabelOf(ticket.queue),
                      bg: _queueColors(ticket.queue).$1,
                      fg: _queueColors(ticket.queue).$2,
                    ),
                    _Pill(
                      label: SupportCenterStrings.statusLabelOf(ticket.status),
                      bg: _statusColors(ticket.status).$1,
                      fg: _statusColors(ticket.status).$2,
                    ),
                    if (ticket.category.trim().isNotEmpty)
                      Text(ticket.category.trim(), style: adminSoftCellStyle()),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AdminTokens.box(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ticket.description.trim().isEmpty
                            ? 'بدون شرح'
                            : ticket.description.trim(),
                        style: adminCellStyle(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ایجاد ${_ticketJalali(ticket.createdAt)}'
                        '${ticket.updatedAt == null ? '' : ' · به‌روزرسانی ${_ticketJalali(ticket.updatedAt)}'}',
                        style: adminSoftCellStyle(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      child: AdminDropdown<String>(
                        value: _statusItems.any((e) => e.$1 == _status)
                            ? _status
                            : _statusItems.first.$1,
                        items: _statusItems,
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                    ),
                    AdminButton(
                      label: 'ذخیره وضعیت',
                      icon: Icons.save_outlined,
                      onPressed: _updateStatus,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('پیام‌ها', style: AdminText.header),
                const SizedBox(height: 8),
                Expanded(
                  child: _messages.isEmpty
                      ? Text(
                          SupportCenterStrings.emptyMessages,
                          style: adminCellStyle(),
                        )
                      : ListView.separated(
                          itemCount: _messages.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final message = _messages[i];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: AdminTokens.box(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    message.isInternal
                                        ? SupportCenterStrings.internalNote
                                        : 'پاسخ',
                                    style: adminSoftCellStyle(),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(message.body, style: adminCellStyle()),
                                  const SizedBox(height: 4),
                                  Text(
                                    _ticketJalali(message.createdAt),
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
                  controller: _replyCtrl,
                  label: SupportCenterStrings.replyLabel,
                  icon: Icons.reply_outlined,
                  maxLines: 3,
                  hint: 'پاسخ یا یادداشت را بنویسید',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: _internal,
                      onChanged: (v) => setState(() => _internal = v ?? false),
                    ),
                    const Text(SupportCenterStrings.internalNote),
                    const Spacer(),
                    AdminButton(
                      label: SupportCenterStrings.sendReply,
                      icon: Icons.send_rounded,
                      onPressed: _sendReply,
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
