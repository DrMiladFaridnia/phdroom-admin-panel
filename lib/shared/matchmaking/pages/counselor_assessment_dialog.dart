// lib/app/pages/matchmaking/widgets/counselor_assessment_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// فرم ارزیابی مشاور.
// ساختار یکسان با discounts_admin_dialogs: AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:responsive_grid/responsive_grid.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_assessment_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/assign_clinical_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/course_exam_assign_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';

Future<bool?> showCounselorAssessmentDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  required String customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_CounselorAssessmentBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'فرم ارزیابی مشاور',
    subtitle: customerName.isNotEmpty
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.psychology_rounded,
    width: 780,
    height: 750,
    body: _CounselorAssessmentBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      caseNumber: caseNumber,
      customerName: customerName,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CounselorAssessmentBody extends StatefulWidget {
  const _CounselorAssessmentBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.caseNumber,
    required this.customerName,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String caseNumber;
  final String customerName;
  final VoidCallback? onSuccess;

  @override
  State<_CounselorAssessmentBody> createState() =>
      _CounselorAssessmentBodyState();
}

class _CounselorAssessmentBodyState extends State<_CounselorAssessmentBody> {
  // ===== بخش ۱: سابقه مراجعه به متخصص =====
  String? _specialistHistory;

  // ===== بخش ۲: اختلالات روان‌شناختی =====
  final Set<String> _selectedPersonalityDisorders = {};
  final Set<String> _selectedAnxietyDisorders = {};
  final Set<String> _selectedMoodDisorders = {};
  final Set<String> _selectedPsychosisDisorders = {};

  // ===== بخش ۳: ویژگی‌های فردی و شخصیتی =====
  String? _perfectionism;
  String? _identityFormation;
  String? _intellectualMaturity;
  String? _socialMaturity;
  String? _independentPersonality;
  String? _angerIntensity;
  String? _responsibility;
  String? _sexualNeedLevel;
  String? _otherTraits;
  final TextEditingController _otherTraitsDetailController =
      TextEditingController();

  // ===== بخش ۴: ریسک‌های رفتاری =====
  final Set<String> _selectedBehavioralRisks = {};

  // ===== بخش ۵: شاخص‌های سازگاری ازدواج =====
  String? _attachmentStyle;
  String? _communicationSkill;
  String? _conflictResolution;
  String? _flexibility;
  String? _emotionManagement;
  String? _decisionMakingLevel;

  // ===== بخش ۶: پیش‌بینی چالش‌های آینده =====
  final Set<String> _selectedFutureChallenges = {};

  // ===== بخش ۷: وضعیت متقاضی =====
  String? _applicantStatus;

  // ===== بخش ۸: کارگاه‌های مورد نیاز =====
  final Set<String> _selectedWorkshops = {};
  String? _workshopMode; // حضوری/مجازی

  // ===== بخش ۹: یادداشت‌های مشاور =====
  final TextEditingController _counselorNotesController =
      TextEditingController();

  // ===== بخش ۱۰: توضیحات تکمیلی =====
  final TextEditingController _noteController = TextEditingController();

  bool _isLoading = false;
  bool _isReadOnly = false;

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
    _otherTraitsDetailController.dispose();
    _counselorNotesController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadAssessment() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadCounselorAssessment(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    final assessment = caseProvider.counselorAssessment;
    if (assessment != null && assessment.id > 0) {
      _populateFromAssessment(assessment);
    }

    setState(() {
      _isLoading = false;
      _isReadOnly = !_canEdit;
    });

    if (_applicantStatus == 'conditionalWithCourseExam') {
      _loadCourseExamCount();
    }
  }

