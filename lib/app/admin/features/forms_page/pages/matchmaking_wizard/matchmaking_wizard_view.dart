// lib/app/pages/forms_page/matchmaking_wizard/matchmaking_wizard_view.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/providers/matchmaking_form_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_01_personal_info.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_02_education.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_03_employment_finance.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_04_appearance.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_05_religion.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_06_health.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_07_family.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_08_marriage_attitude.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_09_hobbies.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_10_misc.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_11_priorities.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_12_priorities.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/steps/step_13_preview.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

class MatchmakingWizardView extends StatefulWidget {
  const MatchmakingWizardView({super.key});

  @override
  State<MatchmakingWizardView> createState() => _MatchmakingWizardViewState();
}

class _MatchmakingWizardViewState extends State<MatchmakingWizardView> {
  late final MatchmakingFormProvider _provider;
  late final PageController _pageController;

  // ۵ گروه اصلی — مطابق مرجع
  final List<Map<String, dynamic>> _mainSteps = const [
    {'title': 'مشخصات فردی', 'value': 1, 'icon': Icons.person_rounded},
    {'title': 'تحصیلات و شغل', 'value': 2, 'icon': Icons.school_rounded},
    {'title': 'ظاهر و دینداری', 'value': 3, 'icon': Icons.face_rounded},
    {
      'title': 'خانواده و سبک زندگی',
      'value': 4,
      'icon': Icons.family_restroom_rounded,
    },
    {'title': 'اولویت‌ها و تکمیل', 'value': 5, 'icon': Icons.check_circle_rounded},
  ];

  final List<Color> _stepColors = const [
    Color(0xffFFD7FD),
    Color(0xffddecff),
    Color(0xffEDD9FF),
    Color(0xffFFE5D9),
    Color(0xffCFFEEC),
  ];

  final List<Color> _stepIconColors = const [
    Color.fromRGBO(255, 1, 216, 1),
    Color.fromRGBO(21, 112, 239, 1),
    Color.fromRGBO(166, 100, 255, 1),
    Color.fromRGBO(251, 91, 15, 1),
    Color.fromRGBO(0, 167, 99, 1),
  ];

  @override
  void initState() {
    super.initState();
    _provider = MatchmakingFormProvider();
    _pageController = PageController();
    // پر کردن فیلدهای readonly از اطلاعات لاگین + بازیابی پیش‌نویس
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if ((auth.userType == 'customer') && auth.user != null) {
        _provider.hydrateFromCustomer(auth.user!);
      }
      _provider.restoreDraft();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _provider.dispose();
    super.dispose();
  }

