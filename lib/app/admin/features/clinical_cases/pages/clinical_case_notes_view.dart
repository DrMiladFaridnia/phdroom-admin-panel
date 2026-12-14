import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const _noteTypes = <(String, String)>[
  ('general', 'عمومی'),
  ('progress', 'پیشرفت'),
  ('assessment', 'ارزیابی'),
  ('supervision', 'نظارت'),
];

const _noteStatusFa = <String, String>{
  'draft': 'پیش‌نویس',
  'finalized': 'نهایی',
  'addendum': 'اصلاح افزوده',
};

const _fixedReason = 'treatment';

class ClinicalCaseNotesView extends ConsumerStatefulWidget {
  const ClinicalCaseNotesView({super.key, required this.caseId});

  final int caseId;

  @override
  ConsumerState<ClinicalCaseNotesView> createState() =>
      _ClinicalCaseNotesViewState();
}

class _ClinicalCaseNotesViewState extends ConsumerState<ClinicalCaseNotesView> {
  bool _loading = true;
  String? _error;
  List<ClinicalNoteData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String _typeFa(ClinicalNoteData n) {
    if (n.noteTypeLabel.trim().isNotEmpty) return n.noteTypeLabel.trim();
    for (final t in _noteTypes) {
      if (t.$1 == n.noteType) return t.$2;
    }
    return 'عمومی';
  }

  String _statusFa(ClinicalNoteData n) {
    if (n.isAddendum) return ClinicalCasesStrings.addendumLabel;
    if (n.statusLabel.trim().isNotEmpty) return n.statusLabel.trim();
    if (n.isLocked) return ClinicalCasesStrings.lockedNoteLabel;
    return _noteStatusFa[n.status] ?? 'پیش‌نویس';
  }

  Future<void> _load() async {
    if (!ref.read(canViewClinicalNotesProvider)) {
      setState(() {
        _loading = false;
        _error = null;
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
      final rows = await ref.read(clinicalNotesRepositoryProvider).listNotes(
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
        _error = 'خطا در دریافت یادداشت‌ها';
      });
    }
  }

  Future<void> _openDraft() async {
    final bodyCtrl = TextEditingController();
    final typeOptions = [
      for (final t in _noteTypes) TaxonomyOption(value: t.$1, label: t.$2),
    ];
    var pickedType = <TaxonomyOption>[typeOptions.first];
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'پیش‌نویس یادداشت',
      subtitle: 'نوع و متن یادداشت را وارد کنید',
      icon: Icons.note_add_outlined,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'نوع یادداشت',
                  hint: 'انتخاب نوع',
                  searchHint: 'نوع…',
                  multiple: false,
                  required: true,
                  icon: Icons.category_outlined,
                  staticOptions: typeOptions,
                  selected: pickedType,
                  onChanged: (v) => setLocal(() => pickedType = v),
                ),
                const SizedBox(height: 16),
                KitTextField(
                  controller: bodyCtrl,
                  label: 'متن یادداشت',
                  hint: 'شرح بالینی را بنویسید',
                  icon: Icons.notes_outlined,
                  maxLines: 5,
                  required: true,
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت پیش‌نویس',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final body = bodyCtrl.text.trim();
    final noteType =
        pickedType.isEmpty ? 'general' : '${pickedType.first.value}';
    bodyCtrl.dispose();
    busy.dispose();
    if (ok != true || !mounted) return;
    if (body.isEmpty) {
      ToastService().showError(context, 'متن یادداشت لازم است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalNotesRepositoryProvider).createDraft(
            widget.caseId,
            body: body,
            noteType: noteType,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.noteDraftSaved);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت پیش‌نویس ناموفق بود');
    }
  }

  Future<void> _finalize(int noteId) async {
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalNotesRepositoryProvider).finalizeNote(
            widget.caseId,
            noteId,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.noteFinalized);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'نهایی‌سازی ناموفق بود');
    }
  }

  Future<void> _openAddendum(ClinicalNoteData parent) async {
    final bodyCtrl = TextEditingController();
    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'اصلاح افزوده',
      subtitle: 'متن اصلاح روی یادداشت نهایی',
      icon: Icons.post_add_outlined,
      width: 500,
      height: 380,
      body: SingleChildScrollView(
        child: KitTextField(
          controller: bodyCtrl,
          label: 'متن اصلاح',
          hint: 'اصلاح را بنویسید',
          icon: Icons.edit_note_outlined,
          maxLines: 5,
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
          label: 'ثبت اصلاح',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    final body = bodyCtrl.text.trim();
    bodyCtrl.dispose();
    busy.dispose();
    if (ok != true || !mounted) return;
    if (body.isEmpty) {
      ToastService().showError(context, 'متن اصلاح لازم است');
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      await ref.read(clinicalNotesRepositoryProvider).addAddendum(
            widget.caseId,
            parent.id,
            body: body,
            centerId: centerId,
            regionId: regionId,
            reasonCode: _fixedReason,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, ClinicalCasesStrings.noteAddendumSaved);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت اصلاح افزوده ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewClinicalNotesProvider);
    final canWrite = ref.watch(canWriteClinicalNotesProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده یادداشت بالینی را ندارید.')),
      );
    }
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
                  label: 'یادداشت جدید',
                  icon: Icons.note_add_outlined,
                  onPressed: _openDraft,
                ),
              ],
            )
          : null,
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.notesTitle,
          value: '${_rows.length}',
          icon: Icons.note_alt_outlined,
          tone: KpiTone.green,
        ),
      ],
      child: _rows.isEmpty
          ? Center(
              child: Text(
                'یادداشتی نیست. پیش‌نویس جدید ثبت کنید.',
                style: adminSoftCellStyle(),
              ),
            )
          : ListView.separated(
              itemCount: _rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = _rows[i];
                final author =
                    n.authorName.trim().isEmpty ? '' : ' · ${n.authorName.trim()}';
                return ListTile(
                  title: Text(
                    n.body.isEmpty ? 'یادداشت بدون متن' : n.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true),
                  ),
                  subtitle: Text(
                    '${_typeFa(n)} · ${_statusFa(n)}$author',
                    style: adminSoftCellStyle(),
                  ),
                  trailing: canWrite && n.isDraft
                      ? IconButton(
                          tooltip: 'نهایی‌سازی',
                          icon: const Icon(Icons.lock_outline),
                          onPressed: () => _finalize(n.id),
                        )
                      : (canWrite && n.isFinalized
                          ? IconButton(
                              tooltip: 'اصلاح افزوده',
                              icon: const Icon(Icons.post_add_outlined),
                              onPressed: () => _openAddendum(n),
                            )
                          : null),
                );
              },
            ),
    );
  }
}