  void _populateFromAssessment(CounselorAssessmentModel assessment) {
    _specialistHistory = assessment.specialistHistory;
    _selectedPersonalityDisorders
      ..clear()
      ..addAll(assessment.personalityDisorders ?? []);
    _selectedAnxietyDisorders
      ..clear()
      ..addAll(assessment.anxietyDisorders ?? []);
    _selectedMoodDisorders
      ..clear()
      ..addAll(assessment.moodDisorders ?? []);
    _selectedPsychosisDisorders
      ..clear()
      ..addAll(assessment.psychosisDisorders ?? []);
    _perfectionism = assessment.perfectionism;
    _identityFormation = assessment.identityFormation;
    _intellectualMaturity = assessment.intellectualMaturity;
    _socialMaturity = assessment.socialMaturity;
    _independentPersonality = assessment.independentPersonality;
    _angerIntensity = assessment.angerIntensity;
    _responsibility = assessment.responsibility;
    _sexualNeedLevel = assessment.sexualNeedLevel;
    _otherTraits = assessment.otherTraits;
    _otherTraitsDetailController.text = assessment.otherTraitsDetail ?? '';
    _selectedBehavioralRisks
      ..clear()
      ..addAll(assessment.behavioralRisks ?? []);
    _attachmentStyle = assessment.attachmentStyle;
    _communicationSkill = assessment.communicationSkill;
    _conflictResolution = assessment.conflictResolution;
    _flexibility = assessment.flexibility;
    _emotionManagement = assessment.emotionManagement;
    _decisionMakingLevel = assessment.decisionMakingLevel;
    _selectedFutureChallenges
      ..clear()
      ..addAll(assessment.futureChallenges ?? []);
    _applicantStatus = assessment.applicantStatus;
    final workshops = assessment.requiredWorkshops ?? [];
    _selectedWorkshops
      ..clear()
      ..addAll(workshops.map((w) => w['name'] ?? ''));
    _workshopMode = workshops.isNotEmpty ? workshops.first['mode'] : null;
    _counselorNotesController.text = assessment.counselorNotes ?? '';
    _noteController.text = assessment.note ?? '';
  }

  int _courseExamAssignedCount = 0;

  Future<void> _loadCourseExamCount() async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    final result = await caseProvider.listCourseExamAssignments(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (!mounted) return;
    final data = result['data'];
    int count = 0;
    if (data is Map) {
      final assignments = data['assignments'];
      if (assignments is List) count = assignments.length;
    }
    setState(() => _courseExamAssignedCount = count);
  }

