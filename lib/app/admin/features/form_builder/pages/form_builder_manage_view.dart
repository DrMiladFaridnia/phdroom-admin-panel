// Admin · Form Builder manage — list + KPIs + modal/studio flows.
// Fixes: InheritedWidget crash (no AdminPage↔studio swap), empty KPI/list refresh.

import 'package:clinical_cases/clinical_cases.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:qr_flutter/qr_flutter.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_share_print.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_view.dart' show FormBuilderStudioResult;

String formBuilderActionError(Object error, String fallback) {
  if (error is DioException) {
    final msg = ApiError.fromDio(error).message.trim();
    if (msg.isNotEmpty) return msg;
  }
  final cleaned = error
      .toString()
      .replaceFirst(RegExp(r'^[A-Za-z0-9_\.]*Exception:\s*'), '')
      .trim();
  if (cleaned.isEmpty) return fallback;
  return userFacingApiMessage(cleaned);
}

class FormBuilderManageView extends ConsumerStatefulWidget {
  const FormBuilderManageView({super.key});

  @override
  ConsumerState<FormBuilderManageView> createState() =>
      _FormBuilderManageViewState();
}

class _FormBuilderManageViewState extends ConsumerState<FormBuilderManageView> {
  static const _all = 'همه';

  int _tab = 0; // 0 definitions, 1 responses
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<FormDefinitionData> _forms = const [];
  List<FormResponseData> _responses = const [];
  List<ClientSummary> _clients = const [];

  final _searchCtrl = TextEditingController();
  String _statusFilter = _all;
  String _purposeFilter = _all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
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

  int? _currentUserId() {
    if (!mounted) return null;
    final auth = p.Provider.of<AuthProvider>(context, listen: false);
    return auth.user?.id;
  }

  void _resetFilters() {
    _statusFilter = _all;
    _purposeFilter = _all;
    if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
  }

