// Stage2 entrypoint — admin
// Import boundary: admin + shared only (checked by tools/check_boundaries.py).
// lib/main.dart

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderScope, Override;
import 'package:billing/billing.dart';
import 'package:center_desk/center_desk.dart';
import 'package:centers/centers.dart';
import 'package:assessments/assessments.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:service_sessions/service_sessions.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:scheduling/scheduling.dart';
import 'package:booking/booking.dart';
import 'package:care_plans/care_plans.dart';
import 'package:secure_messaging/secure_messaging.dart';
import 'package:online_meetings/online_meetings.dart';
import 'package:ai_gateway/ai_gateway.dart';
import 'package:group_events/group_events.dart';
import 'package:form_builder/form_builder.dart';
import 'package:intake/intake.dart';
import 'package:profiles/profiles.dart';
import 'package:screening/screening.dart';
import 'package:support_center/support_center.dart';
import 'package:waitlist/waitlist.dart';
import 'package:accounting/accounting.dart';
import 'package:center_plans/center_plans.dart';
import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:resource_sharing/resource_sharing.dart';
import 'package:integrations/integrations.dart';
import 'package:referrals/referrals.dart';
import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:smart_admin_app/shared/_host/app/providers/action_checker_host.dart';
import 'package:smart_admin_app/app/providers/accounting_host.dart';
import 'package:smart_admin_app/app/providers/center_plans_host.dart';
import 'package:smart_admin_app/app/providers/client_subscriptions_host.dart';
import 'package:smart_admin_app/app/providers/resource_sharing_host.dart';
import 'package:smart_admin_app/app/providers/integrations_host.dart';
import 'package:organizations/organizations.dart';
import 'package:audit_trail/audit_trail.dart';
import 'package:consent/consent.dart';
import 'package:documents/documents.dart';
import 'package:providers/providers.dart';
import 'package:resources/resources.dart';
import 'package:smart_admin_app/app/providers/organizations_host.dart';
import 'package:smart_admin_app/app/providers/audit_trail_host.dart';
import 'package:smart_admin_app/app/providers/consent_repository_host.dart';
import 'package:smart_admin_app/app/providers/documents_repository_host.dart';
import 'package:smart_admin_app/app/providers/providers_repository_host.dart';
import 'package:smart_admin_app/app/providers/resources_repository_host.dart';
import 'package:reporting/reporting.dart';
import 'package:smart_admin_app/app/providers/reporting_host.dart';
import 'package:smart_admin_app/app/providers/assessments_host.dart';
import 'package:smart_admin_app/shared/_host/app/providers/billing_host.dart';
import 'package:smart_admin_app/app/providers/centers_repository_host.dart';
import 'package:smart_admin_app/app/providers/clinical_cases_host.dart';
import 'package:smart_admin_app/app/providers/service_sessions_host.dart';
import 'package:smart_admin_app/app/providers/service_catalog_host.dart';
import 'package:smart_admin_app/app/providers/scheduling_host.dart';
import 'package:smart_admin_app/app/providers/online_meetings_host.dart';
import 'package:smart_admin_app/app/providers/ai_gateway_host.dart';
import 'package:smart_admin_app/app/providers/group_events_host.dart';
import 'package:smart_admin_app/app/providers/care_plans_host.dart';
import 'package:smart_admin_app/app/providers/secure_messaging_host.dart';
import 'package:smart_admin_app/app/providers/desk_host.dart';
import 'package:smart_admin_app/app/providers/booking_host.dart';
import 'package:smart_admin_app/app/providers/form_builder_repository_host.dart';
import 'package:smart_admin_app/app/providers/intake_repository_host.dart';
import 'package:smart_admin_app/app/providers/profiles_repository_host.dart';
import 'package:smart_admin_app/app/providers/screening_repository_host.dart';
import 'package:smart_admin_app/app/providers/support_center_host.dart';
import 'package:smart_admin_app/app/providers/waitlist_host.dart';
import 'package:smart_admin_app/app/providers/referrals_host.dart';
import 'package:smart_admin_app/app/providers/clinical_supervision_host.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:responsive_grid/responsive_grid.dart';
import 'package:url_strategy/url_strategy.dart';

