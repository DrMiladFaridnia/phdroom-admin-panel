// lib/app/pages/course/enrollment_management_desktop_view.dart
//
// «ثبت‌نام‌ها» — صفحهٔ ادمین (Admin UI Kit؛ همان ساختار سفارش‌ها/کمپین‌ها).
// اتصال به بک‌اند: GET /course/enrollments/ (staff همه را می‌بیند) با
// فیلترهای status/q/course + صفحه‌بندی سروری. §39: درصد پیشرفت و وضعیت را
// سرور تعیین می‌کند؛ UI فقط نمایش می‌دهد. §56: هیچ مقدار محاسباتی از UI
// ارسال نمی‌شود.
//
// دیالوگ جزئیات: الگوی یکسان با جزئیات کمپین/تخفیف/پرداخت —
// showAdminDialog + ۴ کارت خلاصهٔ رنگی (KitSummaryCard) + کارت‌های
// اطلاعاتی (KitSectionCard/KitDetailRow). جزئیات کامل از
// GET /course/enrollments/{id}/ (EnrollmentDetailSerializer) خوانده می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

enum _EnrollStatus { pending, active, completed, cancelled, expired }

_EnrollStatus _statusOf(String s) => switch (s) {
      'pending' => _EnrollStatus.pending,
      'completed' => _EnrollStatus.completed,
      'cancelled' => _EnrollStatus.cancelled,
      'expired' => _EnrollStatus.expired,
      _ => _EnrollStatus.active,
    };

(String, Color, Color) _statusMeta(_EnrollStatus s) => switch (s) {
      _EnrollStatus.active => (
          'در حال یادگیری',
          AdminTokens.blue,
          AdminTokens.bluePale
        ),
      _EnrollStatus.completed => (
          'تکمیل‌شده',
          AdminTokens.green,
          AdminTokens.greenPale
        ),
      _EnrollStatus.pending => (
          'در انتظار',
          AdminTokens.orange,
          AdminTokens.orangePale
        ),
      _EnrollStatus.cancelled => (
          'لغوشده',
          AdminTokens.muted,
          AdminTokens.hoverPale
        ),
      _EnrollStatus.expired => (
          'منقضی',
          AdminTokens.red,
          AdminTokens.redPale
        ),
    };

/// نگاشت وضعیت ثبت‌نام به توکن‌های رنگی پالت — برای کارت‌های خلاصهٔ
/// دیالوگ جزئیات (همان الگوی CampaignDetailsDialog).
/// وضعت‌های خنثی (cancelled) به‌جای خاکستری از رنگ نارنجی برند استفاده
/// می‌کنند تا در کنار سایر کارت‌ها یکدست به نظر برسند.
({Color tone, Color tint, IconData icon}) _statusVisual(
  _EnrollStatus s,
  AppColorPalette palette,
) {
  switch (s) {
    case _EnrollStatus.completed:
      return (
        tone: palette.success,
        tint: palette.successContainer,
        icon: Icons.check_circle_outline_rounded,
      );
    case _EnrollStatus.pending:
      return (
        tone: palette.warning,
        tint: palette.warningContainer,
        icon: Icons.hourglass_top_rounded,
      );
    case _EnrollStatus.cancelled:
      return (
        tone: AdminTokens.orange,
        tint: AdminTokens.orangePale,
        icon: Icons.block_rounded,
      );
    case _EnrollStatus.expired:
      return (
        tone: palette.error,
        tint: palette.errorContainer,
        icon: Icons.timer_off_rounded,
      );
    case _EnrollStatus.active:
      return (
        tone: palette.info,
        tint: palette.infoContainer,
        icon: Icons.play_circle_outline_rounded,
      );
  }
}

class EnrollmentManagementDesktopView extends StatefulWidget {
  const EnrollmentManagementDesktopView({super.key});

  @override
  State<EnrollmentManagementDesktopView> createState() =>
      _EnrollmentManagementDesktopViewState();
}

