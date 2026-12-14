// lib/app/pages/customer/plans/plan_subscribers_dialog.dart
// دیالوگ «خریداران این پلن» — SHARED SHELL: KitModal (admin_dialog_shell).
// همان جدول صفحهٔ اشتراک‌ها (AdminTableBox با همان ستون‌ها و سبک سلول‌ها)،
// فقط فیلترشده روی یک پلن؛ بدون ستون «پلن» و بدون عملیات — نمایشی است.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';

Future<void> showPlanSubscribersDialog(
  BuildContext context, {
  required int planId,
  required String planTitle,
}) {
  return showAdminDialog<void>(
    context,
    title: 'خریداران پلن',
    subtitle: planTitle,
    icon: Icons.people_alt_outlined,
    width: 1080,
    height: 720,
    body: _PlanSubscribersBody(planId: planId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

// ============================================================
// بدنه — بارگذاری سروری با فیلتر plan + Pagination
// ============================================================

class _PlanSubscribersBody extends StatefulWidget {
  const _PlanSubscribersBody({required this.planId});

  final int planId;

  @override
  State<_PlanSubscribersBody> createState() => _PlanSubscribersBodyState();
}

class _PlanSubscribersBodyState extends State<_PlanSubscribersBody> {
  final SubscriptionAdminService _service = SubscriptionAdminService();
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  List<SubscriptionModel> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final center = context.read<CenterProvider>();
      final res = await _service.listSubscriptions(
        page: _page,
        planId: widget.planId,
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      setState(() {
        _rows = res.results;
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

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} خرید';
  }

  @override
  Widget build(BuildContext context) {
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      isEmpty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyText: 'هنوز کسی این پلن را نخریده است',
      onRetry: _load,
      child: AdminTableBox(
        minRowWidth: 900,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('مالک', flex: 3),
          AdminColumn('نوع', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn(
            'افزودنی‌ها',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final s in _rows)
            AdminRowData(
              mobile: [
                AdminMobileField('مالک', _OwnerCell(sub: s)),
                AdminMobileField('وضعیت', _StatusBadge(status: s.status)),
                AdminMobileField(
                  'پایان',
                  '${CommerceFormat.date(s.endsAt)} ${_endNote(s)}',
                ),
                AdminMobileField(
                  'افزودنی‌ها',
                  s.addonsCount == 0
                      ? '—'
                      : CommerceFormat.qty(s.addonsCount),
                ),
              ],
              cells: [
                _OwnerCell(sub: s),
                Text(_ownerTypeFa(s.ownerType), style: adminCellStyle()),
                Text(CommerceFormat.date(s.startsAt), style: adminCellStyle()),
                _EndCell(sub: s),
                _StatusBadge(status: s.status),
                Text(
                  s.addonsCount == 0 ? '—' : CommerceFormat.qty(s.addonsCount),
                  style: adminCellStyle(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧑 خانهٔ مالک — همان سبک جدول اشتراک‌ها
// ============================================================

String _ownerTypeFa(String t) => switch (t) {
  'customer' => 'مشتری',
  'user' => 'کاربر',
  'center' => 'مرکز',
  'region' => 'موسسه',
  _ => '—',
};

String _ownerCode(SubscriptionModel s) {
  final id = s.ownerId;
  if (id == null || s.ownerType.isEmpty) return '—';
  return '${s.ownerType.toUpperCase().substring(0, 1)}-$id';
}

String _endNote(SubscriptionModel s) => s.remainingDays == null
    ? 'نامحدود'
    : '${DialogKit.fa(s.remainingDays!)} روز باقی مانده';

class _OwnerCell extends StatelessWidget {
  const _OwnerCell({required this.sub});

  final SubscriptionModel sub;

  @override
  Widget build(BuildContext context) {
    final isOrg = sub.ownerType == 'center' || sub.ownerType == 'region';
    final tint = moduleTint(context, isOrg ? 'blue' : 'purple');
    final name = sub.ownerName.isEmpty ? '—' : sub.ownerName;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: tint.bg),
          child: isOrg
              ? Icon(Icons.apartment_rounded, size: 18, color: tint.color)
              : Icon(Icons.person_rounded, size: 18, color: tint.color),
        ),
        const SizedBox(width: 9),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: context.onSurface,
              ),
            ),
            Text(
              'کد: ${_ownerCode(sub)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// 📅 خانهٔ پایان — تاریخ + یادداشت روزهای باقی‌مانده
// ============================================================

class _EndCell extends StatelessWidget {
  const _EndCell({required this.sub});

  final SubscriptionModel sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(CommerceFormat.date(sub.endsAt), style: adminCellStyle()),
        // مثل جدول اشتراک‌ها: یادداشت همیشه نمایش داده می‌شود (قرمز).
        Text(
          _endNote(sub),
          style: AdminText.ts(
            AdminText.caption,
            FontWeight.w600,
            AdminTokens.red,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🏷 بج وضعیت — همان جدول اشتراک‌ها
// ============================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color color;
    late final Color bg;
    switch (status) {
      case 'PENDING':
        label = 'در انتظار';
        color = context.info;
        bg = context.infoContainer;
      case 'ACTIVE':
        label = 'فعال';
        color = context.success;
        bg = context.successContainer;
      case 'GRACE':
        label = 'در آستانه انقضا';
        color = context.orangeColor;
        bg = context.orangeContainer;
      case 'TRIAL':
        label = 'آزمایشی';
        color = context.info;
        bg = context.infoContainer;
      case 'EXPIRED':
        label = 'منقضی شده';
        color = context.onSurfaceVariant;
        bg = context.surfaceContainerHigh;
      case 'UPGRADED':
        label = 'ارتقا یافته';
        color = context.purpleColor;
        bg = context.purpleContainer;
      case 'SUSPENDED':
        label = 'معلق';
        color = context.error;
        bg = context.errorContainer;
      case 'CANCELLED':
        label = 'لغو شده';
        color = context.error;
        bg = context.errorContainer;
      default:
        label = 'در انتظار';
        color = context.info;
        bg = context.infoContainer;
    }
    return SaBadge(label: label, color: color, bg: bg);
  }
}
