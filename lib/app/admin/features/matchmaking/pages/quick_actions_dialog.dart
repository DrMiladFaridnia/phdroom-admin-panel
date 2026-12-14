// lib/app/pages/matchmaking/widgets/quick_actions_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// عملیات سریع پرونده (از لیست پرونده‌ها).
// با کلیک روی دکمه عملیات در ردیف پرونده باز می‌شود و هر مورد با کلیک،
// هاب اقدامات همان نقش (showRoleActionHubDialog) را باز می‌کند.
//
// 📌 فهرست آیتم‌ها ۱۰۰٪ از گردش‌کار **همین پرونده** ساخته می‌شود:
// `workflow/case/<id>/current-step/` می‌گوید کدام ویژگی‌ها در مسیر این
// پرونده‌اند و سرور برای هر مرحله `is_actor` را حساب کرده (Role نشسته روی
// WorkflowStep ↔ نقش‌های کاربر). ویژگیِ نبود در گردش‌کار هیچ دکمه‌ای
// نمی‌سازد؛ عنوان هر هاب هم نامِ نقشِ همان مرحله است، نه متن ثابت.
// فقط پروندهٔ بی‌گردش‌کار (میراث) به نگاشت کدهای ایستای قدیمی برمی‌گردد.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/role_action_hub_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/secretary_setup_dialog.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/change_assignee_dialog.dart';

Future<bool?> showQuickActionsDialog(
  BuildContext context, {
  required int caseId,
  MatchmakingCaseModel? caseData,
}) {
  return showAdminDialog<bool>(
    context,
    title: 'عملیات سریع',
    subtitle: 'پرونده #$caseId',
    icon: Icons.bolt_rounded,
    width: 420,
    height: 480,
    body: _QuickActionsBody(caseId: caseId, caseData: caseData),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
    ],
  );
}

/// نوع اکشن سریع
enum _ActionType { secretarySetup, roleHub, changeAssignee, openCase }

/// یک آیتم اکشن سریع
class _QuickAction {
  final _ActionType type;
  final CaseRole? role;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  /// عنوان نقش از گردش‌کار همین پرونده؛ خالی یعنی پیش‌فرض هاب.
  final String roleTitle;
  const _QuickAction({
    required this.type,
    this.role,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.roleTitle = '',
  });
}

class _QuickActionsBody extends StatefulWidget {
  final int caseId;
  final MatchmakingCaseModel? caseData;

  const _QuickActionsBody({required this.caseId, this.caseData});

  @override
  State<_QuickActionsBody> createState() => _QuickActionsBodyState();
}

class _QuickActionsBodyState extends State<_QuickActionsBody> {
  bool _opening = false;

