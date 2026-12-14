// lib/app/pages/customer/support_admin/tickets_admin_view.dart
//
// «مدیریت تیکت‌ها» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها).
// جدول تیکت‌ها + KPI + فیلتر وضعیت/دسته/جستجو + مدیریت دسته‌بندی (دیالوگ)
// + مشاهدهٔ جزئیات تیکت در دیالوگ (و ورود به چت از همان‌جا).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/support_admin/pages/tickets_admin_dialogs.dart';

class TicketsAdminView extends StatefulWidget {
  const TicketsAdminView({super.key});

  @override
  State<TicketsAdminView> createState() => _TicketsAdminViewState();
}

class _TicketsAdminViewState extends State<TicketsAdminView> {
  final SupportService _service = SupportService();

  List<TicketModel> _tickets = const [];
  List<TicketCategoryModel> _categories = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  int? _boundCenterId;
  int? _boundRegionId;

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _fStatus = 'all';
  String _fRecipient = 'all';
  int? _fCategory;

  static const _pageSize = 20;

  /// دسته‌های عملیاتی مرکز مشاوره (تابان) — فقط وقتی مرکز فعال تابان باشد.
  static const _counselingCategories = <({String code, String name})>[
    (code: 'reception', name: 'پذیرش'),
    (code: 'scheduling', name: 'نوبت‌دهی'),
    (code: 'case_file', name: 'پرونده'),
    (code: 'finance', name: 'مالی'),
    (code: 'technical', name: 'فنی'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CenterProvider>().addListener(_onCenterChanged);
      _reloadForActiveCenter();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    try {
      context.read<CenterProvider>().removeListener(_onCenterChanged);
    } catch (_) {}
    _searchCtrl.dispose();
    super.dispose();
  }

  ({int centerId, int regionId}) get _scope {
    final c = context.read<CenterProvider>();
    return (centerId: c.centerId, regionId: c.regionId);
  }

  /// فقط مرکز تابان — دل‌آرام (۴۳) و بقیه دسته‌های سراسری خودشان را می‌بینند.
  bool get _isTabanCenter {
    final c = context.read<CenterProvider>();
    if (c.centerId <= 0) return false;
    if (c.centerId == 46) return true;
    final raw = (c.currentCenter?.name ?? '').replaceAll('\u200c', '');
    return raw.contains('تابان');
  }

  void _onCenterChanged() {
    if (!mounted) return;
    final scope = _scope;
    if (scope.centerId == _boundCenterId && scope.regionId == _boundRegionId) {
      return;
    }
    _page = 1;
    _fCategory = null;
    unawaited(_reloadForActiveCenter());
  }

  Future<void> _reloadForActiveCenter() async {
    final scope = _scope;
    _boundCenterId = scope.centerId;
    _boundRegionId = scope.regionId;
    await Future.wait([_load(), _loadCategories()]);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final scope = _scope;
      // همیشه به center_id فعال محدود شو (تابان=۴۶؛ هرگز دامنهٔ دل‌آرام قاطی نشود).
      final res = await _service.listTickets(
        page: _page,
        pageSize: _pageSize,
        status: _fStatus == 'all' ? null : _fStatus,
        recipient: _fRecipient == 'all' ? null : _fRecipient,
        category: _fCategory,
        q: _searchCtrl.text.trim(),
        centerId: scope.centerId > 0 ? scope.centerId : null,
        regionId: scope.regionId > 0 ? scope.regionId : null,
      );
      if (!mounted) return;
      setState(() {
        _tickets = res.results;
        _pages = res.totalPages;
        _total = res.count;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final scope = _scope;
      if (_isTabanCenter) {
        await _ensureCounselingCategories(scope.centerId, scope.regionId);
      }
      final res = await _service.listCategories(
        centerId: scope.centerId > 0 ? scope.centerId : null,
        regionId: scope.regionId > 0 ? scope.regionId : null,
      );
      if (!mounted) return;
      var cats = res.results.where((c) => c.isActive).toList();
      if (_isTabanCenter) {
        // اولویت با دسته‌های مرکز؛ دسته‌های سراسری غیرمشاوره‌ای را حذف کن.
        final centerCats =
            cats.where((c) => c.centerId == scope.centerId).toList();
        if (centerCats.isNotEmpty) {
          cats = centerCats;
        } else {
          final codes = _counselingCategories.map((e) => e.code).toSet();
          cats = cats.where((c) => codes.contains(c.code)).toList();
        }
      }
      setState(() => _categories = cats);
    } on CommerceApiException {
      // نبود دسته‌ها جدول را نمی‌شکند.
    }
  }

  Future<void> _ensureCounselingCategories(int centerId, int regionId) async {
    if (centerId <= 0) return;
    try {
      final existing = await _service.listCategories(
        centerId: centerId,
        regionId: regionId > 0 ? regionId : null,
      );
      final have = <String>{
        for (final c in existing.results)
          if (c.centerId == centerId && c.isActive) c.code,
      };
      for (final spec in _counselingCategories) {
        if (have.contains(spec.code)) continue;
        try {
          await _service.createCategory(
            name: spec.name,
            code: spec.code,
            description: 'دسته پشتیبانی مرکز مشاوره',
            centerId: centerId,
            regionId: regionId > 0 ? regionId : null,
          );
        } catch (_) {
          // تداخل یکتا یا عدم دسترسی — ادامه بده.
        }
      }
    } catch (_) {}
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _page = 1;
      _load();
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'all';
      _fRecipient = 'all';
      _fCategory = null;
      _page = 1;
    });
    _load();
  }

