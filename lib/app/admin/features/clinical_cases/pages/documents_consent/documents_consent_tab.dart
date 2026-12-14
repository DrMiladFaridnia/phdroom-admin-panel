import 'dart:typed_data';

import 'package:clinical_cases/clinical_cases.dart';
import 'package:consent/consent.dart';
import 'package:documents/documents.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/documents_consent/documents_consent_providers.dart';

const _maxDocBytes = 10 * 1024 * 1024;

const _allowedExtensions = <String>[
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'doc',
  'docx',
  'txt',
];

const _extToContentType = <String, String>{
  'pdf': 'application/pdf',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'txt': 'text/plain',
};

const _docCategories = <(String, String)>[
  ('identity', 'مدارک هویتی'),
  ('clinical', 'مدارک بالینی'),
  ('insurance', 'بیمه'),
  ('consent', 'رضایت‌نامه'),
  ('other', 'سایر'),
];

String _formatBytes(int n) {
  if (n < 1024) return '$n B';
  if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
  return '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _consentStatusFa(ClientConsentData c) {
  if (c.isDeclined) return ConsentStrings.declined;
  if (c.isSigned) {
    return c.method == 'in_person' ? 'امضای حضوری' : 'امضاشده';
  }
  return ConsentStrings.pending;
}

Color _consentStatusColor(ClientConsentData c) {
  if (c.isDeclined) return AdminTokens.red;
  if (c.isSigned) return AdminTokens.green;
  return const Color(0xFFB45309);
}

IconData _consentStatusIcon(ClientConsentData c) {
  if (c.isDeclined) return Icons.cancel_outlined;
  if (c.isSigned) return Icons.verified_outlined;
  return Icons.edit_outlined;
}

