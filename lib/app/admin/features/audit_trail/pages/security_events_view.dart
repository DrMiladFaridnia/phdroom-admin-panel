import 'package:audit_trail/audit_trail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class SecurityEventsView extends ConsumerStatefulWidget {
  const SecurityEventsView({super.key});

  @override
  ConsumerState<SecurityEventsView> createState() => _SecurityEventsViewState();
}

class _SecurityEventsViewState extends ConsumerState<SecurityEventsView> {
  bool _loading = true;
  String? _error;
  List<SecurityEventEntry> _items = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;

  final _searchCtrl = TextEditingController();
  DateTime? _dateFrom;
  DateTime? _dateTo;
  String _actor = _all;
  String _action = _all;
  String _severity = _all;
  String _status = _all;
  static const _all = 'همه';

  static const _actionItems = <(String, String)>[
    (_all, 'همه اقدام‌ها'),
    ('auth_failure', 'خطای احراز هویت'),
    ('permission_denied', 'دسترسی رد شد'),
    ('crisis_alert', 'هشدار بحران'),
    ('suspicious_access', 'دسترسی مشکوک'),
    ('rate_limit', 'محدودیت نرخ'),
    ('policy_violation', 'نقض سیاست'),
  ];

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

  String? _isoDay(DateTime? d, {bool endOfDay = false}) {
    if (d == null) return null;
    final local = endOfDay
        ? DateTime(d.year, d.month, d.day, 23, 59, 59)
        : DateTime(d.year, d.month, d.day);
    return local.toUtc().toIso8601String();
  }

  String _dateBtnLabel(String fallback, DateTime? d) {
    if (d == null) return fallback;
    return CommerceFormat.date(d);
  }