class _EnrollmentManagementDesktopViewState
    extends State<EnrollmentManagementDesktopView> {
  final CourseService _service = CourseService();

  CoursePaginated<EnrollmentModel> _pageData = const CoursePaginated(
    results: [],
    count: 0,
    totalPages: 1,
    currentPage: 1,
    hasNext: false,
    hasPrevious: false,
  );
  int _page = 1;
  bool _loading = true;
  String _error = '';

  final TextEditingController _searchCtrl = TextEditingController();
  String _fStatus = 'همه';
  Timer? _debounce;

  static const _statusCodes = {
    'در حال یادگیری': 'active',
    'تکمیل‌شده': 'completed',
    'در انتظار': 'pending',
    'لغوشده': 'cancelled',
    'منقضی': 'expired',
  };

  Map<String, int> _counts = const {};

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final res = await _service.getEnrollments(
      page: _page,
      status: _statusCodes[_fStatus],
      q: _searchCtrl.text.trim(),
    );
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _pageData = res['data'] as CoursePaginated<EnrollmentModel>;
        _loading = false;
      });
      _loadCounts();
    } else {
      setState(() {
        _error = (res['error'] ?? 'خطا در دریافت ثبت‌نام‌ها').toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCounts() async {
    final entries = await Future.wait(_statusCodes.entries.map((e) async {
      final r = await _service.getEnrollments(page: 1, status: e.value);
      final data = r['data'];
      return MapEntry(
        e.key,
        data is CoursePaginated<EnrollmentModel> ? data.count : 0,
      );
    }));
    if (!mounted) return;
    setState(() => _counts = {for (final m in entries) m.key: m.value});
  }

  void _applyFilters() {
    setState(() => _page = 1);
    _load();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    _fStatus = 'همه';
    _applyFilters();
  }

  void _showDetails(EnrollmentModel e) {
    showEnrollmentDetailsDialog(context, e);
  }

  String _rangeLabel() {
    final t = _pageData.count;
    if (t == 0) return 'مواردی یافت نشد';
    final size = _pageData.results.length;
    final from = (_pageData.currentPage - 1) * (size == 0 ? 20 : 20) + 1;
    final to = (_pageData.currentPage - 1) * 20 + size;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(t)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _pageData.results.isEmpty,
      emptyTitle: 'ثبت‌نامی یافت نشد',
      emptySubtitle:
          'هنوز کسی در دوره‌ها ثبت‌نام نکرده، یا فیلتر/جستجو نتیجه‌ای ندارد',
      kpis: [
        AdminKpiData(
          label: 'کل ثبت‌نام‌ها',
          value: CommerceFormat.qty(_pageData.count),
          icon: Icons.people_alt_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در حال یادگیری',
          value: _counts['در حال یادگیری'] == null
              ? '—'
              : CommerceFormat.qty(_counts['در حال یادگیری']!),
          icon: Icons.play_circle_outline_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'تکمیل‌شده',
          value: _counts['تکمیل‌شده'] == null
              ? '—'
              : CommerceFormat.qty(_counts['تکمیل‌شده']!),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: _counts['در انتظار'] == null
              ? '—'
              : CommerceFormat.qty(_counts['در انتظار']!),
          icon: Icons.schedule_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('در حال یادگیری', 'در حال یادگیری'),
                ('تکمیل‌شده', 'تکمیل‌شده'),
                ('در انتظار', 'در انتظار'),
                ('لغوشده', 'لغوشده'),
                ('منقضی', 'منقضی'),
              ],
              onChanged: (v) {
                _fStatus = v ?? 'همه';
                _applyFilters();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس نام کاربر یا عنوان دوره ...',
            onChanged: (_) {
              _debounce?.cancel();
              _debounce =
                  Timer(const Duration(milliseconds: 350), _applyFilters);
            },
            width: narrow ? 260 : null,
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
                ? [status, search, clear]
                : [status, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1080,
        page: _pageData.currentPage,
        pages: _pageData.totalPages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('کاربر', flex: 3),
          AdminColumn('دوره', flex: 3),
          AdminColumn('پیشرفت', flex: 3),
          AdminColumn('وضعیت', flex: 2,
              alignment: AlignmentDirectional.center),
          AdminColumn('ثبت‌نام', flex: 2),
          AdminColumn('انقضا', flex: 2),
          AdminColumn('عملیات', flex: 1,
              alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final e in _pageData.results)
            AdminRowData(
              onTap: () => _showDetails(e),
              mobile: [
                AdminMobileField(
                    'کاربر', e.fullName ?? e.username ?? '—'),
                AdminMobileField('وضعیت', _StatusChip(status: e.status)),
                AdminMobileField('دوره', e.courseTitle ?? '—'),
                AdminMobileField(
                    'پیشرفت',
                    '${CommerceFormat.qty(e.progressPercent.round())}٪ '
                    '(${e.completedItems}/${e.totalItems})'),
                AdminMobileField('ثبت‌نام', CommerceFormat.date(e.enrolledAt)),
              ],
              cells: [
                _UserCell(model: e),
                Text(e.courseTitle ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                _ProgressCell(model: e),
                _StatusChip(status: e.status),
                Text(CommerceFormat.date(e.enrolledAt),
                    style: adminCellStyle()),
                Text(
                    e.expiresAt == null
                        ? '—'
                        : CommerceFormat.date(e.expiresAt),
                    style: adminCellStyle(
                        color: _isExpired(e) ? AdminTokens.red : null)),
                AdminRowActionIcon(
                  icon: IconsaxPlusLinear.eye,
                  tooltip: 'مشاهده جزئیات',
                  onTap: () => _showDetails(e),
                ),
              ],
            ),
        ],
      ),
    );
  }

  bool _isExpired(EnrollmentModel e) =>
      _statusOf(e.status) == _EnrollStatus.expired ||
      (e.expiresAt != null && e.expiresAt!.isBefore(DateTime.now()));
}

class _UserCell extends StatelessWidget {
  const _UserCell({required this.model});
  final EnrollmentModel model;

  @override
  Widget build(BuildContext context) {
    final name = model.fullName ?? model.username ?? '—';
    final initial = name.isNotEmpty ? name.substring(0, 1) : '؟';
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AdminTokens.purplePale,
          ),
          child: Text(initial,
              style: AdminText.ts(12, FontWeight.w800, AdminTokens.purple)),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true)),
              Text(model.username ?? '',
                  style: adminSoftCellStyle()),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressCell extends StatelessWidget {
  const _ProgressCell({required this.model});
  final EnrollmentModel model;

  @override
  Widget build(BuildContext context) {
    final pct = model.progressPercent.clamp(0, 100).toDouble();
    final color = pct >= 100
        ? AdminTokens.green
        : pct >= 60
            ? AdminTokens.blue
            : AdminTokens.orange;
    return SizedBox(
      width: 150,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              '${model.completedItems} / ${model.totalItems}  '
              '(${CommerceFormat.qty(pct.round())}٪)',
              style: adminCellStyle()),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 5,
              color: color,
              backgroundColor: AdminTokens.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _statusMeta(_statusOf(status));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label,
          style: AdminText.ts(AdminText.caption, FontWeight.w700, fg)),
    );
  }
}

