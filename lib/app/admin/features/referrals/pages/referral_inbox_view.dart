import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:referrals/referrals.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _inboxJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

(Color, Color) _inboxStatusColors(String status) {
  switch (status) {
    case 'sent':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'accepted':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'rejected':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.purplePale, AdminTokens.purple);
  }
}

class _InboxStatusPill extends StatelessWidget {
  const _InboxStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _inboxStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        ReferralsStrings.statusLabel(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class ReferralInboxView extends ConsumerStatefulWidget {
  const ReferralInboxView({super.key});

  @override
  ConsumerState<ReferralInboxView> createState() => _ReferralInboxViewState();
}

class _ReferralInboxViewState extends ConsumerState<ReferralInboxView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<ReferralData> _rows = const [];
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
    if (!ref.read(canReceiveReferralsProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final rows = await ref.read(referralsRepositoryProvider).list(
            centerId: scope.$1,
            regionId: scope.$2,
            inbox: true,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = 'خطا در دریافت کارتابل ارجاع';
      });
    }
  }

  List<ReferralData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        r.displayClient,
        r.displayOrigin,
        r.displayDestination,
        r.displayReason,
        ReferralsStrings.statusLabel(r.status),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  Future<void> _decide(ReferralData row, {required bool accept}) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: accept ? ReferralsStrings.accept : ReferralsStrings.reject,
      subtitle: accept
          ? 'ارجاع «${row.displayClient}» پذیرفته شود؟'
          : 'ارجاع «${row.displayClient}» رد شود؟',
      icon: accept ? Icons.check_circle_outline : Icons.cancel_outlined,
      width: 520,
      height: 320,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مبدأ: ${row.displayOrigin}', style: adminCellStyle()),
          const SizedBox(height: 6),
          Text('علت: ${row.displayReason}', style: adminCellStyle()),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: accept ? ReferralsStrings.accept : ReferralsStrings.reject,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final repo = ref.read(referralsRepositoryProvider);
      if (accept) {
        await repo.accept(row.id, centerId: scope.$1, regionId: scope.$2);
      } else {
        await repo.reject(row.id, centerId: scope.$1, regionId: scope.$2);
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        accept ? 'ارجاع پذیرفته شد' : 'ارجاع رد شد',
      );
      await _load(soft: true);
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(
        context,
        accept ? 'پذیرش ناموفق بود' : 'رد ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canReceive = ref.watch(canReceiveReferralsProvider);
    if (!canReceive) {
      return const Scaffold(
        body: Center(child: Text('مجوز کارتابل ارجاع را ندارید.')),
      );
    }

    final pending = _rows.where((r) => r.isSent).length;
    final accepted = _rows.where((r) => r.isAccepted).length;
    final rejected = _rows.where((r) => r.isRejected).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'ورودی‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.inbox_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار تصمیم',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: ReferralsStrings.statusAccepted,
          value: CommerceFormat.qty(accepted),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: ReferralsStrings.statusRejected,
          value: CommerceFormat.qty(rejected),
          icon: Icons.cancel_outlined,
          tone: KpiTone.pink,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('sent', ReferralsStrings.statusSent),
                ('accepted', ReferralsStrings.statusAccepted),
                ('rejected', ReferralsStrings.statusRejected),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی مراجع، مبدأ یا علت…',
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
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _statusFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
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
          _rows.isEmpty
              ? 'ارجاع ورودی فعالی نیست'
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('مراجع', flex: 2),
        AdminColumn('مرکز/مشاور مبدأ', flex: 2),
        AdminColumn('مقصد', flex: 2),
        AdminColumn('علت ارجاع', flex: 2),
        AdminColumn('وضعیت', flex: 1),
        AdminColumn('تاریخ', flex: 2),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('مراجع', r.displayClient),
              AdminMobileField('مبدأ', r.displayOrigin),
              AdminMobileField('مقصد', r.displayDestination),
              AdminMobileField('علت ارجاع', r.displayReason),
              AdminMobileField('وضعیت', _InboxStatusPill(status: r.status)),
              AdminMobileField(
                'تاریخ',
                _inboxJalali(r.sentAt ?? r.createdAt),
              ),
            ],
            cells: [
              Text(r.displayClient, style: adminCellStyle(bold: true)),
              Text(r.displayOrigin, style: adminCellStyle()),
              Text(r.displayDestination, style: adminCellStyle()),
              Text(r.displayReason, style: adminCellStyle()),
              _InboxStatusPill(status: r.status),
              Text(
                _inboxJalali(r.sentAt ?? r.createdAt),
                style: adminCellStyle(),
              ),
              Wrap(
                spacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (r.isSent) ...[
                    AdminRowActionIcon(
                      icon: Icons.check_circle_outline,
                      tooltip: ReferralsStrings.accept,
                      onTap: () => _decide(r, accept: true),
                    ),
                    AdminRowActionIcon(
                      icon: Icons.cancel_outlined,
                      tooltip: ReferralsStrings.reject,
                      onTap: () => _decide(r, accept: false),
                    ),
                  ],
                ],
              ),
            ],
          ),
      ],
    );
  }
}
