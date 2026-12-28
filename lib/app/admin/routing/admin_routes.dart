import 'package:smart_admin_app/app/admin/features/online_meetings/pages/academic_sessions_workspace.dart';
// Stage2 admin routes — path strings unchanged
import 'package:auth_policy/auth_policy.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/app/pages/pages.dart';
import 'package:smart_admin_app/shared/authentication/pages/session_unlock_view.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_mfa_otp_view.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_password_setup_view.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_password_view.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/user_list_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clients_cases_workspace_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/audit_trail/pages/data_access_log_view.dart';
import 'package:smart_admin_app/app/admin/features/user_insights/pages/user_insights_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/consent/pages/consent_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/documents/pages/documents_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_scheduling_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/workshop_detail_workspace_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_documents_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_members_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_notes_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_parties_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_my_view_responsive.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_detail_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_lock_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_status_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/online_meetings/pages/online_meeting_waiting_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/group_events/pages/group_event_attendance_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/ledger_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/trial_balance_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/settlements_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/invoices_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plans_list_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_plans_list_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules_catalog_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_subscription_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_catalog_shell.dart';
import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_track_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/referrals/pages/referral_inbox_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervised_cases_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_supervision/pages/supervision_feedback_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/reporting/pages/indicators_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/care_plan_editor_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/therapist_homework_list_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/my_homework_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_inbox_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/secure_messaging/pages/secure_messaging_thread_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_instruments_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_administer_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_progress_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_manage_responsive_view.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_public_fill_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_config_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_drafts_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/ai_gateway/pages/ai_gateway_logs_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/support_admin/pages/admin_requests_view.dart';
import 'package:smart_admin_app/app/admin/features/support_admin/pages/graduation_cases_view.dart';
import 'package:smart_admin_app/app/admin/features/support_admin/pages/tickets_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/hr_admin/pages/hr_employees_view.dart';
import 'package:smart_admin_app/app/admin/features/hr_admin/pages/hr_bonuses_view.dart';
import 'package:smart_admin_app/app/admin/features/org_admin/pages/employers_view.dart';
import 'package:smart_admin_app/app/admin/features/org_admin/pages/matching_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/org_admin/pages/scholarships_view.dart';
import 'package:smart_admin_app/app/admin/features/org_admin/pages/social_projects_view.dart';
import 'package:smart_admin_app/app/admin/features/faculty/pages/instructors_bank_view.dart';
import 'package:smart_admin_app/app/admin/features/faculty/pages/faculty_panel_views.dart';
import 'package:smart_admin_app/app/admin/features/org_admin/pages/social_needs_view.dart';
import 'package:smart_admin_app/app/admin/features/shop/pages/shop_products_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/profiles_admin/pages/student_activities_view.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/plans_management_view.dart';
import 'package:smart_admin_app/app/admin/features/program_type/pages/program_type_selector_view.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_management_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_create_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_content_management_view.dart';
import 'package:smart_admin_app/app/admin/features/phdroom_homepage/homepage_editor.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_management_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_exams_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_surveys_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/enrollment_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/order_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/payment_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/question_bank_view.dart';
import 'package:smart_admin_app/app/admin/features/personality_tests/pages/exam/exam_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/personality_tests/pages/exam/exam_result_management_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_responsive_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/meeting_feedback_gate_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/views/case_intro_report_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_features_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflows_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/routes/auth_session_route_pulse.dart';
import 'package:smart_admin_app/shared/routing/route_helpers.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';
import 'package:smart_admin_app/app/routes/app_route_observer.dart';
import 'package:smart_admin_app/app/routes/route_constants.dart';
abstract class AdminAppRoutes {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();

  static GlobalKey<NavigatorState> get navigatorKey => _rootNavigatorKey;
  static GlobalKey<NavigatorState> get shellNavigatorKey => _shellNavigatorKey;

  // مایه‌ی پیام نگهبانِ بازگشتِ سیستمی (SnackBar در انتهای تاریخچه، جایی
  // که Context روتر در دسترس نیست) — به MaterialApp.router داده می‌شود.
  static final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  static const _initialPath = '/authentication/signin';

  /// ساخت تنبل — تا import دایره‌ای/DDC موقع لود کتابخانه `.instance` را
  /// undefined نبیند و URL نامعتبر کل اپ را سفید نکند.
  static GoRouter? _routerConfig;
  static GoRouter get routerConfig => _routerConfig ??= _createRouter();

  static void _ensureAuthPolicyHostBridge(GoRouter router) {
    AuthPolicyHost.navigate ??= (challenge) {
      if (!challenge.needsNavigation) return;
      final path = challenge.routePath;
      if (path.isEmpty) return;
      router.push(
        path,
        extra: AuthPolicyRouteArgs(
          mfaTicket: challenge.mfaTicket ?? '',
          code: challenge.code.wire,
          phoneTail: challenge.phoneTail ?? '',
        ),
      );
    };
  }

  /// DDC گاهی بعد از رفرش سخت، یکی از singletonها را undefined می‌گذارد؛
  /// بدون این محافظ، `*.instance` کل اپ را سفید/اسپینر ابدی می‌کند.
  static Listenable _routerRefreshListenable() {
    final items = <Listenable>[];
    try {
      items.add(MenuGuardPulse.instance);
    } catch (_) {}
    try {
      items.add(DashboardSizePulse.instance);
    } catch (_) {}
    try {
      items.add(AuthSessionRoutePulse.instance);
    } catch (_) {}
    if (items.isEmpty) return ChangeNotifier();
    if (items.length == 1) return items.first;
    return Listenable.merge(items);
  }

  static GoRouter _createRouter() {
    final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: _initialPath,
    observers: [routeObserver],

    // سایدبار و رجیستری منوها بعد از ورود می‌رسند؛ با رسیدنشان روتر دوباره
    // ارزیابی می‌شود تا ورودِ مستقیم با URLِ منوی گرفته‌شده هم گیر کند.
    // ضربانِ عرض هم همین‌جا می‌آید: بزرگ/کوچک شدنِ ویوپورت مشتری باید همان
    // لحظه بین داشبورد و خانهٔ اپ عوضش کند، نه فقط با ناوبری بعدی.
    refreshListenable: _routerRefreshListenable(),
    // go_router ≥17: only one of onException / errorBuilder / errorPageBuilder.
    // Keep onException so unknown routes land on the real /pages/404 route.
    onException: (context, state, router) {
      // بعد از لاگین مسیر نامعتبر (منوی بک‌اند / redirect_url) نباید به ۴۰۴ مرده برسد.
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        if (auth.isAuthenticated && auth.userType != 'customer') {
          router.go('/dashboard');
          return;
        }
      } catch (_) {}
      router.go('/pages/404');
    },
    redirect: (context, state) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      // ✅ پاک کردن token از همه URL ها + نرمال‌سازی اسلش انتهایی.
      // URL های منو از بک‌اند (جانگو) با اسلش انتهایی می‌آیند (مثل /dashboard/)
      // ولی روت‌های فلاتر بدون اسلش تعریف شده‌اند (مثل /dashboard)؛ go_router
      // این دو را یکسان نمی‌گیرد و مسیر بدون تطبیق می‌ماند (URL عوض می‌شود ولی
      // صفحه عوض نمی‌شود). پس اینجا اسلش اضافی انتهای مسیر را حذف می‌کنیم تا
      // مقصد روی همان روتِ درست بنشیند. بقیه query ها حفظ می‌شوند.
      final uri = state.uri;
      final remaining = Map<String, String>.of(uri.queryParameters)
        ..remove('token');
      final hadToken = uri.queryParameters.containsKey('token');
      var normalizedPath = uri.path;
      final needsSlashStrip =
          normalizedPath.length > 1 && normalizedPath.endsWith('/');
      if (needsSlashStrip) {
        normalizedPath = normalizedPath.substring(
          0,
          normalizedPath.length - 1,
        );
      }
      if (hadToken || needsSlashStrip) {
        return Uri(
          path: normalizedPath,
          queryParameters: remaining.isEmpty ? null : remaining,
        ).toString();
      }
      var currentPath = state.fullPath ?? '';
      // fullPath گاهی با query است؛ برای مقایسه مسیر خالص کافی است
      final pathOnly = uri.path;

