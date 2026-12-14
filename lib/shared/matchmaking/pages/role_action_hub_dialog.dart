// lib/app/pages/matchmaking/widgets/role_action_hub_dialog.dart
//
// 📌 هاب اقدامات نقش
// ------------------------------------------------------------
// این دیالوگ با کلیک روی نام «واسط»، «مشاور» یا «بالینی» در صفحه جزئیات
// پرونده باز می‌شود و فقط کارهایی را نشان می‌دهد که به همان نقش مربوط است،
// دقیقاً به ترتیبی که باید انجام شوند. هدف این است که کاربر برای انجام یک
// کار مشخص (مثلاً تکمیل فرم واسط) مجبور نباشد بین ده‌ها دکمهٔ نامرتبط
// بگردد؛ همه‌چیز همینجا، مرحله‌به‌مرحله و با وضعیت روشن نمایش داده می‌شود.
//
// نحوهٔ استفاده (در case_detail_view.dart):
//
//   await showRoleActionHubDialog(
//     context,
//     caseId: caseItem.id,
//     role: CaseRole.mediator,
//   );

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/mediator_assessment_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/counselor_assessment_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/assign_clinical_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/clinical_decision_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/psychiatric_referral_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/psychiatric_result_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/counselor_session_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/create_case_session_dialog.dart';

/// نقش‌هایی که این هاب برایشان یک نمای اختصاصی دارد.
enum CaseRole { mediator, counselor, clinical }

String _caseRoleTitle(CaseRole role) {
  switch (role) {
    case CaseRole.mediator:
      return 'واسط';
    case CaseRole.counselor:
      return 'مشاور';
    case CaseRole.clinical:
      return 'بالینی';
  }
}

IconData _caseRoleIcon(CaseRole role) {
  switch (role) {
    case CaseRole.mediator:
      return Icons.people_rounded;
    case CaseRole.counselor:
      return Icons.psychology_rounded;
    case CaseRole.clinical:
      return Icons.medical_services_rounded;
  }
}

Future<bool?> showRoleActionHubDialog(
  BuildContext context, {
  required int caseId,
  required CaseRole role,
  MatchmakingCaseModel? caseData,
  String? roleTitle,
}) {
  // عنوان نقش از گردش‌کار همین پرونده می‌آید؛ نبودش = پیش‌فرض سامانه.
  final given = (roleTitle ?? '').trim();
  final roleTitleText = given.isNotEmpty ? given : _caseRoleTitle(role);
  final name = caseData?.customer?.fullName ?? '';
  final trimmedName = name.trim();
  return showAdminDialog<bool>(
    context,
    title: trimmedName.isNotEmpty ? trimmedName : 'اقدامات $roleTitleText',
    subtitle: caseData == null
        ? 'اقدامات نقش $roleTitleText'
        : '$roleTitleText · پرونده ${caseData.caseNumber}',
    icon: _caseRoleIcon(role),
    width: 520,
    height: 680,
    body: _RoleActionHubBody(
      caseId: caseId,
      role: role,
      caseData: caseData,
      roleTitle: roleTitle,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
    ],
  );
}

class _RoleActionHubBody extends StatefulWidget {
  final int caseId;
  final CaseRole role;
  final MatchmakingCaseModel? caseData;

  /// عنوان نقشِ دریافتی از صفحهٔ فراخوان (از گردش‌کار همین پرونده).
  final String? roleTitle;

  const _RoleActionHubBody({
    required this.caseId,
    required this.role,
    this.caseData,
    this.roleTitle,
  });

  @override
  State<_RoleActionHubBody> createState() => _RoleActionHubBodyState();
}

class _RoleActionHubBodyState extends State<_RoleActionHubBody> {
  // دسترسی به فیلدهای ویجت
  int get caseId => widget.caseId;
  CaseRole get role => widget.role;

  // ============================================================
  // 📌 مدیریت بارگذاری
  // ============================================================