  Future<void> _pickDate({required bool from}) async {
    final initial = from
        ? (_dateFrom ?? DateTime.now().subtract(const Duration(days: 7)))
        : (_dateTo ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (from) {
        _dateFrom = picked;
      } else {
        _dateTo = picked;
      }
    });
    await _load();
  }

  Future<void> _load({int page = 1}) async {
    if (!ref.read(canViewSecurityEventsProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _page = page;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final res =
          await ref.read(auditTrailRepositoryProvider).listSecurityEvents(
                centerId: center.centerId,
                regionId: center.regionId,
                page: page,
                severity: _severity == _all ? null : _severity,
                actorType: _actor == _all ? null : _actor,
                eventType: _action == _all ? null : _action,
                dateFrom: _isoDay(_dateFrom),
                dateTo: _isoDay(_dateTo, endOfDay: true),
              );
      if (!mounted) return;
      setState(() {
        _items = res.results;
        _total = res.count;
        _pages = res.totalPages < 1 ? 1 : res.totalPages;
        _page = res.currentPage < 1 ? 1 : res.currentPage;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AuditTrailStrings.loadError;
      });
    }
  }

  List<SecurityEventEntry> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((e) {
      if (_status == 'pending' && e.isHandled) return false;
      if (_status == 'handled' && !e.isHandled) return false;
      if (q.isEmpty) return true;
      final hay =
          '${e.eventType} ${AuditTrailStrings.eventTypeFa(e.eventType)} ${AuditTrailStrings.detailsSummary(e.details)}';
      return hay.contains(q);
    }).toList();
  }

  String _faDate(String raw) {
    final dt = DateTime.tryParse(raw);
    return CommerceFormat.dateTime(dt);
  }

  CommerceStatusBadge _severityBadge(String severity) {
    final key = switch (severity) {
      'high' => 'FAILED',
      'medium' => 'PENDING',
      'low' => 'ACTIVE',
      _ => 'DRAFT',
    };
    return CommerceStatusBadge(
      status: key,
      label: AuditTrailStrings.severityFa(severity),
    );
  }

  CommerceStatusBadge _handledBadge(bool handled) {
    return CommerceStatusBadge(
      status: handled ? 'COMPLETED' : 'AWAITING_PAYMENT',
      label: handled ? AuditTrailStrings.handled : AuditTrailStrings.pending,
    );
  }

  Future<void> _showDetails(SecurityEventEntry e) async {
    await showAdminDialog<void>(
      context,
      title: 'جزئیات رویداد امنیتی',
      icon: Icons.warning_amber_outlined,
      width: 560,
      height: 480,
      body: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _detail('نوع', AuditTrailStrings.eventTypeFa(e.eventType)),
          _detail('شدت', AuditTrailStrings.severityFa(e.severity)),
          _detail('عامل', AuditTrailStrings.actorFa(e.actorType)),
          _detail('زمان', _faDate(e.createdAt)),
          _detail(
            'وضعیت',
            e.isHandled ? AuditTrailStrings.handled : AuditTrailStrings.pending,
          ),
          if (e.isHandled) _detail('زمان رسیدگی', _faDate(e.handledAt)),
          _detail('خلاصه', AuditTrailStrings.detailsSummary(e.details)),
        ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: adminCellStyle(color: AdminTokens.muted)),
          ),
          Expanded(child: Text(value, style: adminCellStyle(bold: true))),
        ],
      ),
    );
  }

  Future<void> _handle(SecurityEventEntry e) async {
    final result = await showAdminConfirm(
      context,
      title: 'ثبت رسیدگی',
      message:
          'رسیدگی به «${AuditTrailStrings.eventTypeFa(e.eventType)}» ثبت شود؟',
      confirmLabel: AuditTrailStrings.handle,
      icon: Icons.task_alt_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(auditTrailRepositoryProvider).handleSecurityEvent(
            e.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, AuditTrailStrings.handleSuccess);
      await _load(page: _page);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, AuditTrailStrings.handleError);
    }
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _dateFrom = null;
      _dateTo = null;
      _actor = _all;
      _action = _all;
      _severity = _all;
      _status = _all;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewSecurityEventsProvider)) {
      return const Scaffold(
        body: Center(child: Text(AuditTrailStrings.noPermission)),
      );
    }

    final canHandle = ref.watch(canHandleSecurityEventsProvider);
    final rows = _filtered;
    final pending = _items.where((e) => !e.isHandled).length;
    final handled = _items.where((e) => e.isHandled).length;
    final high = _items.where((e) => e.severity == 'high').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: () => _load(page: _page),
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: AuditTrailStrings.emptySecurity,
      emptySubtitle: AuditTrailStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: 'کل رویدادها',
          value: CommerceFormat.qty(_total),
          icon: Icons.security_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'رسیدگی‌شده',
          value: CommerceFormat.qty(handled),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'شدت بالا',
          value: CommerceFormat.qty(high),
          icon: Icons.priority_high_rounded,
          tone: KpiTone.red,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: _dateBtnLabel('از تاریخ', _dateFrom),
            icon: Icons.event_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => _pickDate(from: true),
          ),
          AdminButton(
            label: _dateBtnLabel('تا تاریخ', _dateTo),
            icon: Icons.event_available_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: () => _pickDate(from: false),
          ),
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _actor,
              items: const [
                (_all, 'همه عامل‌ها'),
                ('staff', 'کارکنان'),
                ('customer', 'مراجع'),
                ('system', 'سامانه'),
              ],
              onChanged: (v) {
                setState(() => _actor = v ?? _all);
                _load();
              },
            ),
          ),
          SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _action,
              items: _actionItems,
              onChanged: (v) {
                setState(() => _action = v ?? _all);
                _load();
              },
            ),
          ),
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _severity,
              items: const [
                (_all, 'همه شدت‌ها'),
                ('high', 'بالا'),
                ('medium', 'متوسط'),
                ('low', 'کم'),
              ],
              onChanged: (v) {
                setState(() => _severity = v ?? _all);
                _load();
              },
            ),
          ),
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('pending', 'در انتظار'),
                ('handled', 'رسیدگی‌شده'),
              ],
              onChanged: (v) => setState(() => _status = v ?? _all),
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نوع رویداد…',
            onChanged: (_) => setState(() {}),
            width: 220,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _resetFilters,
          ),
        ],
      ),
      child: AdminTableBox(
        page: _page,
        pages: _pages,
        onPage: (p) => _load(page: p),
        columns: const [
          AdminColumn('زمان', flex: 3),
          AdminColumn('نوع رویداد', flex: 3),
          AdminColumn('شدت', flex: 2),
          AdminColumn('عامل', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final e in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('زمان', _faDate(e.createdAt)),
                AdminMobileField(
                  'نوع',
                  AuditTrailStrings.eventTypeFa(e.eventType),
                ),
                AdminMobileField('شدت', _severityBadge(e.severity)),
                AdminMobileField('وضعیت', _handledBadge(e.isHandled)),
              ],
              cells: [
                Text(_faDate(e.createdAt), style: adminCellStyle()),
                Text(
                  AuditTrailStrings.eventTypeFa(e.eventType),
                  style: adminCellStyle(bold: true),
                ),
                _severityBadge(e.severity),
                Text(
                  AuditTrailStrings.actorFa(e.actorType),
                  style: adminCellStyle(),
                ),
                _handledBadge(e.isHandled),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'جزئیات',
                      onTap: () => _showDetails(e),
                    ),
                    if (canHandle && !e.isHandled)
                      AdminRowActionIcon(
                        icon: Icons.task_alt_outlined,
                        tooltip: AuditTrailStrings.handle,
                        onTap: () => _handle(e),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