      // ✅ مسیرهای عمومی که نیازی به احراز هویت ندارن
      const excludedPaths = [
        '/splash',
        '/welcome',
        '/authentication/signin',
        '/authentication/signup',
        '/authentication/session-unlock',
        '/role-selection',
        '/otp-verification',
        '/fallback-login',
        '/auth-policy/mfa',
        '/auth-policy/password',
        '/auth-policy/password-setup',
        '/complete-profile', // ✅ اضافه شد
        '/pages/404',
        '/access-denied',
      ];

      if (authProvider.isLoading) {
        return null;
      }

      // اگر نشست معتبر است ولی روی صفحه ورود مانده → خانه / قفل اثرانگشت
      if (pathOnly == '/authentication/signin' ||
          pathOnly == '/authentication/signup') {
        if (authProvider.isAuthenticated) {
          if (false /* admin app */ && !authProvider.sessionUnlocked) {
            return '/authentication/session-unlock';
          }
          return PendingAuthPath.take() ?? _getHomeRoute(authProvider);
        }
        return null;
      }

      if (pathOnly == '/authentication/session-unlock') {
        if (!authProvider.isAuthenticated) {
          return '/authentication/signin';
        }
        if (authProvider.sessionUnlocked) {
          return PendingAuthPath.take() ?? _getHomeRoute(authProvider);
        }
        return null;
      }

      if (excludedPaths.contains(currentPath) ||
          excludedPaths.contains(pathOnly) ||
          pathOnly.startsWith('/form-builder/public')) {
        return null;
      }

      if (!authProvider.isAuthenticated) {
        // کاربر خارج شده: کش دروازه بی‌اعتبار می‌شود تا ورود بعدی (حتی
        // یک حساب دیگر در کمتر از TTL) وضعیت خودش را تازه از سرور بگیرد.
        // reset را بعد از فریم بزن — notify وسط redirect/build درخت را خراب می‌کند.
        final gate = Provider.of<MeetingGateProvider>(context, listen: false);
        WidgetsBinding.instance.addPostFrameCallback((_) => gate.reset());
        PendingAuthPath.remember(uri);
        return '/authentication/signin';
      }

      // Stage2 admin gate — API login field: user_type (staff|both|customer|pre_auth).
      // مشتریِ خالص نباید وارد اپ ادمین شود.
      if (!authProvider.isPreAuth &&
          pathOnly != '/access-denied' &&
          authProvider.userType == 'customer') {
        return '/access-denied';
      }

      // ✅ اگر کاربر pre_auth هست و توی complete-profile نیست
      if (authProvider.isPreAuth && currentPath != '/complete-profile') {
        return '/complete-profile';
      }

      if (authProvider.needsRoleSelection) {
        return '/role-selection';
      }

      // ✅ اگر کاربر customer هست و توی مسیر اشتباه
      if (false /* admin app */) {
        // ماتریس روتینگ: ملاک تنها عرض صفحه است؛ جادار → /dashboard،
        // باریک (موبایلِ مرورگر و اپ) → صفحهٔ خانهٔ اپ.
        final mayOpenDashboard = customerMayOpenDashboard(
          screenWidth: primaryScreenWidth(),
        );
        if (!mayOpenDashboard && currentPath.startsWith('/dashboard')) {
          return '/customer-dashboard/smart-home';
        }
        // بزرگ شدنِ صفحه هم همان تصمیم را برمی‌گرداند: خانهٔ اپ جایش را به
        // داشبورد می‌دهد. فقط روی مسیر فرود، تا بقیهٔ جریانِ مشتری
        // (پروفایل، همسان‌گزینی، کیف پول…) با کشیدنِ پنجره نیپرد.
        if (mayOpenDashboard &&
            currentPath == '/customer-dashboard/smart-home') {
          return '/dashboard';
        }
        if (customerDeniedStaffPath(pathOnly) ||
            customerDeniedStaffPath(currentPath)) {
          return '/access-denied';
        }
        if (currentPath.startsWith('/accounts') ||
            (currentPath.startsWith('/access') &&
                !currentPath.startsWith('/access-denied')) ||
            currentPath.startsWith('/system') ||
            currentPath.startsWith('/blog') ||
            currentPath.startsWith('/stories')) {
          // باگ ۲۹ — ادمین استوری برای متقاضی نیست.
          return '/customer-dashboard';
        }
      }

      // ✅ اگر کاربر staff هست و توی مسیر مشتری
      if (authProvider.isStaff && currentPath == '/customer-dashboard') {
        return '/dashboard';
      }

      // ✅ دروازه بازخورد جلسه (مشابه اسنپ بعد از سفر):
      // اگر جلسه‌ای برگزار شده و بازخوردش ثبت نشده، کاربر مشتری به هر
      // صفحه‌ای برود، به صفحه ثبت بازخورد هدایت می‌شود تا ثبت کند.
      if (false /* admin app */) {
        final gateProvider = Provider.of<MeetingGateProvider>(
          context,
          listen: false,
        );
        final isGatePath = currentPath == kMeetingFeedbackGatePath;
        // بازگشت از درگاه به صفحهٔ نتیجه/رسید نباید پشت دروازهٔ بازخورد
        // گیر کند؛ state.fullPath شامل query هم هست پس مسیر خالص مقایسه می‌شود.
        final isReceiptPath =
            uri.path == '/customer-dashboard/purchase-receipt-mobile';
        // بررسی از سرور نباید منتظر ورود به صفحهٔ داشبورد بماند: مشتری
        // ممکن است مستقیم روی smart-home یا هر مسیر دیگری فرود بیاید.
        // پس همین‌جا (آتش-و-فراموش) تازه‌اش می‌کنیم؛ با رسیدن پاسخ،
        // Provider نبض MenuGuardPulse را می‌زند و redirect دوباره اجرا می‌شود.
        // روی خودِ مسیر دروازه این کار را نمی‌کنیم تا چرخهٔ بی‌پایان نشود.
        if (!isGatePath) {
          gateProvider.maybeCheck();
        }
        if (gateProvider.hasPending && !isGatePath && !isReceiptPath) {
          return kMeetingFeedbackGatePath;
        }
        if (isGatePath && !gateProvider.hasPending) {
          // اگر بازخورد ثبت شده، اجازه خروج از دروازه
          return customerLanding;
        }
      }

