import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const _fixedReason = 'treatment';

const _contentFa = <String, String>{
  'text/plain': 'متن ساده',
  'application/pdf': 'PDF',
  'image/jpeg': 'تصویر JPEG',
  'image/png': 'تصویر PNG',
  'image/webp': 'تصویر WebP',
  'application/msword': 'سند Word',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
      'سند Word',
};

class ClinicalCaseDocumentsView extends ConsumerStatefulWidget {
  const ClinicalCaseDocumentsView({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<ClinicalCaseDocumentsView> createState() =>
      _ClinicalCaseDocumentsViewState();
}

class _ClinicalCaseDocumentsViewState
    extends ConsumerState<ClinicalCaseDocumentsView> {
  bool _loading = true;
  String? _error;
  List<ClinicalCaseDocumentData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String _typeFa(ClinicalCaseDocumentData d) {
    if (d.contentTypeLabel.trim().isNotEmpty) return d.contentTypeLabel.trim();
    return _contentFa[d.contentType.toLowerCase()] ?? 'پیوست';
  }

  String _subtitle(ClinicalCaseDocumentData d) {
    final who = d.uploadedByName.trim();
    final size = d.sizeBytes > 0 ? '${d.sizeBytes} بایت' : '';
    return [
      _typeFa(d),
      if (size.isNotEmpty) size,
      if (who.isNotEmpty) who,
    ].join(' · ');
  }

  Future<void> _load() async {
    if (!ref.read(canViewClinicalCasesProvider) &&
        !ref.read(canViewClinicalNotesProvider)) {
      setState(() {
        _loading = false;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final rows = await ref.read(clinicalNotesRepositoryProvider).listDocuments(
            widget.caseId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت پیوست‌ها';
      });
    }
  }

  Future<void> _uploadSample() async {
    final titleCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'بارگذاری پیوست',
      subtitle: 'عنوان فارسی پیوست را وارد کنید',
      icon: Icons.attach_file_outlined,
      width: 500,
      height: 380,
      body: SingleChildScrollView(
        child: KitTextField(
          controller: titleCtrl,
          label: 'عنوان پیوست',
          hint: 'مثلاً خلاصه جلسه',
          icon: Icons.title_outlined,
          required: true,
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'بارگذاری',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final title = titleCtrl.text.trim();
    titleCtrl.dispose();
    busy.dispose();
    if (ok != true || !mounted) return;
    if (title.isEmpty) {
      ToastService().showError(context, 'عنوان پیوست لازم است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      final bytes = 'sample attachment for case ${widget.caseId}'.codeUnits;
      await ref.read(clinicalNotesRepositoryProvider).uploadDocument(
            widget.caseId,
            title: title,
            bytes: bytes,
            filename: 'note.txt',
            contentType: 'text/plain',
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.documentUploaded);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'بارگذاری پیوست ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = ref.watch(canWriteClinicalNotesProvider) ||
        ref.watch(canManageClinicalCasesProvider);
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      filter: canWrite
          ? AdminFilterBar(
              children: [
                const Spacer(),
                AdminButton(
                  label: 'بارگذاری پیوست',
                  icon: Icons.upload_file_outlined,
                  onPressed: _uploadSample,
                ),
              ],
            )
          : null,
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.documentsTitle,
          value: '${_rows.length}',
          icon: Icons.attach_file_outlined,
          tone: KpiTone.orange,
        ),
      ],
      child: _rows.isEmpty
          ? Center(
              child: Text(
                'پیوستی نیست. فایل پرونده را بارگذاری کنید.',
                style: adminSoftCellStyle(),
              ),
            )
          : ListView.separated(
              itemCount: _rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final d = _rows[i];
                return ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(d.title, style: adminCellStyle(bold: true)),
                  subtitle: Text(_subtitle(d), style: adminSoftCellStyle()),
                );
              },
            ),
    );
  }
}