// ============================================================
// 🪟 دیالوگ جزئیات ثبت‌نام — الگوی CampaignDetailsDialog
// (showAdminDialog + ۴ کارت خلاصه + کارت‌های اطلاعاتی).
// دیالوگ بلافاصله با اطلاعات ردیف لیست باز می‌شود و همزمان
// GET /course/enrollments/{id}/ (EnrollmentDetailSerializer) را می‌گیرد؛
// جزئیات سرور روی اطلاعات ردیف «merge» می‌شود (copyWithFallback)
// تا نام کاربر/عنوان دوره هیچ‌گاه گم نشوند — EnrollmentDetailSerializer
// این فیلدها را برنمی‌گرداند.
// ============================================================

Future<void> showEnrollmentDetailsDialog(
  BuildContext context,
  EnrollmentModel row,
) async {
  await showAdminDialog<void>(
    context,
    title: row.courseTitle?.isNotEmpty == true ? row.courseTitle! : 'ثبت‌نام',
    subtitle: (row.fullName?.isNotEmpty == true ? row.fullName! : row.username) ??
        'کد ثبت‌نام ${DialogKit.fa(row.id)}',
    icon: Icons.how_to_reg,
    width: 960,
    height: 800,
    body: _EnrollmentDetailsBody(row: row),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

/// بدنهٔ دیالوگ — اطلاعات ردیف را بی‌درنگ نشان می‌دهد و همزمان
/// جزئیات کامل را از سرور می‌خواند (آپدیت زنده پس از رسیدن پاسخ).
class _EnrollmentDetailsBody extends StatefulWidget {
  const _EnrollmentDetailsBody({required this.row});

  final EnrollmentModel row;

  @override
  State<_EnrollmentDetailsBody> createState() => _EnrollmentDetailsBodyState();
}

class _EnrollmentDetailsBodyState extends State<_EnrollmentDetailsBody> {
  final CourseService _service = CourseService();
  EnrollmentModel? _detail;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    // §39/#26 — جزئیات دقیق از سرور؛ UI مقدار محاسباتی نمی‌سازد.
    try {
      final res = await _service.getEnrollmentDetail(widget.row.id);
      if (!mounted) return;
      if (res['success'] == true) {
        _detail = res['data'] as EnrollmentModel;
      } else {
        _error = (res['error'] ?? 'خطا در دریافت جزئیات').toString();
      }
    } catch (e) {
      _error = e.toString();
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    // merge: جزئیات سرور + fallback فیلدهای ردیف لیست (نام/دوره/کاور).
    final e = _detail != null
        ? _detail!.copyWithFallback(widget.row)
        : widget.row;
    final st = _statusOf(e.status);
    final (label, _, _) = _statusMeta(st);
    final palette = context.palette;
    final visual = _statusVisual(st, palette);
    final pct = e.progressPercent.clamp(0, 100).toDouble();
    final remaining = (e.totalItems - e.completedItems).clamp(0, 1 << 31);

    return ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        if (_loading)
          _loadingBanner(palette)
        else if (_error.isNotEmpty) ...[
          KitNotice(
            title: 'برخی از جزئیات بارگذاری نشد',
            message: _error,
            icon: Icons.error_outline_rounded,
          ),
          const SizedBox(height: 16),
        ],
        _summaryCards(e, st, label, visual, palette),
        const SizedBox(height: 16),
        _infoCards(e, st, label, palette),
        const SizedBox(height: 16),
        _progressCard(e, pct, remaining, palette),
        const SizedBox(height: 16),
        _accessCard(e, st, palette),
      ],
    );
  }

  /// نوار «در حال دریافت جزئیات...» — اطلاعات ردیف هنوز نمایش داده می‌شود.
  Widget _loadingBanner(AppColorPalette palette) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.accentContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.primary500,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'در حال دریافت جزئیات کامل از سرور…',
              style: MDialogs.text(12.5, FontWeight.w600, palette.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

/// ردیف ۴ کارت خلاصهٔ رنگی (وضعیت / پیشرفت / کاربر / دوره).
Widget _summaryCards(
  EnrollmentModel e,
  _EnrollStatus st,
  String statusLabel,
  ({Color tone, Color tint, IconData icon}) visual,
  AppColorPalette palette,
) {
  final pct = e.progressPercent.clamp(0, 100);
  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'وضعیت',
      value: statusLabel,
      icon: visual.icon,
      tint: visual.tint,
      iconBg: visual.tone.withValues(alpha: 0.16),
      iconColor: visual.tone,
      dot: visual.tone,
    ),
    KitSummaryItem(
      label: 'پیشرفت دوره',
      value: '${CommerceFormat.qty(pct.round())}٪',
      icon: Icons.trending_up_rounded,
      tint: pct >= 100
          ? palette.successContainer
          : pct > 0
              ? palette.infoContainer
              : AdminTokens.orangePale,
      iconBg: (pct >= 100
              ? palette.success
              : pct > 0
                  ? palette.info
                  : AdminTokens.orange)
          .withValues(alpha: 0.16),
      iconColor: pct >= 100
          ? palette.success
          : pct > 0
              ? palette.info
              : AdminTokens.orange,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'کاربر',
      value: e.fullName?.isNotEmpty == true ? e.fullName! : (e.username ?? '—'),
      icon: Icons.person_outline_rounded,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
    ),
    KitSummaryItem(
      label: 'شناسه ثبت‌نام',
      value: 'ENR-${DialogKit.fa(e.id)}',
      icon: Icons.tag_rounded,
      tint: palette.warningContainer,
      iconBg: palette.warning.withValues(alpha: 0.16),
      iconColor: palette.warning,
      ltr: true,
    ),
  ];

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 680) {
        return Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              Expanded(child: KitSummaryCard(item: items[i])),
              if (i < items.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      }
      final double half = (constraints.maxWidth - 14) / 2;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final item in items)
            SizedBox(width: half, child: KitSummaryCard(item: item)),
        ],
      );
    },
  );
}

/// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: جزئیات تکمیلی).
Widget _infoCards(
  EnrollmentModel e,
  _EnrollStatus st,
  String statusLabel,
  AppColorPalette palette,
) {
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'کاربر',
          value: KitValueText(
            e.fullName?.isNotEmpty == true
                ? '${e.fullName!} (${e.username ?? '—'})'
                : (e.username ?? '—'),
          ),
        ),
        KitDetailRow(
          label: 'دوره',
          value: KitValueText(e.courseTitle?.isNotEmpty == true
              ? e.courseTitle!
              : 'دوره ${DialogKit.fa(e.courseId ?? 0)}'),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: KitStatusBadge(
            text: statusLabel,
            color: _statusMeta(st).$2,
            background: _statusMeta(st).$3,
          ),
        ),
        KitDetailRow(
          label: 'تاریخ ثبت‌نام',
          value: KitValueText(CommerceFormat.dateTime(e.enrolledAt)),
        ),
        KitDetailRow(
          label: 'شروع یادگیری',
          value: KitValueText(CommerceFormat.dateTime(e.startedAt)),
        ),
        KitDetailRow(
          label: 'تاریخ تکمیل',
          value: KitValueText(CommerceFormat.dateTime(e.completedAt)),
          last: e.expiresAt == null && e.orderItemId == null,
        ),
        if (e.expiresAt != null)
          KitDetailRow(
            label: 'انقضای دسترسی',
            value: KitValueText(
              CommerceFormat.dateTime(e.expiresAt),
            ),
            last: e.orderItemId == null,
          ),
        if (e.orderItemId != null)
          KitDetailRow(
            label: 'آیتم سفارش',
            value: KitValueText(
              '#${DialogKit.fa(e.orderItemId!)}',
              ltr: true,
            ),
            last: true,
          ),
      ],
    ),
  );
  final supp = KitSectionCard(
    icon: Icons.insights_outlined,
    title: 'جزئیات تکمیلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'سرفصل‌ها',
          value: KitValueText(
            e.totalItems == 0
                ? '—'
                : '${DialogKit.fa(e.totalItems)} مورد',
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'تکمیل‌شده',
          value: KitValueText(
            e.totalItems == 0
                ? '—'
                : '${DialogKit.fa(e.completedItems)} مورد',
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'آخرین دسترسی',
          value: KitValueText(CommerceFormat.dateTime(e.lastAccessedAt)),
        ),
        KitDetailRow(
          label: 'شناسه کاربر',
          value: KitValueText(
            e.userId == null
                ? '—'
                : 'USER-${DialogKit.fa(e.userId!)}',
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'شناسه دوره',
          value: KitValueText(
            e.courseId == null
                ? '—'
                : 'CRS-${DialogKit.fa(e.courseId!)}',
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'به‌روزرسانی',
          value: KitValueText(CommerceFormat.dateTime(e.updatedAt)),
          last: true,
        ),
      ],
    ),
  );

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 760) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: main),
            const SizedBox(width: 16),
            Expanded(child: supp),
          ],
        );
      }
      return Column(children: [main, const SizedBox(height: 16), supp]);
    },
  );
}