      // متقاضی: همیشه دامنهٔ پروفایل (جانا) را همگام کن — حتی اگر قبلاً
      // اشتباهاً روی مدیریت کل (region=0 / PhdRoom) نشسته باشد.
      // کارمند: فقط وقتی هنوز دامنه‌ای انتخاب نشده.
      // defer: setCenter وسط redirect/build → setState during build و قفل اسپینر.
      if (false /* admin app */ ||
          (centerProvider.centerId == -1 && centerProvider.regionId == -1)) {
        final auth = authProvider;
        final center = centerProvider;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _initializeCenter(auth, center);
        });
      }

      // داشبورد سیستم و گزارش پیشرفته فقط مدیر. نقش‌های عملیاتی با تایپ URL
      // داده نبینند. تا نقش‌ها نرسیده‌اند رد نمی‌کنیم تا مدیر بعد از F5 پرت نشود.
      if (authProvider.isStaff &&
          authProvider.roles.isNotEmpty &&
          pathReservedForManager(uri.path) &&
          !isManagerialStaff(authProvider)) {
        notifyMenuDenied(uri.path);
        return '/dashboard';
      }

      // ✅ وتوی منوی اشتراک: منویی که برای این مرکز/منطقه ثبت نشده باید با
      // تایپ URL هم باز نشود (دیدش در سایدبار نبود، عملیاتش را سرور ۴۰۳ می‌کند).
      final menuDenied = MenuGuard.blockTarget(
        path: uri.path,
        sidebar: Provider.of<SidebarMenuProvider?>(
          context,
          listen: false,
        )?.response,
        registry: Provider.of<PermissionCacheProvider?>(
          context,
          listen: false,
        )?.permissions,
        customerScope: false,
        globalScope: centerProvider.isGlobalScope,
      );
      if (menuDenied != null) {
        // باگ ۲۶ — پرش بی‌صدا به داشبورد دلیل را نمی‌گفت.
        notifyMenuDenied(uri.path);
        return menuDenied;
      }

      return null;
    },
    routes: [// ========== مسیرهای عمومی ==========
GoRoute(
        path: '/splash',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SplashScreen()),
      ),

GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: OnboardingScreen()),
      ),

GoRoute(
        path: '/authentication/signin',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SigninView()),
      ),

GoRoute(
        path: '/authentication/session-unlock',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SessionUnlockView()),
      ),

GoRoute(
        path: '/authentication/signup',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SignupView()),
      ),

GoRoute(
        path: '/form-builder/public/:token',
        pageBuilder: (context, state) => NoTransitionPage(
          child: FormBuilderPublicFillView(
            token: state.pathParameters['token'] ?? '',
            subjectType: state.uri.queryParameters['subject_type'],
            subjectId: state.uri.queryParameters['subject_id'],
          ),
        ),
      ),

// مسیر با اسلش انتهایی غیرمجاز است (assert go_router)؛ اسلش در redirect
// سراسری بالا حذف می‌شود و همان روت بدون اسلش کافی است.
GoRoute(
        path: '/role-selection',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: RoleSelectionView()),
      ),

GoRoute(
        path: '/otp-verification',
        builder: (context, state) {
          final phone = state.extra as String? ?? '';
          return OTPVerificationView(phoneNumber: phone);
        },
      ),

GoRoute(
        path: '/fallback-login',
        builder: (context, state) {
          final phone = state.extra as String? ?? '';
          return FallbackLoginView(initialPhone: phone);
        },
      ),

GoRoute(
        path: '/auth-policy/mfa',
        builder: (context, state) {
          final args = AuthPolicyRouteArgs.fromExtra(state.extra);
          return AuthPolicyMfaOtpView(
            mfaTicket: args.mfaTicket,
            phoneTail: args.phoneTail,
          );
        },
      ),

GoRoute(
        path: '/auth-policy/password',
        builder: (context, state) {
          final args = AuthPolicyRouteArgs.fromExtra(state.extra);
          return AuthPolicyPasswordView(mfaTicket: args.mfaTicket);
        },
      ),

GoRoute(
        path: '/auth-policy/password-setup',
        builder: (context, state) {
          final args = AuthPolicyRouteArgs.fromExtra(state.extra);
          return AuthPolicyPasswordSetupView(mfaTicket: args.mfaTicket);
        },
      ),

// ✅ مسیر جدید: تکمیل اطلاعات (pre_auth)
GoRoute(
        path: '/complete-profile',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: CompleteProfileView()),
      ),

// ✅ دروازه اجباری بازخورد جلسه (مشابه اسنپ بعد از سفر)
GoRoute(
        path: kMeetingFeedbackGatePath,
        pageBuilder: (context, state) {
          final extra = state.extra;
          final meetingId = (extra is Map)
              ? (extra['meetingId'] as num?)?.toInt()
              : null;
          return NoTransitionPage(
            child: MeetingFeedbackGateView(meetingId: meetingId),
          );
        },
      ),

// ✅ مسیر جدید: داشبورد تحلیل همسانگزینی (Main Content فقط)
GoRoute(
        path: '/admin-metrics-dashboard',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: AdminMetricsDashboardView()),
      ),

// ✅ SCREEN 01 موبایل — «ویرایش قالب گواهینامه دوره»
//    (فقط محتوا؛ هدر/فوتر و فاصلهٔ چپ/راست از MobilePageScaffold)
//    extra: {'templateId': int} — مثل نسخهٔ دسکتاپ
GoRoute(
        path: '/customer-dashboard/certificate-designer-mobile',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final templateId = (extra is Map)
              ? (extra['templateId'] as num?)?.toInt()
              : null;
          return NoTransitionPage(
            child: CertificateDesignerMobileView(templateId: templateId),
          );
        },
      ),

// ========== شل اصلی ==========
ShellRoute(
        navigatorKey: _shellNavigatorKey,
        pageBuilder: (context, state, child) {
          return NoTransitionPage(
            key: const ValueKey('shell-wrapper'),
            child: ShellRouteWrapper(child: child),
          );
        },
        routes: [
// ✅ صفحه «قابلیت‌های اشتراک» (بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/subscriptions/features',
            pageBuilder: (context, state) {
              final center =
                  state.uri.queryParameters['catalog'] == 'center';
              return NoTransitionPage(
                child: SubscriptionCatalogShell(
                  initial: center
                      ? SubscriptionCatalogKind.centerPlans
                      : SubscriptionCatalogKind.commerce,
                  workspaceTab: CenterPlansWorkspaceTab.modules,
                  commerce: const SubscriptionFeaturesView(),
                  centerPlans: const CenterPlanModulesCatalogView(),
                ),
              );
            },
          ),

// ✅ صفحه «اشتراک‌ها» (بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/subscriptions/list',
            pageBuilder: (context, state) {
              final center =
                  state.uri.queryParameters['catalog'] == 'center';
              return NoTransitionPage(
                child: SubscriptionCatalogShell(
                  initial: center
                      ? SubscriptionCatalogKind.centerPlans
                      : SubscriptionCatalogKind.commerce,
                  workspaceTab: CenterPlansWorkspaceTab.current,
                  commerce: const SubscriptionsAdminView(),
                  centerPlans: const CenterSubscriptionResponsiveView(),
                ),
              );
            },
          ),

// ✅ صفحه «دسترسی منطقه» — وتوی ماژول‌ها، استخر سهمیه و فضای مراکز
GoRoute(
            path: '/subscriptions/regions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: RegionEntitlementsView()),
          ),

// مدیریت درآمدها — سفارش، پرداخت و تراکنش کیف پول در یک فهرست
GoRoute(
            path: '/revenue/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: RevenueAdminView()),
          ),

// مسیرهای قبلی همان صفحه را با فیلتر منبع باز می‌کنند
GoRoute(
            path: '/orders/admin',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RevenueAdminView(initialKind: 'order'),
            ),
          ),

GoRoute(
            path: '/wallets/transactions',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RevenueAdminView(initialKind: 'wallet'),
            ),
          ),

// پشتیبانی تابان — جدول تیکت‌های ادمین (TicketsAdminView)
GoRoute(
            path: '/support/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TicketsAdminView()),
          ),

// GW3-08 · درخواست‌های اداری (منوی support؛ منوی سطح‌بالای تکراری ساخته نشد)
GoRoute(
            path: '/support/admin-requests',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AdminRequestsView()),
          ),