  Widget _buildAddCourseExamButton() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.primary500.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.primary500.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 17, color: context.primary500),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _courseExamAssignedCount > 0
                  ? '$_courseExamAssignedCount دوره/آزمون تخصیص داده شده است'
                  : 'هنوز دوره یا آزمونی تخصیص نداده‌اید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: context.onSurface,
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _isReadOnly ? null : _openCourseExamDialog,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text(
              'افزودن',
              style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              padding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCourseExamDialog() async {
    final result = await showCourseExamAssignDialog(
      context,
      caseId: widget.caseId,
      customerName: widget.customerName,
    );
    if (result == true && mounted) {
      _loadCourseExamCount();
    }
  }

  Future<void> submit() async {
    // اعتبارسنجی
    if (_specialistHistory == null) {
      ToastService().showErrorGlobal('لطفاً سابقه مراجعه به متخصص را انتخاب کنید');
      return;
    }

    if (_attachmentStyle == null) {
      ToastService().showErrorGlobal('لطفاً سبک دلبستگی را انتخاب کنید');
      return;
    }

    if (_communicationSkill == null) {
      ToastService().showErrorGlobal('لطفاً مهارت ارتباطی را انتخاب کنید');
      return;
    }

    if (_applicantStatus == null) {
      ToastService().showErrorGlobal('لطفاً وضعیت متقاضی را انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final requiredWorkshops = _selectedWorkshops.map((w) {
      return {'name': w, 'mode': _workshopMode ?? 'inPerson'};
    }).toList();

    final success = await caseProvider.saveCounselorAssessment(
      caseId: widget.caseId,
      specialistHistory: _specialistHistory!,
      personalityDisorders: _selectedPersonalityDisorders.toList(),
      anxietyDisorders: _selectedAnxietyDisorders.toList(),
      moodDisorders: _selectedMoodDisorders.toList(),
      psychosisDisorders: _selectedPsychosisDisorders.toList(),
      perfectionism: _perfectionism,
      identityFormation: _identityFormation,
      intellectualMaturity: _intellectualMaturity,
      socialMaturity: _socialMaturity,
      independentPersonality: _independentPersonality,
      angerIntensity: _angerIntensity,
      responsibility: _responsibility,
      sexualNeedLevel: _sexualNeedLevel,
      otherTraits: _otherTraits,
      otherTraitsDetail: _otherTraitsDetailController.text.trim().isNotEmpty
          ? _otherTraitsDetailController.text.trim()
          : null,
      behavioralRisks: _selectedBehavioralRisks.toList(),
      attachmentStyle: _attachmentStyle!,
      communicationSkill: _communicationSkill!,
      conflictResolution: _conflictResolution,
      flexibility: _flexibility,
      emotionManagement: _emotionManagement,
      decisionMakingLevel: _decisionMakingLevel,
      futureChallenges: _selectedFutureChallenges.toList(),
      applicantStatus: _applicantStatus!,
      requiredWorkshops: requiredWorkshops,
      counselorNotes: _counselorNotesController.text.trim().isNotEmpty
          ? _counselorNotesController.text.trim()
          : null,
      note: _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('فرم ارزیابی مشاور با موفقیت ذخیره شد');

      // ✅ اگر تصمیم «ارجاع به بالینی» بود و بالینی تخصیص نداشت، بلافاصله
      //    دیالوگ انتخاب مشاور بالینی (بر اساس مرکز/منطقه/نقش) باز می‌شود.
      if (caseProvider.needsClinicalAssignment) {
        await showAssignClinicalDialog(
          context,
          caseId: widget.caseId,
          caseNumber: widget.caseNumber,
          customerName: widget.customerName,
          onSuccess: widget.onSuccess,
        );
      } else {
        widget.onSuccess?.call();
      }

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ذخیره فرم ارزیابی مشاور',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionProvider.isLoading || _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: context.warning,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== محتوای فرم =====
                    // ============================================================
                    // 📌 بخش ۱: سابقه مراجعه به متخصص
                    // ============================================================
                    MatchmakingChipsRow(
                      label: 'سابقه مراجعه به متخصص',
                      icon: Icons.medical_services_rounded,
                      options: const [
                        {'value': 'never', 'label': 'هیچ‌وقت'},
                        {
                          'value': 'individualFamilyCounseling',
                          'label': 'مشاوره فردی و خانوادگی',
                        },
                        {
                          'value': 'clinicalCounseling',
                          'label': 'مشاوره بالینی و تحت درمان غیر دارویی',
                        },
                        {
                          'value': 'psychiatrist',
                          'label': 'روانپزشک و تحت درمان دارویی',
                        },
                      ],
                      value: _specialistHistory,
                      onChanged: (v) => setState(() => _specialistHistory = v),
                      required: true,
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۲: اختلالات روان‌شناختی
                    // ============================================================

                    // ۲-۱ اختلالات شخصیت
                    MatchmakingMultiChipsRow(
                      label: 'اختلالات شخصیت',
                      icon: Icons.person_off_rounded,
                      options: const [
                        {'value': 'paranoid', 'label': 'پارانویید'},
                        {'value': 'narcissistic', 'label': 'خودشیفته'},
                        {'value': 'borderline', 'label': 'مرزی'},
                        {'value': 'histrionic', 'label': 'هیستریونیک'},
                        {'value': 'antisocial', 'label': 'ضداجتماعی'},
                        {'value': 'obsessive', 'label': 'وسواسی-اجباری'},
                        {'value': 'avoidant', 'label': 'اجتنابی'},
                        {'value': 'dependent', 'label': 'وابسته'},
                        {'value': 'schizoid', 'label': 'شیزویید'},
                        {'value': 'schizotypal', 'label': 'شیزوتیپال'},
                        {'value': 'other_personality', 'label': 'سایر'},
                      ],
                      selected: _selectedPersonalityDisorders.toList(),
                      onChanged: (v) => setState(
                        () => _selectedPersonalityDisorders
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 12),

                    // ۲-۲ اختلالات اضطرابی
                    MatchmakingMultiChipsRow(
                      label: 'اختلالات اضطرابی',
                      icon: Icons.psychology_rounded,
                      options: const [
                        {'value': 'generalized', 'label': 'اضطراب فراگیر'},
                        {'value': 'panic', 'label': 'پانیک'},
                        {'value': 'social', 'label': 'اضطراب اجتماعی'},
                        {'value': 'ocd', 'label': 'وسواس'},
                        {'value': 'ptsd', 'label': 'اختلال استرس پس از سانحه'},
                        {'value': 'phobia', 'label': 'فوبیا'},
                        {'value': 'other_anxiety', 'label': 'سایر'},
                      ],
                      selected: _selectedAnxietyDisorders.toList(),
                      onChanged: (v) => setState(
                        () => _selectedAnxietyDisorders
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 12),

                    // ۲-۳ اختلالات خلقی
                    MatchmakingMultiChipsRow(
                      label: 'اختلالات خلقی',
                      icon: Icons.mood_rounded,
                      options: const [
                        {'value': 'majorDepression', 'label': 'افسردگی اساسی'},
                        {'value': 'dysthymia', 'label': 'دیس تایمی'},
                        {'value': 'bipolar1', 'label': 'دوقطبی نوع ۱'},
                        {'value': 'bipolar2', 'label': 'دوقطبی نوع ۲'},
                        {'value': 'cyclothymia', 'label': 'سیکلوتایمیا'},
                        {'value': 'seasonal', 'label': 'افسردگی فصلی'},
                        {'value': 'other_mood', 'label': 'سایر'},
                      ],
                      selected: _selectedMoodDisorders.toList(),
                      onChanged: (v) => setState(
                        () => _selectedMoodDisorders
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 12),

                    // ۲-۴ اختلالات سایکوتیک
                    MatchmakingMultiChipsRow(
                      label: 'اختلالات سایکوتیک',
                      icon: Icons.broken_image_rounded,
                      options: const [
                        {'value': 'schizophrenia', 'label': 'اسکیزوفرنی'},
                        {'value': 'schizoaffective', 'label': 'اسکیزوافکتیو'},
                        {'value': 'delusional', 'label': 'اختلال هذیانی'},
                        {
                          'value': 'briefPsychotic',
                          'label': 'روان‌پریشی کوتاه‌مدت',
                        },
                        {'value': 'other_psychosis', 'label': 'سایر'},
                      ],
                      selected: _selectedPsychosisDisorders.toList(),
                      onChanged: (v) => setState(
                        () => _selectedPsychosisDisorders
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۳: ویژگی‌های فردی و شخصیتی
                    // ============================================================
                    ResponsiveGridRow(
                      children: [
                        // کمال‌گرایی
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'کمال‌گرایی',
                                  icon: Icons.star_outline_rounded,
                                  options: const [
                                    {'value': 'yes', 'label': '✅ بله'},
                                    {'value': 'no', 'label': '❌ خیر'},
                                  ],
                                  value: _perfectionism,
                                  onChanged: (v) =>
                                      setState(() => _perfectionism = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // شکل‌گیری هویت
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'شکل‌گیری هویت',
                                  icon: Icons.perm_identity_rounded,
                                  options: const [
                                    {'value': 'formed', 'label': 'شکل‌گرفته و پایدار'},
                                    {'value': 'forming', 'label': 'در حال شکل‌گیری'},
                                    {'value': 'confused', 'label': 'آشفتگی هویتی'},
                                  ],
                                  value: _identityFormation,
                                  onChanged: (v) =>
                                      setState(() => _identityFormation = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // بلوغ فکری
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'بلوغ فکری',
                                  icon: Icons.psychology_rounded,
                                  options: const [
                                    {'value': 'mature', 'label': 'کامل'},
                                    {'value': 'semiMature', 'label': 'نسبتاً بالغ'},
                                    {'value': 'immature', 'label': 'نابالغ'},
                                  ],
                                  value: _intellectualMaturity,
                                  onChanged: (v) =>
                                      setState(() => _intellectualMaturity = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // بلوغ اجتماعی
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'بلوغ اجتماعی',
                                  icon: Icons.people_rounded,
                                  options: const [
                                    {'value': 'mature', 'label': 'کامل'},
                                    {'value': 'semiMature', 'label': 'نسبتاً بالغ'},
                                    {'value': 'immature', 'label': 'نابالغ'},
                                  ],
                                  value: _socialMaturity,
                                  onChanged: (v) =>
                                      setState(() => _socialMaturity = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // شخصیت مستقل
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'شخصیت مستقل',
                                  icon: Icons.self_improvement_rounded,
                                  options: const [
                                    {'value': 'independent', 'label': 'کاملاً مستقل'},
                                    {'value': 'semiIndependent', 'label': 'نسبتاً مستقل'},
                                    {'value': 'dependent', 'label': 'وابسته'},
                                  ],
                                  value: _independentPersonality,
                                  onChanged: (v) =>
                                      setState(() => _independentPersonality = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // شدت خشم
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'شدت خشم',
                                  icon: Icons.local_fire_department_rounded,
                                  options: const [
                                    {'value': 'calm', 'label': 'آرام و خونسرد'},
                                    {'value': 'low', 'label': 'کم'},
                                    {'value': 'moderate', 'label': 'متوسط'},
                                    {'value': 'high', 'label': 'شدید و سریع'},
                                  ],
                                  value: _angerIntensity,
                                  onChanged: (v) =>
                                      setState(() => _angerIntensity = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // مسئولیت‌پذیری
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'مسئولیت‌پذیری',
                                  icon: Icons.task_rounded,
                                  options: const [
                                    {'value': 'high', 'label': 'بالا'},
                                    {'value': 'moderate', 'label': 'متوسط'},
                                    {'value': 'low', 'label': 'کم'},
                                  ],
                                  value: _responsibility,
                                  onChanged: (v) =>
                                      setState(() => _responsibility = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // سطح نیاز جنسی
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'سطح نیاز جنسی',
                                  icon: Icons.favorite_rounded,
                                  options: const [
                                    {'value': 'veryHigh', 'label': 'بسیار بالا'},
                                    {'value': 'high', 'label': 'بالا'},
                                    {'value': 'moderate', 'label': 'متوسط'},
                                    {'value': 'low', 'label': 'کم'},
                                  ],
                                  value: _sexualNeedLevel,
                                  onChanged: (v) =>
                                      setState(() => _sexualNeedLevel = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // سایر ویژگی‌ها
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MatchmakingChipsRow(
                            label: 'سایر ویژگی‌ها',
                            icon: Icons.more_horiz_rounded,
                            options: const [
                              {'value': 'hasOther', 'label': '✅ دارد'},
                              {'value': 'noOther', 'label': '❌ ندارد'},
                            ],
                            value: _otherTraits,
                            onChanged: (v) => setState(() => _otherTraits = v),
                            readOnly: _isReadOnly,
                          ),
                          if (_otherTraits == 'hasOther')
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: MatchmakingFormField(
                                label: 'توضیح سایر ویژگی‌ها',
                                icon: Icons.edit_note_rounded,
                                controller: _otherTraitsDetailController,
                                hint: 'توضیح سایر ویژگی‌ها...',
                                maxLines: 2,
                                readOnly: _isReadOnly,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۴: ریسک‌های رفتاری
                    // ============================================================
                    MatchmakingMultiChipsRow(
                      label: 'ریسک‌های رفتاری',
                      icon: Icons.warning_rounded,
                      options: const [
                        {
                          'value': 'impulsiveBehavior',
                          'label': 'رفتارهای تکانشی',
                        },
                        {'value': 'controlling', 'label': 'کنترل‌گری'},
                        {
                          'value': 'emotionalDependency',
                          'label': 'وابستگی شدید عاطفی',
                        },
                        {
                          'value': 'jobInstability',
                          'label': 'بی‌ثباتی شغلی یا مالی',
                        },
                        {
                          'value': 'violenceHistory',
                          'label': 'سابقه خشونت یا پرخاشگری',
                        },
                        {
                          'value': 'suddenBreakup',
                          'label': 'قطع ارتباط ناگهانی',
                        },
                        {
                          'value': 'selfHarm',
                          'label': 'خودآزاری یا افکار خودکشی',
                        },
                        {'value': 'gambling', 'label': 'قمار یا شرط‌بندی'},
                        {
                          'value': 'substanceAbuse',
                          'label': 'مصرف مواد یا الکل',
                        },
                        {
                          'value': 'riskySexualBehavior',
                          'label': 'رفتارهای جنسی پرخطر',
                        },
                        {
                          'value': 'lying',
                          'label': 'دروغ‌گویی یا پنهان‌کاری مزمن',
                        },
                        {'value': 'other_risk', 'label': 'سایر'},
                      ],
                      selected: _selectedBehavioralRisks.toList(),
                      onChanged: (v) => setState(
                        () => _selectedBehavioralRisks
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۵: شاخص‌های سازگاری ازدواج
                    // ============================================================
                    ResponsiveGridRow(
                      children: [
                        // سبک دلبستگی
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'سبک دلبستگی',
                                  icon: Icons.link_rounded,
                                  options: const [
                                    {'value': 'secure', 'label': 'ایمن'},
                                    {'value': 'avoidant', 'label': 'اجتنابی'},
                                    {'value': 'anxious', 'label': 'دوسوگرا'},
                                    {'value': 'disorganized', 'label': 'آشفته'},
                                  ],
                                  value: _attachmentStyle,
                                  onChanged: (v) =>
                                      setState(() => _attachmentStyle = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // مهارت ارتباطی
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'مهارت ارتباطی',
                                  icon: Icons.chat_rounded,
                                  options: const [
                                    {'value': 'poor', 'label': 'ضعیف'},
                                    {'value': 'average', 'label': 'متوسط'},
                                    {'value': 'good', 'label': 'خوب'},
                                    {'value': 'excellent', 'label': 'عالی'},
                                  ],
                                  value: _communicationSkill,
                                  onChanged: (v) =>
                                      setState(() => _communicationSkill = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // حل تعارض
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'حل تعارض',
                                  icon: Icons.handshake_rounded,
                                  options: const [
                                    {'value': 'poor', 'label': 'ضعیف'},
                                    {'value': 'average', 'label': 'متوسط'},
                                    {'value': 'good', 'label': 'خوب'},
                                    {'value': 'excellent', 'label': 'عالی'},
                                  ],
                                  value: _conflictResolution,
                                  onChanged: (v) =>
                                      setState(() => _conflictResolution = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // انعطاف‌پذیری
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'انعطاف‌پذیری',
                                  icon: Icons.tune_rounded,
                                  options: const [
                                    {'value': 'low', 'label': 'کم'},
                                    {'value': 'moderate', 'label': 'متوسط'},
                                    {'value': 'high', 'label': 'زیاد'},
                                  ],
                                  value: _flexibility,
                                  onChanged: (v) =>
                                      setState(() => _flexibility = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // مدیریت هیجان
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'مدیریت هیجان',
                                  icon: Icons.emoji_emotions_rounded,
                                  options: const [
                                    {'value': 'poor', 'label': 'ضعیف'},
                                    {'value': 'average', 'label': 'متوسط'},
                                    {'value': 'good', 'label': 'خوب'},
                                    {'value': 'excellent', 'label': 'عالی'},
                                  ],
                                  value: _emotionManagement,
                                  onChanged: (v) =>
                                      setState(() => _emotionManagement = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // سطح تصمیم‌گیری
                        ResponsiveGridCol(
                          md: 6,
                          lg: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MatchmakingChipsRow(
                                  label: 'سطح تصمیم‌گیری',
                                  icon: Icons.track_changes_rounded,
                                  options: const [
                                    {'value': 'poor', 'label': 'ضعیف'},
                                    {'value': 'average', 'label': 'متوسط'},
                                    {'value': 'good', 'label': 'خوب'},
                                    {'value': 'excellent', 'label': 'عالی'},
                                  ],
                                  value: _decisionMakingLevel,
                                  onChanged: (v) =>
                                      setState(() => _decisionMakingLevel = v),
                                  required: true,
                                  readOnly: _isReadOnly,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۶: پیش‌بینی چالش‌های آینده
                    // ============================================================
                    MatchmakingMultiChipsRow(
                      label: 'پیش‌بینی چالش‌های آینده',
                      icon: Icons.analytics_rounded,
                      options: const [
                        {'value': 'financialProblems', 'label': 'مشکلات مالی'},
                        {
                          'value': 'familyInterference',
                          'label': 'دخالت خانواده‌ها',
                        },
                        {
                          'value': 'communicationProblems',
                          'label': 'مشکلات ارتباطی',
                        },
                        {
                          'value': 'emotionalInstability',
                          'label': 'بی‌ثباتی عاطفی',
                        },
                        {
                          'value': 'differentLifestyles',
                          'label': 'تفاوت در سبک زندگی',
                        },
                        {
                          'value': 'childRearing',
                          'label': 'مشکلات فرزندپروری',
                        },
                        {'value': 'sexualProblems', 'label': 'مشکلات جنسی'},
                        {'value': 'trustIssues', 'label': 'مشکلات اعتماد'},
                        {'value': 'careerConflicts', 'label': 'تعارضات شغلی'},
                        {'value': 'migrationStress', 'label': 'استرس مهاجرت'},
                        {
                          'value': 'differentExpectations',
                          'label': 'تفاوت در انتظارات',
                        },
                        {
                          'value': 'lackOfIndependence',
                          'label': 'عدم استقلال از خانواده‌ها',
                        },
                        {'value': 'other_challenge', 'label': 'سایر'},
                      ],
                      selected: _selectedFutureChallenges.toList(),
                      onChanged: (v) => setState(
                        () => _selectedFutureChallenges
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۷: وضعیت متقاضی
                    // ============================================================
                    MatchmakingChipsRow(
                      label: 'وضعیت متقاضی پس از ارزیابی',
                      icon: Icons.assignment_turned_in_rounded,
                      options: const [
                        {
                          'value': 'clearForSearch',
                          'label': '✅ سرچ و معرفی بلا مانع است',
                        },
                        {
                          'value': 'conditionalSearch',
                          'label': '⚠️ سرچ مشروط به نظارت گام‌به‌گام',
                        },
                        {
                          'value': 'needMoreCounseling',
                          'label': '🔄 نیاز به ادامه روند مشاوره دارد',
                        },
                        {
                          'value': 'referToClinical',
                          'label': '🏥 نیازمند ارجاع به مشاور بالینی است',
                        },
                        {
                          'value': 'conditionalWithLetter',
                          'label': '📄 سرچ مشروط به نامه تأیید روانشناس/روانپزشک',
                        },
                        {
                          'value': 'conditionalWithWorkshop',
                          'label': '📚 سرچ مشروط به گذراندن کارگاه',
                        },
                        {
                          'value': 'conditionalWithCourseExam',
                          'label': '🎓 سرچ مشروط به گذراندن دوره یا آزمون',
                        },
                        {
                          'value': 'notPossible',
                          'label': '❌ امکان معرفی وجود ندارد',
                        },
                        {
                          'value': 'specialConditions',
                          'label': '⭐ دارای شرایط ویژه است',
                        },
                      ],
                      value: _applicantStatus,
                      onChanged: (v) {
                        setState(() => _applicantStatus = v);
                        if (v == 'conditionalWithCourseExam') {
                          _loadCourseExamCount();
                        }
                      },
                      required: true,
                      readOnly: _isReadOnly,
                    ),
                    if (_applicantStatus == 'conditionalWithCourseExam') ...[
                      const SizedBox(height: 10),
                      _buildAddCourseExamButton(),
                    ],
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۸: کارگاه‌های مورد نیاز
                    // ============================================================
                    MatchmakingMultiChipsRow(
                      label: 'کارگاه‌های مورد نیاز',
                      icon: Icons.school_rounded,
                      options: const [
                        {
                          'value': 'communicationSkills',
                          'label': 'مهارت ارتباط با جنس مقابل',
                        },
                        {'value': 'problemSolving', 'label': 'مهارت حل مسئله'},
                        {'value': 'angerManagement', 'label': 'کنترل خشم'},
                        {
                          'value': 'preMarriage',
                          'label': 'آمادگی قبل از ازدواج',
                        },
                        {
                          'value': 'emotionalIntelligence',
                          'label': 'هوش هیجانی',
                        },
                        {
                          'value': 'conflictResolution',
                          'label': 'مدیریت تعارض',
                        },
                        {'value': 'stressManagement', 'label': 'مدیریت استرس'},
                        {
                          'value': 'financialManagement',
                          'label': 'مدیریت مالی خانواده',
                        },
                        {'value': 'other_workshop', 'label': 'سایر'},
                      ],
                      selected: _selectedWorkshops.toList(),
                      onChanged: (v) => setState(
                        () => _selectedWorkshops
                          ..clear()
                          ..addAll(v),
                      ),
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 12),
                    if (_selectedWorkshops.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'نوع کارگاه:',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                height: 1.4,
                                letterSpacing: 0,
                                color: context.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilterChip(
                                  label: const Text('حضوری'),
                                  selected: _workshopMode == 'inPerson',
                                  onSelected: (_) => setState(
                                    () => _workshopMode = 'inPerson',
                                  ),
                                  backgroundColor: Colors.white,
                                  selectedColor: context.primary500,
                                  checkmarkColor: Colors.white,
                                ),
                                FilterChip(
                                  label: const Text('مجازی'),
                                  selected: _workshopMode == 'virtual',
                                  onSelected: (_) =>
                                      setState(() => _workshopMode = 'virtual'),
                                  backgroundColor: Colors.white,
                                  selectedColor: context.primary500,
                                  checkmarkColor: Colors.white,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // ============================================================
                    // 📌 بخش ۹: یادداشت‌های مشاور
                    // ============================================================
                    MatchmakingFormField(
                      label: 'یادداشت‌های مشاور',
                      icon: Icons.note_rounded,
                      controller: _counselorNotesController,
                      hint: 'یادداشت‌های مشاور را وارد کنید...',
                      maxLines: 3,
                      readOnly: _isReadOnly,
                    ),
                    const SizedBox(height: 16),

                    // ============================================================
                    // 📌 بخش ۱۰: توضیحات تکمیلی
                    // ============================================================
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
