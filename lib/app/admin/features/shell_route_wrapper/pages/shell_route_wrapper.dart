// lib/app/pages/shell_route_wrapper/shell_route_wrapper.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/curved_footer_host.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_header/mobile_page_header.dart';
import 'package:smart_admin_app/app/widgets/shell_canvas/shell_canvas.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_desktop_layout.dart';
import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/components/_components.dart';

class ShellRouteWrapper extends StatefulWidget {
  const ShellRouteWrapper({super.key, required this.child});

  final Widget child;

  @override
  State<ShellRouteWrapper> createState() => _ShellRouteWrapperState();
}

class _ShellRouteWrapperState extends State<ShellRouteWrapper> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  /// 📌 جعبه‌ی بازگشتِ هدرِ کاستومر. صفحه‌های داخل شل (از طریق
  /// MobilePageScaffold.onBack) این را پر می‌کنند تا فلشِ بالای هدر به‌جای
  /// پیمودن تاریخچه و نشستن روی صفحه‌ی اشتباه، مقصدِ درستِ همان صفحه را برود.
  final ShellHeaderBackController _headerBack = ShellHeaderBackController();

  /// 📏 فاصلهٔ ثابت محتوا از هدر — همان عددِ /dashboard (۱۲). این فاصله
  /// در خودِ شل رزرو می‌شود تا همهٔ صفحه‌ها (ادمین و کاستومر در مرورگر)
  /// دقیقاً یک اندازه از نوار بالا فاصله داشته باشند؛ چون بیرونِ اسکرول‌ویو
  /// هر صفحه است، با اسکرول کردن هم از بین نمی‌رود.
  static const double _kContentTopGap = 12;

  // didUpdateWidget دیگر setState نمی‌زند — child تازه از GoRouter خودش
  // می‌آید و setState اضافه فقط یک فریم لگ روی هر ناوبری شل می‌ساخت.

  bool isLargeSidebarExpanded = true;
  /// آخرین وضعیت compact — برای جمع‌کردن خودکار سایدبار به ریل آیکونی.
  bool? _lastCompactDesktop;
  bool _menusLoaded = false;
  bool _isInitialized = false;
  bool _isReady = false;

  /// دامنه‌ای که آخرین بار واقعاً برایش منو خوانده شد (همان اعدادی که به
  /// `loadMenus`/`loadPermissions` تحویل دادیم، نه چیزی که سرور پس زده).
  ///
  /// ⚠ مقایسهٔ «دامنه عوض شده» باید با همین دو فیلد باشد. نسخهٔ قبل
  /// `sidebarProvider.currentCenterId/currentRegionId` را با CenterProvider
  /// می‌سنجید و آن getterها دو مقدار جعلی می‌دهند:
  ///  - پاسخ نرسیده باشد (خطای شبکه/توکن) → ‎-1‎، در حالی که دامنهٔ جهانیِ
  ///    ادمین `regionId=0` است → نابرابری همیشگی؛
  ///  - سرور دامنهٔ مبهم (-1,-1) را خودش از نقش‌های کاربر استنتاج می‌کند و
  ///    `(-1, 0)` برمی‌گرداند در حالی که کلاینت هنوز در (-1,-1) است.
  /// شل هر build دوباره `_loadSidebarMenus` را می‌انداخت؛ هر بار هم شکستِ
  /// `loadPermissions` با `notifyListeners` روتر را poke می‌کرد → build تازه
  /// → حلقهٔ بی‌پایانِ rebuild + درخواست شبکه. نخِ رابط کاربری ۱۰۰٪ درگیر
  /// می‌ماند و هر لمس روی هر دکمه ANR («hatef isn't responding») می‌ساخت.
  int? _menusScopeCenterId;
  int? _menusScopeRegionId;
  bool _scopeRepairScheduled = false;
  AuthProvider? _authListened;
  int _appliedEpoch = 0;
  bool _epochReady = false;

  @override
  void initState() {
    super.initState();
    _isReady = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeCenterAndMenus(context);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!identical(_authListened, authProvider)) {
      _authListened?.removeListener(_onAuthScopeMaybeReady);
      _authListened = authProvider;
      _authListened!.addListener(_onAuthScopeMaybeReady);
    }
    // ✅ اگر کاربر احراز هویت نشده، به صفحه لاگین برو
    if (!authProvider.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/authentication/signin');
        }
      });
    }
  }

  /// نقش‌ها بعد از لاگین/hydrate در پس‌زمینه می‌رسند — منو و دامنه را
  /// بدون بلاک کردن ورود دوباره بچین.
  void _onAuthScopeMaybeReady() {
    if (!mounted || _scopeRepairScheduled) return;
    final auth = _authListened;
    if (auth == null || (auth.userType == 'customer')) return;
    if (auth.roles.isEmpty && auth.user?.isSuperuser != true) return;

    final center = Provider.of<CenterProvider>(context, listen: false);
    final needsMenus = !_menusLoaded || !_isInitialized;
    final needsScope = center.centerId <= 0 &&
        auth.roles.any(
          (r) =>
              r.centerId > 0 ||
              r.accessibleCenters.isNotEmpty ||
              r.isRegion ||
              r.isGlobal ||
              r.regionId > 0,
        );
    if (!needsMenus && !needsScope) return;

    _scopeRepairScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scopeRepairScheduled = false;
      _isInitialized = false;
      _menusLoaded = false;
      _initializeCenterAndMenus(context);
    });
  }

  void _initializeCenterAndMenus(BuildContext context) {
    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      _initializeCenter(centerProvider, authProvider);
      // اگر نقش کارمند هنوز نرسیده، بعداً دوباره تلاش می‌کنیم
      // (hydrateSessionFromNetwork → loadUserRoles).
      final staffWaitingRoles =
          !(authProvider.userType == 'customer') &&
          authProvider.roles.isEmpty &&
          authProvider.user?.isSuperuser != true;
      if (!staffWaitingRoles) {
        _loadSidebarMenus(context);
        _isInitialized = true;
      }
    } catch (e) {
      debugPrint('Error in _initializeCenterAndMenus: $e');
    }
  }

  void _initializeCenter(
    CenterProvider centerProvider,
    AuthProvider authProvider,
  ) {
    // تعویض به حساب همکار: دامنهٔ متقاضیِ قبلی نباید قفل بماند.
    if (authProvider.consumeForceScopeResolve() && !(authProvider.userType == 'customer')) {
      centerProvider.setCenter(centerId: -1, regionId: -1);
    }

    // متقاضی نقش (RoleModel) ندارد؛ دامنه‌اش از پروفایل خودش می‌آید (منطقهٔ
    // هاتف). همیشه همگام می‌شود تا اگر قبلاً اشتباهاً روی (-1, 0) «بهار نکو /
    // مدیریت کل» نشسته باشد، اصلاح شود.
    if ((authProvider.userType == 'customer')) {
      final c = authProvider.customerCenterId;
      final r = authProvider.customerRegionId;
      if (centerProvider.centerId != c || centerProvider.regionId != r) {
        centerProvider.setCenter(centerId: c, regionId: r);
      }
      return;
    }

    // فقط اگر دامنهٔ واقعی قبلاً انتخاب شده رد شو — (-1,-1) و
    // placeholderِ (-1,0) وقتی نقش‌ها هنوز نرسیده‌اند نباید قفل شوند،
    // وگرنه بعد از loadUserRoles دیگر isCenter اعمال نمی‌شود.
    final hasConcreteScope = centerProvider.centerId > 0 ||
        (centerProvider.centerId == -1 && centerProvider.regionId > 0) ||
        (centerProvider.centerId == -1 &&
            centerProvider.regionId == 0 &&
            authProvider.user?.isSuperuser == true);
    if (hasConcreteScope) {
      return;
    }

    // Restore persisted staff scope (e.g. Taban 46 after browser refresh)
    // before seeding Superuser به «مدیریت کل».
    if (centerProvider.centerId == -1 && centerProvider.regionId == -1) {
      final ac = authProvider.currentCenterId;
      final ar = authProvider.currentRegionId;
      if (ac > 0 || (ac == -1 && ar >= 0)) {
        centerProvider.setCenter(centerId: ac, regionId: ar);
        return;
      }
    }

    if (authProvider.user?.isSuperuser == true) {
      // Seed مدیریت کل only when unset — do not clobber Taban (46) etc.
      if (centerProvider.centerId == -1 && centerProvider.regionId == -1) {
        centerProvider.setCenter(centerId: -1, regionId: 0);
      }
      return;
    }

    if (authProvider.roles.isEmpty) {
      // نقش‌ها بعداً با hydrate می‌آیند؛ دامنه را قفل نکن.
      return;
    }

    // دامنه از اولین نقش با scope معتبر انتخاب می‌شود (اولویت: جهانی ←
    // منطقه ← مرکز). نسخهٔ قبلی فقط تک‌نقش را پوشش می‌داد و کاربر
    // چندنقشی در (-1,-1) گیر می‌کرد و سایدبار خالی می‌شد.
    // اولویت: مرکز (URC) ← منطقه ← جهانی. قبلاً global اول بود و اگر
    // فلگ/پارس اشتباه می‌شد روی (-1,0) می‌ماندیم.
    RoleModel? scopedRole;
    for (final role in authProvider.roles) {
      if (role.centerId > 0 || role.accessibleCenters.isNotEmpty) {
        scopedRole = role;
        break;
      }
      if (scopedRole == null &&
          (role.isRegion || role.regionId > 0 || role.accessibleRegions.isNotEmpty)) {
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
                : (scopedRole.isRegion || scopedRole.isGlobal ? -1 : -1));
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

  void _loadSidebarMenus(BuildContext context) {
    if (_menusLoaded) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );

    final customerScope = (authProvider.userType == 'customer');
    final centerId = customerScope
        ? authProvider.customerCenterId
        : centerProvider.centerId;
    final regionId = customerScope
        ? authProvider.customerRegionId
        : centerProvider.regionId;

    // دامنهٔ همین تلاش ثبت می‌شود (حتی اگر بعداً خطا بخورد) تا شرطِ build
    // در شل به تعادل برسد و همان دامنه دوباره درخواست تازه نسازد.
    _menusScopeCenterId = centerId;
    _menusScopeRegionId = regionId;

    // گارد URL منو به رجیستری منوهای همین دامنه نیاز دارد؛ تا یکی از
    // صفحه‌های ادمین آن را بار نکرده باشد، همین‌جا خوانده می‌شود.
    if (!customerScope) {
      Provider.of<PermissionCacheProvider?>(
        context,
        listen: false,
      )?.loadPermissions(centerId: centerId, regionId: regionId);
    }

    sidebarProvider
        .loadMenus(
          centerId: centerId,
          regionId: regionId,
          customerScope: customerScope,
        )
        .then((_) {
          if (mounted) {
            setState(() {
              _menusLoaded = true;
            });
          }
        })
        .catchError((error) {
          debugPrint('Error loading menus: $error');
          if (mounted) {
            setState(() {
              _menusLoaded = true;
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    // فقط فیلدهای لازم — نه کل AuthProvider؛ وگرنه هر notify شل+صفحه را می‌سازد.
    final isAuthenticated =
        context.select<AuthProvider, bool>((a) => a.isAuthenticated);
    final customerScope =
        context.select<AuthProvider, bool>((a) => (a.userType == 'customer'));
    final customerCenterId =
        context.select<AuthProvider, int>((a) => a.customerCenterId);
    final customerRegionId =
        context.select<AuthProvider, int>((a) => a.customerRegionId);
    final sessionEpoch =
        context.select<AuthProvider, int>((a) => a.sessionEpoch);
    // اولین ساخت، epoch جاری را فقط به خاطر می‌سپارد. تعویض نقش epoch را
    // عوض می‌کند و منو/دامنه باید از نو چیده شود — وگرنه منوی نقش قبلی می‌ماند.
    if (!_epochReady) {
      _epochReady = true;
      _appliedEpoch = sessionEpoch;
    } else if (isAuthenticated && sessionEpoch != _appliedEpoch) {
      _appliedEpoch = sessionEpoch;
      _menusLoaded = false;
      _isInitialized = false;
      _menusScopeCenterId = null;
      _menusScopeRegionId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initializeCenterAndMenus(context);
      });
    }

    // سفید شدن صفحه: SizedBox.shrink در فاصلهٔ ریدایرکت لاگین کل شل را
    // خالی می‌کرد. اسکفلد لودینگ هم‌رنگ بوم نشان بده.
    if (!isAuthenticated) {
      return const Scaffold(
        backgroundColor: ShellCanvas.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isReady) {
      return const Scaffold(
        backgroundColor: ShellCanvas.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // قبلاً largerThan(MD) یعنی فقط ≥۱۲۴۰ سایدبارِ چسبیده می‌دید؛ با زوم
    // مرورگر/DPI بین ۹۰۰ تا ۱۲۳۹ سایدبار غیب می‌شد در حالی که هنوز کروم
    // دسکتاپ بود. ملاک همان آستانهٔ داشبورد است — با بوم ثابت داخلش عرض
    // همیشه ۱۹۲۰ است و این شرط برقرار می‌ماند.
    final bool isLaptop = !appChromeModeOf(context);
    final bool compactDesktop = AdminDesktopLayout.isCompactOf(context);
    // ورود به compact → ریل آیکونی؛ خروج → منوی کامل (کلیک منو باز/بسته می‌کند).
    if (_lastCompactDesktop != compactDesktop) {
      final enteredCompact =
          compactDesktop && (_lastCompactDesktop == false || _lastCompactDesktop == null);
      final leftCompact = !compactDesktop && _lastCompactDesktop == true;
      _lastCompactDesktop = compactDesktop;
      if (enteredCompact || leftCompact) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            if (enteredCompact) isLargeSidebarExpanded = false;
            if (leftCompact) isLargeSidebarExpanded = true;
          });
        });
      }
    }

    // فقط Center + Sidebar — نه Auth کامل. Consumer3(Auth) با هر
    // hydrateSession کل داشبورد را از نو می‌ساخت و حس سفید/لگ می‌داد.
    return Consumer2<CenterProvider, SidebarMenuProvider>(
      builder: (context, centerProvider, sidebarProvider, routedChild) {
        // Heal: sidebar still shows a concrete center (e.g. تابان) while
        // CenterProvider drifted back to مدیریت کل / region-only / unset.
        if (!customerScope &&
            sidebarProvider.currentCenterId > 0 &&
            centerProvider.centerId != sidebarProvider.currentCenterId) {
          final healCid = sidebarProvider.currentCenterId;
          final healRid = sidebarProvider.currentRegionId > 0
              ? sidebarProvider.currentRegionId
              : -1;
          // Only auto-heal when UI scope is unset, region-only, or the
          // sidebar promoted a sole center (never clobber a different
          // concrete center like دل‌آرام 43).
          final shouldHeal = centerProvider.centerId <= 0;
          if (shouldHeal) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final c = Provider.of<CenterProvider>(context, listen: false);
              if (c.centerId <= 0) {
                c.setCenter(centerId: healCid, regionId: healRid);
              }
            });
          }
        }

        // Only (-1,-1) is "unset". Superuser global (-1,0) is intentional —
        // do not treat it as missing center and thrash menu reloads.
        final scopeUnset = centerProvider.centerId == -1 &&
            centerProvider.regionId == -1;
        if (!customerScope && !_scopeRepairScheduled && scopeUnset) {
          final auth = context.read<AuthProvider>();
          final roleWantsCenter = auth.roles.any(
            (r) => r.centerId > 0 || r.accessibleCenters.isNotEmpty,
          );
          if (auth.roles.isNotEmpty && roleWantsCenter) {
            _scopeRepairScheduled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _isInitialized = false;
              _menusLoaded = false;
              _initializeCenterAndMenus(context);
            });
          }
        }

        final scopeCenter =
            customerScope ? customerCenterId : centerProvider.centerId;
        final scopeRegion =
            customerScope ? customerRegionId : centerProvider.regionId;
        if (_menusLoaded &&
            (_menusScopeCenterId != scopeCenter ||
                _menusScopeRegionId != scopeRegion)) {
          _menusLoaded = false;
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              _loadSidebarMenus(context);
            }
          });
        }

        final bool useCustomerAppHeader =
            appChromeModeOf(context) && customerScope;

        // PreferredSize واقعی — روی موبایل در اسلات appBar می‌نشیند تا
        // ژستِ بازکردنِ کشو لبهٔ راست (RTL) روی فلشِ بازگشت نیفتد.
        // باگ: هدر داخل body بود و GestureDetector لبهٔ Drawer ضربه‌های
        // دکمهٔ بک را می‌بلعید («دکمه بک کار نمی‌کند»).
        final PreferredSizeWidget headerBar = useCustomerAppHeader
            ? _buildCustomerAppHeader(context)
            : _buildTopbar(isLaptop);

        // SizedBox.expand اجباری است: بعضی صفحه‌ها (مثل لیست ازدواج) اگر
        // فقط ColoredBox بگیرند و خودشان Scaffold تو در تو داشته باشند،
        // روی وب RenderBox بدون size می‌مانند → صفحه سفید + hit-test می‌ترکد.
        final Widget content = Padding(
          padding: EdgeInsets.only(
            // موبایل (ادمین و مشتری): فاصلهٔ ۱۲ پیکسلی زیر هدر یک نوار خالی می‌ساخت.
            // compact دسکتاپ: فاصلهٔ کمتر برای جا دادن ردیف‌های بیشتر جدول.
            top: appChromeModeOf(context)
                ? 0
                : (compactDesktop ? 6.0 : _kContentTopGap),
          ),
          child: ShellCanvas(
            child: SizedBox.expand(
              child: useCustomerAppHeader
                  ? ShellMobileHeaderScope(
                      controller: _headerBack,
                      child: routedChild!,
                    )
                  : routedChild!,
            ),
          ),
        );

        final Widget contentBlock = MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: content,
        );

        // فوتر فقط روی ۴ ریشهٔ لینک‌شده (داشبورد / پرونده / تقویم)؛
        // بقیهٔ صفحات ادمین بدون فوتر + با فلش بازگشت.
        final Widget? adminFooter =
            adminFooterShowsOn(context)
            ? AdminFooterNav(onMenuTap: () => _toggleSidebar(isLaptop))
            : null;

        // فوتر روی Stack است؛ بدنه تا کف می‌آید (بدون باند خاکستری).
        // فاصلهٔ اسکرول از MediaQuery.padding — صفحات با ListView باید
        // padding پایین را از MediaQuery بخوانند (مثل پرونده‌ها).
        final media = MediaQuery.of(context);
        final double keyboardInset = media.viewInsets.bottom;
        final double adminInset = media.viewPadding.bottom +
            AdminFooterNav.bodyClearance +
            16;
        final Widget clearedContent = adminFooter == null
            ? contentBlock
            : MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(bottom: adminInset),
                ),
                child: contentBlock,
              );

        // دسکتاپ: هدر کنار سایدبار، فقط بالای محتوا (نه تمام‌عرض بالای منو).
        // موبایل: هدر در appBar تا از لایهٔ ژستِ Drawer جدا باشد.
        final Widget laptopBody = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSidebar(!isLargeSidebarExpanded),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  headerBar,
                  Expanded(child: clearedContent),
                ],
              ),
            ),
          ],
        );

        // فقط viewInsets پایین صفر می‌شود — نه وابستگی به کل MediaQuery.of
        // که با هر تیک کیبورد کل شل را rebuild می‌کرد.
        // مقدار واقعی کیبورد در KeyboardOcclusion می‌ماند تا فوتر پنهان شود
        // و با resize پنجره بالای کیبورد نپرد.
        final Widget page = KeyboardOcclusion(
          inset: keyboardInset,
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            // stretch نه start: با start ارتفاع فرزند شل می‌ماند و بعضی
            // صفحه‌ها (مثل جزئیات ازدواج) RenderBox بدون size می‌گیرند و
            // hit-test با «Cannot hit test a render box with no size» می‌ترکد.
            child: isLaptop ? laptopBody : clearedContent,
          ),
        );

        const canvasBg = ShellCanvas.canvas;
        // ادمین موبایل: ژست لبه را خاموش — فلش بازگشت روی همان لبهٔ RTL است
        // و Drawer آن را می‌بلعید. باز کردن منو: تب «منو»ی فوتر، یا از
        // ریشه‌های فوتر؛ در صفحات داخلی اول بازگشت به ریشه.
        final bool adminMobileDrawer = !isLaptop && !customerScope;
        final Widget scaffold = Scaffold(
          key: scaffoldKey,
          backgroundColor: canvasBg,
          resizeToAvoidBottomInset: false,
          appBar: isLaptop ? null : headerBar,
          // روی دسکتاپ سایدبار چسبیده است؛ drawer فقط برای ادمین موبایل.
          // مشتری موبایل: بدون drawer — نه ژست کشیدن از لبه، نه منوی کشویی.
          drawer: adminMobileDrawer ? _buildSidebar(false) : null,
          drawerEnableOpenDragGesture: false,
          body: adminFooter == null
              ? page
              : curvedFooterOverlay(
                  context: context,
                  body: page,
                  footer: adminFooter,
                ),
        );
        return Theme(
          data: Theme.of(context).copyWith(
            scaffoldBackgroundColor: canvasBg,
          ),
          child: customerScope
              ? scaffold
              : CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                        () => openHeaderOmnibar(context),
                    const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                        () => openHeaderOmnibar(context),
                  },
                  child: Focus(
                    autofocus: false,
                    child: scaffold,
                  ),
                ),
        );
      },
      child: widget.child,
    );
  }

  /// یک کار برای همهٔ درِ‌های سایدبار (همبرگر تاپ‌بار، تب «منو» فوتر):
  /// در عرض بالا جمع/بازِ سایدبارِ چسبیده، در عرض موبایل باز کردن دریور.
  void _toggleSidebar(bool isLaptop) {
    if (isLaptop) {
      setState(() => isLargeSidebarExpanded = !isLargeSidebarExpanded);
    } else {
      scaffoldKey.currentState?.openDrawer();
    }
  }

  PreferredSizeWidget _buildTopbar(bool isLaptop) {
    if (isLaptop) scaffoldKey.currentState?.closeDrawer();
    return TopBarWidget(onMenuTap: () => _toggleSidebar(isLaptop));
  }

  /// 📱 هدر کاستومر در اپ نصب‌شده — همان سبک اندرویدِ MobilePageScaffold؛
  /// عنوان از مسیر فعلی (pageHeaderTitleMap / routeBreadcrumbMap) خوانده می‌شود.
  /// خودِ هدر یک AppBar واقعی است و نوار وضعیت را خودش رزرو می‌کند.
  PreferredSizeWidget _buildCustomerAppHeader(BuildContext context) {
    return MobilePageHeader(
      // بازگشت: اگر صفحه‌ی داخل شل مقصدِ خاصی pin کرده (MobilePageScaffold
      // .onBack → کنترلر)، همان اجرا می‌شود؛ وگرنه pop واقعی و در نبودش
      // پیمودن تاریخچه (ناوبری با go مثل منوی پایین).
      onBack: () {
        final pinned = _headerBack.callback;
        if (pinned != null) {
          pinned();
          return;
        }
        customerHeaderBack(context);
      },
    );
  }

  Widget _buildSidebar(bool isExpanded) {
    // جستجو و تغییر مرکز به هدر ادمین منتقل شده‌اند.
    return SidebarMenu(
      onMenuTap: () {
        scaffoldKey.currentState?.closeDrawer();
      },
      iconOnly: isExpanded,
    );
  }

  @override
  void dispose() {
    _authListened?.removeListener(_onAuthScopeMaybeReady);
    _authListened = null;
    super.dispose();
  }
}
