// lib/app/pages/customer/certificates_management_view.dart
//
// «گواهینامه‌ها» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها).

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/file_download.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class CertificatesManagementView extends StatefulWidget {
  const CertificatesManagementView({super.key});

  @override
  State<CertificatesManagementView> createState() =>
      _CertificatesManagementViewState();
}

class _CertificatesManagementViewState
    extends State<CertificatesManagementView> {
  static const _pageSize = 20;

  final TextEditingController _searchCtrl = TextEditingController();
  final CertificateService _api = CertificateService();
  Timer? _debounce;

  List<CertificateModel> _rows = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  String _fStatus = 'همه';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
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
    final result = await _api.getCertificates(
      search: _searchCtrl.text.trim(),
      status: switch (_fStatus) {
        'صادر شده' => 'issued',
        'لغو شده' => 'revoked',
        _ => null,
      },
      page: _page,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final pg = result['data'] as CoursePaginated<CertificateModel>;
      setState(() {
        _rows = pg.results;
        _total = pg.count;
        _pages = pg.totalPages < 1 ? 1 : pg.totalPages;
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
        _error = result['error']?.toString() ?? 'خطا در دریافت گواهینامه‌ها';
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() => _page = 1);
      unawaited(_load());
    });
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'همه';
      _page = 1;
    });
    unawaited(_load());
  }

  Future<void> _showDetail(CertificateModel row) async {
    final result = await _api.getCertificate(row.id);
    if (!mounted) return;
    final cert = result['success'] == true
        ? result['data'] as CertificateModel
        : row;
    await showAdminDialog<void>(
      context,
      title: 'جزئیات گواهینامه',
      subtitle: cert.certificateNumber,
      icon: Icons.workspace_premium_outlined,
      width: 560,
      height: 480,
      body: ListView(
        padding: const EdgeInsets.all(6),
        children: [
          _InfoLine('دریافت‌کننده', cert.studentName?.isNotEmpty == true
              ? cert.studentName!
              : '—'),
          _InfoLine('دوره', cert.courseTitle ?? '—'),
          _InfoLine('شماره گواهینامه', cert.certificateNumber),
          _InfoLine('کد اعتبارسنجی', cert.verificationCode),
          _InfoLine('تاریخ صدور', CommerceFormat.date(cert.issuedAt)),
          _InfoLine('وضعیت', cert.statusLabel),
          if (cert.isRevoked) ...[
            _InfoLine('تاریخ ابطال', CommerceFormat.date(cert.revokedAt)),
            _InfoLine(
              'دلیل ابطال',
              cert.revocationReason?.isNotEmpty == true
                  ? cert.revocationReason!
                  : '—',
            ),
          ],
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _verify(CertificateModel row) async {
    final result = await _api.verifyCertificate(row.verificationCode);
    if (!mounted) return;
    if (result['success'] != true) {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در اعتبارسنجی گواهینامه',
      );
      return;
    }
    final data = result['data'] as Map<String, dynamic>;
    final valid = data['valid'] == true;
    await showAdminDialog<void>(
      context,
      title: valid ? 'گواهینامه معتبر است' : 'گواهینامه نامعتبر است',
      subtitle: row.certificateNumber,
      icon: valid
          ? Icons.verified_outlined
          : Icons.gpp_bad_outlined,
      width: 520,
      height: 420,
      body: ListView(
        padding: const EdgeInsets.all(6),
        children: [
          _InfoLine(
            'دریافت‌کننده',
            (data['student_name'] ?? row.studentName ?? '—').toString(),
          ),
          _InfoLine(
            'دوره',
            (data['course_title'] ?? row.courseTitle ?? '—').toString(),
          ),
          _InfoLine(
            'شماره',
            (data['certificate_number'] ?? row.certificateNumber).toString(),
          ),
          _InfoLine(
            'نتیجه',
            valid ? 'معتبر' : 'نامعتبر / ابطال‌شده',
          ),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _download(CertificateModel row) async {
    final result = await _api.downloadCertificate(row.id);
    if (!mounted) return;
    if (result['success'] == true && result['data'] is Uint8List) {
      final bytes = result['data'] as Uint8List;
      try {
        final saved = await FileDownload.saveBytes(
          bytes,
          'certificate-${row.certificateNumber}.pdf',
          mimeType: 'application/pdf',
        );
        if (saved != null) {
          ToastService().showSuccessGlobal(FileDownload.successMessage(saved));
        } else {
          ToastService().showErrorGlobal(
            'ذخیره فایل در پوشه دانلودها ناموفق بود',
          );
        }
      } catch (_) {
        ToastService().showErrorGlobal('خطا در ذخیره فایل گواهینامه');
      }
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'فایل گواهینامه موجود نیست',
      );
    }
  }

  Future<void> _revoke(CertificateModel row) async {
    final r = await showAdminConfirm(
      context,
      title: 'ابطال گواهینامه',
      message:
          'گواهینامه «${row.certificateNumber}» ابطال شود؟ این عملیات قابل بازگشت نیست.',
      confirmLabel: 'ابطال',
      danger: true,
      requireReason: true,
      reasonLabel: 'دلیل ابطال',
      icon: Icons.block,
    );
    if (!r.confirmed) return;
    final result = await _api.revokeCertificate(row.id, reason: r.reason);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('گواهینامه لغو شد');
      await _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در لغو گواهینامه',
      );
    }
  }

  List<AdminRowAction> _actions(CertificateModel c) => [
        AdminRowAction(
          label: 'مشاهده',
          icon: Icons.visibility_outlined,
          onTap: () => _showDetail(c),
        ),
        AdminRowAction(
          label: 'دانلود',
          icon: Icons.download_outlined,
          enabled: c.hasFile,
          onTap: c.hasFile ? () => _download(c) : null,
        ),
        AdminRowAction(
          label: 'اعتبارسنجی',
          icon: Icons.verified_outlined,
          onTap: () => _verify(c),
        ),
        if (c.isIssued)
          AdminRowAction(
            label: 'ابطال',
            icon: Icons.block,
            danger: true,
            onTap: () => _revoke(c),
          ),
      ];

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > _total ? _total : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} گواهینامه';
  }

  String _recipient(CertificateModel c) =>
      c.studentName?.isNotEmpty == true ? c.studentName! : '—';

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'گواهینامه‌ای یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل گواهینامه‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'صادر شده (همین صفحه)',
          value: CommerceFormat.qty(_rows.where((r) => r.isIssued).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'ابطال‌شده (همین صفحه)',
          value: CommerceFormat.qty(_rows.where((r) => r.isRevoked).length),
          icon: Icons.block,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'دارای فایل',
          value: CommerceFormat.qty(_rows.where((r) => r.hasFile).length),
          icon: Icons.picture_as_pdf_outlined,
          tone: KpiTone.purple,
          note: 'همین صفحه',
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
                ('صادر شده', 'صادر شده'),
                ('لغو شده', 'لغو شده'),
              ],
              onChanged: (v) {
                setState(() {
                  _fStatus = v ?? 'همه';
                  _page = 1;
                });
                unawaited(_load());
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس نام، دوره یا شماره گواهینامه...',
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
                ? [status, search, clear]
                : [status, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1200,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          unawaited(_load());
        },
        columns: const [
          AdminColumn('دریافت‌کننده', flex: 3),
          AdminColumn('دوره', flex: 3),
          AdminColumn('شماره گواهینامه', flex: 3),
          AdminColumn('تاریخ صدور', flex: 2),
          AdminColumn(
            'وضعیت',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final c in _rows)
            AdminRowData(
              onTap: () => _showDetail(c),
              mobile: [
                AdminMobileField('دریافت‌کننده', _recipient(c)),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: c.status.toUpperCase(),
                    label: c.statusLabel,
                  ),
                ),
                AdminMobileField('دوره', c.courseTitle ?? '—'),
                AdminMobileField(
                  'شماره',
                  AdminLtrText(
                    c.certificateNumber,
                    style: adminCellStyle(),
                  ),
                ),
                AdminMobileField(
                  'تاریخ صدور',
                  CommerceFormat.date(c.issuedAt),
                ),
              ],
              cells: [
                Text(
                  _recipient(c),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  c.courseTitle ?? '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                AdminLtrText(
                  c.certificateNumber,
                  style: adminCellStyle(bold: true, color: context.primary),
                ),
                Text(
                  CommerceFormat.date(c.issuedAt),
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: c.status.toUpperCase(),
                  label: c.statusLabel,
                ),
                AdminRowActions(actions: _actions(c)),
              ],
            ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                AdminTokens.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: adminCellStyle(bold: true),
            ),
          ),
        ],
      ),
    );
  }
}