  late MatchmakingCaseModel _caseData;
  bool _loadingSessions = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    // دادهٔ پرونده بلافاصله از ورودی نمایش داده می‌شود؛ جلسات و تصمیم‌ها
    // در پس‌زمینه لود می‌شوند. اگر caseData داده نشده باشد (مثلاً از لیست
    // پرونده‌ها)، یک نمونهٔ خالی ساخته می‌شود و دادهٔ واقعی از سرور می‌آید.
    _caseData = widget.caseData ?? _emptyCase(widget.caseId);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final caseProvider = Provider.of<CaseProvider>(context, listen: false);
      _loadCaseData(caseProvider);
    });
  }

  /// نمونهٔ خالی پرونده برای نمایش اولیهٔ هدر قبل از بارگذاری داده از سرور
  static MatchmakingCaseModel _emptyCase(int id) => MatchmakingCaseModel(
    id: id,
    caseNumber: '…',
    status: '',
    statusDisplay: '',
    currentStep: '',
    currentStepLabel: '',
    currentStepChangedAt: DateTime.now(),
    isActive: true,
    startedAt: DateTime.now(),
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  Future<void> _loadCaseData(CaseProvider caseProvider) async {
    if (!mounted) return;
    setState(() {
      _loadingSessions = true;
      _loadError = null;
    });

    final centerId = _centerId(context);
    final regionId = _regionId(context);

    final success = await caseProvider.loadCaseDetail(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _loadingSessions = false;
        _loadError = caseProvider.error ?? 'خطا در بارگذاری پرونده';
      });
      return;
    }

    // به‌روزرسانی دادهٔ پرونده از پاسخ تازهٔ سرور
    if (caseProvider.currentCase != null) {
      _caseData = caseProvider.currentCase!;
    }

    await caseProvider.loadMediatorSession(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadCounselorSession(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadCounselorAssessment(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadClinicalDecision(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadPsychiatricReferrals(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );
    // مسیر گردش‌کار همین پرونده — منبع مرحلهٔ فعلی و وضعیت هر ویژگی.
    await caseProvider.loadCaseWorkflow(
      caseId: widget.caseId,
      centerId: centerId,
      regionId: regionId,
    );

    if (mounted) {
      setState(() => _loadingSessions = false);
    }
  }

  // ============================================================
  // 📌 متادیتای نقش
  // ============================================================

  /// عنوان نقش: اول از گردش‌کار همین پرونده (`role_title` مرحله)، بعد
  /// ورودی فراخوان، و در نهایت پیش‌فرض سامانه — بدون متن hard-code شده.
  String _roleTitleOf(CaseWorkflowRuntime? runtime) {
    final code = role == CaseRole.mediator
        ? CaseFeature.mediator
        : CaseFeature.counselor;
    final fromRuntime = runtime?.stepByCode(code)?.roleTitle ?? '';
    if (fromRuntime.isNotEmpty) return fromRuntime;
    final given = (widget.roleTitle ?? '').trim();
    if (given.isNotEmpty) return given;
    return _caseRoleTitle(role);
  }

  Color _roleColor(BuildContext context) {
    switch (role) {
      case CaseRole.mediator:
        return context.primary500;
      case CaseRole.counselor:
        return context.viewColor;
      case CaseRole.clinical:
        return context.appsColor;
    }
  }

  // ============================================================
  // 📌 دسترسی‌های کمکی
  // ============================================================

  bool _canEdit(BuildContext context) {
    final permissionProvider = PermissionCacheProvider.of(context);
    if (!permissionProvider.isLoaded) return false;
    return permissionProvider.canEdit('/matchmaking/cases');
  }

  // ============================================================
  // 📌 مجوز نقش‌محور برای این هاب
  // ============================================================

  /// کاربر جاری آیا مدیر یا سوپریوزر است؟
  bool _isManagerOrSuperuser(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user == null) return false;
    if (user.isSuperuser) return true;
    return auth.roles.any((r) => r.code == 'manager');
  }

  /// کاربر جاری آیا مسئولِ همین نقشِ هاب است؟
  bool _isOwnerOfThisRole(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user == null) return false;
    final int? assignedId = switch (role) {
      CaseRole.mediator => _caseData.assignedMediator?.id,
      CaseRole.counselor => _caseData.assignedCounselor?.id,
      CaseRole.clinical => _caseData.assignedClinical?.id,
    };
    return assignedId == user.id;
  }

  /// آیا کاربر جاری برای این هاب مجوز اقدام (ایجاد/تکمیل/ویرایش/ارسال) دارد؟
  bool _canActOnThisRole(BuildContext context) {
    if (_isManagerOrSuperuser(context)) return true;
    if (!_isOwnerOfThisRole(context)) return false;
    return _canEdit(context);
  }

  /// برچسب فرم: مالک/مدیر «تکمیل فرم»، بقیه «مشاهده فرم»
  String _assessmentActionLabel(BuildContext context, bool assessmentDone) {
    if (!_canActOnThisRole(context)) {
      return assessmentDone ? 'مشاهده فرم' : 'مشاهده فرم';
    }
    return assessmentDone ? 'مشاهده / ویرایش فرم' : 'تکمیل فرم';
  }

  int _centerId(BuildContext context) =>
      Provider.of<CenterProvider>(context, listen: false).centerId;

  int _regionId(BuildContext context) =>
      Provider.of<CenterProvider>(context, listen: false).regionId;

  // ============================================================
  // 📌 وضعیت ویژگی در گردش‌کار همین پرونده
  // ============================================================

  /// وضعیت COMPLETED/ACTIVE/PENDING/SKIPPED یک ویژگی در مسیر این پرونده.
  /// خروجیِ None یعنی این ویژگی اصلاً در گردش‌کار این پرونده نیست.
  String? _featureStatus(CaseWorkflowRuntime? runtime, String code) {
    final step = runtime?.stepByCode(code);
    if (step == null) return null;
    return step.status;
  }

  /// برچسب فارسی وضعیت داخلی فعلی (برای پیام «مرحله گذشته/نرسیده»).
  String _internalStepLabel(CaseWorkflowRuntime? runtime, dynamic caseItem) {
    final fromRuntime = runtime?.internalStepLabel ?? '';
    if (fromRuntime.trim().isNotEmpty) return fromRuntime;
    final fromCase = '${caseItem.currentStepLabel ?? ''}'.trim();
    if (fromCase.isNotEmpty) return fromCase;
    return runtime?.internalStep ?? caseItem.currentStep ?? '';
  }

  /// اقدام فقط در مرحلهٔ فعالِ همین نقش مجاز است؛ مراحل آینده قابل
  /// «زودتر انجام دادن» نیستند تا ترتیب گردش‌کار حفظ شود.
  bool _canActAtStage(bool isActive) => isActive;

  /// پیامِ مرحلهٔ خارج از مسیر — ویژگی در گردش‌کار این پرونده نیست.
  Widget _buildNotInWorkflow(
    BuildContext context,
    Color color,
    String roleTitle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildNextStepBanner(
          context,
          'این مرحله در گردش‌کار این پرونده وجود ندارد یا غیرفعال است؛ '
          'مسیر پرونده از ویژگی‌های دیگری می‌گذرد.',
          color,
        ),
      ],
    );
  }

  Future<void> _reloadAll(
    BuildContext context,
    CaseProvider caseProvider,
  ) async {
    final centerId = _centerId(context);
    final regionId = _regionId(context);

    await caseProvider.loadCaseDetail(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    if (mounted && caseProvider.currentCase != null) {
      setState(() {
        _caseData = caseProvider.currentCase!;
      });
    }
    await caseProvider.loadMediatorSession(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadMediatorAssessment(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadCounselorSession(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadCounselorAssessment(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadClinicalDecision(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadPsychiatricReferrals(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
    await caseProvider.loadCaseWorkflow(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
  }

  // ============================================================
  // 📌 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Consumer<CaseProvider>(
      builder: (context, caseProvider, _) {
        final caseItem = _caseData;

        if (_loadError != null) {
          return _buildErrorBody(caseProvider);
        }

        final color = _roleColor(context);
        final canAct = _canActOnThisRole(context);
        final runtime = caseProvider.caseWorkflow;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_loadingSessions) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: color,
                    backgroundColor: color.withOpacity(0.15),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              switch (role) {
                CaseRole.mediator => _buildMediatorBody(
                  context,
                  caseProvider,
                  caseItem,
                  color,
                  canAct,
                  runtime,
                ),
                CaseRole.counselor => _buildCounselorBody(
                  context,
                  caseProvider,
                  caseItem,
                  color,
                  canAct,
                  runtime,
                ),
                CaseRole.clinical => _buildClinicalBody(
                  context,
                  caseProvider,
                  caseItem,
                  color,
                  canAct,
                  runtime,
                ),
              },
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorBody(CaseProvider caseProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: context.error),
            const SizedBox(height: 12),
            const Text(
              'خطا در بارگذاری پرونده',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _loadError ?? 'مشخص نیست',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                color: context.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            KitPrimaryButton(
              label: 'تلاش مجدد',
              width: 140,
              onPressed: () => _loadCaseData(caseProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextStepBanner(BuildContext context, String label, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.flag_rounded, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 کارت مرحله (واحد قابل استفادهٔ مجدد)
  // ============================================================

  Widget _buildStepCard({
    required BuildContext context,
    required Color color,
    required int number,
    required String title,
    required String statusText,
    required Color statusColor,
    String? subtitle,
    required String actionLabel,
    required IconData actionIcon,
    required bool enabled,
    String? disabledReason,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enabled ? color.withOpacity(0.4) : context.outlineVariant,
          width: enabled ? 1.4 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (enabled ? color : context.onSurfaceVariant).withOpacity(
                0.12,
              ),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w700,
                color: enabled ? color : context.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                if (!enabled && disabledReason != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: context.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          disabledReason,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: enabled ? onPressed : null,
                    icon: Icon(actionIcon, size: 16, color: Colors.white),
                    label: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: enabled
                          ? color
                          : context.onSurfaceVariant.withOpacity(0.4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 لیست ارجاع‌های روانپزشکی (مشترک بین مشاور و بالینی)
  // ============================================================

  Widget _buildReferralList(
    BuildContext context,
    CaseProvider caseProvider,
    dynamic caseItem, {
    required bool canCreate,
  }) {
    final referrals = caseProvider.psychiatricReferrals;
    final canReferAction = canCreate && _canActOnThisRole(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ارجاع‌های روانپزشکی',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: context.onSurface,
              ),
            ),
            if (canReferAction && _canEdit(context))
              TextButton.icon(
                onPressed: () => showPsychiatricReferralDialog(
                  context,
                  caseId: caseId,
                  caseNumber: caseItem.caseNumber,
                  customerName: caseItem.customer?.fullName ?? '',
                  onSuccess: () => _reloadAll(context, caseProvider),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'ثبت ارجاع جدید',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (referrals.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'هیچ ارجاع روانپزشکی برای این پرونده ثبت نشده است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
          )
        else
          ...referrals.map((referral) {
            final statusColor = referral.isApproved
                ? context.success
                : referral.isRejected
                ? context.error
                : context.warning;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          referral.psychiatristName,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${referral.psychiatricStatusLabel} · ${DateHelper.toPersianDateShort(referral.createdAt)}',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (referral.isPending && _canEdit(context))
                    TextButton(
                      onPressed: () => showPsychiatricResultDialog(
                        context,
                        referral: referral,
                        caseNumber: caseItem.caseNumber,
                        customerName: caseItem.customer?.fullName ?? '',
                        onSuccess: () => _reloadAll(context, caseProvider),
                      ),
                      child: const Text(
                        'ثبت نتیجه',
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                      ),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ============================================================
  // 📌 نمای واسط
  // ============================================================

  Widget _buildMediatorSessionCard(BuildContext context, MediatorSessionModel session) {
    final when = DateHelper.toPersianDate(session.scheduledAt);
    final holder = session.heldBy?.displayName.trim() ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'جزئیات جلسه واسط',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'وضعیت: ${session.statusDisplay.isEmpty ? session.status : session.statusDisplay}',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'زمان: $when',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              color: context.onSurface,
            ),
          ),
          if (holder.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'برگزارکننده: $holder',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.onSurface,
              ),
            ),
          ],
          if (session.hasAssessment) ...[
            const SizedBox(height: 4),
            Text(
              'فرم ارزیابی ثبت شده است',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.success,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMediatorBody(
    BuildContext context,
    CaseProvider caseProvider,
    dynamic caseItem,
    Color color,
    bool canAct,
    CaseWorkflowRuntime? runtime,
  ) {
    final session = caseProvider.mediatorSession;
    final assessmentDone = session?.hasAssessment ?? false;

    // وضعیت ویژگی «واسط» در مسیر همین پرونده — None یعنی این ویژگی
    // در گردش‌کار این پرونده نیست و هابِ آن بی‌معنی است.
    final status = _featureStatus(runtime, CaseFeature.mediator);
    // جلسهٔ ثبت‌شده باید دیده شود حتی اگر وضعیت ویژگی در runtime نرسیده باشد.
    if ((status == null || status == 'SKIPPED') && session == null) {
      return _buildNotInWorkflow(context, color, _roleTitleOf(runtime));
    }

    final isDone = status == 'COMPLETED';
    final isActive = status == 'ACTIVE';
    final isPending = status == 'PENDING';
    final atMediatorStage = _canActAtStage(isActive);

    final editEnabled = _canEdit(context) && canAct;
    final String? actDisabledReason = canAct
        ? (editEnabled ? null : 'شما دسترسی ویرایش ندارید')
        : 'فقط مسئولِ این نقش یا مدیر می‌تواند اقدام کند';

    String bannerLabel;
    String? stageDisabledReason;
    if (isDone) {
      bannerLabel =
          '✅ کار واسط برای این پرونده تمام شده و به مرحلهٔ بعد ارسال شده است.';
      stageDisabledReason =
          'کار واسط تمام شده و این اقدام دیگر به ترتیب گردش‌کار مجاز نیست';
    } else if (isPending) {
      bannerLabel =
          '⏳ پرونده هنوز به مرحلهٔ واسط نرسیده است؛ ابتدا مراحل قبلی باید تکمیل شوند.';
      stageDisabledReason = 'پرونده هنوز به مرحلهٔ واسط نرسیده است';
    } else if (assessmentDone) {
      bannerLabel =
          '✅ فرم ارزیابی واسط تکمیل شده؛ جلسه ثبت و پرونده به مرحلهٔ بعد ارسال شده است.';
      stageDisabledReason = 'فرم واسط قبلاً تکمیل شده است';
    } else {
      bannerLabel =
          '👉 قدم بعدی: تکمیل فرم ارزیابی واسط (با تکمیل فرم، جلسه خودکار تکمیل و پرونده به مرحلهٔ بعد ارسال می‌شود)';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (session != null) ...[
          _buildMediatorSessionCard(context, session),
          const SizedBox(height: 12),
        ],
        _buildNextStepBanner(context, bannerLabel, color),
        const SizedBox(height: 12),
        _buildStepCard(
          context: context,
          color: color,
          number: 1,
          title: 'تکمیل فرم ارزیابی واسط',
          statusText: assessmentDone ? 'تکمیل شده' : 'در انتظار تکمیل',
          statusColor: assessmentDone ? context.success : context.warning,
          subtitle: assessmentDone
              ? 'فرم ثبت شده است'
              : 'با ثبت نهایی فرم، جلسه واسط خودکار تکمیل و پرونده به مرحلهٔ بعد ارسال می‌شود',
          actionLabel: _assessmentActionLabel(context, assessmentDone),
          actionIcon: Icons.assignment_rounded,
          // فرم تکمیل‌شده فقط قابل مشاهده است؛ تکمیل/ویرایش فقط در
          // مرحلهٔ فعالِ واسط مجاز است.
          enabled: editEnabled && (atMediatorStage || assessmentDone),
          disabledReason: !editEnabled
              ? actDisabledReason
              : !atMediatorStage && !assessmentDone
              ? stageDisabledReason
              : null,
          onPressed: () => showMediatorAssessmentDialog(
            context,
            caseId: caseId,
            caseNumber: caseItem.caseNumber,
            customerName: caseItem.customer?.fullName ?? '',
            onSuccess: () => _reloadAll(context, caseProvider),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 نمای مشاور
  // ============================================================

  Widget _buildCounselorBody(
    BuildContext context,
    CaseProvider caseProvider,
    dynamic caseItem,
    Color color,
    bool canAct,
    CaseWorkflowRuntime? runtime,
  ) {
    final session = caseProvider.counselorSession;
    final assessmentDone = session?.hasAssessment ?? false;
    final assessment = caseProvider.counselorAssessment;
    final applicantStatus = assessment?.applicantStatus;

    // وضعیت ویژگی «مشاور» در مسیر همین پرونده — None یعنی این ویژگی
    // در گردش‌کار این پرونده نیست و هابِ آن بی‌معنی است.
    final status = _featureStatus(runtime, CaseFeature.counselor);
    if (status == null || status == 'SKIPPED') {
      return _buildNotInWorkflow(context, color, _roleTitleOf(runtime));
    }

    final isDone = status == 'COMPLETED';
    final isActive = status == 'ACTIVE';
    final isPending = status == 'PENDING';

    // مرحله‌های بالینی/روان‌پزشکی زیرمجموعهٔ همان Macro مشاورند و status
    // را ACTIVE نگه می‌دارند؛ برای اینکه کار مشاور بعد از عبور از نوبتش
    // باز نشود، وضعیت داخلی را هم می‌سنجیم.
    final internalStep = runtime?.internalStep ?? caseItem.currentStep;
    final counselorStagePassed = isDone ||
        internalStep == MatchmakingConstants.stepClinicalPending ||
        internalStep == MatchmakingConstants.stepClinicalDone ||
        internalStep == MatchmakingConstants.stepPsychiatricPending ||
        internalStep == MatchmakingConstants.stepPsychiatricApproved;
    final atCounselorStage = _canActAtStage(isActive) && !counselorStagePassed;

    final shouldReferToClinical = applicantStatus == 'referToClinical';
    final shouldReferPsychiatric = applicantStatus == 'conditionalWithLetter';
    final needsMoreSessions = applicantStatus == 'needMoreCounseling';
    final canReferPsychiatric =
        atCounselorStage && shouldReferPsychiatric && assessmentDone;
    final atClinicalPending =
        internalStep == MatchmakingConstants.stepClinicalPending;
    final editEnabled = _canEdit(context) && canAct;
    final canAddExtraSession = editEnabled &&
        assessmentDone &&
        needsMoreSessions &&
        (atCounselorStage ||
            internalStep == MatchmakingConstants.stepCounselorDone);
    final canStartSmartSearch = editEnabled &&
        assessmentDone &&
        needsMoreSessions &&
        (atCounselorStage ||
            internalStep == MatchmakingConstants.stepCounselorDone);
    final canScheduleClinicalFromCounselor = editEnabled &&
        shouldReferToClinical &&
        assessmentDone &&
        atClinicalPending;
    final String? actDisabledReason = canAct
        ? (editEnabled ? null : 'شما دسترسی ویرایش ندارید')
        : 'فقط مسئولِ این نقش یا مدیر می‌تواند اقدام کند';
    final String stageDisabledReason = isDone
        ? 'کار مشاور تمام شده و این اقدام دیگر به ترتیب گردش‌کار مجاز نیست'
        : counselorStagePassed
        ? 'مرحلهٔ مشاور گذشته است؛ اکنون پرونده در مرحلهٔ «${_internalStepLabel(runtime, caseItem)}» است'
        : 'پرونده هنوز به مرحلهٔ مشاوره نرسیده است';

    String bannerLabel;
    if (isDone) {
      bannerLabel = '✅ کار مشاور برای این پرونده تمام شده است.';
    } else if (counselorStagePassed && !atClinicalPending) {
      bannerLabel =
          '⛔ مرحلهٔ مشاور گذشته است؛ پرونده اکنون در مرحلهٔ «${_internalStepLabel(runtime, caseItem)}» است و اقدام‌های این نقش باید در نوبت خودش انجام می‌شدند.';
    } else if (isPending) {
      bannerLabel = isActive
          ? '⏳ پرونده هنوز به مرحله مشاوره نرسیده است.'
          : '⏳ پرونده هنوز به مرحله مشاوره نرسیده است؛ ابتدا مراحل قبلی باید تکمیل شوند.';
    } else if (!assessmentDone) {
      bannerLabel =
          '👉 قدم بعدی: تکمیل فرم ارزیابی مشاور (با تکمیل فرم، جلسه خودکار تکمیل می‌شود)';
    } else if (needsMoreSessions) {
      bannerLabel =
          '👉 قدم بعدی: زمان‌بندی جلسه مشاورهٔ اضافه؛ پس از اتمام می‌توانید جستجوی هوشمند را شروع کنید';
    } else if (shouldReferPsychiatric) {
      bannerLabel = '👉 قدم بعدی: ارجاع به روانپزشک برای آوردن نامه تأیید';
    } else if (shouldReferToClinical && atClinicalPending) {
      bannerLabel =
          '👉 پرونده به بالینی ارسال شده؛ می‌توانید جلسه بالینی را زمان‌بندی کنید';
    } else if (shouldReferToClinical) {
      bannerLabel = '👉 قدم بعدی: ارسال پرونده به مشاور بالینی';
    } else {
      bannerLabel =
          '✅ ارزیابی مشاور انجام شده و پرونده آماده ادامه فرایند است.';
    }

    var stepNo = 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildNextStepBanner(context, bannerLabel, color),
        const SizedBox(height: 12),
        _buildStepCard(
          context: context,
          color: color,
          number: stepNo++,
          title: 'زمان‌بندی جلسه مشاور',
          statusText: session == null
              ? 'زمان‌بندی نشده'
              : session.isCancelled
              ? 'لغو شده'
              : session.isCompleted
              ? 'انجام شده'
              : 'زمان‌بندی شده',
          statusColor: session == null
              ? context.onSurfaceVariant
              : session.isCancelled
              ? context.error
              : session.isCompleted
              ? context.success
              : context.warning,
          subtitle:
              'جلسهٔ اول مشاور؛ برای جلسات اضافه از کارت «جلسه مشاوره اضافه» استفاده کنید',
          actionLabel: session == null || session.isCancelled
              ? 'زمان‌بندی جلسه'
              : 'مدیریت جلسه',
          actionIcon: Icons.event_available_rounded,
          enabled: editEnabled && atCounselorStage && !(session?.isCompleted ?? false),
          disabledReason: !editEnabled
              ? actDisabledReason
              : !atCounselorStage
              ? stageDisabledReason
              : (session?.isCompleted ?? false)
              ? 'جلسه اول تکمیل شده؛ برای جلسه جدید از «جلسه مشاوره اضافه» استفاده کنید'
              : null,
          onPressed: () => showCounselorSessionDialog(
            context,
            caseId: caseId,
            caseNumber: caseItem.caseNumber,
            customerName: caseItem.customer?.fullName ?? '',
            onSuccess: () => _reloadAll(context, caseProvider),
          ),
        ),
        const SizedBox(height: 10),
        _buildStepCard(
          context: context,
          color: color,
          number: stepNo++,
          title: 'تکمیل فرم ارزیابی مشاور',
          statusText: assessmentDone ? 'تکمیل شده' : 'در انتظار تکمیل',
          statusColor: assessmentDone ? context.success : context.warning,
          subtitle: assessmentDone
              ? 'فرم ثبت شده است'
              : 'با ثبت نهایی فرم، جلسه مشاور خودکار تکمیل می‌شود و پرونده بر اساس وضعیت متقاضی ادامه می‌یابد',
          actionLabel: _assessmentActionLabel(context, assessmentDone),
          actionIcon: Icons.assignment_rounded,
          enabled: editEnabled && (atCounselorStage || assessmentDone),
          disabledReason: !editEnabled
              ? actDisabledReason
              : !atCounselorStage && !assessmentDone
              ? stageDisabledReason
              : null,
          onPressed: () => showCounselorAssessmentDialog(
            context,
            caseId: caseId,
            caseNumber: caseItem.caseNumber,
            customerName: caseItem.customer?.fullName ?? '',
            onSuccess: () => _reloadAll(context, caseProvider),
          ),
        ),
        if (needsMoreSessions) ...[
          const SizedBox(height: 10),
          _buildStepCard(
            context: context,
            color: color,
            number: stepNo++,
            title: 'جلسه مشاوره اضافه',
            statusText: 'قابل زمان‌بندی',
            statusColor: context.warning,
            subtitle:
                'پس از تشخیص نیاز به جلسات بیشتر، جلسهٔ جدید با آدرس ثبت کنید',
            actionLabel: 'زمان‌بندی جلسه اضافه',
            actionIcon: Icons.event_repeat_rounded,
            enabled: canAddExtraSession,
            disabledReason: !editEnabled
                ? actDisabledReason
                : !assessmentDone
                ? 'ابتدا فرم ارزیابی را تکمیل کنید'
                : null,
            onPressed: () => showCreateCaseSessionDialog(
              context,
              caseId: caseId,
              caseNumber: caseItem.caseNumber,
              sessionType: 'counselor',
              title: 'زمان‌بندی جلسه مشاوره اضافه',
              onSuccess: () => _reloadAll(context, caseProvider),
            ),
          ),
          const SizedBox(height: 10),
          _buildStepCard(
            context: context,
            color: color,
            number: stepNo++,
            title: 'شروع جستجوی هوشمند',
            statusText: 'پس از اتمام جلسات',
            statusColor: context.onSurfaceVariant,
            subtitle:
                'وقتی جلسات اضافه تمام شد، پرونده را برای جستجوی هوشمند باز کنید',
            actionLabel: 'شروع جستجو',
            actionIcon: Icons.search_rounded,
            enabled: canStartSmartSearch,
            disabledReason: !editEnabled ? actDisabledReason : null,
            onPressed: () => _startSmartSearch(context, caseProvider),
          ),
        ],
        if (shouldReferToClinical) ...[
          const SizedBox(height: 10),
          _buildStepCard(
            context: context,
            color: color,
            number: stepNo++,
            title: 'ارسال پرونده به مشاور بالینی',
            statusText: atClinicalPending
                ? 'ارسال شده'
                : 'ارسال نشده',
            statusColor: atClinicalPending
                ? context.success
                : context.onSurfaceVariant,
            actionLabel: 'ارسال به بالینی',
            actionIcon: Icons.send_rounded,
            enabled: editEnabled &&
                atCounselorStage &&
                assessmentDone &&
                !isDone &&
                !atClinicalPending,
            disabledReason: !editEnabled
                ? actDisabledReason
                : isDone || (counselorStagePassed && !atClinicalPending)
                ? stageDisabledReason
                : !atCounselorStage && !atClinicalPending
                ? stageDisabledReason
                : !assessmentDone
                ? 'ابتدا فرم ارزیابی را تکمیل کنید'
                : atClinicalPending
                ? 'پرونده قبلاً به بالینی ارسال شده است'
                : null,
            onPressed: () => _sendToClinical(context, caseProvider, caseItem),
          ),
          if (atClinicalPending) ...[
            const SizedBox(height: 10),
            _buildStepCard(
              context: context,
              color: color,
              number: stepNo++,
              title: 'تنظیم جلسه بالینی',
              statusText: 'قابل زمان‌بندی',
              statusColor: context.warning,
              subtitle: 'آدرس و زمان جلسه بالینی را ثبت کنید',
              actionLabel: 'زمان‌بندی جلسه بالینی',
              actionIcon: Icons.event_available_rounded,
              enabled: canScheduleClinicalFromCounselor,
              disabledReason: !editEnabled ? actDisabledReason : null,
              onPressed: () => showCreateCaseSessionDialog(
                context,
                caseId: caseId,
                caseNumber: caseItem.caseNumber,
                sessionType: 'clinical',
                title: 'زمان‌بندی جلسه بالینی',
                onSuccess: () => _reloadAll(context, caseProvider),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        _buildReferralList(
          context,
          caseProvider,
          caseItem,
          canCreate: canReferPsychiatric && canAct,
        ),
      ],
    );
  }

  Future<void> _startSmartSearch(
    BuildContext context,
    CaseProvider caseProvider,
  ) async {
    final confirm = await showAdminConfirm(
      context,
      title: 'شروع جستجوی هوشمند',
      message:
          'آیا از باز کردن جستجوی هوشمند برای این پرونده مطمئن هستید؟',
    );
    if (!confirm.confirmed) return;
    if (!context.mounted) return;

    final center = Provider.of<CenterProvider>(context, listen: false);
    final success = await caseProvider.transitionCase(
      caseId: caseId,
      toStep: MatchmakingConstants.stepSmartSearch,
      note: 'شروع جستجوی هوشمند پس از جلسات اضافه مشاور',
      centerId: center.centerId,
      regionId: center.regionId,
    );
    if (!context.mounted) return;
    if (success) {
      ToastService().showSuccessGlobal('پرونده وارد مرحله جستجوی هوشمند شد');
      await _reloadAll(context, caseProvider);
    } else {
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در شروع جستجوی هوشمند',
      );
    }
  }

  Future<void> _sendToClinical(
    BuildContext context,
    CaseProvider caseProvider,
    dynamic caseItem,
  ) async {
    // ✅ بالینی هنوز تخصیص نیافته؟ اول دیالوگ انتخاب مشاور بالینی
    //    (بر اساس مرکز/منطقه/نقش) باز شود و پس از تخصیص، ارسال انجام گیرد.
    if (_caseData.assignedClinical == null) {
      await showAssignClinicalDialog(
        context,
        caseId: caseId,
        caseNumber: caseItem.caseNumber,
        customerName: caseItem.customer?.fullName ?? '',
        onSuccess: () => _reloadAll(context, caseProvider),
      );
      return;
    }

    final confirm = await showAdminConfirm(
      context,
      title: 'ارسال به بالینی',
      message:
          'آیا از ارسال پرونده ${caseItem.caseNumber} به بالینی مطمئن هستید؟',
    );
    if (!confirm.confirmed) return;
    if (!context.mounted) return;

    final success = await caseProvider.sendToClinical(
      caseId: caseId,
      centerId: _centerId(context),
      regionId: _regionId(context),
    );

    if (!context.mounted) return;

    if (success) {
      ToastService().showSuccessGlobal('پرونده با موفقیت به بالینی ارسال شد');
      await _reloadAll(context, caseProvider);
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(true);
      }
    } else {
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ارسال به بالینی',
      );
    }
  }

  // ============================================================
  // 📌 نمای بالینی
  // ============================================================

  Widget _buildClinicalBody(
    BuildContext context,
    CaseProvider caseProvider,
    dynamic caseItem,
    Color color,
    bool canAct,
    CaseWorkflowRuntime? runtime,
  ) {
    final decision = caseProvider.clinicalDecision;

    // بالینی زیرمجموعهٔ مشاور است؛ اگر ویژگی مشاور در این گردش‌کار نیست،
    // بررسی بالینی هم بی‌معنی است.
    final counselorStatus = _featureStatus(runtime, CaseFeature.counselor);
    if (counselorStatus == null || counselorStatus == 'SKIPPED') {
      return _buildNotInWorkflow(context, color, _roleTitleOf(runtime));
    }

    // تنظیم «ارجاع به بالینی» در گردش‌کار همین پرونده خاموش باشد،
    // هاب بالینی هم ساخته نمی‌شود (هرچه در ورک‌فلو نیست، نمایش داده نمی‌شود).
    final counselorStep = runtime?.stepByCode(CaseFeature.counselor);
    if (counselorStep != null &&
        !counselorStep.boolSetting('allow_clinical', or: true)) {
      return _buildNotInWorkflow(context, color, _roleTitleOf(runtime));
    }

    // مرحلهٔ جاری از پاسخ گردش‌کار خوانده می‌شود (منبع یگانه = internal_step).
    final step = runtime?.internalStep ?? caseItem.currentStep;

    // تصمیم بالینی فقط در نوبت خودش (CLINICAL_PENDING) ثبت می‌شود؛
    // تخصیص بالینی به‌تنهایی مجوز «زودتر انجام دادن» نیست.
    final atClinicalStage =
        step == MatchmakingConstants.stepClinicalPending;
    final clinicalNotReached =
        step == MatchmakingConstants.stepDashboard ||
        step == MatchmakingConstants.stepFormCompleted ||
        step == MatchmakingConstants.stepAiReviewed ||
        step == MatchmakingConstants.stepSecretaryPending ||
        step == MatchmakingConstants.stepMediatorPending ||
        step == MatchmakingConstants.stepMediatorDone ||
        step == MatchmakingConstants.stepCounselorPending ||
        step == MatchmakingConstants.stepCounselorDone;
    final clinicalStagePassed =
        !atClinicalStage && !clinicalNotReached && decision == null;

    final editEnabled = _canEdit(context) && canAct;
    final String? actDisabledReason = canAct
        ? (editEnabled ? null : 'شما دسترسی ویرایش ندارید')
        : 'فقط مسئولِ این نقش یا مدیر می‌تواند اقدام کند';
    final String stageDisabledReason = clinicalNotReached
        ? 'این پرونده هنوز به مرحلهٔ بررسی بالینی نرسیده است؛ اقدام‌ها باید به ترتیب گردش‌کار انجام شوند'
        : clinicalStagePassed
        ? 'مرحلهٔ بالینی گذشته است؛ اکنون پرونده در مرحلهٔ «${_internalStepLabel(runtime, caseItem)}» است'
        : 'ثبت تصمیم بالینی در این مرحله مجاز نیست';

    final bannerLabel = decision != null
        ? '✅ تصمیم بالینی برای این پرونده ثبت شده است.'
        : atClinicalStage
        ? '👉 قدم بعدی: زمان‌بندی جلسه بالینی (در صورت نیاز) و ثبت تصمیم بالینی'
        : clinicalNotReached
        ? '⏳ این پرونده هنوز به مرحلهٔ بررسی بالینی نرسیده است.'
        : '⛔ مرحلهٔ بالینی گذشته است؛ پرونده اکنون در مرحلهٔ «${_internalStepLabel(runtime, caseItem)}» است.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildNextStepBanner(context, bannerLabel, color),
        const SizedBox(height: 12),
        _buildStepCard(
          context: context,
          color: color,
          number: 1,
          title: 'تنظیم جلسه بالینی',
          statusText: atClinicalStage ? 'قابل زمان‌بندی' : 'خارج از نوبت',
          statusColor:
              atClinicalStage ? context.warning : context.onSurfaceVariant,
          subtitle: 'زمان و آدرس جلسه بالینی را ثبت کنید',
          actionLabel: 'زمان‌بندی جلسه',
          actionIcon: Icons.event_available_rounded,
          enabled: editEnabled && atClinicalStage,
          disabledReason: !editEnabled
              ? actDisabledReason
              : !atClinicalStage
              ? stageDisabledReason
              : null,
          onPressed: () => showCreateCaseSessionDialog(
            context,
            caseId: caseId,
            caseNumber: caseItem.caseNumber,
            sessionType: 'clinical',
            title: 'زمان‌بندی جلسه بالینی',
            onSuccess: () => _reloadAll(context, caseProvider),
          ),
        ),
        const SizedBox(height: 10),
        _buildStepCard(
          context: context,
          color: color,
          number: 2,
          title: 'ثبت تصمیم بالینی',
          statusText: decision == null ? 'ثبت نشده' : decision.decisionLabel,
          statusColor: decision == null
              ? context.onSurfaceVariant
              : decision.isApproved
              ? context.success
              : context.error,
          actionLabel: decision == null
              ? 'ثبت تصمیم'
              : (editEnabled ? 'مشاهده تصمیم' : 'مشاهده تصمیم'),
          actionIcon: Icons.medical_services_rounded,
          enabled: editEnabled && (atClinicalStage || decision != null),
          disabledReason: !editEnabled
              ? actDisabledReason
              : decision == null && !atClinicalStage
              ? stageDisabledReason
              : null,
          onPressed: () => showClinicalDecisionDialog(
            context,
            caseId: caseId,
            caseNumber: caseItem.caseNumber,
            customerName: caseItem.customer?.fullName ?? '',
            onSuccess: () => _reloadAll(context, caseProvider),
          ),
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        _buildReferralList(context, caseProvider, caseItem, canCreate: false),
      ],
    );
  }
}