  void _switchTab(int tab) {
    if (!mounted || _tab == tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  bool _isGlobalTemplate(FormDefinitionData form) => form.centerId == -1;

  Future<void> _load({bool soft = false}) async {
    final canManage = ref.read(canManageFormsProvider);
    final canViewResp = ref.read(canViewFormResponsesProvider);
    final canFill = ref.read(canFillFormsProvider);
    if (!canManage && !canViewResp && !canFill) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _forms.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final (centerId, regionId) = scope;
      final repo = ref.read(formBuilderRepositoryProvider);
      final forms = await repo.listForms(centerId: centerId, regionId: regionId);
      final responses = canViewResp
          ? await repo.listResponses(centerId: centerId, regionId: regionId)
          : <FormResponseData>[];
      var clients = <ClientSummary>[];
      try {
        if (ref.read(canViewClientsProvider)) {
          clients = await ref.read(profilesRepositoryProvider).listClients(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        clients = const [];
      }
      if (!mounted) return;
      setState(() {
        _forms = List<FormDefinitionData>.from(forms);
        _responses = List<FormResponseData>.from(responses);
        _clients = clients;
        _loading = false;
        _refreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = formBuilderActionError(error, 'خطا در دریافت داده‌های فرم‌ساز');
      });
    }
  }

  String _formTitle(int formId) {
    for (final f in _forms) {
      if (f.id == formId) return f.titleFa;
    }
    return 'فرم';
  }

  String _subjectLabel(FormResponseData r) {
    if (r.subjectType == 'client') {
      for (final c in _clients) {
        if ('${c.clientId}' == r.subjectId) return c.fullName;
      }
      return 'مراجع';
    }
    if (r.subjectType == 'user' || r.subjectType == 'staff') {
      final me = _currentUserId();
      if (me != null && '$me' == r.subjectId) return 'خودم (کاربر جاری)';
      return 'کاربر';
    }
    if (r.subjectType == 'anonymous' || r.subjectType == 'public') {
      return 'پاسخ‌دهنده (لینک اشتراک)';
    }
    return r.subjectId.isEmpty ? '—' : 'مراجع';
  }

  String formBuilderPublicFillUrl(String token) {
    final path = '/form-builder/public/$token';
    final base = Uri.base;
    if (base.scheme == 'http' || base.scheme == 'https') {
      final origin = base.hasPort
          ? '${base.scheme}://${base.host}:${base.port}'
          : '${base.scheme}://${base.host}';
      return '$origin$path';
    }
    final site = AppConfig.publicSiteBase.replaceAll(RegExp(r'/+$'), '');
    return '$site$path';
  }

  FormDefinitionData? _bestGlobal(String code) {
    FormDefinitionData? best;
    for (final form in _forms) {
      if (form.centerId != -1 || form.code != code) continue;
      if (best == null || form.version > best.version) best = form;
    }
    return best;
  }

  String _nextCenterCode(String base) {
    final taken = _forms.where((f) => f.centerId != -1).map((f) => f.code).toSet();
    if (!taken.contains(base)) return base;
    var i = 2;
    while (taken.contains('${base}_$i')) {
      i++;
    }
    return '${base}_$i';
  }

  int _fieldCount(FormDefinitionData f) =>
      FormSchemaCodec.rawFields(f.schema).length;

  int _responseCount(FormDefinitionData f) =>
      _responses.where((r) => r.formId == f.id).length;

  List<FormDefinitionData> get _filteredForms {
    final q = _searchCtrl.text.trim();
    return _forms.where((f) {
      if (_statusFilter != _all && f.status != _statusFilter) return false;
      if (_purposeFilter != _all && f.purpose != _purposeFilter) return false;
      if (q.isEmpty) return true;
      return f.titleFa.contains(q) ||
          f.code.contains(q) ||
          formBuilderPurposeFa(f.purpose).contains(q);
    }).toList();
  }

  /// Push studio as a route so AdminPage stays mounted (avoids InheritedWidget crash).
  Future<void> _openStudio({FormDefinitionData? existing}) async {
    if (!ref.read(canManageFormsProvider) || !mounted) return;
    final nav = Navigator.of(context);
    FormDefinitionData? savedPreview;
    await nav.push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (routeContext) {
          return FormBuilderStudioResponsiveView(
            existing: existing,
            onCancel: () {
              if (Navigator.of(routeContext).canPop()) {
                Navigator.of(routeContext).pop();
              }
            },
            onSave: (result) async {
              final saved = await _persistStudio(result, existing);
              savedPreview = saved;
              if (routeContext.mounted && Navigator.of(routeContext).canPop()) {
                Navigator.of(routeContext).pop();
              }
            },
          );
        },
      ),
    );
    if (!mounted) return;
    _resetFilters();
    await _load(soft: true);
    if (savedPreview != null && mounted) {
      ToastService().showSuccess(context, 'ذخیره شد');
    }
  }

  Future<FormDefinitionData?> _persistStudio(
    FormBuilderStudioResult result,
    FormDefinitionData? existing,
  ) async {
    final scope = _scopeOrNull();
    if (scope == null) return null;
    final (centerId, regionId) = scope;
    final repo = ref.read(formBuilderRepositoryProvider);
    try {
      FormDefinitionData saved;
      if (existing != null) {
        saved = await repo.patchForm(
          existing.id,
          {
            'title_fa': result.titleFa,
            'purpose': result.purpose,
            'schema': result.schema,
            'lock_on_submit': result.lockOnSubmit,
          },
          centerId: centerId,
          regionId: regionId,
        );
      } else {
        saved = await repo.createForm(
          {
            'code': result.code,
            'title_fa': result.titleFa,
            'purpose': result.purpose,
            'schema': result.schema,
            'lock_on_submit': result.lockOnSubmit,
          },
          centerId: centerId,
          regionId: regionId,
        );
      }
      if (result.publishAfterSave && saved.status == 'draft') {
        saved = await repo.publishForm(
          saved.id,
          centerId: centerId,
          regionId: regionId,
        );
      }
      return saved;
    } catch (error) {
      if (mounted) {
        ToastService().showError(
          context,
          formBuilderActionError(error, 'ذخیره فرم ناموفق بود'),
        );
      }
      rethrow;
    }
  }

  Future<void> _publish(FormDefinitionData form) async {
    if (!ref.read(canManageFormsProvider)) return;
    final confirm = await showAdminDialog<bool>(
      context,
      title: 'انتشار فرم',
      icon: Icons.publish_outlined,
      width: 460,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          form.status == 'published'
              ? 'نسخهٔ جدید از «${form.titleFa}» منتشر شود؟'
              : 'فرم «${form.titleFa}» منتشر شود؟',
          style: adminCellStyle(),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: FormBuilderStrings.publish,
          icon: Icons.publish_outlined,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (confirm != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(formBuilderRepositoryProvider).publishForm(
            form.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'منتشر شد');
      _resetFilters();
      await _load(soft: true);
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'انتشار ناموفق بود'),
      );
    }
  }

