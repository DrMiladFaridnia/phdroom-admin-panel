// Admin · center clients / student bank (ClientCenterLink) — Admin UI Kit.
// Row / primary action → Unified Clinical Case Workspace via clinical_cases.
// GW3-02 · S-04: server-side search/filter + bulk export on this same page.
// GW3-03 · U-07: excel bank import (replaces legacy sync) on this same page.

import 'dart:typed_data';

import 'package:clinical_cases/clinical_cases.dart';
import 'package:documents/documents.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/helpers/file_download.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/profiles_admin_dialogs.dart';

class ClientsAdminView extends ConsumerStatefulWidget {
  const ClientsAdminView({super.key});

  @override
  ConsumerState<ClientsAdminView> createState() => _ClientsAdminViewState();
}

class _ClientsAdminViewState extends ConsumerState<ClientsAdminView> {
  bool _loading = true;
  bool _exporting = false;
  bool _importing = false;
  String? _error;
  List<ClientSummary> _items = const [];
  final _searchCtrl = TextEditingController();
  String _status = 'همه';
  String _dossierStatus = 'همه';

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

  Future<void> _load() async {
    if (!ref.read(canViewClientsProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _items = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final list = await ref.read(profilesRepositoryProvider).listStudentBank(
            centerId: center.centerId,
            regionId: center.regionId,
            q: _searchCtrl.text,
            status: _status,
            dossierStatus: _dossierStatus,
          );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = profilesApiErrorMessage(e, fallback: 'خطا در دریافت مراجعان');
      });
    }
  }

  Future<void> _exportBank() async {
    if (!ref.read(canExportStudentBankProvider) || _exporting) return;
    setState(() => _exporting = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final bytes = await ref.read(profilesRepositoryProvider).exportStudentBank(
            centerId: center.centerId,
            regionId: center.regionId,
            export: 'xlsx',
            q: _searchCtrl.text,
            status: _status,
            dossierStatus: _dossierStatus,
          );
      if (!mounted) return;
      if (bytes.isEmpty) {
        ToastService().showError(context, 'خروجی خالی بود');
        return;
      }
      final saved = await FileDownload.saveBytes(
        Uint8List.fromList(bytes),
        'student-bank.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted) return;
      if (saved == null) {
        ToastService().showError(context, 'ذخیره فایل خروجی ممکن نشد');
        return;
      }
      ToastService().showSuccess(context, FileDownload.successMessage(saved));
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        profilesApiErrorMessage(e, fallback: 'خطا در خروجی بانک دانشجویان'),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openCreate() async {
    if (!ref.read(canManageClientsProvider)) {
      return;
    }
    final ok = await showCreateClientDialog(context);
    if (ok == true && mounted) await _load();
  }

  /// GW3-03 · U-07 — dry-run then optional commit on existing student bank page.
  Future<void> _importBankExcel() async {
    if (!ref.read(canUploadBankImportProvider) || _importing) return;
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        withData: true,
      );
      final file =
          picked?.files.isNotEmpty == true ? picked!.files.first : null;
      if (file == null || file.bytes == null || file.bytes!.isEmpty) {
        return;
      }
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final batch = await ref.read(documentsRepositoryProvider).dryRunBankImport(
            centerId: center.centerId,
            regionId: center.regionId,
            bankKind: 'student',
            bytes: file.bytes!,
            filename: file.name,
          );
      if (!mounted) return;
      if (batch.errorCount > 0) {
        final lines = batch.rowErrors
            .take(8)
            .map((e) => 'ردیف ${e.rowNumber}: ${e.errorMessage}')
            .join('\n');
        await showAdminConfirm(
          context,
          title: 'خطای اعتبارسنجی اکسل',
          message:
              'dry-run بدون نوشتن بانک انجام شد (جایگزین اتصال سامانه قدیم).\n'
              '${batch.errorCount} خطا.\n$lines',
          confirmLabel: 'بستن',
          icon: Icons.warning_amber_outlined,
        );
        return;
      }
      if (!ref.read(canConfirmBankImportProvider)) {
        ToastService().showSuccess(
          context,
          'اعتبارسنجی موفق (${batch.rowCount} ردیف)؛ مجوز تأیید ندارید',
        );
        return;
      }
      final confirm = await showAdminConfirm(
        context,
        title: 'تأیید ورود اکسل',
        message:
            '${batch.rowCount} ردیف آماده ثبت است.\n'
            'جایگزین اتصال سامانه قدیم (U-07). ثبت ناقص rollback می‌شود.',
        confirmLabel: 'ثبت',
        icon: Icons.upload_file_outlined,
      );
      if (!confirm.confirmed || !mounted) return;
      final committed =
          await ref.read(documentsRepositoryProvider).commitBankImport(
                batch.id,
                centerId: center.centerId,
                regionId: center.regionId,
              );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        'ثبت شد: ${committed.appliedCount} ردیف',
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, 'ورود اکسل ناموفق بود');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openProfile(ClientSummary c) {
    return context.push('/profiles/clients/${c.clientId}');
  }

  /// Opens Unified Clinical Case Workspace for the client's first case.
  Future<void> _openClinicalWorkspace(ClientSummary c) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ClinicalCaseData? match;
      for (final row in cases) {
        if (row.primaryClientId == c.clientId) {
          match = row;
          break;
        }
      }
      if (match != null) {
        context.push('/clinical-cases/${match.id}');
        return;
      }

      ToastService().showError(
        context,
        'پرونده بالینی برای این مراجع یافت نشد',
      );
      final result = await showAdminConfirm(
        context,
        title: 'پرونده بالینی یافت نشد',
        message:
            'برای «${_displayName(c)}» پرونده بالینی ثبت نشده است. جزئیات پروفایل باز شود؟',
        confirmLabel: 'مشاهده پروفایل',
        icon: Icons.folder_off_outlined,
      );
      if (result.confirmed && mounted) {
        await _openProfile(c);
      }
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در یافتن پرونده بالینی');
      final result = await showAdminConfirm(
        context,
        title: 'خطا در یافتن پرونده',
        message:
            'امکان باز کردن فضای کاری پرونده بالینی نبود. جزئیات پروفایل باز شود؟',
        confirmLabel: 'مشاهده پروفایل',
        icon: Icons.error_outline,
      );
      if (result.confirmed && mounted) {
        await _openProfile(c);
      }
    }
  }

  String _statusFa(String s) {
    switch (s) {
      case 'active':
        return 'فعال';
      case 'invited':
        return 'دعوت‌شده';
      case 'inactive':
        return 'غیرفعال';
      case 'archived':
        return 'بایگانی';
      case 'draft':
        return 'پیش‌نویس';
      default:
        return s.isEmpty ? '—' : s;
    }
  }

  String _badgeKey(String s) {
    switch (s) {
      case 'active':
        return 'ACTIVE';
      case 'invited':
        return 'PENDING';
      case 'inactive':
        return 'INACTIVE';
      case 'archived':
        return 'ARCHIVED';
      default:
        return 'DRAFT';
    }
  }

  String _displayName(ClientSummary c) =>
      c.fullName.trim().isEmpty ? 'مراجع بدون نام' : c.fullName.trim();

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewClientsProvider);
    final canManage = ref.watch(canManageClientsProvider);
    final canExport = ref.watch(canExportStudentBankProvider);
    final canImport = ref.watch(canUploadBankImportProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ مراجعان را ندارید.')),
      );
    }

    final rows = _items;
    final active = _items.where((e) => e.status == 'active').length;
    final invited = _items.where((e) => e.status == 'invited').length;
    final withDossier = _items.where((e) => e.hasDossier).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'مراجعی یافت نشد',
      emptySubtitle: 'هنوز پیوند مرکزی ثبت نشده است',
      kpis: [
        AdminKpiData(
          label: 'کل مراجعان',
          value: CommerceFormat.qty(_items.length),
          icon: Icons.people_outline,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'دعوت‌شده',
          value: CommerceFormat.qty(invited),
          icon: Icons.mail_outline,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'پرونده دانشجو',
          value: CommerceFormat.qty(withDossier),
          icon: Icons.school_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('active', 'فعال'),
                ('invited', 'دعوت‌شده'),
                ('inactive', 'غیرفعال'),
                ('archived', 'بایگانی'),
              ],
              onChanged: (v) {
                setState(() => _status = v ?? 'همه');
                _load();
              },
            ),
          ),
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _dossierStatus,
              items: const [
                ('همه', 'همه پرونده‌ها'),
                ('active', 'پرونده فعال'),
                ('draft', 'پیش‌نویس'),
                ('archived', 'پرونده بایگانی'),
              ],
              onChanged: (v) {
                setState(() => _dossierStatus = v ?? 'همه');
                _load();
              },
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام…',
            onSubmitted: (_) => _load(),
            onChanged: (_) {},
            width: 160,
          ),
          AdminButton(
            label: 'اعمال',
            icon: Icons.search_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
          if (canManage)
            AdminButton(
              label: 'افزودن مراجع',
              icon: Icons.add_rounded,
              onPressed: _openCreate,
            ),
          if (canExport)
            AdminButton(
              label: _exporting ? 'در حال خروجی…' : 'خروجی اکسل',
              icon: Icons.download_outlined,
              kind: AdminButtonKind.ghost,
              onPressed: _exporting ? null : _exportBank,
            ),
          if (canImport)
            AdminButton(
              label: _importing ? 'در حال ورود…' : 'ورود از اکسل',
              icon: Icons.upload_file_outlined,
              kind: AdminButtonKind.ghost,
              onPressed: _importing ? null : _importBankExcel,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() {
                _status = 'همه';
                _dossierStatus = 'همه';
              });
              _load();
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('پرونده', flex: 2),
          AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final c in rows)
            AdminRowData(
              onTap: () => _openClinicalWorkspace(c),
              mobile: [
                AdminMobileField('نام', _displayName(c)),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(
                    status: _badgeKey(c.status),
                    label: _statusFa(c.status),
                  ),
                ),
                AdminMobileField(
                  'پرونده',
                  c.hasDossier ? _statusFa(c.dossierStatus) : '—',
                ),
              ],
              cells: [
                Text(_displayName(c), style: adminCellStyle(bold: true)),
                CommerceStatusBadge(
                  status: _badgeKey(c.status),
                  label: _statusFa(c.status),
                ),
                Text(
                  c.hasDossier ? _statusFa(c.dossierStatus) : '—',
                  style: adminCellStyle(),
                ),
                AdminRowActions(
                  actions: [
                    AdminRowAction(
                      label: 'فضای کاری پرونده',
                      icon: Icons.folder_shared_outlined,
                      onTap: () => _openClinicalWorkspace(c),
                    ),
                    AdminRowAction(
                      label: 'جزئیات پروفایل',
                      icon: Icons.visibility_outlined,
                      onTap: () => _openProfile(c),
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