// GW5-01 · فارغ‌التحصیلی مرحله‌ای (منوی support؛ منوی سطح‌بالای تکراری ساخته نشد)
GoRoute(
            path: '/support/graduation',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: GraduationCasesView()),
          ),

// GW5-04 · HR کارکنان / کارانه (قابلیت جدید؛ منوی موازی قابلیت موجود نیست)
GoRoute(
            path: '/hr/employees',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HrEmployeesView()),
          ),
GoRoute(
            path: '/hr/bonuses',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HrBonusesView()),
          ),

// GW5-07 · N-01 ثبت نیاز سازمانی (نه فید/پیام‌رسان)
GoRoute(
            path: '/org/social-needs',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SocialNeedsView()),
          ),

// GHX-02 · کارفرمایان (Organization موجود؛ تأیید/رد + آگهی‌ها)
GoRoute(
            path: '/org/employers',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: EmployersView()),
          ),

// GHX-04 · پروژه‌های اجتماعی (C-07) زیر گروه سازمان/نیاز اجتماعی
GoRoute(
            path: '/org/social-projects',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SocialProjectsView()),
          ),

// GHX-04 · بورسیه‌ها (C-08) برای uni_expert
GoRoute(
            path: '/org/scholarships',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ScholarshipsView()),
          ),

// GHX-05 · مدیریت تطبیق شغلی (C-09) برای uni_expert
GoRoute(
            path: '/matching/manage',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: MatchingManageView()),
          ),

// GHX-03 · بانک اساتید + پنل مدرس (scoped)
GoRoute(
            path: '/profiles/instructors',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: InstructorsBankView()),
          ),
GoRoute(
            path: '/faculty/courses',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FacultyCoursesView()),
          ),
GoRoute(
            path: '/faculty/schedule',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FacultyScheduleView()),
          ),
GoRoute(
            path: '/faculty/students',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FacultyStudentsView()),
          ),
GoRoute(
            path: '/faculty/grades',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FacultyGradesView()),
          ),
GoRoute(
            path: '/faculty/profile',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FacultyProfileView()),
          ),

// ✅ صفحه «مدیریت تخفیف‌ها» (SCREEN 01 — بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/discounts/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DiscountsAdminView()),
          ),

// ✅ مدیریت نظرات (دوره / خبر / استوری) — تایید/رد با جدول Admin UI Kit
GoRoute(
            path: '/comments/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CommentsAdminView()),
          ),

GoRoute(
            path: '/payments/admin',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RevenueAdminView(initialKind: 'payment'),
            ),
          ),

// ✅ صفحات «استوری‌ها» — مسیرها همان `url` منوی seed شده‌اند
//    (stories/migrations/0002_seed_menus.py)، چون همان کلید دسترسی
//    و مقصد `context.go` سایدبار/داشبورد است.
GoRoute(
            path: '/stories',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: StoriesAdminView()),
          ),

GoRoute(
            path: '/stories/templates',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: StoriesTemplatesAdminView()),
          ),

GoRoute(
            path: '/stories/analytics',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: StoriesAnalyticsAdminView()),
          ),

// ✅ دو درِ «ایجاد استوری» برای سطرهای جدول منو — خودِ ادیتورها با
//    Navigator باز می‌شوند، پس این نشانی‌ها به راه‌انداز می‌رسند.
GoRoute(
            path: '/stories/create-simple',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StoryCreatorRouteView(kind: StoryCreatorKind.simple),
            ),
          ),

GoRoute(
            path: '/stories/create-advanced',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StoryCreatorRouteView(kind: StoryCreatorKind.advanced),
            ),
          ),

// ✅ صفحه «جزئیات سفارش» (SCREEN 03 — بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/orders/admin/detail',
            pageBuilder: (context, state) {
              final extra = state.extra;
              final id = extra is int
                  ? extra
                  : int.tryParse(
                      '${extra ?? state.uri.queryParameters['id'] ?? ''}',
                    );
              return NoTransitionPage(
                child: OrderDetailsAdminView(orderId: id),
              );
            },
          ),

// ✅ فهرست گردونه‌ها (مسیر منوی بک‌اند /wheels/admin)
GoRoute(
            path: '/wheels/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: WheelListView()),
          ),

// ✅ مدیریت یک گردونه
GoRoute(
            path: '/wheels/admin/manage',
            pageBuilder: (context, state) => NoTransitionPage(
              child: WheelManageView(wheelId: state.extra as int?),
            ),
          ),

// ✅ صفحه «نتایج گردونه» (ADMIN PROMPT 17 — بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/wheels/admin/results',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: WheelResultsAdminView()),
          ),

// ✅ صفحه «مدیریت کمپین‌ها» (ADMIN PROMPT 14 — بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/campaigns/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CampaignsAdminView()),
          ),

GoRoute(
            path: '/gamification/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: GamificationOverviewView()),
          ),

GoRoute(
            path: '/rewards/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: RewardsAdminView()),
          ),

GoRoute(
            path: '/games/admin',
            pageBuilder: (context, state) => NoTransitionPage(
              child: GamesAdminView(
                openGameId: int.tryParse(state.uri.queryParameters['gid'] ?? ''),
              ),
            ),
          ),

GoRoute(
            // لینک قدیمی manage → همان فهرست + باز شدن دیالوگ
            path: '/games/admin/manage',
            redirect: (context, state) {
              final gid = state.uri.queryParameters['gid'];
              if (gid != null && gid.isNotEmpty) {
                return '/games/admin?gid=$gid';
              }
              return '/games/admin';
            },
          ),

GoRoute(
            path: '/campaigns/admin/flow',
            pageBuilder: (context, state) => NoTransitionPage(
              child: CampaignFlowBuilderView(
                campaignId: int.tryParse(state.uri.queryParameters['cid'] ?? ''),
              ),
            ),
          ),

// ✅ صفحه «بازگشت وجه» (ADMIN PROMPT 12 — بازسازی تصویر مرجع 1536×1024 — دسکتاپ RTL)
//    داخل شل تا هدر و سایدبار اصلی نمایش داده شود
GoRoute(
            path: '/refunds/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: RefundsAdminView()),
          ),

// ✅ قالب‌های گواهینامه (مسیر مشتری‌داشبورد — همان ویوی ادمین)
GoRoute(
            path: '/customer-dashboard/certificate-templates',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CertificateTemplatesView()),
          ),

// ✅ مدیریت گواهینامه‌ها
GoRoute(
            path: '/customer-dashboard/certificates-management',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CertificatesManagementView()),
          ),

// ✅ داشبورد مشاور
GoRoute(
            path: '/customer-dashboard/moshaver',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ConsultantDashboardView()),
          ),

// ✅ صفحه «ویرایشگر حرفه‌ای طراحی قالب گواهینامه»
//    داخل شل برای نمایش سایدبار و هدر اصلی — فول عرض مثل role_list
//    بر اساس عرض صفحه: موبایل ↔ دسکتاپ (هر دو به templateId وصل‌اند)
GoRoute(
            path: '/customer-dashboard/certificate-designer',
            pageBuilder: (context, state) {
              final extra = state.extra;
              final templateId = (extra is Map)
                  ? (extra['templateId'] as num?)?.toInt()
                  : null;
              return NoTransitionPage(
                child: CertificateDesignerResponsiveView(
                  templateId: templateId,
                ),
              );
            },
          ),

