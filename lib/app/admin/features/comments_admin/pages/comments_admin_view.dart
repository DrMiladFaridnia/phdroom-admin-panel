// lib/app/pages/customer/comments_admin/comments_admin_view.dart
//
// مدیریت نظرات — جدول شبیه تخفیف‌ها + دیالوگ جزئیات/تغییر وضعیت.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/comments/services/comment/comment_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/comments_admin/pages/comments_admin_dialogs.dart';

class CommentsAdminView extends StatefulWidget {
  const CommentsAdminView({super.key});

  @override
  State<CommentsAdminView> createState() => _CommentsAdminViewState();
}

class _CommentsAdminViewState extends State<CommentsAdminView> {
  final CommentService _service = CommentService();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<CommentItem> _rows = const [];
  bool _loading = true;
  String _error = '';
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  String _fStatus = 'همه';
  String _fModule = 'همه';
  static const _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  String? get _statusParam {
    switch (_fStatus) {
      case 'در انتظار':
        return 'pending';
      case 'تایید شده':
        return 'approved';
      case 'رد شده':
        return 'rejected';
      default:
        return null;
    }
  }

  String? get _moduleParam {
    switch (_fModule) {
      case 'دوره':
        return CommentModules.course;
      case 'خبر':
        return CommentModules.news;
      case 'استوری':
        return CommentModules.story;
      default:
        return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final result = await _service.adminList(
      page: _page,
      pageSize: _pageSize,
      status: _statusParam,
      moduleName: _moduleParam,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      var rows = (result['data'] as List<CommentItem>?) ?? const [];
      final q = _searchCtrl.text.trim();
      if (q.isNotEmpty) {
        rows = rows
            .where(
              (c) =>
                  c.comment.contains(q) ||
                  c.authorName.contains(q) ||
                  c.targetLabel.contains(q),
            )
            .toList();
      }
      setState(() {
        _rows = rows;
        _total = (result['count'] as int?) ?? rows.length;
        _pages = (result['total_pages'] as int?) ?? 1;
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
        _error = (result['error'] as String?) ?? 'خطا در دریافت نظرات';
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'همه';
      _fModule = 'همه';
      _page = 1;
    });
    _load();
  }

  Future<void> _openDetails(CommentItem item) async {
    final changed = await showCommentDetailsDialog(context, item);
    if (changed == true) await _load();
  }

  Future<void> _setStatus(CommentItem item, String status) async {
    final ok = await showCommentStatusDialog(
      context,
      item: item,
      nextStatus: status,
    );
    if (ok == true) await _load();
  }

  String _rangeLabel() {
    if (_total == 0) return 'موردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${NumberHelper.toPersian(from)} تا ${NumberHelper.toPersian(to)} '
        'از ${NumberHelper.toPersian(_total)} مورد';
  }

  String _badgeStatus(String status) {
    switch (status) {
      case 'approved':
        return 'APPROVED';
      case 'rejected':
        return 'REJECTED';
      default:
        return 'PENDING';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        _rows.where((e) => e.status == 'pending').length; // از صفحه جاری
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'نظری یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید یا منتظر نظرات جدید بمانید',
      kpis: [
        AdminKpiData(
          label: 'کل نظرات',
          value: NumberHelper.toPersian(_total),
          icon: Icons.forum_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار (صفحه)',
          value: NumberHelper.toPersian(pending),
          icon: Icons.hourglass_bottom_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'ماژول',
          value: _fModule,
          icon: Icons.category_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'وضعیت فیلتر',
          value: _fStatus,
          icon: Icons.filter_alt_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('در انتظار', 'در انتظار'),
                ('تایید شده', 'تایید شده'),
                ('رد شده', 'رد شده'),
              ],
              onChanged: (v) {
                setState(() {
                  _fStatus = v ?? 'همه';
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final module = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fModule,
              items: const [
                ('همه', 'همه ماژول‌ها'),
                ('دوره', 'دوره'),
                ('خبر', 'خبر'),
                ('استوری', 'استوری'),
              ],
              onChanged: (v) {
                setState(() {
                  _fModule = v ?? 'همه';
                  _page = 1;
                });
                _load();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در متن، نویسنده یا شناسه…',
            onChanged: _onSearchChanged,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, module, search, clear]
                : [status, module, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1280,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('ماژول', flex: 1),
          AdminColumn('عنوان', flex: 3),
          AdminColumn('نویسنده', flex: 2),
          AdminColumn('متن', flex: 4),
          AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 3,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final item in _rows)
            AdminRowData(
              onTap: () => _openDetails(item),
              mobile: [
                AdminMobileField(
                  'ماژول',
                  commentModuleLabel(item.moduleName),
                ),
                AdminMobileField('عنوان', item.targetLabel),
                AdminMobileField('نویسنده', item.authorName),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(status: _badgeStatus(item.status)),
                ),
                AdminMobileField(
                  'متن',
                  item.comment.length > 80
                      ? '${item.comment.substring(0, 80)}…'
                      : item.comment,
                ),
              ],
              cells: [
                Text(
                  commentModuleLabel(item.moduleName),
                  style: adminCellStyle(),
                ),
                Text(
                  item.targetLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  item.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  item.comment,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(status: _badgeStatus(item.status)),
                Text(
                  item.createdAt == null
                      ? '—'
                      : DateHelper.toPersianDateShort(item.createdAt!),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'جزئیات',
                      onPressed: () => _openDetails(item),
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                    ),
                    if (item.status != 'approved')
                      IconButton(
                        tooltip: 'تایید',
                        onPressed: () => _setStatus(item, 'approved'),
                        icon: Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: context.success,
                        ),
                      ),
                    if (item.status != 'rejected')
                      IconButton(
                        tooltip: 'رد',
                        onPressed: () => _setStatus(item, 'rejected'),
                        icon: Icon(
                          Icons.cancel_outlined,
                          size: 18,
                          color: context.error,
                        ),
                      ),
                    if (item.status != 'pending')
                      IconButton(
                        tooltip: 'بازگشت به انتظار',
                        onPressed: () => _setStatus(item, 'pending'),
                        icon: Icon(
                          Icons.replay_outlined,
                          size: 18,
                          color: context.warning,
                        ),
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
