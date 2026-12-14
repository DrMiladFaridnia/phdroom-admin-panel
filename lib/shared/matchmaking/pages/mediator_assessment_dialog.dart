// lib/app/pages/matchmaking/widgets/mediator_assessment_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// فرم ارزیابی واسط.
// ساختار یکسان با psychiatric_result_dialog: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_assessment_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/views/case_detail_view.dart' show showCaseDetailTabsDialog;
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';

Future<bool?> showMediatorAssessmentDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  required String customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_MediatorAssessmentBodyState>();
  final busy = ValueNotifier<bool>(false);
  final readOnly = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'فرم ارزیابی واسط',
    subtitle: customerName.isNotEmpty
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.assignment_outlined,
    width: 700,
    height: 750,
    body: _MediatorAssessmentBody(
      key: formKey,
      busy: busy,
      readOnly: readOnly,
      caseId: caseId,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<bool>(
        valueListenable: readOnly,
        builder: (ctx, isReadOnly, _) => AdminPrimaryButton(
          busy: busy,
          label: isReadOnly ? 'بستن' : 'ذخیره',
          onPressed: () => formKey.currentState?.submit(),
        ),
      ),
    ],
  );
}

class _MediatorAssessmentBody extends StatefulWidget {
  const _MediatorAssessmentBody({
    super.key,
    required this.busy,
    required this.readOnly,
    required this.caseId,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final ValueNotifier<bool> readOnly;
  final int caseId;
  final VoidCallback? onSuccess;

  @override
  State<_MediatorAssessmentBody> createState() =>
      _MediatorAssessmentBodyState();
}

class _MediatorAssessmentBodyState extends State<_MediatorAssessmentBody> {
  // ===== بخش ۱: تایید هویت =====
  String? _idVerification;

  // ===== بخش ۲: بررسی اطلاعات شخصی =====
  String? _personalInfoCheck;

  // ===== بخش ۳: بلوغ قبل از ازدواج (چند انتخابی) =====
  final Set<String> _selectedMaturities = {};

  // ===== بخش ۴: نیاز به بررسی بیشتر (چند انتخابی) =====
  final Set<String> _selectedNeedMoreChecks = {};

  // ===== بخش ۵: گزارش کلی =====
  final TextEditingController _overallReportController =
      TextEditingController();

  // ===== بخش ۶: توضیحات تکمیلی =====
  final TextEditingController _noteController = TextEditingController();

  bool _isLoading = false;
  bool _isReadOnly = false;
  bool _hasExistingData = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/matchmaking/cases');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    _loadAssessment();
  }

  @override
  void dispose() {
    _overallReportController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadAssessment() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadMediatorAssessment(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    final assessment = caseProvider.mediatorAssessment;
    if (assessment != null && assessment.id > 0) {
      _populateFromAssessment(assessment);
    }

    setState(() {
      _isLoading = false;
      _isReadOnly = !_canEdit;
      _hasExistingData = assessment != null && assessment.id > 0;
    });
    widget.readOnly.value = _isReadOnly;
  }

  void _populateFromAssessment(MediatorAssessmentModel assessment) {
    _idVerification = assessment.idVerification;
    _personalInfoCheck = assessment.personalInfoCheck;
    _selectedMaturities
      ..clear()
      ..addAll(assessment.premarriageMaturities ?? []);
    _selectedNeedMoreChecks
      ..clear()
      ..addAll(assessment.needMoreChecks ?? []);
    _overallReportController.text = assessment.overallReport ?? '';
    _noteController.text = assessment.note ?? '';
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    // حالت فقط‌خواندنی: دکمهٔ اصلی «بستن» است و چیزی ذخیره نمی‌شود.
    if (_isReadOnly) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(false);
      return;
    }

    // اعتبارسنجی
    if (_idVerification == null) {
      ToastService().showErrorGlobal('لطفاً تایید هویت را انتخاب کنید');
      return;
    }

    if (_personalInfoCheck == null) {
      ToastService().showErrorGlobal('لطفاً بررسی اطلاعات شخصی را انتخاب کنید');
      return;
    }

    if (_selectedMaturities.isEmpty) {
      ToastService().showErrorGlobal(
        'لطفاً حداقل یک گزینه برای بلوغ قبل از ازدواج انتخاب کنید',
      );
      return;
    }

    if (_overallReportController.text.trim().isEmpty) {
      ToastService().showErrorGlobal('لطفاً گزارش کلی را وارد کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final success = await caseProvider.saveMediatorAssessment(
      caseId: widget.caseId,
      idVerification: _idVerification!,
      personalInfoCheck: _personalInfoCheck!,
      premarriageMaturities: _selectedMaturities.toList(),
      needMoreChecks: _selectedNeedMoreChecks.toList(),
      overallReport: _overallReportController.text.trim(),
      note: _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('فرم ارزیابی واسط با موفقیت ذخیره شد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ذخیره فرم ارزیابی واسط',
      );
    }
  }

  Widget _buildExistingAssessmentBanner() {
    final assessment = Provider.of<CaseProvider>(
      context,
      listen: false,
    ).mediatorAssessment;

    if (!_hasExistingData || assessment == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.success.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: context.success, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فرم قبلاً ثبت شده است',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.success,
                  ),
                ),
                if (assessment.completedBy != null ||
                    assessment.updatedAt != null)
                  Text(
                    [
                      if (assessment.completedBy != null)
                        'ثبت‌کننده: ${assessment.completedBy!.fullName}',
                      if (assessment.updatedAt != null)
                        'آخرین بروزرسانی: ${DateHelper.toPersianDateTime(assessment.updatedAt!)}',
                    ].join(' • '),
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 11,
                      color: context.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionProvider.isLoading || _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _buildExistingAssessmentBanner(),

          // ===== هشدار فیلدهای الزامی =====
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.warning.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: context.warning,
                ),
                const SizedBox(width: 8),
                Text(
                  '🔴 فیلدهای ستاره‌دار الزامی هستند',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: context.warning,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ===== بخش ۱: تایید هویت =====
          MatchmakingChipsRow(
            label: 'تایید هویت',
            icon: Icons.verified_user_rounded,
            options: const [
              {'value': 'yes', 'label': '✅ بله'},
              {'value': 'no', 'label': '❌ خیر'},
            ],
            value: _idVerification,
            onChanged: (v) => setState(() => _idVerification = v),
            required: true,
            readOnly: _isReadOnly,
            labelTrailing: _CustomerInfoLink(caseId: widget.caseId),
          ),
          const SizedBox(height: 16),

          // ===== بخش ۲: بررسی اطلاعات شخصی =====
          MatchmakingChipsRow(
            label: 'بررسی اطلاعات شخصی',
            icon: Icons.person_search_rounded,
            options: const [
              {'value': 'confirmed', 'label': '✅ تأیید'},
              {'value': 'conflict', 'label': '⚠️ تناقض دارد'},
            ],
            value: _personalInfoCheck,
            onChanged: (v) => setState(() => _personalInfoCheck = v),
            required: true,
            readOnly: _isReadOnly,
          ),
          const SizedBox(height: 16),

          // ===== بخش ۳: بلوغ قبل از ازدواج =====
          MatchmakingMultiChipsRow(
            label: 'بلوغ قبل از ازدواج',
            icon: Icons.psychology_rounded,
            required: true,
            options: const [
              {
                'value': 'physical_sexual',
                'label': 'بلوغ جسمی و جنسی',
              },
              {
                'value': 'intellectual_cognitive',
                'label': 'بلوغ عقلی و شناختی',
              },
              {'value': 'emotional', 'label': 'بلوغ عاطفی و هیجانی'},
              {'value': 'economic', 'label': 'بلوغ اقتصادی'},
              {'value': 'social', 'label': 'بلوغ اجتماعی'},
              {'value': 'behavioral', 'label': 'بلوغ رفتاری'},
            ],
            selected: _selectedMaturities.toList(),
            onChanged: (v) => setState(() =>
                _selectedMaturities
                  ..clear()
                  ..addAll(v)),
            readOnly: _isReadOnly,
          ),
          const SizedBox(height: 16),

          // ===== بخش ۴: نیاز به بررسی بیشتر =====
          MatchmakingMultiChipsRow(
            label: 'نیاز به بررسی بیشتر',
            icon: Icons.search_rounded,
            options: const [
              {
                'value': 'communicationProblems',
                'label': 'مشکلات ارتباطی و ظاهری',
              },
              {
                'value': 'anxiety_problems',
                'label': 'مشکلات اضطرابی',
              },
              {
                'value': 'lack_of_motivation',
                'label': 'بی‌انگیزگی و بی‌هدفی',
              },
              {
                'value': 'depression_symptoms',
                'label': 'علائم افسردگی',
              },
              {
                'value': 'anger_issues',
                'label': 'مشکلات خشم و پرخاشگری',
              },
              {
                'value': 'low_self_esteem',
                'label': 'اعتمادبه‌نفس پایین',
              },
              {
                'value': 'dependency_issues',
                'label': 'وابستگی شدید به خانواده',
              },
              {
                'value': 'isolation',
                'label': 'انزوای اجتماعی و گوشه‌گیری',
              },
              {
                'value': 'obsessive_thoughts',
                'label': 'افکار وسواسی یا کمال‌گرایی افراطی',
              },
              {
                'value': 'emotionalInstability',
                'label': 'بی‌ثباتی عاطفی و نوسانات خلقی',
              },
              {
                'value': 'trustIssues',
                'label': 'مشکلات اعتماد به دیگران',
              },
              {
                'value': 'sexual_issues',
                'label': 'مشکلات جنسی یا نگرش‌های نامناسب',
              },
              {
                'value': 'addiction_risks',
                'label': 'ریسک اعتیاد یا مصرف مواد',
              },
              {
                'value': 'family_conflict',
                'label': 'تعارضات شدید خانوادگی',
              },
              {
                'value': 'financial_stress',
                'label': 'فشار مالی شدید یا بدهی‌های سنگین',
              },
              {'value': 'other', 'label': 'سایر'},
            ],
            selected: _selectedNeedMoreChecks.toList(),
            onChanged: (v) => setState(() =>
                _selectedNeedMoreChecks
                  ..clear()
                  ..addAll(v)),
            readOnly: _isReadOnly,
          ),
          const SizedBox(height: 16),

          // ===== بخش ۵: گزارش کلی =====
          MatchmakingFormField(
            label: 'گزارش کلی',
            icon: Icons.description_rounded,
            controller: _overallReportController,
            hint: 'گزارش کلی را وارد کنید...',
            maxLines: 4,
            required: true,
            readOnly: _isReadOnly,
          ),
          const SizedBox(height: 16),

          // ===== بخش ۶: توضیحات تکمیلی =====
          MatchmakingFormField(
            label: 'توضیحات تکمیلی',
            icon: Icons.note_add_rounded,
            controller: _noteController,
            hint: 'توضیحات تکمیلی را وارد کنید (اختیاری)...',
            maxLines: 3,
            readOnly: _isReadOnly,
          ),
        ],
      ),
    );
  }
}

/// لینک «مشاهده اطلاعات متقاضی» — دیالوگ تب‌های جزئیات پرونده را باز
/// می‌کند تا واسط بتواند مشخصات کاربر را در همین لحظه ببیند.
class _CustomerInfoLink extends StatelessWidget {
  final int caseId;

  const _CustomerInfoLink({required this.caseId});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: () => showCaseDetailTabsDialog(context, caseId),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_search_rounded,
              size: 14,
              color: palette.primary500,
            ),
            const SizedBox(width: 4),
            Text(
              'مشاهده اطلاعات متقاضی',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: palette.primary500,
                decoration: TextDecoration.underline,
                decorationColor: palette.primary500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