// ✅ صفحه «مدیریت پلن‌های اشتراک» (دسکتاپ RTL)
//    داخل شل برای نمایش سایدبار و هدر اصلی (هم‌تراز با role_list)
GoRoute(
            path: '/subscriptions/plans',
            pageBuilder: (context, state) {
              final center =
                  state.uri.queryParameters['catalog'] == 'center';
              return NoTransitionPage(
                child: SubscriptionCatalogShell(
                  initial: center
                      ? SubscriptionCatalogKind.centerPlans
                      : SubscriptionCatalogKind.commerce,
                  workspaceTab: CenterPlansWorkspaceTab.plans,
                  commerce: const PlansManagementView(),
                  centerPlans: const CenterPlansListResponsiveView(),
                ),
              );
            },
          ),

// ✅ دیالوگ «افزودن بخش به گردونه» — مهاجرت‌یافته: فرم بخش حالا
//    دیالوگِ «مدیریت گردونه» است؛ این route برای بک‌ورد‌کامپتی
//    لینک‌های قدیمی فقط ریدایرکت می‌کند (§63).
GoRoute(
            path: '/wheels/admin/segments',
            redirect: (context, state) => '/wheels/admin',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            ),
          ),

// ✅ تنظیمات مالی/کامرس
GoRoute(
            path: '/commerce/settings',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FinanceSettingsView()),
          ),

// ✅ صفحهٔ «مرکز عملیات کامرس» — صف رسیدگی به خطاها
GoRoute(
            path: '/commerce/ops',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CommerceOperationsView()),
          ),

// ✅ دیالوگ «برنامه ات چیه؟» (دسکتاپ RTL — Modal انتخاب نوع برنامه
//    انتخاب نوع برنامه؛ داخل شل روی Overlay)
GoRoute(
            path: '/customer-dashboard/program-type-selector',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ProgramTypeSelectorView()),
          ),

// ✅ «مدیریت دارایی کاربران» — ادغام کیف‌پول + اشتراک
GoRoute(
            path: '/users/assets',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: UserAssetsAdminView()),
          ),

// ✅ صفحه «کیف پول‌ها» (legacy — منو به /users/assets منتقل شد)
GoRoute(
            path: '/wallets',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: WalletsManagementView()),
          ),

// ✅ صفحه «کیف‌پول من و سازمان» — من/مرکز/منطقه در یک صفحه
//    (url منو: /wallets/scope)
GoRoute(
            path: '/wallets/scope',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: WalletScopeAdminView()),
          ),

// ✅ صفحه «مدیریت اخبار» (Responsive) — داخل شل برای نمایش هدر و سایدبار
GoRoute(
            path: '/blog/management',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: BlogManagementResponsiveView()),
          ),

// 🧱 صفحه مستقل «محتوای ثابت» — پیش‌تر تبی داخل مدیریت اخبار بود؛
//    مسیر == URL منوی بک‌اند (/blog/static-content) تا سایدبار،
//    گارد منو و PermissionCache هر سه از یک رجیستری بخوانند.
GoRoute(
            path: PhdRoomHomepageEditor.menuUrl,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: PhdRoomHomepageEditor()),
          ),
GoRoute(
            path: StaticContentManagementView.menuUrl,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: StaticContentManagementView()),
          ),

// ✅ صفحه «ایجاد/ویرایش خبر» (Responsive: دسکتاپ دوستونه / موبایل RTL)
//    داخل شل تا سایدبار و هدر اصلی نمایش داده شود.
//    با extra postId در حالت ویرایش باز می‌شود.
GoRoute(
            path: '/blog/create',
            pageBuilder: (context, state) {
              final extra = state.extra;
              final postId = (extra is Map
                      ? (extra['postId'] as num?)?.toInt()
                      : null) ??
                  int.tryParse(state.uri.queryParameters['postId'] ?? '');
              return NoTransitionPage(
                child: BlogCreateResponsiveView(postId: postId),
              );
            },
          ),

// 🎓 ایجاد دوره (Responsive: دسکتاپ دوستونه)
//    مسیر == URL منوی بک‌اند (/course/create) — مثل /blog/create
//    با ?courseId= در حالت ویرایش و ?courseTypeId= برای نوع اولیه باز می‌شود.
GoRoute(
            path: '/course/create',
            pageBuilder: (context, state) {
              final qp = state.uri.queryParameters;
              final extra = state.extra;
              int? idFrom(String key) =>
                  int.tryParse(qp[key] ?? '') ??
                  (extra is Map ? (extra[key] as num?)?.toInt() : null);
              final courseTypeKey =
                  qp['courseTypeKey'] ??
                  (extra is Map ? extra['courseTypeKey'] as String? : null);
              final courseId = idFrom('courseId');
              return NoTransitionPage(
                // بدون Key، با عوض شدن ?courseId= state قبلی (کاور/ویدیو)
                // روی دورهٔ بعدی می‌ماند و ویدیوی دورهٔ دیگر دیده می‌شود.
                child: CourseCreateDesktopView(
                  key: ValueKey('course-create-${courseId ?? 'new'}'),
                  courseId: courseId,
                  initialCourseTypeId: idFrom('courseTypeId'),
                  initialCourseTypeKey: courseTypeKey,
                ),
              );
            },
          ),

// 🎓 مدیریت دوره‌ها (Responsive: دسکتاپ/موبایل RTL)
//    مسیر == URL منوی بک‌اند (/course/courses) — مثل /blog/management
GoRoute(
            path: '/course/courses',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CourseManagementResponsiveView()),
          ),

// 🎓 دسته‌بندی دوره‌ها — همان صفحه مدیریت با بازکردن خودکار دیالوگ
//    مسیر == URL منوی بک‌اند (/course/categories)
GoRoute(
            path: '/course/categories',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CourseManagementResponsiveView(
                initialDialog: CourseManagementDialog.categories,
              ),
            ),
          ),

// 🎓 انواع دوره — استاتیک شده؛ مسیر قدیمی به لیست دوره‌ها هدایت می‌شود
GoRoute(
            path: '/course/types',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CourseManagementResponsiveView()),
          ),

// 🎓 برچسب‌های دوره — فعلاً UI مستقل ندارد؛ همان صفحه مدیریت
//    مسیر == URL منوی بک‌اند (/course/tags) تا کلیک منو crash ندهد
GoRoute(
            path: '/course/tags',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CourseManagementResponsiveView()),
          ),

// 🧾 مدیریت سفارش‌های دوره — مسیر == URL منوی بک‌اند (/course/orders)
GoRoute(
            path: '/course/orders',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: OrderManagementDesktopView()),
          ),

// 💳 مدیریت پرداخت‌های دوره — مسیر == URL منوی بک‌اند (/course/payments)
GoRoute(
            path: '/course/payments',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: PaymentManagementDesktopView()),
          ),

// ✅ مدیریت ثبت‌نام‌ها — مسیر == URL منوی بک‌اند (/course/enrollments)
GoRoute(
            path: '/course/enrollments',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: EnrollmentManagementDesktopView(),
            ),
          ),

// 🎓 گواهینامه‌ها — مسیر == URL منوی بک‌اند (/course/certificates)
GoRoute(
            path: '/course/certificates',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CertificatesManagementView()),
          ),

// GHX-05 · بانک سؤال / ساخت آزمون / نظرسنجی آموزشی
GoRoute(
            path: '/course/question-bank',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: QuestionBankView()),
          ),
GoRoute(
            path: '/course/exams',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CourseExamsView()),
          ),
GoRoute(
            path: '/course/surveys',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CourseSurveysView()),
          ),
// 🎓 قالب‌های گواهینامه — مسیر == URL منوی بک‌اند (/course/certificate-templates)
GoRoute(
            path: '/course/certificate-templates',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CertificateTemplatesView()),
          ),