/// کارت پیشرفت (تمام‌عرض) — نوار پیشرفت + تعداد سرفصل باقیمانده.
Widget _progressCard(
  EnrollmentModel e,
  double pct,
  int remaining,
  AppColorPalette palette,
) {
  final factor = (pct / 100).clamp(0.0, 1.0);
  final done = pct >= 100;
  final color = done
      ? palette.success
      : pct >= 60
          ? palette.info
          : pct > 0
              ? palette.warning
              : palette.onSurfaceVariant;

  return KitSectionCard(
    icon: Icons.school_outlined,
    title: 'پیشرفت یادگیری',
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      done
                          ? 'دوره تکمیل شده است'
                          : remaining == 0
                              ? 'همهٔ سرفصل‌ها مشاهده شده‌اند'
                              : '${DialogKit.fa(remaining)} سرفصل باقی‌مانده',
                      style: MDialogs.text(
                        13.5,
                        FontWeight.w700,
                        palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DialogKit.fa(e.completedItems)} از '
                      '${DialogKit.fa(e.totalItems)} مورد تکمیل‌شده'
                      ' (${DialogKit.fa(pct.round())}٪)',
                      style: MDialogs.text(
                        12.5,
                        FontWeight.w500,
                        palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${DialogKit.fa(pct.round())}٪',
                style: MDialogs.text(
                  22,
                  FontWeight.w800,
                  color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MDialogProgressBar(
            factor: factor,
            height: 10,
            track: palette.surfaceContainerHigh,
            fillColors: [color, color],
          ),
        ],
      ),
    ),
  );
}