  Future<void> _sendToDeveloper() async {
    final created = await showSendToDeveloperDialog(context);
    if (created == null || !mounted) return;
    await _load();
    if (!mounted) return;
    // مستقیم وارد گفت‌وگو با توسعه‌دهنده شو
    context.push('/customer-dashboard/private-chat?ticketId=${created.id}');
  }

  Future<void> _openDetails(TicketModel t) async {
    final result = await showTicketDetailsDialog(
      context,
      t,
      centerId: _scope.centerId,
      regionId: _scope.regionId,
    );
    if (result == null) return;
    if (result.changed && mounted) await _load();
    final chatId = result.openChatTicketId;
    if (chatId != null && mounted) {
      context.push('/customer-dashboard/private-chat?ticketId=$chatId');
    }
  }

  Future<void> _manageCategories() async {
    final changed = await showTicketCategoryDialog(
      context,
      centerId: _scope.centerId,
      regionId: _scope.regionId,
    );
    if (changed == true) {
      await _loadCategories();
      await _load();
    }
  }

  int _countByStatus(String status) =>
      _tickets.where((t) => t.status == status).length;

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _tickets.isEmpty,
      emptyTitle: 'تیکتی یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل تیکت‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.confirmation_number_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز',
          value: CommerceFormat.qty(_countByStatus(TicketStatuses.open)),
          icon: Icons.mail_outline_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'در حال بررسی',
          value: CommerceFormat.qty(_countByStatus(TicketStatuses.inProgress)),
          icon: Icons.pending_actions_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'بسته‌شده',
          value: CommerceFormat.qty(_countByStatus(TicketStatuses.closed)),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('all', 'همهٔ وضعیت‌ها'),
                (TicketStatuses.open, 'باز'),
                (TicketStatuses.inProgress, 'در حال بررسی'),
                (TicketStatuses.waiting, 'در انتظار پاسخ'),
                (TicketStatuses.resolved, 'حل‌شده'),
                (TicketStatuses.closed, 'بسته‌شده'),
              ],
              onChanged: (v) {
                setState(() {
                  _fStatus = v ?? 'all';
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final recipient = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _fRecipient,
              items: const [
                ('all', 'همهٔ گیرنده‌ها'),
                (TicketRecipients.support, 'پشتیبانی'),
                (TicketRecipients.mediator, 'واسط'),
                (TicketRecipients.counselor, 'مشاور'),
                (TicketRecipients.developer, 'توسعه‌دهنده'),
              ],
              onChanged: (v) {
                setState(() {
                  _fRecipient = v ?? 'all';
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final category = SizedBox(
            width: 170,
            child: AdminDropdown<int?>(
              value: _categories.any((x) => x.id == _fCategory)
                  ? _fCategory
                  : null,
              items: [
                (null, 'همهٔ دسته‌ها'),
                for (final cat in _categories) (cat.id, cat.name),
              ],
              onChanged: (v) {
                setState(() {
                  _fCategory = v;
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در عنوان یا متن تیکت...',
            onChanged: _onSearchChanged,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final cats = AdminButton(
            label: 'دسته‌بندی‌ها',
            icon: Icons.category_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _manageCategories,
          );
          final dev = AdminButton(
            label: 'ارسال به توسعه‌دهنده',
            icon: Icons.code_rounded,
            kind: AdminButtonKind.primary,
            onPressed: _sendToDeveloper,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, recipient, category, search, clear, cats, dev]
                : [
                    status,
                    recipient,
                    category,
                    Expanded(child: search),
                    clear,
                    cats,
                    dev,
                  ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1300,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('عنوان تیکت', flex: 3),
          AdminColumn('دسته‌بندی', flex: 2),
          AdminColumn('گیرنده', flex: 2),
          AdminColumn('متقاضی', flex: 2),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final t in _tickets)
            AdminRowData(
              onTap: () => _openDetails(t),
              mobile: [
                AdminMobileField('عنوان', t.subject),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: t.status.toUpperCase(),
                    label: t.statusLabel,
                  ),
                ),
                AdminMobileField('دسته', t.categoryName.isEmpty ? '—' : t.categoryName),
                AdminMobileField('گیرنده', t.recipientLabel),
                AdminMobileField('متقاضی', t.customerLabel.isEmpty ? '—' : t.customerLabel),
                AdminMobileField('تاریخ', CommerceFormat.dateTime(t.createdAt)),
              ],
              cells: [
                Text(
                  t.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  t.categoryName.isEmpty ? '—' : t.categoryName,
                  style: adminCellStyle(),
                ),
                Text(
                  t.recipientLabel,
                  style: adminCellStyle(
                    color: t.isDeveloperTicket ? context.warning : null,
                    bold: t.isDeveloperTicket,
                  ),
                ),
                Text(
                  t.customerLabel.isEmpty ? '—' : t.customerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: t.status.toUpperCase(),
                  label: t.statusLabel,
                ),
                Text(CommerceFormat.date(t.createdAt), style: adminCellStyle()),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'مشاهده و پاسخ',
                      onTap: () => _openDetails(t),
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