// Landing
GoRoute(
            path: '/',
            redirect: (context, state) {
              return _getHomeRoute(
                Provider.of<AuthProvider>(context, listen: false),
              );
            },
          ),

// ========== Dashboard ==========
GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ECommerceAdminDashboardView(),
            ),
          ),

// لینک قدیمی «داشبورد مدیر» → همان داشبورد اصلی
GoRoute(
            path: '/manager-dashboard',
            redirect: (context, state) => '/dashboard',
          ),

GoRoute(
            path: '/advanced-reports',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const AdvancedReportsDashboardView(),
            ),
          ),

// ========== System Management ==========
// همهٔ این مسیرها یک ویو تب‌محور را نشان می‌دهند؛ key مستقل برای
// هر روت لازم است وگرنه go_router State قبلی را reuse می‌کند و تب
// اولیه (مثلاً اعلان‌ها) هیچ‌وقت عوض نمی‌شود.
GoRoute(
            path: '/system/audit',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/audit'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/dashboard'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/workflow',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/workflow'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/kpi',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/kpi'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/score',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/score'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/notifications',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('/system/notifications'),
              child: SystemManagementView(),
            ),
          ),

GoRoute(
            path: '/system/scheduler',
            pageBuilder: (context, state) {
              final tab = int.tryParse(
                    state.uri.queryParameters['tab'] ?? '1',
                  ) ??
                  1;
              return NoTransitionPage(
                key: const ValueKey('/system/scheduler'),
                child: CalendarSchedulingResponsiveView(
                  initialTab: tab.clamp(0, 4),
                ),
              );
            },
          ),

// ========== Access Control ==========
GoRoute(
            path: '/access/roles',
            pageBuilder: (context, state) {
              final tab = state.uri.queryParameters['tab'];
              final initial = tab == 'security' || tab == 'security-events'
                  ? 1
                  : 0;
              return NoTransitionPage(
                child: AccessControlWorkspaceView(initialTab: initial),
              );
            },
          ),

GoRoute(
            path: '/access/security-events',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AccessControlWorkspaceView(initialTab: 1),
            ),
          ),

// ========== Menus ==========
GoRoute(
            path: '/menus',
            redirect: (context, state) => '/menus/list',
            routes: [
              GoRoute(
                path: 'list',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: MenuListView()),
              ),
            ],
          ),

// ========== Cloud ==========
GoRoute(
            path: '/cloud/regions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: RegionListResponsiveView()),
          ),

GoRoute(
            path: '/cloud/region',
            redirect: (context, state) => '/cloud/regions',
          ),

// ========== Users ==========
GoRoute(
            path: '/accounts',
            redirect: (context, state) => '/accounts/users',
            routes: [
              GoRoute(
                path: 'users',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: UserListView()),
              ),
            ],
          ),

// ========== Audit trail (W0-02) — ممیزی و امنیت ==========
GoRoute(
            path: '/audit-trail/data-access',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DataAccessLogView()),
          ),

GoRoute(
            path: '/user-insights/admin',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: UserInsightsAdminView()),
          ),

// Legacy audit URLs → Access Control security tab (avoid 404).
GoRoute(
            path: '/audit-trail/security-events',
            redirect: (context, state) => '/access/security-events',
          ),

GoRoute(
            path: '/audit/security-events',
            redirect: (context, state) => '/access/security-events',
          ),

// ========== Resources (W1-02) ==========
// Merged into «تقویم، منابع و کارگاه‌ها» (+ centers hub embed).
GoRoute(
            path: '/resources/manage',
            redirect: (context, state) => '/calendar-scheduling?tab=3',
          ),

// ========== Service catalog (W1-03) ==========
// Merged into «تقویم، منابع و کارگاه‌ها» tab خدمات و تعرفه‌ها.
GoRoute(
            path: '/service-catalog/manage',
            redirect: (context, state) => '/calendar-scheduling?tab=2',
          ),

// ========== Consent (W1-04) ==========
GoRoute(
            path: '/consent/manage',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ConsentManageView()),
          ),

// ========== Documents (W1-05) ==========
GoRoute(
            path: '/documents/manage',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DocumentsManageView()),
          ),

// ========== Profiles / unified clients+cases workspace ==========
GoRoute(
            path: '/profiles/student-activities',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: StudentActivitiesView()),
          ),

GoRoute(
            path: '/profiles/clients',
            pageBuilder: (context, state) {
              final clientId = int.tryParse(
                state.uri.queryParameters['clientId'] ?? '',
              );
              final caseId = int.tryParse(
                state.uri.queryParameters['caseId'] ?? '',
              );
              return NoTransitionPage(
                child: ClientsCasesWorkspaceResponsiveView(
                  initialClientId: clientId,
                  initialCaseId: caseId,
                ),
              );
            },
          ),

GoRoute(
            path: '/profiles/clients/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClientsCasesWorkspaceResponsiveView(initialClientId: id),
              );
            },
          ),

// Providers / invitations → calendar studio counselor rail (Taban hub).
GoRoute(
            path: '/profiles/providers',
            redirect: (context, state) => '/calendar-scheduling',
          ),

GoRoute(
            path: '/profiles/invitations',
            redirect: (context, state) => '/calendar-scheduling',
          ),

// ========== Centers (W1-01) — single manage menu ==========
// باریک (<۹۰۰) → نمای اپ؛ جادار → دسکتاپ خلاقانه
GoRoute(
            path: '/centers/manage',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CentersManageResponsiveView()),
          ),

// ========== Center desk (W2-06) ==========
// Merged into unified داشبورد و گزارش‌ها; keep route as redirect.
GoRoute(
            path: '/desk/dashboard',
            redirect: (context, state) => '/reporting/indicators?tab=today',
          ),

GoRoute(
            path: '/desk/reception',
            pageBuilder: (context, state) => NoTransitionPage(
              child: ReceptionDeskResponsiveView(
                initialTab: state.uri.queryParameters['tab'],
              ),
            ),
          ),

// ========== Clinical cases (W3-02 / W3-03) ==========
// List hub merges into «مراجعان و پرونده‌ها»; detail routes stay.
GoRoute(
            path: '/clinical-cases',
            redirect: (context, state) => '/profiles/clients',
          ),

GoRoute(
            path: '/clinical-cases/:id/members',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCaseMembersResponsiveView(caseId: id),
              );
            },
          ),

GoRoute(
            path: '/clinical-cases/:id/notes',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCaseNotesResponsiveView(caseId: id),
              );
            },
          ),

GoRoute(
            path: '/clinical-cases/:id/parties',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCasePartiesResponsiveView(caseId: id),
              );
            },
          ),

GoRoute(
            path: '/clinical-cases/:id/my-view',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCaseMyViewResponsivePage(caseId: id),
              );
            },
          ),

GoRoute(
            path: '/clinical-cases/:id/documents',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCaseDocumentsResponsiveView(caseId: id),
              );
            },
          ),

GoRoute(
            path: '/clinical-cases/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ClinicalCaseDetailResponsiveView(caseId: id),
              );
            },
          ),

// ========== Calendar & scheduling workspace ==========
GoRoute(
            path: '/calendar-scheduling',
            pageBuilder: (context, state) {
              final tab = int.tryParse(
                    state.uri.queryParameters['tab'] ?? '0',
                  ) ??
                  0;
              return NoTransitionPage(
                child: CalendarSchedulingResponsiveView(
                  initialTab: tab.clamp(0, 4),
                ),
              );
            },
          ),

GoRoute(
            path: '/calendar-scheduling/academics',
            pageBuilder: (context, state) {
              final courseId = int.tryParse(state.uri.queryParameters['course_id'] ?? '');
              return NoTransitionPage(
                child: AcademicSessionsWorkspace(courseId: courseId != null && courseId > 0 ? courseId : null),
              );
            },
          ),

