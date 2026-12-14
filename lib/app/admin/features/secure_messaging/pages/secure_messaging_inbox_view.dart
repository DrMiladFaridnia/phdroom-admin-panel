import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:secure_messaging/secure_messaging.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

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

class SecureMessagingInboxView extends ConsumerStatefulWidget {
  const SecureMessagingInboxView({super.key});

  @override
  ConsumerState<SecureMessagingInboxView> createState() =>
      _SecureMessagingInboxViewState();
}

class _SecureMessagingInboxViewState
    extends ConsumerState<SecureMessagingInboxView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<SecureThread> _threads = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  final _searchCtrl = TextEditingController();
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
    if (!ref.read(canUseMessagingProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _threads = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _threads.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final (centerId, regionId) = scope;
      final rows =
          await ref.read(secureMessagingRepositoryProvider).listThreads(
                centerId: centerId,
                regionId: regionId,
              );

      var cases = <ClinicalCaseData>[];
      try {
        cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}

      var clients = <ClientSummary>[];
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: centerId,
              regionId: regionId,
            );
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _threads = rows;
        _cases = cases;
        _clients = clients;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت صندوق گفتگو';
      });
    }
  }

  String _caseLabel(int caseId) {
    for (final c in _cases) {
      if (c.id == caseId) {
        final code = c.code.isEmpty ? 'پرونده' : 'پرونده ${c.code}';
        final client = _clientName(c.primaryClientId);
        return '$code · $client';
      }
    }
    return 'پرونده';
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) {
        return c.fullName.isEmpty ? 'مراجع' : c.fullName;
      }
    }
    return 'مراجع';
  }

  List<SecureThread> get _filtered {
    final q = _searchCtrl.text.trim();
    return _threads.where((t) {
      if (_statusFilter != _all && t.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final subject = t.subject.isEmpty ? 'گفتگو' : t.subject;
      final hay =
          '$subject ${_caseLabel(t.caseId)} ${SecureMessagingStrings.threadStatusLabel(t.status)}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    final ok = await showAdminDialog<bool>(
      context,
      title: SecureMessagingStrings.newThread,
      subtitle: 'پرونده و موضوع گفتگوی امن را مشخص کنید',
      icon: Icons.forum_outlined,
      width: 600,
      height: 480,
      body: _CreateThreadBody(cases: _cases, clients: _clients),
    );
    if (ok == true) await _load(soft: true);
  }

  @override
  Widget build(BuildContext context) {
    final canUse = ref.watch(canUseMessagingProvider);
    if (!canUse) {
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
                        SecureMessagingStrings.noPermission,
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

    final open = _threads.where((t) => t.status == 'open').length;
    final closed = _threads.where((t) => t.status == 'closed').length;
    final msgs = _threads.fold<int>(0, (a, t) => a + t.messageCount);

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: SecureMessagingStrings.inboxTitle,
          value: CommerceFormat.qty(_threads.length),
          icon: Icons.forum_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز',
          value: CommerceFormat.qty(open),
          icon: Icons.mark_chat_unread_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بسته',
          value: CommerceFormat.qty(closed),
          icon: Icons.mark_chat_read_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'کل پیام‌ها',
          value: CommerceFormat.qty(msgs),
          icon: Icons.chat_bubble_outline,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('open', 'باز'),
                ('closed', 'بسته'),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی موضوع یا پرونده…',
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
            label: SecureMessagingStrings.newThread,
            icon: Icons.add_rounded,
            onPressed: _openCreate,
          ),
          AdminButton(
            label: SecureMessagingStrings.refresh,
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
          _threads.isEmpty
              ? SecureMessagingStrings.emptyThreads
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('موضوع', flex: 3),
        AdminColumn('پرونده', flex: 3),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('پیام‌ها', flex: 1),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final t in rows)
          AdminRowData(
            mobile: [
              AdminMobileField(
                'موضوع',
                t.subject.isEmpty ? 'گفتگو' : t.subject,
              ),
              AdminMobileField('پرونده', _caseLabel(t.caseId)),
              AdminMobileField(
                'وضعیت',
                _Pill(
                  label: SecureMessagingStrings.threadStatusLabel(t.status),
                  bg: t.status == 'closed'
                      ? AdminTokens.border
                      : AdminTokens.greenPale,
                  fg: t.status == 'closed'
                      ? AdminTokens.muted
                      : AdminTokens.green,
                ),
              ),
              AdminMobileField('پیام‌ها', CommerceFormat.qty(t.messageCount)),
            ],
            cells: [
              Text(
                t.subject.isEmpty ? 'گفتگو' : t.subject,
                style: adminCellStyle(bold: true),
              ),
              Text(_caseLabel(t.caseId), style: adminCellStyle()),
              _Pill(
                label: SecureMessagingStrings.threadStatusLabel(t.status),
                bg: t.status == 'closed'
                    ? AdminTokens.border
                    : AdminTokens.greenPale,
                fg: t.status == 'closed' ? AdminTokens.muted : AdminTokens.green,
              ),
              Text(CommerceFormat.qty(t.messageCount), style: adminCellStyle()),
              AdminRowActionIcon(
                icon: Icons.chevron_left,
                tooltip: SecureMessagingStrings.threadTitle,
                onTap: () => context.go('/secure-messaging/threads/${t.id}'),
              ),
            ],
          ),
      ],
    );
  }
}

