// Admin · supervision feedback — assignment picker + Persian form (no raw IDs).

import 'package:clinical_cases/clinical_cases.dart';
import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class SupervisionFeedbackView extends ConsumerStatefulWidget {
  const SupervisionFeedbackView({super.key});

  @override
  ConsumerState<SupervisionFeedbackView> createState() =>
      _SupervisionFeedbackViewState();
}

class _SupervisionFeedbackViewState
    extends ConsumerState<SupervisionFeedbackView> {
  bool _loading = true;
  String? _error;
  List<SupervisionAssignmentData> _assignments = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];
  List<SupervisionFeedbackData> _recent = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) return c.fullName;
    }
    return 'مراجع';
  }

  String _caseLabel(int? caseId) {
    if (caseId == null) return 'بدون پرونده';
    for (final c in _cases) {
      if (c.id == caseId) {
        return '${c.code} · ${_clientName(c.primaryClientId)}';
      }
    }
    return 'پرونده';
  }

  String _supervisedCase(SupervisionAssignmentData a) {
    final named = a.clientName.trim();
    final code = a.caseCode.trim();
    if (named.isNotEmpty && code.isNotEmpty) return '$code · $named';
    if (named.isNotEmpty) return named;
    if (code.isNotEmpty) return code;
    return _caseLabel(a.caseId);
  }

  String _assignmentLabel(SupervisionAssignmentData a) {
    final period = formBuilderJalaliDate(a.periodStart);
    final active = a.isActive ? 'فعال' : 'غیرفعال';
    return '${_supervisedCase(a)} · از $period · $active';
  }

  Future<void> _load() async {
    if (!ref.read(canViewSupervisionProvider)) {
      setState(() {
        _loading = false;
        _assignments = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final assignments =
          await ref.read(clinicalSupervisionRepositoryProvider).listAssignments(
                centerId: centerId,
                regionId: regionId,
              );
      var cases = <ClinicalCaseData>[];
      try {
        if (ref.read(canViewClinicalCasesProvider)) {
          cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        cases = const [];
      }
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
        _assignments = assignments;
        _cases = cases;
        _clients = clients;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
        _assignments = const [];
      });
    }
  }

  Future<void> _openFeedbackDialog() async {
    final options = [
      for (final a in _assignments.where((e) => e.isActive))
        TaxonomyOption(value: a.id, label: _assignmentLabel(a)),
    ];
    if (options.isEmpty) {
      ToastService().showError(context, 'انتساب فعال برای بازخورد نیست');
      return;
    }

    var picked = <TaxonomyOption>[];
    final commentCtrl = TextEditingController();
    var adherence = 3;

    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: ClinicalSupervisionStrings.feedbackTitle,
      subtitle: 'انتساب را انتخاب و بازخورد را ثبت کنید',
      icon: Icons.rate_review_outlined,
      width: 560,
      height: 520,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'انتساب نظارت',
                  hint: 'جستجو و انتخاب انتساب',
                  searchHint: 'پرونده یا دوره…',
                  multiple: false,
                  required: true,
                  icon: Icons.assignment_ind_outlined,
                  staticOptions: options,
                  selected: picked,
                  onChanged: (v) => setLocal(() => picked = v),
                ),
                const SizedBox(height: 14),
                Text('میزان پایبندی', style: adminCellStyle(bold: true)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      ChoiceChip(
                        label: Text('$i'),
                        selected: adherence == i,
                        onSelected: (_) => setLocal(() => adherence = i),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: commentCtrl,
                  label: 'یادداشت بازخورد',
                  hint: 'بازخورد بالینی را بنویسید',
                  icon: Icons.notes_outlined,
                  maxLines: 4,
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
        const SizedBox(width: 8),
        AdminPrimaryButton(
          busy: busy,
          label: ClinicalSupervisionStrings.submitFeedback,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;
    if (picked.isEmpty) {
      ToastService().showError(context, 'انتساب را انتخاب کنید');
      return;
    }
    final assignmentId = int.tryParse('${picked.first.value}');
    if (assignmentId == null) return;
    try {
      final (centerId, regionId) = _scope();
      final fb =
          await ref.read(clinicalSupervisionRepositoryProvider).createFeedback(
                centerId: centerId,
                regionId: regionId,
                body: {
                  'assignment_id': assignmentId,
                  'comment': commentCtrl.text.trim(),
                  'reason_code': 'supervision',
                  'indicators': {'adherence': adherence},
                },
              );
      if (!mounted) return;
      setState(() => _recent = [fb, ..._recent]);
      ToastService().showSuccess(context, 'بازخورد ثبت شد');
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ثبت بازخورد ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewSupervisionProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز ثبت بازخورد نظارت را ندارید.')),
      );
    }
    final active = _assignments.where((e) => e.isActive).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _assignments.isEmpty,
      emptyTitle: 'انتسابی نیست',
      emptySubtitle: 'انتساب نظارت فعالی برای این مرکز تعریف نشده است',
      filter: AdminFilterBar(
        children: [
          const Spacer(),
          AdminButton(
            label: ClinicalSupervisionStrings.submitFeedback,
            icon: Icons.add_rounded,
            onPressed: _openFeedbackDialog,
          ),
        ],
      ),
      kpis: [
        AdminKpiData(
          label: ClinicalSupervisionStrings.feedbackTitle,
          value: CommerceFormat.qty(_assignments.length),
          icon: Icons.rate_review_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'انتساب فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بازخوردهای این نشست',
          value: CommerceFormat.qty(_recent.length),
          icon: Icons.chat_bubble_outline,
          tone: KpiTone.orange,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 900,
        page: 1,
        pages: 1,
        rangeText: _assignments.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(_assignments.length)} از ${CommerceFormat.qty(_assignments.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('پرونده', flex: 3),
          AdminColumn('شروع دوره', flex: 2),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final a in _assignments)
            AdminRowData(
              mobile: [
                AdminMobileField('پرونده', _supervisedCase(a)),
                AdminMobileField(
                  'شروع',
                  formBuilderJalaliDate(a.periodStart),
                ),
                AdminMobileField(
                  'وضعیت',
                  a.isActive ? 'فعال' : 'غیرفعال',
                ),
              ],
              cells: [
                Text(
                  _supervisedCase(a),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  formBuilderJalaliDate(a.periodStart),
                  style: adminCellStyle(),
                ),
                CommerceStatusBadge(
                  status: a.isActive ? 'ACTIVE' : 'INACTIVE',
                ),
                AdminRowActionIcon(
                  icon: Icons.rate_review_outlined,
                  tooltip: 'ثبت بازخورد',
                  enabled: a.isActive,
                  onTap: a.isActive ? _openFeedbackDialog : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