  /// گردش‌کار همین پرونده — منبع یگانهٔ «چه چیزی در ورک‌فلو هست».
  CaseWorkflowRuntime? _runtime;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRuntime());
  }

  Future<void> _loadRuntime() async {
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    await caseProvider.loadCaseWorkflow(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (!mounted) return;
    setState(() {
      _runtime = caseProvider.caseWorkflow;
      _loading = false;
    });
  }

  /// اکشن‌ها از مراحل همین پرونده + پرچم `is_actor` سرور ساخته می‌شوند.
  List<_QuickAction> get _actions {
    final runtime = _runtime;

    // پروندهٔ بی‌گردش‌کار (میراث) یا پاسخ نرسیده → نگاشت ایستای قدیمی.
    if (runtime == null || runtime.steps.isEmpty) {
      return _legacyActions();
    }

    final actions = <_QuickAction>[];

    // 📌 هر نقش فقط هابِ خودش را می‌بیند: هم نقش همان مرحله (is_actor /
    // is_clinical_actor) و هم مسئولیت همین پرونده. مدیر همه را می‌بیند.
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    final isManager =
        user?.isSuperuser == true || auth.roles.any((r) => r.code == 'manager');
    bool owns(int? assignedId) {
      if (isManager) return true;
      // اگر مدل پرونده در ورودی نبود، تخصیص ناشناخته است و خودِ هاب
      // هنگام باز شدن مجوز اقدام را بررسی می‌کند.
      if (widget.caseData == null) return true;
      return user != null && assignedId == user.id;
    }

    // 📌 منشی/پذیرش — فقط اگر ویژگی SECRETARY در مسیر باشد و سرور
    // «تنظیم جلسه اول» را برای کاربر مجاز دانسته باشد.
    final secretarySetup = runtime.action('secretary_setup');
    if (secretarySetup != null) {
      actions.add(_QuickAction(
        type: _ActionType.secretarySetup,
        title: secretarySetup.label,
        subtitle: 'تخصیص ${runtime.roleTitleFor(CaseFeature.mediator, or: 'واسط')} و '
            '${runtime.roleTitleFor(CaseFeature.counselor, or: 'مشاور')} + زمان جلسه',
        icon: Icons.calendar_month_rounded,
        color: context.appsColor,
      ));
    }

    // 📌 هاب‌های نقش: فقط ویژگی‌های فعالِ مسیر این پرونده که کاربر
    // (یا مدیر) نقشِ WorkflowStep همان مرحله است.
    final mediatorStep = runtime.stepByCode(CaseFeature.mediator);
    if (mediatorStep != null &&
        mediatorStep.enabled &&
        !mediatorStep.isSkipped &&
        mediatorStep.isActor &&
        owns(widget.caseData?.assignedMediator?.id)) {
      final t = mediatorStep.roleTitle.isNotEmpty
          ? mediatorStep.roleTitle
          : 'واسط';
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.mediator,
        roleTitle: mediatorStep.roleTitle,
        title: 'عملیات $t',
        subtitle: 'جلسه، فرم و ارسال به ${runtime.roleTitleFor(CaseFeature.counselor, or: 'مشاور')}',
        icon: Icons.people_rounded,
        color: context.primary500,
      ));
    }

    final counselorStep = runtime.stepByCode(CaseFeature.counselor);
    if (counselorStep != null &&
        counselorStep.enabled &&
        !counselorStep.isSkipped &&
        counselorStep.isActor &&
        owns(widget.caseData?.assignedCounselor?.id)) {
      final t = counselorStep.roleTitle.isNotEmpty
          ? counselorStep.roleTitle
          : 'مشاور';
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.counselor,
        roleTitle: counselorStep.roleTitle,
        title: 'عملیات $t',
        subtitle: 'جلسه، ارزیابی و ارجاع‌ها',
        icon: Icons.psychology_rounded,
        color: context.viewColor,
      ));
    }

    // 📌 هاب بالینی مستقل از هاب مشاور است: `is_actor` مرحلهٔ مشاور برای
    // نقش بالینی هم True می‌شود (مرحله‌های بالینی زیرمجموعهٔ همین Macroاند)
    // و همین باعث می‌شد مشاور عملیات بالینی را ببیند؛ ملاک، پرچم جداگانهٔ
    // `isClinicalActor` است.
    if (counselorStep != null &&
        counselorStep.enabled &&
        !counselorStep.isSkipped &&
        counselorStep.isClinicalActor &&
        counselorStep.boolSetting('allow_clinical', or: true) &&
        owns(widget.caseData?.assignedClinical?.id)) {
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.clinical,
        roleTitle: counselorStep.roleTitle,
        title: 'عملیات بالینی',
        subtitle: 'تصمیم بالینی و ارجاع‌ها',
        icon: Icons.medical_services_rounded,
        color: context.appsColor,
      ));
    }

    // 📌 تغییر مسئول پرونده — سرور با اقدامات change_* می‌گوید مجاز است
    // و فقط برای ویژگی‌های فعالِ همین گردش‌کار آن‌ها را می‌فرستد.
    if (runtime.can('change_mediator') ||
        runtime.can('change_counselor') ||
        runtime.can('change_clinical')) {
      actions.add(_QuickAction(
        type: _ActionType.changeAssignee,
        title: 'تغییر مسئول پرونده',
        subtitle: 'انتخاب '
            '${runtime.roleTitleFor(CaseFeature.mediator, or: 'واسط')}، '
            '${runtime.roleTitleFor(CaseFeature.counselor, or: 'مشاور')} یا بالینی جدید',
        icon: Icons.person_add_alt_1_rounded,
        color: context.primary500,
      ));
    }

    return actions;
  }

  /// سازگاری با میراث: پرونده‌های پیش از معماری گردش‌کار (بی‌workflow).
  List<_QuickAction> _legacyActions() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    final isManager =
        auth.user?.isSuperuser == true || roleCodes.contains('manager');

    final actions = <_QuickAction>[];

    final step = widget.caseData?.currentStep;
    final isInitialStage = step == null ||
        step == MatchmakingConstants.stepDashboard ||
        step == MatchmakingConstants.stepFormCompleted ||
        step == MatchmakingConstants.stepAiReviewed ||
        step == MatchmakingConstants.stepSecretaryPending;
    if ((isManager || roleCodes.contains('secretary')) && isInitialStage) {
      actions.add(_QuickAction(
        type: _ActionType.secretarySetup,
        title: 'تنظیم جلسه اول',
        subtitle: 'تخصیص واسط و مشاور + زمان جلسه',
        icon: Icons.calendar_month_rounded,
        color: context.appsColor,
      ));
    }

    if (isManager || roleCodes.contains('mediator')) {
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.mediator,
        title: 'عملیات واسط',
        subtitle: 'جلسه، فرم و ارسال به مشاور',
        icon: Icons.people_rounded,
        color: context.primary500,
      ));
    }

    if (isManager || roleCodes.contains('counselor')) {
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.counselor,
        title: 'عملیات مشاور',
        subtitle: 'جلسه، ارزیابی و ارجاع‌ها',
        icon: Icons.psychology_rounded,
        color: context.viewColor,
      ));
    }

    if (isManager || roleCodes.contains('clinical')) {
      actions.add(_QuickAction(
        type: _ActionType.roleHub,
        role: CaseRole.clinical,
        title: 'عملیات بالینی',
        subtitle: 'تصمیم بالینی و ارجاع‌ها',
        icon: Icons.medical_services_rounded,
        color: context.appsColor,
      ));
    }

    if (isManager) {
      actions.add(_QuickAction(
        type: _ActionType.changeAssignee,
        title: 'تغییر مسئول پرونده',
        subtitle: 'انتخاب واسط، مشاور یا بالینی جدید',
        icon: Icons.person_add_alt_1_rounded,
        color: context.primary500,
      ));
    }

    return actions;
  }

  void _openAction(_QuickAction action) {
    if (_opening) return;
    setState(() => _opening = true);

    // برای رفرش لیست بعد از موفقیت، providerها را قبل از بستن دیالوگ بگیر
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    void refreshList() {
      caseProvider.loadCases(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
        refresh: true,
      );
    }

    final router = GoRouter.of(context);
    Navigator.of(context, rootNavigator: true).pop(false);

    if (action.type == _ActionType.openCase) {
      router.go('/matchmaking/cases/${widget.caseId}');
      return;
    }

    if (action.type == _ActionType.secretarySetup) {
      final runtime = _runtime;
      showSecretarySetupDialog(
        context,
        caseId: widget.caseId,
        caseNumber: widget.caseData?.caseNumber ?? '—',
        caseCenterId: widget.caseData?.centerId,
        caseRegionId: widget.caseData?.regionId,
        mediatorRoleId: runtime?.stepByCode(CaseFeature.mediator)?.roleId,
        counselorRoleId: runtime?.stepByCode(CaseFeature.counselor)?.roleId,
        onSuccess: refreshList,
      );
      return;
    }

    if (action.type == _ActionType.changeAssignee) {
      showChangeAssigneeDialog(
        context,
        caseId: widget.caseId,
        caseNumber: widget.caseData?.caseNumber ?? '—',
        currentMediator: widget.caseData?.assignedMediator?.fullName,
        currentCounselor: widget.caseData?.assignedCounselor?.fullName,
        currentClinical: widget.caseData?.assignedClinical?.fullName,
        onSuccess: refreshList,
      );
      return;
    }

    final role = action.role ?? CaseRole.mediator;
    showRoleActionHubDialog(
      context,
      caseId: widget.caseId,
      role: role,
      caseData: widget.caseData,
      roleTitle: action.roleTitle.isNotEmpty ? action.roleTitle : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    final actions = _actions;
    final caseLink = actions.isEmpty ? _smartSearchCaseLink() : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (caseLink != null)
            _buildActionTile(context, caseLink)
          else if (actions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'برای نقش شما در این پرونده اقدام فعالی وجود ندارد.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: context.onSurfaceVariant,
                ),
              ),
            )
          else
            ...actions.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildActionTile(context, item),
              ),
            ),
        ],
      ),
    );
  }

  /// باگ ۲۳ — بعد از SMART_SEARCH مشاور دیگر is_actor نیست؛ لینک تب‌ها بماند.
  _QuickAction? _smartSearchCaseLink() {
    if (widget.caseData?.currentStep != MatchmakingConstants.stepSmartSearch) {
      return null;
    }
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    final codes = auth.roles.map((r) => r.code).toSet();
    final assigned = user != null &&
        (user.id == widget.caseData?.assignedCounselor?.id ||
            user.id == widget.caseData?.assignedClinical?.id);
    final expert = assigned ||
        user?.isSuperuser == true ||
        codes.contains('manager') ||
        codes.contains('counselor') ||
        codes.contains('clinical');
    if (!expert) return null;
    return _QuickAction(
      type: _ActionType.openCase,
      title: 'تب‌های پرونده',
      subtitle: 'ارجاع روان‌پزشک و ادامهٔ کار از جزئیات پرونده',
      icon: Icons.folder_open_rounded,
      color: context.primary500,
    );
  }

  Widget _buildActionTile(BuildContext context, _QuickAction item) {
    final color = item.color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openAction(item),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.35), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: DialogKit.optionTitleSize,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: DialogKit.optionDescSize,
                        fontWeight: FontWeight.w500,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_rounded, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