class _CreateThreadBody extends ConsumerStatefulWidget {
  const _CreateThreadBody({required this.cases, required this.clients});

  final List<ClinicalCaseData> cases;
  final List<ClientSummary> clients;

  @override
  ConsumerState<_CreateThreadBody> createState() => _CreateThreadBodyState();
}

class _CreateThreadBodyState extends ConsumerState<_CreateThreadBody> {
  final _busy = ValueNotifier(false);
  final _subjectCtrl = TextEditingController();
  List<TaxonomyOption> _case = const [];
  String? _error;

  @override
  void dispose() {
    _busy.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  String _clientName(int clientId) {
    for (final c in widget.clients) {
      if (c.clientId == clientId) {
        return c.fullName.isEmpty ? 'مراجع' : c.fullName;
      }
    }
    return 'مراجع';
  }

  List<TaxonomyOption> get _caseOpts => [
        for (final c in widget.cases)
          if (c.isOpen)
            TaxonomyOption(
              value: c.id,
              label: c.code.isEmpty
                  ? _clientName(c.primaryClientId)
                  : 'پرونده ${c.code} · ${_clientName(c.primaryClientId)}',
            ),
      ];

  Future<void> _submit() async {
    if (_busy.value) return;
    final caseId = _case.isEmpty ? null : int.tryParse('${_case.first.value}');
    if (caseId == null || caseId <= 0) {
      setState(() => _error = 'پرونده را انتخاب کنید');
      return;
    }
    _busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final thread =
          await ref.read(secureMessagingRepositoryProvider).createThread(
                centerId: center.centerId,
                regionId: center.regionId,
                caseId: caseId,
                subject: _subjectCtrl.text.trim(),
              );
      if (!mounted) return;
      ToastService().showSuccess(context, 'گفتگو ایجاد شد');
      Navigator.of(context, rootNavigator: true).pop(true);
      context.go('/secure-messaging/threads/${thread.id}');
    } catch (_) {
      if (!mounted) return;
      _busy.value = false;
      setState(() => _error = 'ایجاد گفتگو ناموفق بود');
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
                AdminOptionPicker(
                  label: 'پرونده',
                  hint: 'جستجو و انتخاب پرونده',
                  searchHint: 'کد پرونده یا نام مراجع…',
                  multiple: false,
                  required: true,
                  icon: Icons.folder_shared_outlined,
                  staticOptions: _caseOpts,
                  selected: _case,
                  onChanged: (v) => setState(() => _case = v),
                ),
                const SizedBox(height: 14),
                KitFieldLabel(SecureMessagingStrings.subjectHint),
                TextField(
                  controller: _subjectCtrl,
                  decoration: const InputDecoration(hintText: 'موضوع گفتگو'),
                ),
                if (_caseOpts.isEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'پرونده بازی برای شروع گفتگو یافت نشد.',
                    style: adminCellStyle(),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: adminCellStyle().copyWith(color: AdminTokens.red),
                  ),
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
              label: SecureMessagingStrings.newThread,
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ],
    );
  }
}