  void _goToStep(int index) {
    if (index > _provider.currentMainStep) {
      return;
    }

    int pageIndex = 0;
    for (int i = 0; i < index; i++) {
      pageIndex += _provider.mainSteps[i].subStepCount;
    }

    _provider.goToMainStep(index);
    _provider.goToSubStep(0);
    _pageController.animateToPage(
      pageIndex,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _nextPage() {
    if (!_provider.validateCurrentStep()) {
      return;
    }

    _provider.clearError();

    if (_provider.isLastStep) {
      _submitForm();
      return;
    }

    _provider.nextStep();
    _pageController.nextPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _previousPage() {
    _provider.clearError();
    _provider.previousStep();
    _pageController.previousPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChangeNotifierProvider.value(
      value: _provider,
      child: Scaffold(
        backgroundColor: isDark ? AcnooAppColors.kDark1 : AcnooAppColors.kPrimary50,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 24,
              vertical: isMobile ? 12 : 24,
            ),
            child: isMobile ? _buildMobileLayout(isDark) : _buildDesktopLayout(isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorTile(String message, bool isDark, VoidCallback onClose) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AcnooAppColors.kError.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AcnooAppColors.kError.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: AcnooAppColors.kError, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                color: AcnooAppColors.kError,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Icon(Icons.close_rounded, color: AcnooAppColors.kError, size: 20),
          ),
        ],
      ),
    );
  }

  // ==================== موبایل - اکاردئونی (مثل مرجع) ====================
  Widget _buildMobileLayout(bool isDark) {
    return Consumer<MatchmakingFormProvider>(
      builder: (context, provider, child) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AcnooAppColors.kDark2 : AcnooAppColors.kWhiteColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withOpacity(0.4)
                    : AcnooAppColors.kNeutral200.withOpacity(0.5),
                blurRadius: 24,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: List.generate(_mainSteps.length, (index) {
                      final isActive = index == provider.currentMainStep;
                      final isCompleted = index < provider.currentMainStep;
                      final progress = isCompleted
                          ? 1.0
                          : isActive
                          ? 0.5
                          : 0.0;
                      final isExpanded = isActive;

                      final stepWidget = _buildCurrentStep();

                      Color borderColor;
                      if (isCompleted) {
                        borderColor = AcnooAppColors.kSuccess;
                      } else if (isActive) {
                        borderColor = AcnooAppColors.kPrimary500;
                      } else {
                        borderColor = isDark
                            ? AcnooAppColors.kDark3
                            : AcnooAppColors.kNeutral200;
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AcnooAppColors.kDark3 : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: borderColor,
                            width: isCompleted ? 2 : (isActive ? 2 : 1),
                          ),
                          boxShadow: isActive || isCompleted
                              ? [
                                  BoxShadow(
                                    color: borderColor.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            initiallyExpanded: isExpanded,
                            onExpansionChanged: (expanded) {
                              if (expanded) {
                                _goToStep(index);
                              }
                            },
                            tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            childrenPadding: const EdgeInsets.all(12),
                            trailing: Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: isDark ? Colors.white : AcnooAppColors.kNeutral600,
                            ),
                            title: StepCard(
                              title: _mainSteps[index]['title'] as String,
                              value: _mainSteps[index]['value'] as num,
                              icon: Icon(
                                _mainSteps[index]['icon'] as IconData,
                                size: 28,
                                weight: 700,
                              ),
                              color: _stepColors[index],
                              iconColor: _stepIconColors[index],
                              progress: progress,
                              isActive: isActive,
                              isCompleted: isCompleted,
                              onTap: () => _goToStep(index),
                            ),
                            children: [
                              // فقط برای گروه فعال، استپ فعلی را نشان بده
                              if (isActive) stepWidget,
                              if (isActive) const SizedBox(height: 16),
                              if (isActive) _buildNavigationButtons(isDark),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== دکمه‌های ناوبری ====================
  Widget _buildNavigationButtons(bool isDark) {
    return Consumer<MatchmakingFormProvider>(
      builder: (context, provider, child) {
        final isLastStep = provider.isLastStep;
        final isFirstStep = provider.isFirstStep;
        final canContinue = isLastStep || provider.canGoNext;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (provider.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildErrorTile(provider.errorMessage!, isDark, () {
                  provider.clearError();
                }),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!isFirstStep)
                  OutlinedButton.icon(
                    onPressed: provider.isSubmitting ? null : _previousPage,
                    icon: Icon(Icons.arrow_forward_rounded, color: AcnooAppColors.kPrimary500, size: 18),
                    label: const Text('قبلی', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AcnooAppColors.kPrimary300),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )
                else
                  const SizedBox(width: 80),

                ElevatedButton(
                  onPressed: canContinue
                      ? (provider.isSubmitting
                            ? null
                            : (isLastStep ? () => _submitForm() : _nextPage))
                      : () {
                          // اگر هنوز کامل نشده، فقط خطای validation را نشان بده
                          _provider.validateCurrentStep();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canContinue
                        ? AcnooAppColors.kPrimary500
                        : AcnooAppColors.kNeutral400,
                    foregroundColor: AcnooAppColors.kWhiteColor,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: provider.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AcnooAppColors.kWhiteColor),
                        )
                      : Text(
                          isLastStep ? 'ثبت نهایی' : 'بعدی',
                          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // ==================== دسکتاپ (مثل مرجع) ====================
  Widget _buildDesktopLayout(bool isDark) {
    return Consumer<MatchmakingFormProvider>(
      builder: (context, provider, child) {
        return Column(
          children: [
            StepWizard(
              currentStep: provider.currentMainStep,
              totalSteps: _mainSteps.length,
              stepTitles: _mainSteps.map((s) => s['title'] as String).toList(),
              stepValues: _mainSteps.map((s) => s['value'] as num).toList(),
              stepIcons: _mainSteps
                  .map((s) => Icon(s['icon'] as IconData, size: 28, weight: 700))
                  .toList(),
              stepColors: _stepColors,
              stepIconColors: _stepIconColors,
              onStepTap: _goToStep,
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? AcnooAppColors.kDark2 : AcnooAppColors.kWhiteColor,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withOpacity(0.4) : AcnooAppColors.kNeutral200.withOpacity(0.5),
                      blurRadius: 24,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: _PageLockPhysics(
                          canGoNext: provider.canGoNext,
                        ),
                        onPageChanged: (index) {
                          int remainingSteps = index;
                          for (int i = 0; i < _provider.totalMainSteps; i++) {
                            final stepCount = _provider.mainSteps[i].subStepCount;
                            if (remainingSteps < stepCount) {
                              if (_provider.currentMainStep != i ||
                                  _provider.currentSubStep != remainingSteps) {
                                _provider.goToMainStep(i);
                                _provider.goToSubStep(remainingSteps);
                              }
                              break;
                            }
                            remainingSteps -= stepCount;
                          }
                        },
                        children: _buildSteps().map((step) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                step,
                                const SizedBox(height: 24),
                                _buildNavigationButtons(isDark),
                                const SizedBox(height: 16),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCurrentStep() {
    return _buildSteps()[_provider.absoluteStep];
  }

  List<Widget> _buildSteps() {
    return [
      Step01PersonalInfo(formData: _provider.formData, onChanged: _update),
      Step02Education(formData: _provider.formData, onChanged: _update),
      Step03EmploymentFinance(formData: _provider.formData, onChanged: _update),
      Step04Appearance(formData: _provider.formData, onChanged: _update),
      Step05Religion(formData: _provider.formData, onChanged: _update),
      Step06Health(formData: _provider.formData, onChanged: _update),
      Step07Family(formData: _provider.formData, onChanged: _update),
      Step08MarriageAttitude(formData: _provider.formData, onChanged: _update),
      Step09Hobbies(formData: _provider.formData, onChanged: _update),
      Step10Misc(formData: _provider.formData, onChanged: _update),
      Step11Priorities(formData: _provider.formData, onChanged: _update),
      Step12Priorities(formData: _provider.formData, onChanged: _update),
      Step13Preview(formData: _provider.formData, onSubmit: () => _submitForm()),
    ];
  }

  void _update(MatchmakingFormData d) => _provider.updateFormData(d);

  Future<void> _submitForm() async {
    final success = await _provider.submitForm();
    if (!mounted) return;
    if (success) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? AcnooAppColors.kDark2 : AcnooAppColors.kWhiteColor,
          title: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AcnooAppColors.kSuccess, size: 28),
              const SizedBox(width: 12),
              const Text(
                'تبریک!',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w700,
                  color: AcnooAppColors.kPrimary500,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          content: const Text(
            'فرم شما با موفقیت ثبت شد.\nبه زودی کارشناسان ما با شما تماس خواهند گرفت.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(backgroundColor: AcnooAppColors.kPrimary500),
              child: const Text(
                'باشه',
                style: TextStyle(fontFamily: 'Vazirmatn', color: AcnooAppColors.kWhiteColor),
              ),
            ),
          ],
        ),
      );
    } else if (CommerceErrorHandler.isGateCode(_provider.errorCode)) {
      await _showCaseGate(_provider.errorCode);
    }
  }

  /// سقف «تعداد پروندهٔ تکمیل‌شده» پر است (§57) — خرید این سهمیه کار مرکز است.
  Future<void> _showCaseGate(String code) async {
    if (!mounted) return;
    await showSubscriptionGateDialog(
      context,
      errorCode: code,
      messageOverride: _provider.errorMessage,
      featureKey: 'matchmaking.case_quota',
      featureTitle: 'تکمیل فرم آشناشدن',
      allowPurchaseCta: false,
    );
  }
}

/// وقتی استپ فعلی کامل نباشد، ورق‌زدن به صفحه‌ی بعد را مسدود می‌کند
/// (اما ورق‌زدن به عقب همچنان مجاز است).
class _PageLockPhysics extends ScrollPhysics {
  const _PageLockPhysics({required this.canGoNext, super.parent});

  final bool canGoNext;

  @override
  _PageLockPhysics applyTo(ScrollPhysics? ancestor) {
    return _PageLockPhysics(
      canGoNext: canGoNext,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    // offset مثبت یعنی حرکت به سمت صفحات بعدی؛ اگر استپ کامل نباشد مسدود کن
    if (offset > 0 && !canGoNext) return 0;
    return super.applyPhysicsToUserOffset(position, offset);
  }
}