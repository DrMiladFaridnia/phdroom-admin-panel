import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;
import 'package:support_center/support_center.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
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

class CenterTicketInboxView extends ConsumerStatefulWidget {
  const CenterTicketInboxView({super.key});

  @override
  ConsumerState<CenterTicketInboxView> createState() =>
      _CenterTicketInboxViewState();
}

class _CenterTicketInboxViewState extends ConsumerState<CenterTicketInboxView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<TenantTicket> _tickets = const [];
  final _searchCtrl = TextEditingController();
  String _queueFilter = _all;
  String _statusFilter = _all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  (int, int)? _scopeOrNull() {
    if (!mounted) return null;
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canManageTenantSupportProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _tickets = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _tickets.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final rows = await ref.read(supportCenterRepositoryProvider).listTickets(
            centerId: scope.$1,
            regionId: scope.$2,
            queue: _queueFilter == _all ? null : _queueFilter,
            status: _statusFilter == _all ? null : _statusFilter,
          );
      if (!mounted) return;
      setState(() {
        _tickets = rows;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'بارگذاری صندوق تیکت ناموفق بود';
      });
    }
  }

  List<TenantTicket> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _tickets;
    return _tickets.where((t) {
      final hay =
          '${t.subject} ${t.description} ${SupportCenterStrings.queueLabelOf(t.queue)} '
          '${SupportCenterStrings.statusLabelOf(t.status)} ${t.category}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    final ok = await showAdminDialog<bool>(
      context,
      title: SupportCenterStrings.createTicket,
      subtitle: 'عنوان، صف و شرح را وارد کنید',
      icon: Icons.confirmation_number_outlined,
      width: 600,
      height: 520,
      body: const _CreateTicketBody(),
    );
    if (ok == true) await _load(soft: true);
  }

  Future<void> _openDetail(TenantTicket ticket) async {
    await showAdminDialog<void>(
      context,
      title: ticket.subject,
      subtitle: SupportCenterStrings.detailTitle,
      icon: Icons.forum_outlined,
      width: 720,
      height: 640,
      body: _TicketDetailBody(ticketId: ticket.id),
      actions: [
        KitSecondaryButton(
          label: 'صفحه کامل',
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            context.go('/support/center/tickets/${ticket.id}');
          },
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
    await _load(soft: true);
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageTenantSupportProvider);
    if (!canManage) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AdminTokens.border),
                    boxShadow: AdminTokens.softShadow(context),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 36,
                        color: AdminTokens.blue.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'دسترسی ندارید',
                        style: AdminText.ts(
                          18,
                          FontWeight.w900,
                          AdminTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        SupportCenterStrings.noPermission,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          13,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final openCount =
        _tickets.where((t) => t.status == 'open' || t.status == 'pending').length;
    final resolved =
        _tickets.where((t) => t.status == 'resolved' || t.status == 'closed').length;
    final billing = _tickets.where((t) => t.queue == 'billing').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: SupportCenterStrings.inboxTitle,
          value: CommerceFormat.qty(_tickets.length),
          icon: Icons.inbox_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز / در انتظار',
          value: CommerceFormat.qty(openCount),
          icon: Icons.mark_email_unread_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'حل‌شده / بسته',
          value: CommerceFormat.qty(resolved),
          icon: Icons.task_alt_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'صف مالی',
          value: CommerceFormat.qty(billing),
          icon: Icons.payments_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _queueFilter,
              items: const [
                (_all, 'همه صف‌ها'),
                ('general', 'عمومی'),
                ('billing', 'مالی'),
                ('technical', 'فنی'),
                ('clinical_admin', 'اداری بالینی'),
              ],
              onChanged: (v) {
                setState(() => _queueFilter = v ?? _all);
                _load(soft: true);
              },
            ),
          ),
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('open', 'باز'),
                ('pending', 'در انتظار'),
                ('resolved', 'حل‌شده'),
                ('closed', 'بسته'),
              ],
              onChanged: (v) {
                setState(() => _statusFilter = v ?? _all);
                _load(soft: true);
              },
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی عنوان یا شرح…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: SupportCenterStrings.createTicket,
            icon: Icons.add_rounded,
            onPressed: _openCreate,
          ),
          AdminButton(
            label: SupportCenterStrings.refresh,
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => _load(soft: true),
          ),
        ],
      ),
      child: _table(),
    );
  }

  Widget _table() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _tickets.isEmpty
              ? SupportCenterStrings.emptyTickets
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('عنوان', flex: 3),
        AdminColumn('صف', flex: 2),
        AdminColumn('دسته', flex: 1),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn('تاریخ', flex: 2),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final t in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('عنوان', t.subject),
              AdminMobileField(
                'صف',
                _Pill(
                  label: SupportCenterStrings.queueLabelOf(t.queue),
                  bg: _queueColors(t.queue).$1,
                  fg: _queueColors(t.queue).$2,
                ),
              ),
              AdminMobileField(
                'دسته',
                t.category.isEmpty ? 'عادی' : t.category,
              ),
              AdminMobileField(
                'وضعیت',
                _Pill(
                  label: SupportCenterStrings.statusLabelOf(t.status),
                  bg: _statusColors(t.status).$1,
                  fg: _statusColors(t.status).$2,
                ),
              ),
              AdminMobileField('تاریخ', _ticketJalali(t.createdAt)),
            ],
            cells: [
              Text(t.subject, style: adminCellStyle(bold: true)),
              _Pill(
                label: SupportCenterStrings.queueLabelOf(t.queue),
                bg: _queueColors(t.queue).$1,
                fg: _queueColors(t.queue).$2,
              ),
              Text(
                t.category.isEmpty ? 'عادی' : t.category,
                style: adminCellStyle(),
              ),
              _Pill(
                label: SupportCenterStrings.statusLabelOf(t.status),
                bg: _statusColors(t.status).$1,
                fg: _statusColors(t.status).$2,
              ),
              Text(_ticketJalali(t.createdAt), style: adminCellStyle()),
              AdminRowActionIcon(
                icon: Icons.visibility_outlined,
                tooltip: SupportCenterStrings.detailTitle,
                onTap: () => _openDetail(t),
              ),
            ],
          ),
      ],
    );
  }
}