/// Pick template then send for signature / record in-person / view.
Future<ConsentTemplateData?> _pickTemplate(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String confirmLabel,
}) async {
  List<ConsentTemplateData> templates = const [];
  try {
    final (centerId, regionId) = caseWorkspaceScope(context);
    templates = await ref.read(consentRepositoryProvider).listTemplates(
          centerId: centerId,
          regionId: regionId,
        );
  } catch (_) {}
  final active = templates.where((t) => t.isActive).toList();
  if (active.isEmpty) {
    if (context.mounted) {
      ToastService().showError(context, 'قالب رضایت فعالی نیست');
    }
    return null;
  }
  if (!context.mounted) return null;
  var selected = active.first;
  final busy = ValueNotifier(false);
  final ok = await showAdminDialog<ConsentTemplateData>(
    context,
    title: title,
    subtitle: 'قالب فعال را انتخاب کنید',
    icon: Icons.privacy_tip_outlined,
    width: 520,
    height: 400,
    body: StatefulBuilder(
      builder: (ctx, setLocal) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitFieldLabel('قالب رضایت'),
            AdminDropdown<int>(
              value: selected.id,
              items: [
                for (final t in active)
                  (t.id, '${t.titleFa} (نسخه ${t.version})'),
              ],
              onChanged: (id) {
                if (id == null) return;
                setLocal(() {
                  selected = active.firstWhere((t) => t.id == id);
                });
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: confirmLabel,
        icon: Icons.check_rounded,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(selected),
      ),
    ],
  );
  busy.dispose();
  return ok;
}

Future<bool> showSendConsentForSignDialog(
  BuildContext context,
  WidgetRef ref, {
  required int? customerId,
  required int caseId,
}) async {
  if (customerId == null) {
    ToastService().showError(context, 'پرونده به مشتری متصل نیست');
    return false;
  }
  if (!ref.read(canManageConsentProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return false;
  }
  final picked = await _pickTemplate(
    context,
    ref,
    title: ConsentStrings.sendForSign,
    confirmLabel: 'ارسال به اپلیکیشن',
  );
  if (picked == null || !context.mounted) return false;
  try {
    final (centerId, regionId) = caseWorkspaceScope(context);
    await ref.read(consentRepositoryProvider).sendForSignature(
          customerId: customerId,
          templateId: picked.id,
          clinicalCaseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
    if (!context.mounted) return false;
    ToastService().showSuccess(context, ConsentStrings.sentToApp);
    ref.invalidate(caseDocsConsentProvider);
    return true;
  } catch (_) {
    if (context.mounted) {
      ToastService().showError(context, 'ارسال برای امضا ناموفق بود');
    }
    return false;
  }
}

Future<bool> showInPersonConsentSignDialog(
  BuildContext context,
  WidgetRef ref, {
  required int? customerId,
  required int caseId,
  ClientConsentData? existing,
}) async {
  if (customerId == null) {
    ToastService().showError(context, 'پرونده به مشتری متصل نیست');
    return false;
  }
  if (!ref.read(canManageConsentProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return false;
  }
  ConsentTemplateData? picked;
  if (existing == null) {
    picked = await _pickTemplate(
      context,
      ref,
      title: ConsentStrings.signInPerson,
      confirmLabel: 'ادامه',
    );
    if (picked == null || !context.mounted) return false;
  }
  if (!context.mounted) return false;
  final notesCtrl = TextEditingController();
  final busy = ValueNotifier(false);
  final confirmed = await showAdminDialog<bool>(
    context,
    title: ConsentStrings.signInPerson,
    subtitle: existing?.templateTitleFa.isNotEmpty == true
        ? existing!.templateTitleFa
        : (picked?.titleFa ?? 'ثبت امضا در محل مرکز'),
    icon: Icons.draw_outlined,
    width: 520,
    height: 420,
    body: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'با تأیید، رضایت‌نامه به‌صورت حضوری برای این مراجع ثبت می‌شود.',
            style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: notesCtrl,
            label: 'یادداشت (اختیاری)',
            icon: Icons.notes_outlined,
          ),
        ],
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت امضا',
        icon: Icons.check_rounded,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  final notes = notesCtrl.text.trim();
  notesCtrl.dispose();
  busy.dispose();
  if (confirmed != true || !context.mounted) return false;
  try {
    final (centerId, regionId) = caseWorkspaceScope(context);
    await ref.read(consentRepositoryProvider).signInPerson(
          customerId: customerId,
          templateId: existing?.templateId ?? picked?.id,
          clientConsentId: existing?.id,
          clinicalCaseId: caseId,
          notes: notes,
          centerId: centerId,
          regionId: regionId,
        );
    if (!context.mounted) return false;
    ToastService().showSuccess(context, ConsentStrings.signedInPerson);
    ref.invalidate(caseDocsConsentProvider);
    return true;
  } catch (_) {
    if (context.mounted) {
      ToastService().showError(context, 'ثبت امضای حضوری ناموفق بود');
    }
    return false;
  }
}

Future<void> showClientConsentViewDialog(
  BuildContext context,
  ClientConsentData row,
) async {
  await showAdminDialog<void>(
    context,
    title: row.templateTitleFa.trim().isEmpty
        ? 'رضایت‌نامه'
        : row.templateTitleFa,
    subtitle:
        '${_consentStatusFa(row)} · نسخه ${row.templateVersion}'
        '${row.signedByName.isNotEmpty ? ' · ${row.signedByName}' : ''}',
    icon: Icons.description_outlined,
    width: 620,
    height: 560,
    body: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (row.signedAt != null && row.signedAt!.isNotEmpty)
            Text(
              'امضا: ${formBuilderJalaliDate(row.signedAt)}',
              style: adminSoftCellStyle(),
            ),
          if (row.requiredForServices.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'خدمات مرتبط: ${row.requiredForServices.join('، ')}',
              style: adminSoftCellStyle(),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            row.templateBody.trim().isEmpty ? 'متنی ثبت نشده است.' : row.templateBody,
            style: AdminText.ts(13, FontWeight.w500, AdminTokens.ink),
          ),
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

/// Header chip action: prefer send-for-sign when pending, else in-person.
Future<bool> showClinicalConsentSignDialog(
  BuildContext context,
  WidgetRef ref, {
  required int? customerId,
  int? caseId,
}) async {
  if (customerId == null) {
    ToastService().showError(context, 'پرونده به مشتری متصل نیست');
    return false;
  }
  if (!ref.read(canManageConsentProvider)) {
    ToastService().showError(context, actionDeniedTooltip);
    return false;
  }
  if (!context.mounted) return false;
  final choice = await showAdminDialog<String>(
    context,
    title: ConsentStrings.needsSignature,
    subtitle: 'روش ثبت رضایت را انتخاب کنید',
    icon: Icons.edit_outlined,
    width: 480,
    height: 320,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'می‌توانید رضایت را به اپلیکیشن مراجع بفرستید یا امضای حضوری ثبت کنید.',
          style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
        ),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 8),
      KitSecondaryButton(
        label: ConsentStrings.signInPerson,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop('in_person'),
      ),
      const SizedBox(width: 8),
      AdminPrimaryButton(
        busy: ValueNotifier(false),
        label: ConsentStrings.sendForSign,
        icon: Icons.send_outlined,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop('send'),
      ),
    ],
  );
  if (choice == null || !context.mounted) return false;
  final cid = caseId ?? 0;
  if (choice == 'send') {
    return showSendConsentForSignDialog(
      context,
      ref,
      customerId: customerId,
      caseId: cid,
    );
  }
  return showInPersonConsentSignDialog(
    context,
    ref,
    customerId: customerId,
    caseId: cid,
  );
}

class DocumentsConsentTab extends ConsumerWidget {
  const DocumentsConsentTab({
    super.key,
    required this.caseId,
    required this.customerId,
    required this.onConsentSigned,
  });

  final int caseId;
  final int? customerId;
  final VoidCallback onConsentSigned;

  Future<void> _upload(BuildContext context, WidgetRef ref) async {
    final canUpload = ref.read(canWriteClinicalNotesProvider) ||
        ref.read(canManageClinicalCasesProvider) ||
        ref.read(canUploadDocumentsProvider) ||
        ref.read(canManageDocumentsProvider);
    if (!canUpload) {
      ToastService().showError(context, actionDeniedTooltip);
      return;
    }

    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'other';
    PlatformFile? picked;
    String? validationError;
    final busy = ValueNotifier(false);

    final ok = await showAdminDialog<bool>(
      context,
      title: 'بارگذاری سند',
      subtitle: 'فایل، دسته و توضیحات را مشخص کنید',
      icon: Icons.upload_file_outlined,
      width: 560,
      height: 560,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> pick() async {
            try {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: _allowedExtensions,
                withData: true,
              );
              final file =
                  result?.files.isNotEmpty == true ? result!.files.first : null;
              if (file == null) return;
              String? err;
              final ext = (file.extension ?? '').toLowerCase();
              if (!_allowedExtensions.contains(ext)) {
                err = 'نوع فایل مجاز نیست';
              } else if (file.size <= 0) {
                err = 'فایل خالی است';
              } else if (file.size > _maxDocBytes) {
                err = 'حجم فایل بیش از ۱۰ مگابایت است';
              } else if (file.bytes == null || file.bytes!.isEmpty) {
                err = kIsWeb
                    ? 'خواندن فایل ناموفق بود'
                    : 'خواندن فایل ناموفق بود؛ دوباره انتخاب کنید';
              }
              setLocal(() {
                validationError = err;
                picked = err == null ? file : null;
                if (err == null && titleCtrl.text.trim().isEmpty) {
                  titleCtrl.text = file.name;
                }
              });
            } catch (_) {
              setLocal(() {
                validationError = 'انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود';
                picked = null;
              });
            }
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: titleCtrl,
                  label: 'عنوان',
                  hint: 'مثلاً کارت ملی',
                  icon: Icons.title_outlined,
                  required: true,
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('دسته'),
                AdminDropdown<String>(
                  value: category,
                  items: [for (final c in _docCategories) (c.$1, c.$2)],
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                KitTextField(
                  controller: descCtrl,
                  label: 'توضیحات',
                  icon: Icons.notes_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: pick,
                  icon: const Icon(Icons.attach_file_outlined),
                  label: Text(
                    picked == null
                        ? 'انتخاب فایل'
                        : '${picked!.name} (${_formatBytes(picked!.size)})',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'حداکثر ۱۰ مگابایت · PDF، تصویر، Word، متن',
                  style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    validationError!,
                    style: AdminText.ts(12, FontWeight.w600, AdminTokens.red),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'بارگذاری',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );

    final title = titleCtrl.text.trim();
    final description = descCtrl.text.trim();
    final file = picked;
    final cat = category;
    titleCtrl.dispose();
    descCtrl.dispose();
    busy.dispose();
    if (ok != true || !context.mounted) return;
    if (title.isEmpty) {
      ToastService().showError(context, 'عنوان سند لازم است');
      return;
    }
    if (file == null || file.bytes == null || file.bytes!.isEmpty) {
      ToastService().showError(context, 'فایل لازم است');
      return;
    }
    if (file.size > _maxDocBytes) {
      ToastService().showError(context, 'حجم فایل بیش از ۱۰ مگابایت است');
      return;
    }
    final ext = (file.extension ?? '').toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      ToastService().showError(context, 'نوع فایل مجاز نیست');
      return;
    }
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(clinicalNotesRepositoryProvider).uploadDocument(
            caseId,
            title: title,
            bytes: file.bytes!,
            filename: file.name,
            contentType: _extToContentType[ext] ?? 'application/octet-stream',
            category: cat,
            description: description,
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.documentUploaded);
      ref.invalidate(caseDocsConsentProvider);
    } catch (_) {
      if (!context.mounted) return;
      ToastService().showError(context, 'بارگذاری سند ناموفق بود');
    }
  }

  Future<void> _previewOrDownload(
    BuildContext context,
    WidgetRef ref,
    ClinicalCaseDocumentData doc, {
    required bool preview,
  }) async {
    final canView = ref.read(canViewClinicalNotesProvider) ||
        ref.read(canViewClinicalCasesProvider) ||
        ref.read(canViewDocumentsProvider);
    if (!canView) {
      ToastService().showError(context, actionDeniedTooltip);
      return;
    }
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      final bytes =
          await ref.read(clinicalNotesRepositoryProvider).downloadDocument(
                caseId,
                doc.id,
                centerId: centerId,
                regionId: regionId,
                reasonCode: clinicalCaseFixedReason,
                preview: preview,
              );
      if (!context.mounted) return;
      if (bytes.isEmpty) {
        ToastService().showError(context, 'دریافت فایل ناموفق بود');
        return;
      }
      final ct = doc.contentType.toLowerCase();
      if (preview &&
          (ct.startsWith('image/') ||
              ct == 'text/plain' ||
              ct.contains('pdf') == false && ct.startsWith('text/'))) {
        await showAdminDialog<void>(
          context,
          title: doc.title.trim().isEmpty ? 'پیش‌نمایش' : doc.title,
          subtitle: doc.categoryLabel.isNotEmpty
              ? doc.categoryLabel
              : doc.contentTypeLabel,
          icon: Icons.visibility_outlined,
          width: 640,
          height: 560,
          body: SingleChildScrollView(
            child: ct.startsWith('image/')
                ? Image.memory(Uint8List.fromList(bytes), fit: BoxFit.contain)
                : SelectableText(
                    String.fromCharCodes(bytes),
                    style: AdminText.ts(13, FontWeight.w500, AdminTokens.ink),
                  ),
          ),
          actions: [
            KitSecondaryButton(
              label: 'بستن',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(),
            ),
          ],
        );
        return;
      }
      if (preview && ct.contains('pdf')) {
        await showAdminDialog<void>(
          context,
          title: doc.title.trim().isEmpty ? 'پیش‌نمایش PDF' : doc.title,
          subtitle: 'برای مشاهده کامل، فایل را دانلود کنید',
          icon: Icons.picture_as_pdf_outlined,
          width: 520,
          height: 320,
          body: Text(
            'پیش‌نمایش درون‌برنامه‌ای PDF در این نسخه محدود است. حجم فایل: ${_formatBytes(bytes.length)}',
            style: AdminText.ts(13, FontWeight.w500, AdminTokens.ink),
          ),
          actions: [
            KitSecondaryButton(
              label: 'بستن',
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(),
            ),
            const SizedBox(width: 10),
            AdminPrimaryButton(
              busy: ValueNotifier(false),
              label: 'دانلود',
              icon: Icons.download_outlined,
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop();
                _previewOrDownload(context, ref, doc, preview: false);
              },
            ),
          ],
        );
        return;
      }
      ToastService().showSuccess(
        context,
        preview
            ? 'فایل آماده پیش‌نمایش است (${_formatBytes(bytes.length)})'
            : 'دانلود آماده است (${_formatBytes(bytes.length)})',
      );
    } catch (_) {
      if (context.mounted) {
        ToastService().showError(
          context,
          preview ? 'پیش‌نمایش ناموفق بود' : 'دانلود ناموفق بود',
        );
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ClinicalCaseDocumentData doc,
  ) async {
    final canDelete = ref.read(canManageClinicalCasesProvider) ||
        ref.read(canManageDocumentsProvider);
    if (!canDelete) {
      ToastService().showError(context, actionDeniedTooltip);
      return;
    }
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف سند',
      message: 'این سند از پرونده حذف شود؟',
      itemName: doc.title.trim().isEmpty ? 'سند' : doc.title,
    );
    if (!confirmed || !context.mounted) return;
    try {
      final (centerId, regionId) = caseWorkspaceScope(context);
      await ref.read(clinicalNotesRepositoryProvider).deleteDocument(
            caseId,
            doc.id,
            centerId: centerId,
            regionId: regionId,
            reasonCode: clinicalCaseFixedReason,
          );
      if (!context.mounted) return;
      ToastService().showSuccess(context, 'سند حذف شد');
      ref.invalidate(caseDocsConsentProvider);
    } catch (_) {
      if (context.mounted) {
        ToastService().showError(context, 'حذف سند ناموفق بود');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canUpload = ref.watch(canWriteClinicalNotesProvider) ||
        ref.watch(canManageClinicalCasesProvider) ||
        ref.watch(canUploadDocumentsProvider) ||
        ref.watch(canManageDocumentsProvider);
    final canDelete = ref.watch(canManageClinicalCasesProvider) ||
        ref.watch(canManageDocumentsProvider);
    final canViewDocs = ref.watch(canViewClinicalNotesProvider) ||
        ref.watch(canViewClinicalCasesProvider) ||
        ref.watch(canViewDocumentsProvider);
    final canConsent = ref.watch(canManageConsentProvider);
    final key = caseWorkspaceKey(
      context,
      caseId: caseId,
      customerId: customerId,
    );
    final async = ref.watch(caseDocsConsentProvider(key));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => tabEmpty(
        icon: Icons.folder_copy_outlined,
        title: 'بارگذاری مدارک ناموفق بود',
        subtitle: 'دوباره این زبانه را باز کنید.',
      ),
      data: (snap) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sectionShell(
            context,
            title: 'مدارک پرونده',
            subtitle: 'فایل‌ها و پیوست‌های بالینی مرتبط با مراجع',
            trailing: gatedActionButton(
              allowed: canUpload,
              label: 'بارگذاری سند',
              icon: Icons.upload_file_outlined,
              onPressed: () => _upload(context, ref),
            ),
            child: !canViewDocs
                ? Text(
                    actionDeniedTooltip,
                    style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                  )
                : snap.documents.isEmpty
                    ? Text(
                        'هنوز سندی پیوست نشده است.',
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      )
                    : Column(
                        children: [
                          for (final doc in snap.documents)
                            _DocCard(
                              doc: doc,
                              canView: canViewDocs,
                              canDelete: canDelete,
                              onPreview: () => _previewOrDownload(
                                context,
                                ref,
                                doc,
                                preview: true,
                              ),
                              onDownload: () => _previewOrDownload(
                                context,
                                ref,
                                doc,
                                preview: false,
                              ),
                              onDelete: () => _delete(context, ref, doc),
                            ),
                        ],
                      ),
          ),
          const SizedBox(height: 12),
          sectionShell(
            context,
            title: 'رضایت‌نامه‌ها',
            subtitle: snap.needsSignature
                ? '${ConsentStrings.needsSignature}: ${snap.pendingRequiredCount} مورد در انتظار'
                : 'وضعیت امضا و تأیید رضایت‌نامه‌های مراجع',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                gatedActionButton(
                  allowed: canConsent,
                  label: ConsentStrings.sendForSign,
                  icon: Icons.send_outlined,
                  onPressed: () async {
                    final ok = await showSendConsentForSignDialog(
                      context,
                      ref,
                      customerId: customerId,
                      caseId: caseId,
                    );
                    if (ok) onConsentSigned();
                  },
                ),
                const SizedBox(width: 8),
                gatedActionButton(
                  allowed: canConsent,
                  label: ConsentStrings.signInPerson,
                  icon: Icons.draw_outlined,
                  onPressed: () async {
                    final ok = await showInPersonConsentSignDialog(
                      context,
                      ref,
                      customerId: customerId,
                      caseId: caseId,
                    );
                    if (ok) onConsentSigned();
                  },
                ),
              ],
            ),
            child: snap.fallback != null
                ? Text(
                    snap.fallback!,
                    style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
                  )
                : snap.consents.isEmpty
                    ? Text(
                        'رضایت‌نامه‌ای ثبت نشده است.',
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      )
                    : Column(
                        children: [
                          for (final c in snap.consents)
                            _ConsentCard(
                              row: c,
                              canManage: canConsent,
                              onView: () => showClientConsentViewDialog(context, c),
                              onInPerson: c.isPending
                                  ? () async {
                                      final ok =
                                          await showInPersonConsentSignDialog(
                                        context,
                                        ref,
                                        customerId: customerId,
                                        caseId: caseId,
                                        existing: c,
                                      );
                                      if (ok) onConsentSigned();
                                    }
                                  : null,
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _DocCard extends StatelessWidget {
  const _DocCard({
    required this.doc,
    required this.canView,
    required this.canDelete,
    required this.onPreview,
    required this.onDownload,
    required this.onDelete,
  });

  final ClinicalCaseDocumentData doc;
  final bool canView;
  final bool canDelete;
  final VoidCallback onPreview;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cat = doc.categoryLabel.trim().isNotEmpty
        ? doc.categoryLabel
        : (doc.category.isEmpty ? 'سایر' : doc.category);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AdminTokens.tealPale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.insert_drive_file_outlined,
              color: AdminTokens.teal,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title.trim().isEmpty ? 'سند' : doc.title,
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    cat,
                    if (doc.contentTypeLabel.isNotEmpty) doc.contentTypeLabel,
                    if (doc.sizeBytes > 0) _formatBytes(doc.sizeBytes),
                    formBuilderJalaliDate(doc.createdAt),
                    if (doc.uploadedByName.isNotEmpty) doc.uploadedByName,
                  ].where((e) => e.trim().isNotEmpty).join(' · '),
                  style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
                ),
                if (doc.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    doc.description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
                  ),
                ],
              ],
            ),
          ),
          if (canView) ...[
            IconButton(
              tooltip: 'پیش‌نمایش',
              onPressed: onPreview,
              icon: const Icon(Icons.visibility_outlined, size: 20),
            ),
            IconButton(
              tooltip: 'دانلود',
              onPressed: onDownload,
              icon: const Icon(Icons.download_outlined, size: 20),
            ),
          ],
          if (canDelete)
            IconButton(
              tooltip: 'حذف',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20, color: AdminTokens.red),
            ),
        ],
      ),
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({
    required this.row,
    required this.canManage,
    required this.onView,
    this.onInPerson,
  });

  final ClientConsentData row;
  final bool canManage;
  final VoidCallback onView;
  final VoidCallback? onInPerson;

  @override
  Widget build(BuildContext context) {
    final color = _consentStatusColor(row);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_consentStatusIcon(row), color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.templateTitleFa.trim().isEmpty
                      ? 'رضایت‌نامه'
                      : row.templateTitleFa,
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    _consentStatusFa(row),
                    if (row.signedAt != null && row.signedAt!.isNotEmpty)
                      formBuilderJalaliDate(row.signedAt),
                    if (row.signedByName.isNotEmpty) row.signedByName,
                  ].join(' · '),
                  style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: ConsentStrings.view,
            onPressed: onView,
            icon: const Icon(Icons.visibility_outlined, size: 20),
          ),
          if (canManage && onInPerson != null)
            IconButton(
              tooltip: ConsentStrings.signInPerson,
              onPressed: onInPerson,
              icon: const Icon(Icons.draw_outlined, size: 20),
            ),
        ],
      ),
    );
  }
}