import 'package:smart_admin_app/app/core/helpers/responsive/desktop_fixed_canvas.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_scope.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/app/core/utils/app_back_guard.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/core/utils/site_access_handoff.dart';
import 'package:smart_admin_app/app/core/utils/strip_site_access_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/system_chrome.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/app/admin/routing/admin_routes.dart';
import 'package:smart_admin_app/shared/_host/generated/l10n.dart';
import 'package:smart_admin_app/app/widgets/activity_detector/activity_detector.dart';
import 'package:smart_admin_app/app/widgets/activity_detector/route_observer_widget.dart';
import 'package:smart_admin_app/app/widgets/app_update/app_update_dialog.dart';
import 'package:smart_admin_app/app/widgets/boot/hatef_boot_gate.dart';
import 'package:smart_admin_app/app/services/session_timeout_manager.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/app/providers/commerce/checkout_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/domestic_push_cursor.dart';
import 'package:smart_admin_app/shared/_host/app/services/local_push_sync_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_notification_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/pushfa_bridge.dart';
import 'package:smart_admin_app/app/core/utils/notification_tap_handler.dart';

Map<String, String> _handoffFragmentParams(Uri uri) {
  final raw = uri.fragment;
  if (raw.isEmpty || !raw.contains('=')) return const {};
  try {
    return Uri.splitQueryString(raw);
  } catch (_) {
    return const {};
  }
}

/// رفتار اسکرول سراسری: صفحهٔ iOS با لرزانه (bounce) خودش است؛ در اندروید/وب
/// باید فیزیک پیش‌فرض (Clamping) جاری شود — خواست کاربر: «هیچ صفحه‌ای تا
/// بی‌نهایت اسکرول نخورد». قبلاً `BouncingScrollPhysics` روی همهٔ بسترها
/// تحمیل می‌شد، پس مثلاً «پرونده من» در اپ نصبی، پایین‌تر از آخرین کارت،
/// با هر کشیدن انگشت بیشتر فضای خالی سفید می‌آورد.
class _AppScrollBehavior extends ScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    switch (getPlatform(context)) {
      case TargetPlatform.iOS:
        return const BouncingScrollPhysics();
      default:
        return super.getScrollPhysics(context);
    }
  }
}