/// کارت «دسترسی و گواهینامه» — وضعیت دسترسی، انقضا و آمادگی صدور
/// گواهینامه (الگوی look card دیالوگ تبلیغات).
Widget _accessCard(
  EnrollmentModel e,
  _EnrollStatus st,
  AppColorPalette palette,
) {
  final now = DateTime.now();
  final isExpired = st == _EnrollStatus.expired ||
      (e.expiresAt != null && e.expiresAt!.isBefore(now));
  final isCompleted = st == _EnrollStatus.completed;

  return KitSectionCard(
    icon: Icons.verified_user_outlined,
    title: 'دسترسی و گواهینامه',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'وضعیت دسترسی',
          value: KitStatusBadge(
            text: isExpired
                ? 'منقضی'
                : st == _EnrollStatus.cancelled
                    ? 'لغوشده'
                    : st == _EnrollStatus.pending
                        ? 'در انتظار'
                        : 'فعال',
            color: isExpired
                ? palette.error
                : st == _EnrollStatus.active || isCompleted
                    ? palette.success
                    : AdminTokens.orange,
            background: isExpired
                ? palette.errorContainer
                : st == _EnrollStatus.active || isCompleted
                    ? palette.successContainer
                    : AdminTokens.orangePale,
          ),
        ),
        KitDetailRow(
          label: 'انقفای دسترسی',
          value: KitValueText(
            e.expiresAt == null
                ? 'بدون محدودیت زمانی'
                : CommerceFormat.dateTime(e.expiresAt),
          ),
        ),
        KitDetailRow(
          label: 'گواهینامه',
          value: Row(
            children: [
              Icon(
                isCompleted
                    ? Icons.workspace_premium_rounded
                    : Icons.lock_outline_rounded,
                size: 16,
                color: isCompleted ? palette.success : palette.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: KitValueText(
                  isCompleted
                      ? 'دوره تکمیل شده — گواهینامه قابل صدور است'
                      : 'پس از تکمیل دوره صادر می‌شود',
                ),
              ),
            ],
          ),
          last: true,
        ),
      ],
    ),
  );
}