  Future<void> _archive(FormDefinitionData form) async {
    if (!ref.read(canManageFormsProvider)) return;
    final confirm = await showAdminDialog<bool>(
      context,
      title: 'بایگانی فرم',
      icon: Icons.archive_outlined,
      width: 460,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          'فرم «${form.titleFa}» بایگانی شود؟',
          style: adminCellStyle(),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: FormBuilderStrings.archive,
          icon: Icons.archive_outlined,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (confirm != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(formBuilderRepositoryProvider).archiveForm(
            form.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'بایگانی شد');
      _resetFilters();
      await _load(soft: true);
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'بایگانی ناموفق بود'),
      );
    }
  }

  Future<void> _delete(FormDefinitionData form) async {
    if (!ref.read(canManageFormsProvider)) return;
    final confirm = await showAdminDialog<bool>(
      context,
      title: 'حذف فرم',
      icon: Icons.delete_outline_rounded,
      width: 460,
      height: 280,
      body: SingleChildScrollView(
        child: Text(
          'فرم «${form.titleFa}» حذف شود؟ این عمل قابل بازگشت نیست.',
          style: adminCellStyle(),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          background: const Color(0xFFDC2626),
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (confirm != true || !mounted) return;
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(formBuilderRepositoryProvider).deleteForm(
            form.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'حذف شد');
      _resetFilters();
      await _load(soft: true);
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'حذف ناموفق بود'),
      );
    }
  }

  Future<void> _cloneStarter(FormStarterTemplate spec) async {
    final scope = _scopeOrNull();
    if (scope == null) return;
    final remote = _bestGlobal(spec.code);
    final schema = FormStarterTemplates.schemaFor(spec, remote?.schema);
    try {
      await ref.read(formBuilderRepositoryProvider).createForm(
        {
          'code': _nextCenterCode(spec.code),
          'title_fa': remote?.titleFa.isNotEmpty == true ? remote!.titleFa : spec.titleFa,
          'purpose': remote?.purpose.isNotEmpty == true ? remote!.purpose : spec.purpose,
          'schema': schema,
          'lock_on_submit': true,
        },
        centerId: scope.$1,
        regionId: scope.$2,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ToastService().showSuccess(context, 'پیش‌نویس از قالب ساخته شد');
      _resetFilters();
      await _load(soft: true);
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'ساخت پیش‌نویس از قالب ناموفق بود'),
      );
    }
  }

  Future<void> _openStartersDialog() async {
    if (!ref.read(canManageFormsProvider) || !mounted) return;
    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.starters,
      subtitle: 'یک قالب را به این مرکز کپی کنید؛ نتیجه پیش‌نویس تازه است',
      icon: Icons.dashboard_customize_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final spec in FormStarterTemplates.all)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FormBuilderWizardCard(
                  title: spec.titleFa,
                  subtitle: '${formBuilderPurposeFa(spec.purpose)} · ${spec.blurb}',
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: KitPrimaryButton(
                      label: 'افزودن به مرکز',
                      icon: Icons.copy_all_outlined,
                      width: 180,
                      onPressed: () => _cloneStarter(spec),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          icon: Icons.close_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _openShareDialog(FormDefinitionData form) async {
    if (!ref.read(canManageFormsProvider)) return;
    if (_isGlobalTemplate(form) || form.status != 'published') {
      ToastService().showError(
        context,
        'فقط فرم منتشرشدهٔ مرکز لینک اشتراک و QR دارد',
      );
      return;
    }
    final scope = _scopeOrNull();
    if (scope == null) return;
    late FormShareLink link;
    try {
      link = await ref.read(formBuilderRepositoryProvider).shareForm(
            form.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'ساخت لینک اشتراک ناموفق بود'),
      );
      return;
    }
    if (!mounted) return;
    var current = link;
    var busy = false;
    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.shareQr,
      subtitle: form.titleFa,
      icon: Icons.qr_code_2_rounded,
      width: 620,
      height: 600,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          final url = formBuilderPublicFillUrl(current.shareToken);
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'این لینک برای پاسخ‌دهی بدون ورود است. برای چاپ، کد را بزرگ نگه دارید.',
                  style: adminSoftCellStyle(),
                ),
                const SizedBox(height: 12),
                Center(
                  child: ColoredBox(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: QrImageView(
                        data: url,
                        version: QrVersions.auto,
                        size: 220,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(url, style: adminCellStyle()),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KitSecondaryButton(
                      label: 'کپی لینک',
                      icon: Icons.link_rounded,
                      width: 140,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: url));
                        if (!ctx.mounted) return;
                        ToastService().showSuccess(ctx, 'لینک کپی شد');
                      },
                    ),
                    KitSecondaryButton(
                      label: 'چاپ QR',
                      icon: Icons.print_outlined,
                      width: 130,
                      onPressed: printFormShareSheet,
                    ),
                    KitPrimaryButton(
                      label: 'لینک جدید',
                      icon: Icons.refresh_rounded,
                      width: 140,
                      loading: busy,
                      onPressed: busy
                          ? null
                          : () async {
                              setLocal(() => busy = true);
                              try {
                                final fresh = await ref
                                    .read(formBuilderRepositoryProvider)
                                    .shareForm(
                                      form.id,
                                      centerId: scope.$1,
                                      regionId: scope.$2,
                                      regenerate: true,
                                    );
                                if (!ctx.mounted) return;
                                setLocal(() {
                                  current = fresh;
                                  busy = false;
                                });
                              } catch (error) {
                                if (!ctx.mounted) return;
                                setLocal(() => busy = false);
                                ToastService().showError(
                                  ctx,
                                  formBuilderActionError(
                                    error,
                                    'ساخت لینک جدید ناموفق بود',
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          icon: Icons.close_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _openPreviewDialog(FormDefinitionData form) async {
    final answers = <String, dynamic>{};
    final fields = FormSchemaCodec.rawFields(form.schema);
    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.previewTitle,
      subtitle: form.titleFa,
      icon: Icons.visibility_outlined,
      width: 780,
      height: 660,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          final desc = '${form.schema['description'] ?? ''}'.trim();
          return SingleChildScrollView(
            child: FormBuilderWizardCard(
              title: form.titleFa,
              subtitle: desc.isEmpty ? 'نسخه ${form.version}' : desc,
              trailing: FormBuilderStatusPill(status: form.status),
              child: FormBuilderPathWizard(
                fields: fields,
                answers: answers,
                onChanged: () => setLocal(() {}),
              ),
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          icon: Icons.close_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _openFillDialog({FormDefinitionData? form}) async {
    if (!ref.read(canFillFormsProvider) && !ref.read(canManageFormsProvider)) {
      return;
    }
    final published = _forms.where((f) => f.status == 'published').toList();
    if (published.isEmpty) {
      ToastService().showError(context, 'فرم منتشرشده‌ای نیست');
      return;
    }
    var selected = form != null && form.status == 'published'
        ? form
        : published.first;
    final answers = <String, dynamic>{};
    var subjectMode = 'self';
    List<TaxonomyOption> pickedClient = const [];
    final clientOptions = [
      for (final c in _clients)
        if (c.status != 'archived')
          TaxonomyOption(value: c.clientId, label: c.fullName),
    ];
    String? fillError;
    StateSetter? refreshFill;
    void setFillError(String? message) {
      fillError = message;
      refreshFill?.call(() {});
    }

    final ok = await showAdminDialog<bool>(
        context,
        title: FormBuilderStrings.fillTitle,
        icon: Icons.edit_note_outlined,
        width: 620,
        height: 600,
        body: StatefulBuilder(
          builder: (ctx, setLocal) {
            refreshFill = setLocal;
            final fields = FormSchemaCodec.rawFields(selected.schema);
            final desc = '${selected.schema['description'] ?? ''}'.trim();
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminOptionPicker(
                    key: ValueKey('fill_form_picker_${selected.id}'),
                    label: 'فرم',
                    hint: 'انتخاب فرم منتشرشده',
                    searchHint: 'جستجوی فرم…',
                    multiple: false,
                    required: true,
                    icon: Icons.dynamic_form_outlined,
                    staticOptions: [
                      for (final f in published)
                        TaxonomyOption(
                          value: f.id,
                          label: '${f.titleFa} (نسخه ${f.version})',
                        ),
                    ],
                    selected: [
                      TaxonomyOption(
                        value: selected.id,
                        label:
                            '${selected.titleFa} (نسخه ${selected.version})',
                      ),
                    ],
                    onChanged: (v) {
                      if (v.isEmpty) return;
                      final id = int.tryParse('${v.first.value}');
                      if (id == null) return;
                      setLocal(() {
                        selected = published.firstWhere((f) => f.id == id);
                        answers.clear();
                        fillError = null;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  const KitFieldLabel('ثبت برای', required: true),
                  const SizedBox(height: 6),
                  AdminChoiceGroup(
                    key: const ValueKey('fill_subject_mode'),
                    value: subjectMode == 'client' ? 1 : 0,
                    onSelected: (i) => setLocal(() {
                      subjectMode = i == 1 ? 'client' : 'self';
                      fillError = null;
                    }),
                    options: const [
                      AdminChoice(
                        label: 'خودم',
                        icon: Icons.person_outline_rounded,
                        description: 'کاربر جاری',
                      ),
                      AdminChoice(
                        label: 'مراجع',
                        icon: Icons.groups_outlined,
                        description: 'مراجع مرکز',
                      ),
                    ],
                  ),
                  if (subjectMode == 'client') ...[
                    const SizedBox(height: 12),
                    if (clientOptions.isEmpty)
                      Text(
                        'مراجعی یافت نشد — «خودم» را انتخاب کنید یا مراجع اضافه کنید.',
                        style: adminSoftCellStyle(),
                      )
                    else
                      AdminOptionPicker(
                        label: 'مراجع',
                        hint: 'جستجو و انتخاب مراجع',
                        searchHint: 'نام مراجع…',
                        multiple: false,
                        required: true,
                        icon: Icons.person_search_outlined,
                        staticOptions: clientOptions,
                        selected: pickedClient,
                        onChanged: (v) => setLocal(() {
                          pickedClient = v;
                          fillError = null;
                        }),
                      ),
                  ],
                  const SizedBox(height: 16),
                  FormBuilderWizardCard(
                    title: selected.titleFa,
                    subtitle: desc.isEmpty ? 'نسخه ${selected.version}' : desc,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (fillError != null && fillError!.isNotEmpty) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ctx.error.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ctx.error.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              fillError!,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: ctx.error,
                              ),
                            ),
                          ),
                        ],
                        FormBuilderPathWizard(
                          key: ValueKey('fill-wizard-${selected.id}'),
                          fields: fields,
                          answers: answers,
                          onChanged: () => setLocal(() => fillError = null),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          KitSecondaryButton(
            label: 'انصراف',
            icon: Icons.close_rounded,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
          ),
          const SizedBox(width: 10),
          KitPrimaryButton(
            label: FormBuilderStrings.submit,
            icon: Icons.check_rounded,
            onPressed: () {
              if (subjectMode == 'client' && pickedClient.isEmpty) {
                setFillError('لطفاً مراجع را انتخاب کنید');
                return;
              }
              final missing = formBuilderMissingRequired(
                FormSchemaCodec.rawFields(selected.schema),
                answers,
              );
              if (missing != null) {
                setFillError(missing);
                return;
              }
              final subjectId = subjectMode == 'client'
                  ? '${pickedClient.first.value}'
                  : '${_currentUserId() ?? 0}';
              if (subjectId.isEmpty || subjectId == '0') {
                setFillError('شناسه ثبت‌کننده در دسترس نیست');
                return;
              }
              Navigator.of(context, rootNavigator: true).pop(true);
            },
          ),
        ],
      );
    if (ok != true || !mounted) return;
    final subjectType = subjectMode == 'client' ? 'client' : 'user';
    final subjectId = subjectMode == 'client'
        ? '${pickedClient.first.value}'
        : '${_currentUserId() ?? 0}';
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      await ref.read(formBuilderRepositoryProvider).createResponse(
        {
          'form_id': selected.id,
          'subject_type': subjectType,
          'subject_id': subjectId,
          'answers': answers,
          'submit': true,
        },
        centerId: scope.$1,
        regionId: scope.$2,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پاسخ ثبت شد');
      _switchTab(1);
      await _load(soft: true);
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'ثبت پاسخ ناموفق بود'),
      );
    }
  }

  bool _canLinkCase(FormResponseData row) {
    if (!ref.read(canManageClinicalCasesProvider)) return false;
    if (row.subjectType != 'client') return false;
    return row.isLocked || row.status == 'submitted' || row.status == 'locked';
  }

  Future<void> _linkCaseFromResponse(FormResponseData row) async {
    if (!_canLinkCase(row)) {
      ToastService().showError(
        context,
        'فقط پاسخ ثبت‌شدهٔ مراجع قابل اتصال به پرونده است',
      );
      return;
    }
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final created =
          await ref.read(clinicalCasesRepositoryProvider).openFromFormResponse(
                row.id,
                centerId: scope.$1,
                regionId: scope.$2,
              );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        '${ClinicalCasesStrings.caseOpened}: ${created.code}',
      );
      context.go('/clinical-cases/${created.id}');
    } catch (error) {
      if (!mounted) return;
      ToastService().showError(
        context,
        formBuilderActionError(error, 'ایجاد/اتصال پرونده از پاسخ ناموفق بود'),
      );
    }
  }

  Future<void> _openResponseDialog(FormResponseData row) async {
    await showAdminDialog<void>(
      context,
      title: FormBuilderStrings.viewResponse,
      icon: Icons.assignment_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_formTitle(row.formId), style: adminCellStyle(bold: true)),
            const SizedBox(height: 6),
            Text('ثبت‌کننده/مراجع: ${_subjectLabel(row)}', style: adminCellStyle()),
            Text(
              'تاریخ ثبت: ${formBuilderJalaliDate(row.submittedAt)}',
              style: adminCellStyle(),
            ),
            const SizedBox(height: 8),
            FormBuilderStatusPill(status: row.status),
            const Divider(height: 24),
            FormBuilderAnswersReadout(schema: row.schema, answers: row.answers),
          ],
        ),
      ),
      actions: [
        if (_canLinkCase(row)) ...[
          KitSecondaryButton(
            label: 'ساخت / اتصال به پرونده مراجع',
            icon: Icons.folder_shared_outlined,
            width: 260,
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              _linkCaseFromResponse(row);
            },
          ),
          const SizedBox(width: 10),
        ],
        KitPrimaryButton(
          label: 'بستن',
          icon: Icons.close_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageFormsProvider);
    final canViewResp = ref.watch(canViewFormResponsesProvider);
    final canFill = ref.watch(canFillFormsProvider);
    // Keep provider watched so responses-tab case actions rebuild with ACL.
    ref.watch(canManageClinicalCasesProvider);

    final visibleTabs = visibleFormBuilderOpsTabs(ref);
    if (visibleTabs.isEmpty) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AdminTokens.border),
                    boxShadow: AdminTokens.softShadow(context),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 36,
                        color: AdminTokens.blue.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'دسترسی ندارید',
                        style: AdminText.ts(
                          18,
                          FontWeight.w900,
                          AdminTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        FormBuilderStrings.noPermission,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          13,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final preferId = _tab == 1
        ? FormBuilderOpsTabId.responses
        : FormBuilderOpsTabId.definitions;
    var visibleIndex = formBuilderOpsVisibleIndexFor(visibleTabs, preferId);
    final activeId = visibleTabs[visibleIndex].id;
    final activeOriginal = activeId == FormBuilderOpsTabId.responses ? 1 : 0;
    if (_tab != activeOriginal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tab != activeOriginal) _switchTab(activeOriginal);
      });
    }

    final drafts = _forms.where((f) => f.status == 'draft').length;
    final published = _forms.where((f) => f.status == 'published').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل فرم‌ها',
          value: CommerceFormat.qty(_forms.length),
          icon: Icons.dynamic_form_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'منتشرشده',
          value: CommerceFormat.qty(published),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پیش‌نویس',
          value: CommerceFormat.qty(drafts),
          icon: Icons.edit_note_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'پاسخ‌ها',
          value: CommerceFormat.qty(_responses.length),
          icon: Icons.assignment_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < visibleTabs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _FormBuilderSubTabPill(
                    label: visibleTabs[i].label,
                    icon: visibleTabs[i].icon,
                    active: visibleIndex == i,
                    onTap: () => _switchTab(
                      visibleTabs[i].id == FormBuilderOpsTabId.responses
                          ? 1
                          : 0,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          AdminFilterBar(
            // Always wrap — the action cluster is wide; a Row overflows and
            // Expanded/Spacer would crash when this bar falls back to Wrap.
            narrow: true,
            children: [
              // Stay mounted on the responses tab so an open menu is not
              // deactivated under the overlay route.
              Visibility(
                visible: _tab == 0,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 160,
                      child: AdminDropdown<String>(
                        key: const ValueKey('fb_manage_status_filter'),
                        value: _statusFilter,
                        items: const [
                          (_all, 'همه وضعیت‌ها'),
                          ('draft', 'پیش‌نویس'),
                          ('published', 'منتشرشده'),
                          ('archived', 'بایگانی'),
                        ],
                        onChanged: (v) =>
                            setState(() => _statusFilter = v ?? _all),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 160,
                      child: AdminDropdown<String>(
                        key: const ValueKey('fb_manage_purpose_filter'),
                        value: _purposeFilter,
                        items: const [
                          (_all, 'همه اهداف'),
                          ('intake', 'پذیرش'),
                          ('pre_session', 'پیش از جلسه'),
                          ('survey', 'نظرسنجی'),
                          ('screening', 'غربالگری'),
                          ('assessment', 'ارزیابی'),
                          ('other', 'سایر'),
                        ],
                        onChanged: (v) =>
                            setState(() => _purposeFilter = v ?? _all),
                      ),
                    ),
                  ],
                ),
              ),
              if (_tab == 0)
                AdminSearchField(
                  controller: _searchCtrl,
                  hint: 'جستجوی عنوان یا کد فرم…',
                  width: 280,
                  onChanged: (_) => setState(() {}),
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
              if (canManage && _tab == 0)
                AdminButton(
                  label: FormBuilderStrings.starters,
                  icon: Icons.dashboard_customize_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: _openStartersDialog,
                ),
              if (canManage && _tab == 0)
                AdminButton(
                  label: FormBuilderStrings.newForm,
                  icon: Icons.add_rounded,
                  onPressed: () => _openStudio(),
                ),
              if ((canFill || canManage) && _tab == 0)
                AdminButton(
                  label: FormBuilderStrings.fillTitle,
                  icon: Icons.edit_note_outlined,
                  kind: AdminButtonKind.ghost,
                  onPressed: () => _openFillDialog(),
                ),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: () {
                  _resetFilters();
                  _load(soft: true);
                },
              ),
            ],
          ),
        ],
      ),
      child: _tab == 0
          ? _definitionsTab(canManage, canFill)
          : _responsesTab(canViewResp),
    );
  }

  Widget _definitionsTab(bool canManage, bool canFill) {
    final rows = _filteredForms;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _forms.isEmpty
              ? FormBuilderStrings.empty
              : 'نتیجه‌ای با این فیلتر یا جستجو یافت نشد. فیلتر را روی «همه» بگذارید یا عبارت جستجو را پاک کنید.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('عنوان فرم', flex: 3),
        AdminColumn('کد', flex: 2),
        AdminColumn('هدف', flex: 2),
        AdminColumn('نسخه', flex: 1),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn('فیلد/پاسخ', flex: 2),
        AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final f in rows)
          AdminRowData(
            mobile: [
              AdminMobileField('عنوان', f.titleFa),
              AdminMobileField('کد', f.code),
              AdminMobileField('هدف', formBuilderPurposeFa(f.purpose)),
              AdminMobileField('نسخه', '${f.version}'),
              AdminMobileField(
                'وضعیت',
                FormBuilderStatusPill(status: f.status),
              ),
              AdminMobileField(
                'فیلد/پاسخ',
                '${_fieldCount(f)} / ${_responseCount(f)}',
              ),
            ],
            cells: [
              Text(f.titleFa, style: adminCellStyle(bold: true)),
              Text(f.code, style: adminCellStyle()),
              Text(formBuilderPurposeFa(f.purpose), style: adminCellStyle()),
              Text('${f.version}', style: adminCellStyle()),
              FormBuilderStatusPill(status: f.status),
              Text(
                '${_fieldCount(f)} فیلد · ${_responseCount(f)} پاسخ',
                style: adminSoftCellStyle(),
              ),
              Wrap(
                spacing: 2,
                runSpacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  if (canManage && f.status == 'draft')
                    AdminRowActionIcon(
                      icon: Icons.edit_outlined,
                      tooltip: 'ویرایش',
                      onTap: () => _openStudio(existing: f),
                    ),
                  AdminRowActionIcon(
                    icon: Icons.visibility_outlined,
                    tooltip: FormBuilderStrings.previewTitle,
                    onTap: () => _openPreviewDialog(f),
                  ),
                  if (canManage &&
                      !_isGlobalTemplate(f) &&
                      f.status == 'published')
                    AdminRowActionIcon(
                      icon: Icons.qr_code_2_rounded,
                      tooltip: FormBuilderStrings.shareQr,
                      onTap: () => _openShareDialog(f),
                    ),
                  if (canManage &&
                      !_isGlobalTemplate(f) &&
                      f.status != 'archived')
                    AdminRowActionIcon(
                      icon: Icons.publish_outlined,
                      tooltip: FormBuilderStrings.publish,
                      onTap: () => _publish(f),
                    ),
                  if (canManage &&
                      !_isGlobalTemplate(f) &&
                      f.status == 'published')
                    AdminRowActionIcon(
                      icon: Icons.archive_outlined,
                      tooltip: FormBuilderStrings.archive,
                      onTap: () => _archive(f),
                    ),
                  if ((canFill || canManage) && f.status == 'published')
                    AdminRowActionIcon(
                      icon: Icons.edit_note_outlined,
                      tooltip: FormBuilderStrings.fillTitle,
                      onTap: () => _openFillDialog(form: f),
                    ),
                  if (canManage && !_isGlobalTemplate(f))
                    AdminRowActionIcon(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'حذف',
                      isDelete: true,
                      onTap: () => _delete(f),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _responsesTab(bool canView) {
    if (!canView) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('مجوز مشاهده پاسخ ندارید.'),
      );
    }
    if (_responses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('پاسخی ثبت نشده است.'),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('فرم', flex: 3),
        AdminColumn('ثبت‌کننده/مراجع', flex: 3),
        AdminColumn('تاریخ ثبت', flex: 2),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final r in _responses)
          AdminRowData(
            mobile: [
              AdminMobileField('فرم', _formTitle(r.formId)),
              AdminMobileField('مراجع', _subjectLabel(r)),
              AdminMobileField('تاریخ', formBuilderJalaliDate(r.submittedAt)),
              AdminMobileField(
                'وضعیت',
                FormBuilderStatusPill(status: r.status),
              ),
            ],
            cells: [
              Text(_formTitle(r.formId), style: adminCellStyle(bold: true)),
              Text(_subjectLabel(r), style: adminCellStyle()),
              Text(formBuilderJalaliDate(r.submittedAt), style: adminCellStyle()),
              FormBuilderStatusPill(status: r.status),
              Wrap(
                spacing: 2,
                alignment: WrapAlignment.center,
                children: [
                  AdminRowActionIcon(
                    icon: Icons.visibility_outlined,
                    tooltip: FormBuilderStrings.viewResponse,
                    onTap: () => _openResponseDialog(r),
                  ),
                  if (_canLinkCase(r))
                    AdminRowActionIcon(
                      icon: Icons.folder_shared_outlined,
                      tooltip: 'ساخت / اتصال به پرونده مراجع',
                      onTap: () => _linkCaseFromResponse(r),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

/// Sub-tab pill matching `/calendar-scheduling` `_OpsTabChip` style.
class _FormBuilderSubTabPill extends StatelessWidget {
  const _FormBuilderSubTabPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final muted = context.onSurfaceVariant;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: AdminTokens.animMed,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? primary.withValues(alpha: 0.12)
                : context.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? primary : context.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: active ? primary : muted),
              const SizedBox(width: 8),
              Text(
                label,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w800,
                  active ? primary : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