class _CreateTicketBody extends ConsumerStatefulWidget {
  const _CreateTicketBody();

  @override
  ConsumerState<_CreateTicketBody> createState() => _CreateTicketBodyState();
}

class _CreateTicketBodyState extends ConsumerState<_CreateTicketBody> {
  final _busy = ValueNotifier(false);
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _queue = 'general';
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final subject = _subjectCtrl.text.trim();
    if (subject.isEmpty) {
      setState(() => _error = 'عنوان الزامی است');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(supportCenterRepositoryProvider).createTicket(
            centerId: center.centerId,
            regionId: center.regionId,
            subject: subject,
            description: _descCtrl.text.trim(),
            queue: _queue,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تیکت ایجاد شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'ایجاد تیکت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitFieldLabel(SupportCenterStrings.subjectLabel, required: true),
                TextField(
                  controller: _subjectCtrl,
                  decoration: const InputDecoration(hintText: 'عنوان تیکت'),
                ),
                const SizedBox(height: 14),
                KitFieldLabel(SupportCenterStrings.queueLabel),
                AdminDropdown<String>(
                  value: _queue,
                  items: const [
                    ('general', 'عمومی'),
                    ('billing', 'مالی'),
                    ('technical', 'فنی'),
                    ('clinical_admin', 'اداری بالینی'),
                  ],
                  onChanged: (v) => setState(() => _queue = v ?? 'general'),
                ),
                const SizedBox(height: 14),
                KitFieldLabel(SupportCenterStrings.descriptionLabel),
                TextField(
                  controller: _descCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(hintText: 'شرح درخواست'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: adminCellStyle().copyWith(color: AdminTokens.red)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            KitSecondaryButton(
              label: 'انصراف',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
            ),
            const SizedBox(width: 10),
            AdminPrimaryButton(
              busy: _busy,
              label: SupportCenterStrings.createTicket,
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}

class _TicketDetailBody extends ConsumerStatefulWidget {
  const _TicketDetailBody({required this.ticketId});
  final int ticketId;

  @override
  ConsumerState<_TicketDetailBody> createState() => _TicketDetailBodyState();
}

class _TicketDetailBodyState extends ConsumerState<_TicketDetailBody> {
  bool _loading = true;
  TenantTicket? _ticket;
  List<TenantTicketMessage> _messages = const [];
  final _replyCtrl = TextEditingController();
  bool _internal = false;
  String? _message;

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
    setState(() {
      _loading = true;
      _message = null;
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
        _messages = msgs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'بارگذاری جزئیات ناموفق بود';
      });
    }
  }

  Future<void> _send() async {
    final body = _replyCtrl.text.trim();
    if (body.isEmpty) {
      setState(() => _message = 'متن پاسخ الزامی است');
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
      setState(() => _message = 'ارسال پاسخ ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final ticket = _ticket;
    if (ticket == null) {
      return Text(_message ?? SupportCenterStrings.emptyTickets, style: adminCellStyle());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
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
          ],
        ),
        const SizedBox(height: 10),
        Text(
          ticket.description.isEmpty ? 'بدون شرح' : ticket.description,
          style: adminCellStyle(),
        ),
        const Divider(height: 24),
        Expanded(
          child: _messages.isEmpty
              ? Text(SupportCenterStrings.emptyMessages, style: adminCellStyle())
              : ListView.separated(
                  itemCount: _messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final m = _messages[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AdminTokens.box(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            m.isInternal ? 'یادداشت داخلی' : 'پاسخ',
                            style: adminSoftCellStyle(),
                          ),
                          const SizedBox(height: 4),
                          Text(m.body, style: adminCellStyle()),
                          const SizedBox(height: 4),
                          Text(_ticketJalali(m.createdAt), style: adminSoftCellStyle()),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _replyCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: SupportCenterStrings.replyLabel,
          ),
        ),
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
              onPressed: _send,
            ),
          ],
        ),
        if (_message != null)
          Text(_message!, style: adminCellStyle().copyWith(color: AdminTokens.red)),
      ],
    );
  }
}