GoRoute(
            path: '/calendar-scheduling/workshops/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: WorkshopDetailWorkspaceView(eventId: id),
              );
            },
          ),

// ========== Service sessions (W3-05) ==========
GoRoute(
            path: '/service-sessions',
            redirect: (context, state) => '/calendar-scheduling',
          ),

GoRoute(
            path: '/service-sessions/:id/lock',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ServiceSessionLockResponsiveView(sessionId: id),
              );
            },
          ),

GoRoute(
            path: '/service-sessions/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: ServiceSessionDetailResponsiveView(sessionId: id),
              );
            },
          ),

// Backend menu URL /messaging/admin → secure messaging inbox (no parallel IA).
GoRoute(
            path: '/messaging/admin',
            redirect: (context, state) => '/secure-messaging',
          ),

// GW5-06 · shop publications leaf (trailing slash normalized by router redirect).
GoRoute(
            path: '/shop/products-admin',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ShopProductsAdminView(),
            ),
          ),

// ========== Secure messaging (W4-01) ==========
GoRoute(
            path: '/secure-messaging',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SecureMessagingInboxResponsiveView(),
            ),
          ),

GoRoute(
            path: '/secure-messaging/threads/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: SecureMessagingThreadResponsiveView(threadId: id),
              );
            },
          ),

// ========== Online meetings (W4-02) ==========
GoRoute(
            path: '/online-meetings/academics',
            redirect: (context, state) => '/calendar-scheduling/academics',
          ),
GoRoute(
            path: '/online-meetings/sessions',
            redirect: (context, state) => '/calendar-scheduling/academics',
          ),

GoRoute(
            path: '/online-meetings/join',
            redirect: (context, state) {
              final roomId = int.tryParse(
                    state.uri.queryParameters['room_id'] ?? '',
                  ) ??
                  0;
              if (roomId > 0) return '/online-meetings/$roomId';
              return '/calendar-scheduling';
            },
          ),

GoRoute(
            path: '/online-meetings/:id/waiting',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: OnlineMeetingWaitingResponsiveView(roomId: id),
              );
            },
          ),

GoRoute(
            path: '/online-meetings/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: OnlineMeetingStatusResponsiveView(roomId: id),
              );
            },
          ),

// ========== AI gateway (W5-07) — Taban sidebar leaves ==========
GoRoute(
            path: '/ai-gateway/config',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AiGatewayConfigResponsiveView(),
            ),
          ),

GoRoute(
            path: '/ai-gateway/logs',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AiGatewayLogsResponsiveView(),
            ),
          ),

GoRoute(
            path: '/ai-gateway/drafts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AiGatewayDraftsResponsiveView(),
            ),
          ),

// ========== Group events / workshops (W4-03) ==========
// List merges into «تقویم، منابع و کارگاه‌ها»; detail routes stay.
GoRoute(
            path: '/group-events',
            redirect: (context, state) => '/calendar-scheduling?tab=4',
          ),

GoRoute(
            path: '/group-events/:id/attendance',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: GroupEventAttendanceResponsiveView(eventId: id),
              );
            },
          ),

GoRoute(
            path: '/group-events/:id',
            redirect: (context, state) {
              final id = state.pathParameters['id'] ?? '0';
              return '/calendar-scheduling/workshops/$id';
            },
          ),

// ========== Center support tickets (W4-04) ==========
// Merged into TicketsAdminView for Taban sidebar; keep route alive.
GoRoute(
            path: '/support/center/tickets',
            redirect: (context, state) => '/support/admin',
          ),

// ========== Waitlist (W4-05) — hosted in reception workspace ==========
GoRoute(
            path: '/waitlist',
            redirect: (context, state) => '/desk/reception?tab=waitlist',
          ),

// ========== Accounting (W5-01) ==========
GoRoute(
            path: '/accounting/ledger',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: LedgerResponsiveView(),
            ),
          ),

GoRoute(
            path: '/accounting/trial-balance',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TrialBalanceResponsiveView(),
            ),
          ),

GoRoute(
            path: '/accounting/settlements',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettlementsResponsiveView(),
            ),
          ),

GoRoute(
            path: '/accounting/invoices',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InvoicesResponsiveView(),
            ),
          ),

// ========== Client subscriptions (Taban care plans) ==========
GoRoute(
            path: '/client-subscriptions/plans',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ClientPlansListResponsiveView(),
            ),
          ),

// ========== Center plans (W5-02) — redirect into Subscriptions hub ==========
GoRoute(
            path: '/center-plans',
            redirect: (context, state) =>
                '/subscriptions/plans?catalog=center',
          ),

GoRoute(
            path: '/center-plans/current',
            redirect: (context, state) =>
                '/subscriptions/list?catalog=center',
          ),

// ========== Resource sharing (W5-03) → CentersManageView ==========
GoRoute(
            path: '/resource-sharing/agreements',
            redirect: (context, state) => '/centers/manage',
          ),

GoRoute(
            path: '/resource-sharing/shared-capacity',
            redirect: (context, state) => '/centers/manage',
          ),

// ========== Referrals + clinical supervision (W5-04) ==========
GoRoute(
            path: '/referrals',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReferralTrackResponsiveView(),
            ),
          ),

GoRoute(
            path: '/referrals/inbox',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReferralInboxResponsiveView(),
            ),
          ),

GoRoute(
            path: '/clinical-supervision/cases',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SupervisedCasesResponsiveView(),
            ),
          ),

GoRoute(
            path: '/clinical-supervision/feedback',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SupervisionFeedbackResponsiveView(),
            ),
          ),

// ========== Organizations B2B (W5-05) → مالی، تسویه و سازمان‌ها ==========
GoRoute(
            path: '/organizations',
            redirect: (context, state) => '/accounting/settlements',
          ),

GoRoute(
            path: '/organizations/contracts',
            redirect: (context, state) => '/accounting/settlements',
          ),

GoRoute(
            path: '/organizations/reports',
            redirect: (context, state) => '/accounting/settlements',
          ),

// ========== Reporting (W5-06) · داشبورد و گزارش‌ها ==========
GoRoute(
            path: '/reporting/indicators',
            pageBuilder: (context, state) => NoTransitionPage(
              child: IndicatorsResponsiveView(
                initialTab: state.uri.queryParameters['tab'],
              ),
            ),
          ),

GoRoute(
            path: '/reporting/run',
            redirect: (context, state) => '/reporting/indicators?tab=reports',
          ),

GoRoute(
            path: '/reporting/history',
            redirect: (context, state) => '/reporting/indicators?tab=reports',
          ),

// ========== Care plans & homework (W3-07) ==========
GoRoute(
            path: '/care-plans',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CarePlanEditorResponsiveView(),
            ),
          ),

GoRoute(
            path: '/care-plans/homework',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TherapistHomeworkListResponsiveView(),
            ),
          ),

GoRoute(
            path: '/care-plans/my-homework',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MyHomeworkResponsiveView(),
            ),
          ),

GoRoute(
            path: '/care-plans/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: CarePlanEditorResponsiveView(planId: id),
              );
            },
          ),

// ========== Assessments (W3-06) ==========
GoRoute(
            path: '/assessments/instruments',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AssessmentsInstrumentsResponsiveView(),
            ),
          ),

GoRoute(
            path: '/assessments/administer',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AssessmentsAdministerResponsiveView(),
            ),
          ),

GoRoute(
            path: '/assessments/progress',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AssessmentsProgressResponsiveView(),
            ),
          ),