Future<void> main() async {
  setPathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();

  // نوارهای سیستمی نمایشان ولی شفاف از همان اولین فریم (خواست کاربر):
  // نوار وضعیت زیر دوربین سیاه نیست — رنگ هدر/صفحه از زیرش پیدا است
  // و دکمه‌های سه‌تاییِ پایین هم دیده می‌شوند. وب/دسکتاپ بی‌اثر.
  applyAppChrome();

  // [DBG] در ریلیز فریمورک خطاها را بلعیده می‌کند؛ اینجا اجباراً چاپشان می‌کنیم
  FlutterError.onError = (d) {
    // ignore: avoid_print
    print('[DBG] FLUTTER_ERROR: ${d.exception}');
    // ignore: avoid_print
    print('[DBG] FLUTTER_STACK: ${d.stack}');
  };
  PlatformDispatcher.instance.onError = (e, s) {
    // ignore: avoid_print
    print('[DBG] UNCAUGHT: $e');
    return true;
  };

  // هیچ awaitی قبل از runApp نباید بی‌نهایت بماند — اسکلت HTML
  // («در حال آماده‌سازی جانا») تا اولین فریم می‌ماند.
  Future<T?> bootStep<T>(
    String name,
    Future<T> future, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    try {
      return await future.timeout(timeout);
    } catch (e) {
      debugPrint('⚠️ [Boot] $name skipped/failed: $e');
      return null;
    }
  }

  await bootStep('S.load', S.load(const Locale('ar', 'SA')));

  ResponsiveGridBreakpoints.value = ResponsiveGridBreakpoints(
    sm: 576,
    md: 1240,
    lg: double.infinity,
  );

  DialogService().setNavigatorKey(AdminAppRoutes.navigatorKey);

  // تاریخچه‌ی مکان‌نمای مشتری: دکمه‌بازگشت هدر با go (منوی پایین) استک روتر
  // را از دست می‌دهد؛ این شنونده مسیرها را مثل تاریخچه‌ مرورگر نگه می‌دارد.
  CustomerBackHistory.instance.attach(AdminAppRoutes.routerConfig);

  // دکمه‌ی بازگشتِ سیستمیِ موبایل (سه‌دکمه‌ی پایین): تا پایانِ تاریخچه لای
  // صفحات عقب می‌رود؛ آن‌جا پیام «دوباره بزنید تا خارج شوم» و با فشارِ دوم
  // خارج می‌شود — بی‌این، بازگشتِ ریشه مستقیم SystemNavigator.pop می‌زد.
  AppBackButtonGuard.instance.attach(
    AdminAppRoutes.routerConfig,
    messenger: () => AdminAppRoutes.rootScaffoldMessengerKey.currentState,
  );

  // ✅ بازیابی نشست پیش از ساخت روتر. روی وب هر لود/رفرشِ کامل یک ایزولیت
  // تازه است و `_isAuthenticated` پیش‌فرض false می‌ماند؛ بدون این فراخوانی
  // ریدایرکت سراسری (app_routes) هر کلیک ساید‌بار را به /authentication/signin
  // می‌اندازد. اینجا یک‌بار استور را آماده و وضعیت لاگین را از توکن می‌خوانیم.
  await bootStep(
    'StorageService',
    StorageService().ensureInitialized(),
  );

  // توکنِ ورود از سایت عمومی (hatefWeb3) با query یا fragment به فلاتر
  // می‌رسد تا همان نشستِ OTP بدون ورود دوباره در داشبورد ادامه پیدا کند.
  // اگر کاربر دیگری از قبل وارد شده، نشست او عوض نمی‌شود. بعد از خواندن،
  // پارامتر از آدرس حذف می‌شود تا در تاریخچه و Referer نماند.
  if (kIsWeb) {
    try {
      final uri = Uri.base;
      final query = uri.queryParameters;
      final frag = _handoffFragmentParams(uri);
      final access = query['site_access'] ??
          query['access'] ??
          frag['site_access'] ??
          frag['access'];
      if (access != null && access.trim().isNotEmpty) {
        final refresh = query['site_refresh'] ??
            query['refresh'] ??
            frag['site_refresh'] ??
            frag['refresh'];
        final userType = query['site_user_type'] ??
            query['user_type'] ??
            frag['site_user_type'] ??
            frag['user_type'] ??
            'customer';
        final incoming = access.trim();
        final storage = StorageService();
        final existing = await storage.getAccessToken();
        final existingType = await storage.getUserType();
        final accept = shouldAcceptSiteHandoff(
          existingAccess: existing,
          existingUserType: existingType,
          incomingAccess: incoming,
          incomingUserType: userType,
        );
        if (!accept) {
          debugPrint(
            '⚠️ [Boot] site auth handoff ignored; another user is already signed in',
          );
        } else {
          final handoff = storage
              .saveTokens(
                access: incoming,
                refresh: (refresh != null && refresh.trim().isNotEmpty)
                    ? refresh.trim()
                    : null,
                userType: userType,
              )
              .then((_) => storage.saveUserType(userType));
          await bootStep('site auth handoff', handoff);
          debugPrint('✅ [Boot] site auth handoff saved for $userType');
        }
      }
    } catch (e) {
      debugPrint('⚠️ site auth handoff failed: $e');
    }
    try {
      stripSiteAccessFromUrl();
    } catch (e) {
      debugPrint('⚠️ site auth query strip failed: $e');
    }
  }

  // فقط استور — بدون شبکه. قبلاً checkAuthStatus قبل از runApp پروفایل/
  // نقش/پرمیشن را await می‌کرد؛ اگر سرور از ایران نرسید (یا LAN اشتباه)
  // صفحه سفید ۲–۳ دقیقه می‌ماند و با VPN «درمان» می‌شد.
  // Push / FCM — بدون Firebase واقعی no-op امن است
  await bootStep(
    'PushNotificationService',
    PushNotificationService.instance.init(
      onNotificationTap: handleNotificationTapData,
    ),
  );
  PushNotificationService.instance.onPermissionGranted = () async {
    await LocalPushSyncService.instance.syncOnce();
  };

  final authProvider = AuthProvider();
  await bootStep(
    'restoreSessionFromStorage',
    authProvider.restoreSessionFromStorage(),
  );

  // تم برای ادمین و متقاضی، زن و مرد، همان آبی برند است.
  final dynamicThemeProvider = DynamicThemeProvider();
  void applyCustomerGenderTheme() {
    if (!isNativeApp) return;
    if (!authProvider.isAuthenticated) {
      dynamicThemeProvider.resetToDefault();
    }
  }

  authProvider.addListener(applyCustomerGenderTheme);
  applyCustomerGenderTheme();

  final app = ProviderScope(
    overrides: <Override>[
      // Snapshot + epoch: can* providers rebuild after PermissionCache loads.
      hostActionCheckerOverride(),
      profilesRepositoryProvider.overrideWithValue(hostProfilesRepository),
      centersRepositoryProvider.overrideWithValue(hostCentersRepository),
      formBuilderRepositoryProvider.overrideWithValue(hostFormBuilderRepository),
      intakeRepositoryProvider.overrideWithValue(hostIntakeRepository),
      screeningRepositoryProvider.overrideWithValue(hostScreeningRepository),
      httpClientProvider.overrideWithValue(hostBillingDio),
      tenantContextProvider.overrideWith((ref) => hostBillingTenant.value),
      deskRepositoryProvider.overrideWithValue(createHostDeskRepository()),
      receptionRepositoryProvider
          .overrideWithValue(createHostReceptionRepository()),
      clinicalCasesRepositoryProvider
          .overrideWithValue(createHostClinicalCasesRepository()),
      clinicalNotesRepositoryProvider
          .overrideWithValue(createHostClinicalNotesRepository()),
      serviceSessionsRepositoryProvider
          .overrideWithValue(createHostServiceSessionsRepository()),
      serviceCatalogRepositoryProvider
          .overrideWithValue(createHostServiceCatalogRepository()),
      schedulingRepositoryProvider
          .overrideWithValue(createHostSchedulingRepository()),
      bookingRepositoryProvider
          .overrideWithValue(createHostBookingRepository()),
      carePlansRepositoryProvider
          .overrideWithValue(createHostCarePlansRepository()),
      assessmentsRepositoryProvider
          .overrideWithValue(createHostAssessmentsRepository()),
      secureMessagingRepositoryProvider
          .overrideWithValue(createHostSecureMessagingRepository()),
      onlineMeetingsRepositoryProvider
          .overrideWithValue(createHostOnlineMeetingsRepository()),
      aiGatewayRepositoryProvider
          .overrideWithValue(createHostAiGatewayRepository()),
      aiGatewayFeaturesRepositoryProvider
          .overrideWithValue(createHostAiGatewayFeaturesRepository()),
      groupEventsRepositoryProvider
          .overrideWithValue(createHostGroupEventsRepository()),
      supportCenterRepositoryProvider
          .overrideWithValue(createHostSupportCenterRepository()),
      waitlistRepositoryProvider
          .overrideWithValue(createHostWaitlistRepository()),
      accountingRepositoryProvider
          .overrideWithValue(createHostAccountingRepository()),
      centerPlansRepositoryProvider
          .overrideWithValue(createHostCenterPlansRepository()),
      clientSubscriptionsRepositoryProvider.overrideWithValue(
        createHostClientSubscriptionsRepository(),
      ),
      resourceSharingRepositoryProvider
          .overrideWithValue(createHostResourceSharingRepository()),
      integrationsRepositoryProvider
          .overrideWithValue(createHostIntegrationsRepository()),
      referralsRepositoryProvider
          .overrideWithValue(createHostReferralsRepository()),
      clinicalSupervisionRepositoryProvider
          .overrideWithValue(createHostClinicalSupervisionRepository()),
      organizationsRepositoryProvider
          .overrideWithValue(createHostOrganizationsRepository()),
      reportingRepositoryProvider
          .overrideWithValue(createHostReportingRepository()),
      auditTrailRepositoryProvider
          .overrideWithValue(createHostAuditTrailRepository()),
      resourcesRepositoryProvider.overrideWithValue(hostResourcesRepository),
      consentRepositoryProvider.overrideWithValue(hostConsentRepository),
      documentsRepositoryProvider.overrideWithValue(hostDocumentsRepository),
      providerServicesRepositoryProvider
          .overrideWithValue(hostProviderServicesRepository),
    ],

    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppThemeProvider()),
        ChangeNotifierProvider(create: (_) => AppLanguageProvider()),
        ChangeNotifierProvider(create: (_) => authProvider),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => RoleProvider()),
        ChangeNotifierProvider(create: (_) => AppStateProvider()),
        ChangeNotifierProvider(create: (_) => CenterSelectionProvider()),
        ChangeNotifierProvider<PermissionCacheProvider>(
          create: (context) => PermissionCacheProvider(),
        ),
        ChangeNotifierProvider(create: (_) => CaseProvider()),
        ChangeNotifierProvider(create: (_) => SidebarMenuProvider()),
        // نام/لوگوی تب مرورگر و صفحهٔ ورود — از دامنهٔ میزبان یا مرکز/منطقه
        ChangeNotifierProvider<BrandProvider>(
          create: (context) {
            final brand = BrandProvider();
            final center = context.read<CenterProvider>();
            final sidebar = context.read<SidebarMenuProvider>();
            final auth = context.read<AuthProvider>();
            var wasAuthed = auth.isAuthenticated;
            void sync() => brand.syncFromScope(sidebar: sidebar, center: center);
            void onAuth() {
              final now = auth.isAuthenticated;
              if (wasAuthed && !now) {
                // خروج → برند عمومی دامنه (نه نام مرکز قبلی)
                // ignore: discarded_futures
                brand.loadPublicBrand();
              } else if (now) {
                sync();
              }
              wasAuthed = now;
            }
            center.addListener(sync);
            sidebar.addListener(sync);
            auth.addListener(onAuth);
            // قبل از لاگین: resolve با host / ?center_id=&region_id=
            // ignore: discarded_futures
            brand.loadPublicBrand();
            return brand;
          },
        ),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => RoleMenuAccessProvider()),
        ChangeNotifierProvider(create: (_) => dynamicThemeProvider),
        ChangeNotifierProvider(create: (_) => SystemCoreProvider()),
        ChangeNotifierProvider(create: (_) => MeetingGateProvider()),
        // داشبورد اصلی — context + بارگذاری تنبل هر ویت (اجازه/دامنه سمت سرور)
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()..restore()),
        // محتوای ثابت — روی همان API/Service بلاگ (نه CMS موازی)
        ChangeNotifierProvider<StaticContentProvider>(
          create: (context) {
            final center = context.read<CenterProvider>();
            final auth = context.read<AuthProvider>();
            final content = StaticContentProvider();
            // متقاضی باید محتوای مرکز/منطقهٔ خودش را ببیند (از لاگین یا انتخاب
            // مرکز)، و کارمند محدودهٔ جاری پنل را. بدون انتخاب → سراسری.
            // قاعده یکی است با صفحات (pickStaticScope) تا دامنه دوشاخه نشود.
            void syncScope() {
              final scope = pickStaticScope(
                customerScope: false,
                customerCenterId: auth.customerCenterId,
                customerRegionId: auth.customerRegionId,
                sessionCenterId: center.centerId,
                sessionRegionId: center.regionId,
              );
              content.setScope(
                centerId: scope.centerId,
                regionId: scope.regionId,
              );
            }

            syncScope();
            center.addListener(syncScope);
            auth.addListener(syncScope);
            return content;
          },
        ),
        // Commerce — مشتری (View → Provider → Service → Backend)
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (_) => PlansProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => OrdersProvider()),
        ChangeNotifierProvider(create: (_) => CampaignsProvider()),
        ChangeNotifierProvider(create: (_) => MyCouponsProvider()),
        ChangeNotifierProvider(create: (_) => CampaignShowcaseProvider()),
        ChangeNotifierProvider(create: (_) => ChallengeProvider()),
        ChangeNotifierProvider(create: (_) => WheelProvider()),
        ChangeNotifierProvider(create: (_) => GamesProvider()),
        ChangeNotifierProvider(create: (_) => CheckoutProvider()),
      ],
      child: const HatefBootGate(child: AdminRootApp()),
    ),
  );
  runApp(app);
  // بعد از اولین فریم: پروفایل/نقش از شبکه (بدون بلاک کردن UI)
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(authProvider.hydrateSessionFromNetwork());
  });
}

class AdminRootApp extends StatefulWidget {
  const AdminRootApp({super.key});

  @override
  State<AdminRootApp> createState() => _AdminRootAppState();
}

class _AdminRootAppState extends State<AdminRootApp> with WidgetsBindingObserver {
  /// کش تم — buildDynamicTheme سنگین است؛ نباید با هر rebuild (مثلاً تغییر
  /// ارتفاع ویوپورت هنگام اسکرول موبایل وب) از نو ساخته شود.
  ThemeData? _cachedTheme;
  Color? _cachedPrimary;
  bool? _cachedDark;
  bool? _cachedMobileWhite;
  int? _lastCenterId;
  int? _lastRegionId;
  bool _isLoadingData = false;
  bool _scopeListenersAttached = false;

  CenterProvider? _centerProvider;
  AuthProvider? _authProvider;

  bool _pushBootstrapped = false;
  bool _pushAuthHooked = false;
  bool _wasAuthenticatedForPush = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrapPush());
  }

  Future<void> _bootstrapPush() async {
    if (_pushBootstrapped || !mounted) return;
    _pushBootstrapped = true;
    try {
      // کلیک پوشفا → مسیر داخل‌اپ (نه وب‌سایت)
      PushfaBridge.listenRoutes(handleNotificationDeepLink);
      final pendingPushfa = await PushfaBridge.consumePendingRoute();
      if (pendingPushfa != null && pendingPushfa.isNotEmpty) {
        handleNotificationDeepLink(pendingPushfa);
      }

      final initial =
          await PushNotificationService.instance.consumeInitialMessage();
      if (initial != null && initial.isNotEmpty) {
        final rawId = initial['notification_id'];
        final nid = rawId is int ? rawId : int.tryParse('$rawId');
        if (nid != null && nid > 0) {
          unawaited(advanceDomesticPushCursor(nid));
        }
        handleNotificationTapData(initial);
      }
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      _hookPushOnAuth(auth);
      if (auth.isAuthenticated) {
        await _runPushRegistration(auth);
      }
    } catch (e) {
      debugPrint('[Push] bootstrap skipped: $e');
    }
  }

  void _hookPushOnAuth(AuthProvider auth) {
    if (_pushAuthHooked) return;
    _pushAuthHooked = true;
    _wasAuthenticatedForPush = auth.isAuthenticated;
    auth.addListener(() {
      final now = auth.isAuthenticated;
      if (now && !_wasAuthenticatedForPush) {
        unawaited(_runPushRegistration(auth));
      }
      if (!now) {
        _wasAuthenticatedForPush = false;
      } else {
        _wasAuthenticatedForPush = true;
      }
    });
  }

  Future<void> _runPushRegistration(AuthProvider auth) async {
    if (!mounted || !auth.isAuthenticated) return;
    try {
      await auth.syncPushRegistration();
      if (mounted) {
        await PushNotificationService.instance
            .ensurePermissionWithRationale(context);
        // بعد از مجوز، دوباره FCM را ثبت کن (Android 13+).
        await auth.syncPushRegistration();
      }
    } catch (e) {
      debugPrint('[Push] register after auth failed: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(LocalPushSyncService.instance.onAppResumed());
    }
  }

  @override
  void dispose() {
    _detachScopeListeners();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachScopeListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkAndLoadData(context);
    });
  }

  void _attachScopeListeners() {
    final center = Provider.of<CenterProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (_scopeListenersAttached &&
        identical(_centerProvider, center) &&
        identical(_authProvider, auth)) {
      return;
    }
    _detachScopeListeners();
    _centerProvider = center;
    _authProvider = auth;
    center.addListener(_onScopeChanged);
    auth.addListener(_onScopeChanged);
    _scopeListenersAttached = true;
  }

  void _detachScopeListeners() {
    _centerProvider?.removeListener(_onScopeChanged);
    _authProvider?.removeListener(_onScopeChanged);
    _centerProvider = null;
    _authProvider = null;
    _scopeListenersAttached = false;
  }

  /// تغییر دامنه فقط داده را بارگذاری می‌کند — MaterialApp را rebuild نمی‌کند.
  /// قبلاً Consumer2 دور MaterialApp.router بود و هر notify احراز هویت کل
  /// درخت اپ (و GoRouter) را از نو می‌ساخت → لگ سراسری روی همهٔ صفحات.
  void _onScopeChanged() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkAndLoadData(context);
    });
  }

  void _checkAndLoadData(BuildContext context) {
    if (_isLoadingData) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    int centerId = centerProvider.centerId;
    int regionId = centerProvider.regionId;

    // متقاضی: دامنه از پروفایل (جانا). کارمند: اگر Center هنوز خالی است از
    // current*؛ هرگز region=0 پیش‌فرضِ کهنهٔ AuthProvider را برای متقاضی نگیر.
    if (false /* admin app */) {
      centerId = authProvider.customerCenterId;
      regionId = authProvider.customerRegionId;
      if (regionId <= 0 && centerId <= 0) {
        debugPrint('⏳ Waiting for customer Jana scope from AuthProvider...');
        return;
      }
    } else if (centerId == -1 && regionId == -1) {
      centerId = authProvider.currentCenterId;
      regionId = authProvider.currentRegionId;
      if (centerId == -1 && regionId == -1) {
        debugPrint('⏳ Waiting for centerId from AuthProvider...');
        return;
      }
    }

    _loadData(context, centerId, regionId);
  }

  void _loadData(BuildContext context, int centerId, int regionId) {
    if (_isLoadingData) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // ✅ متقاضی (customer) نباید داده‌های ادمین (سایدبار/پرمیشن) را بارگذاری کند
    if (false /* admin app */) {
      _lastCenterId = centerId;
      _lastRegionId = regionId;
      debugPrint('👤 Customer detected, skipping staff data load');
      return;
    }

    if (_lastCenterId == centerId && _lastRegionId == regionId) {
      debugPrint('🟡 Same center/region, skipping load');
      return;
    }

    _isLoadingData = true;
    _lastCenterId = centerId;
    _lastRegionId = regionId;

    debugPrint('🔄 Loading data for centerId=$centerId, regionId=$regionId');

    // ✅ بارگذاری Permissions
    final permissionProvider = Provider.of<PermissionCacheProvider>(
      context,
      listen: false,
    );
    permissionProvider
        .loadPermissions(
          centerId: centerId,
          regionId: regionId,
          forceRefresh: true,
        )
        .then((success) {
          if (success) {
            debugPrint('✅ Permissions loaded for centerId: $centerId');
          } else {
            debugPrint('⚠️ Failed to load permissions');
          }
          _isLoadingData = false;
        });

    // ✅ بارگذاری منوهای سایدبار
    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(centerId: centerId, regionId: regionId).then((_) {
      debugPrint('✅ Sidebar menus loaded for centerId: $centerId');
    });
  }

  @override
  Widget build(BuildContext context) {
    // تم + برند (عنوان تب) — Auth/Center دیگر MaterialApp را از نو نمی‌سازند.
    return Consumer3<AppThemeProvider, DynamicThemeProvider, BrandProvider>(
      builder: (context, appTheme, dynamicTheme, brand, child) {
        // فقط عرض — نه size کامل — تا قد ویوپورت تم را نسازد.
        final mobileWhiteBg = !dynamicTheme.isDarkTheme &&
            MediaQuery.widthOf(context) < kDashboardMinWidth;
        final primary = dynamicTheme.primaryColor;
        final isDark = dynamicTheme.isDarkTheme;
        if (_cachedTheme == null ||
            _cachedPrimary != primary ||
            _cachedDark != isDark ||
            _cachedMobileWhite != mobileWhiteBg) {
          AcnooAppTheme.setFontFamily('ar');
          _cachedPrimary = primary;
          _cachedDark = isDark;
          _cachedMobileWhite = mobileWhiteBg;
          _cachedTheme = AcnooAppTheme.buildDynamicTheme(
            primaryColor: primary,
            isDark: isDark,
            mobileWhiteBg: mobileWhiteBg,
          );
        }
        final themeData = _cachedTheme!;

        // 🖥 بوم ثابتِ دسکتاپ: چیدمان همیشه روی عرضِ مرجع (۱۹۲۰px) چیده
        // می‌شود و فقط مقیاس می‌گیرد — خواست کاربر: «اندازهٔ صفحهٔ کاربر
        // (کوچک‌تر/بزرگ‌تر از من) نباید چیدمان دسکتاپ را به هم بریزد».
        // ⚠️ جای این لایه «داخل» MaterialApp.builder است، نه بالای
        // MaterialApp: توزیعِ رویدادِ اشاره‌گر از RenderViewِ همان View
        // شروع می‌شود؛ مقیاسِ بیرونِ View فقط نقاشی را کوچک می‌کند و
        // مختصاتِ کلیک را معکوس نمی‌کند.
        return MaterialApp.router(
          title: brand.browserTitle,
          debugShowCheckedModeBanner: false,
          routerConfig: AdminAppRoutes.routerConfig,
          scaffoldMessengerKey: AdminAppRoutes.rootScaffoldMessengerKey,
          theme: themeData,
          darkTheme: themeData,
          themeMode: dynamicTheme.themeMode,
          // جانا فارسی است؛ ar_SA باعث نشت برچسب‌های عربی Material
          // (رفض / قائمة تنقل / مربع حوار) در منو و دیالوگ‌ها می‌شد.
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [
            Locale('fa', 'IR'),
            Locale('en'),
            Locale('ar', 'SA'),
          ],
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          builder: (context, child) {
            return DesktopFixedCanvas(
              child: rf.ResponsiveBreakpoints.builder(
                breakpoints: [
                  rf.Breakpoint(
                    start: BreakpointName.XS.start,
                    end: BreakpointName.XS.end,
                    name: BreakpointName.XS.name,
                  ),
                  rf.Breakpoint(
                    start: BreakpointName.SM.start,
                    end: BreakpointName.SM.end,
                    name: BreakpointName.SM.name,
                  ),
                  rf.Breakpoint(
                    start: BreakpointName.MD.start,
                    end: BreakpointName.MD.end,
                    name: BreakpointName.MD.name,
                  ),
                  rf.Breakpoint(
                    start: BreakpointName.LG.start,
                    end: BreakpointName.LG.end,
                    name: BreakpointName.LG.name,
                  ),
                  rf.Breakpoint(
                    start: BreakpointName.XL.start,
                    end: BreakpointName.XL.end,
                    name: BreakpointName.XL.name,
                  ),
                ],
                child: ScaffoldMessenger(
                  child: ActivityDetector(
                    debugMode: false,
                    child: RouteObserverWidget(
                      child: ScrollConfiguration(
                        behavior: const _AppScrollBehavior(),
                        child: AppUpdateBootstrap(child: child!),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