// ========== Form builder (W1-06) ==========
GoRoute(
            path: '/form-builder/manage',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: FormBuilderManageResponsiveView(),
            ),
          ),

// ========== Screening (W3-01) ==========
GoRoute(
            path: '/screening/triage',
            redirect: (context, state) => '/desk/reception?tab=triage',
          ),

GoRoute(
            path: '/screening/protocols',
            redirect: (context, state) => '/desk/reception?tab=triage',
          ),

// ✅ فهرست پرونده‌های همسان‌گزینی
GoRoute(
            path: '/matchmaking/cases',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const CaseListView(),
            ),
          ),

GoRoute(
            path: '/matchmaking/cases/:id',
            pageBuilder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return NoTransitionPage(
                key: ValueKey('case-$id'),
                child: CaseDetailResponsiveView(caseId: id),
              );
            },
            routes: [
              GoRoute(
                path: 'intro-report',
                pageBuilder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return NoTransitionPage(
                    child: CaseIntroReportView(caseId: id),
                  );
                },
              ),
            ],
          ),

// ✅ فهرست ازدواج‌کرده‌ها
GoRoute(
            path: '/matchmaking/marriages',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const MarriageListView(),
            ),
          ),

// ✅ جزئیات ازدواج
GoRoute(
            path: '/matchmaking/marriages/:id',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                key: state.pageKey,
                child: MarriageDashboardView(marriageId: id),
              );
            },
          ),

GoRoute(
            path: '/matchmaking/workflow-features',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: WorkflowFeaturesAdminView(),
            ),
          ),

GoRoute(
            path: '/matchmaking/workflows',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: WorkflowsAdminView()),
          ),

// ========== Access Control Detail ==========
GoRoute(
            path: '/access/roles/:roleId/edit/access',
            name: 'role_access_detail',
            builder: (context, state) {
              final roleId = int.parse(state.pathParameters['roleId']!);
              return RoleAccessDetailView(roleId: roleId);
            },
          ),

// ========== Tables ==========
GoRoute(
            path: '/tables/basic-table',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: BasicTableView()),
          ),

GoRoute(
            path: '/tables/data-table',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: DataTableView()),
          ),

// ========== Forms ==========
GoRoute(
            path: '/forms/basic-forms',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: BasicFormsView()),
          ),

GoRoute(
            path: '/forms/form-select',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: FormSelectView()),
          ),

GoRoute(
            path: '/forms/form-validation',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: FormValidationView()),
          ),

GoRoute(
            path: '/forms/matchmaking-wizard',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: MatchmakingWizardView()),
          ),

// ========== Personality Tests ==========
// ادمین مثل /wheels/admin* تخت است — نه زیر والد صفحه‌دار؛ وگرنه
// دکمهٔ بازگشت از «مدیریت آزمون» به داشبورد اضافهٔ «آزمون‌های فعال»
// (/personality-tests) می‌افتد به‌جای صفحهٔ قبلی (مثلاً گردونه).
GoRoute(
            path: '/personality-tests/admin/exams',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: ExamManagementDesktopView(),
            ),
          ),

GoRoute(
            path: '/personality-tests/admin/results',
            pageBuilder: (context, state) {
              final examId = int.tryParse(
                state.uri.queryParameters['exam'] ?? '',
              );
              return NoTransitionPage<void>(
                child: ExamResultManagementDesktopView(
                  initialExamId: examId,
                ),
              );
            },
          ),

// ========== Components ==========
GoRoute(
            path: '/components/dragndrop',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: DragAndDropView()),
          ),

// ========== Pages ==========
GoRoute(
            path: '/pages/404',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: NotFoundView()),
          ),

GoRoute(
            path: '/access-denied',
            pageBuilder: (context, state) =>
                const NoTransitionPage<void>(child: AccessDeniedView()),
          )
],
      )],
  );
    _ensureAuthPolicyHostBridge(router);
    return router;
  }

  static String _getHomeRoute(AuthProvider authProvider) {
    if (!authProvider.isAuthenticated) {
      return '/authentication/signin';
    }

    if (false /* admin app */ && !authProvider.sessionUnlocked) {
      return '/authentication/session-unlock';
    }

    // ✅ اگر کاربر pre_auth هست
    if (authProvider.isPreAuth) {
      return '/complete-profile';
    }

    // ✅ اگر کاربر customer هست
    if (false /* admin app */) {
      return customerLanding;
    }

    // ✅ کارمند یا both (قبل از تثبیت نوع حساب) → داشبورد ادمین
    if (authProvider.isStaff || authProvider.isBoth) {
      if (authProvider.needsRoleSelection) {
        return '/role-selection';
      }
      return '/dashboard';
    }

    return '/authentication/signin';
  }

  static void _initializeCenter(
    AuthProvider authProvider,
    CenterProvider centerProvider,
  ) {
    // ✅ متقاضی مرکز انتخاب نمی‌کند؛ دامنه‌اش همان چیزی است که در پروفایلش
    //    نشسته (مثلاً center=-1, region=29 = منطقهٔ «جانا»). قبلاً این‌جا
    //    (-1, 0) قفل می‌شد که همان سنبلهٔ «مدیریت کل / PhdRoom» است.
    if (false /* admin app */) {
      final c = authProvider.customerCenterId;
      final r = authProvider.customerRegionId;
      if (centerProvider.centerId != c || centerProvider.regionId != r) {
        centerProvider.setCenter(centerId: c, regionId: r);
      }
      return;
    }

    if (authProvider.user?.isSuperuser == true) {
      // Only seed global scope when still unset — never wipe an explicit
      // Taban (or other) center the Superuser already selected.
      if (centerProvider.centerId == -1 && centerProvider.regionId == -1) {
        centerProvider.setCenter(centerId: -1, regionId: 0);
      }
      return;
    }

    if (authProvider.roles.isEmpty) {
      // نقش‌ها ممکن است بعد از hydrate برسند؛ (-1,0) قفل نکن.
      return;
    }

    // دامنه از اولین نقش با scope معتبر انتخاب می‌شود (اولویت: جهانی ←
    // منطقه ← مرکز)؛ کاربر چندنقشی نباید در (-1,-1) بماند چون
    // سایدبار با دامنهٔ مبهم خالی برمی‌گردد.
    RoleModel? scopedRole;
    for (final role in authProvider.roles) {
      if (role.centerId > 0 || role.accessibleCenters.isNotEmpty) {
        scopedRole = role;
        break;
      }
      if (scopedRole == null &&
          (role.isRegion ||
              role.regionId > 0 ||
              role.accessibleRegions.isNotEmpty)) {
        scopedRole = role;
      }
      if (scopedRole == null && role.isGlobal) {
        scopedRole = role;
      }
    }

    if (scopedRole != null) {
      final int resolvedCenter = scopedRole.centerId > 0
          ? scopedRole.centerId
          : (scopedRole.accessibleCenters.isNotEmpty
                ? scopedRole.accessibleCenters.first
                : -1);
      final int resolvedRegion;
      if (resolvedCenter > 0) {
        resolvedRegion = scopedRole.regionId > 0 ? scopedRole.regionId : -1;
      } else if (scopedRole.regionId > 0) {
        resolvedRegion = scopedRole.regionId;
      } else if (scopedRole.accessibleRegions.isNotEmpty) {
        resolvedRegion = scopedRole.accessibleRegions.first;
      } else if (scopedRole.isGlobal) {
        resolvedRegion = 0;
      } else {
        resolvedRegion = -1;
      }
      centerProvider.setCenter(
        centerId: resolvedCenter,
        regionId: resolvedRegion,
      );
    }
  }
}
