import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/center_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';
import 'package:smart_admin_app/shared/center_desk/desk_persona.dart';

/// Taban unified center (do not hard-code for Delaram / Hatef centers).
const int kTabanCenterId = 46;
const int kTabanRegionId = 34;

const String kCustomerOnlyAdminBlockedMessage =
    'این حساب فقط برای متقاضی است و به پنل مدیریت دسترسی ندارد.';

const String kStaffOnlyOnCustomerAppMessage =
    'این حساب مربوط به پنل مدیریت است و در اپ متقاضیان قابل استفاده نیست.';

/// نتیجهٔ هدایت پس از لاگین — روی وب ممکن است انتخاب حساب لازم باشد.
enum PostLoginAction { navigated, needsAccountPicker, blocked }

class StaffLandingDecision {
  const StaffLandingDecision._({
    required this.route,
    this.blockedMessage,
    this.centerId,
    this.regionId,
  });

  final String? route;
  final String? blockedMessage;
  final int? centerId;
  final int? regionId;

  bool get isBlocked => blockedMessage != null && blockedMessage!.isNotEmpty;

  factory StaffLandingDecision.blocked(String message) =>
      StaffLandingDecision._(route: null, blockedMessage: message);

  factory StaffLandingDecision.go(
    String route, {
    int? centerId,
    int? regionId,
  }) =>
      StaffLandingDecision._(
        route: route,
        centerId: centerId,
        regionId: regionId,
      );
}

/// Decide post-login staff landing after roles are loaded.
StaffLandingDecision decideStaffLanding(AuthProvider auth) {
  if ((auth.userType == 'customer') && !auth.isStaff) {
    return StaffLandingDecision.blocked(kCustomerOnlyAdminBlockedMessage);
  }

  final roles = auth.roles;
  if (roles.isEmpty) {
    // Staff JWT without role rows — keep Hatef-safe dashboard fallback.
    return StaffLandingDecision.go('/dashboard');
  }

  final centerIds = <int>{};
  for (final role in roles) {
    if (role.centerId > 0) centerIds.add(role.centerId);
    for (final c in role.accessibleCenters) {
      if (c > 0) centerIds.add(c);
    }
  }

  final multiCenter = centerIds.length > 1;
  final multiRole = roles.length > 1;
  if (multiCenter || multiRole) {
    auth.markNeedsRoleSelection(true);
    return StaffLandingDecision.go('/role-selection');
  }

  final role = roles.first;

  // مدیریت کل (center=-1, region=0) — قبلاً region به -1 می‌افتاد و scope ست نمی‌شد.
  if (role.isGlobal) {
    auth.updateContext(centerId: -1, regionId: 0);
    auth.markNeedsRoleSelection(false);
    return StaffLandingDecision.go(
      '/dashboard',
      centerId: -1,
      regionId: 0,
    );
  }

  var centerId = role.centerId > 0 ? role.centerId : auth.currentCenterId;
  var regionId = role.regionId;

  if (centerId == kTabanCenterId) {
    centerId = kTabanCenterId;
    regionId = kTabanRegionId;
  } else if (regionId <= 0 && role.regionId > 0) {
    regionId = role.regionId;
  } else if (regionId <= 0) {
    regionId = -1;
  }

  // GHX-FIX1: persist institute/region-only scope (center=-1, region>0).
  if (centerId > 0 || (centerId == -1 && regionId > 0)) {
    auth.updateContext(centerId: centerId, regionId: regionId);
  }
  auth.markNeedsRoleSelection(false);

  final home = _roleHomeFor(role, centerId: centerId);
  final isInstitute = centerId == -1 && regionId > 0;
  return StaffLandingDecision.go(
    home,
    centerId: (centerId > 0 || isInstitute) ? centerId : null,
    regionId: (centerId > 0 || isInstitute) ? regionId : null,
  );
}

String _roleHomeFor(RoleModel role, {required int centerId}) {
  if (centerId != kTabanCenterId) {
    return '/dashboard';
  }
  final persona = resolveDeskPersona([role]);
  switch (persona) {
    case DeskPersona.receptionist:
      return '/desk/reception';
    case DeskPersona.counselor:
      return '/calendar-scheduling';
    case DeskPersona.manager:
      return '/dashboard';
  }
}

/// Apply center scope + menus, then navigate (or show block toast).
Future<void> navigateStaffLanding(
  BuildContext context,
  StaffLandingDecision decision,
) async {
  if (!context.mounted) return;

  if (decision.isBlocked) {
    ToastService().showErrorGlobal(decision.blockedMessage!);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout(wipeBiometric: false);
    return;
  }

  final route = decision.route ?? '/dashboard';
  final centerId = decision.centerId;
  final regionId = decision.regionId;
  final isGlobal = centerId == -1 && regionId == 0;
  final isInstitute = centerId == -1 && regionId != null && regionId > 0;

  if (centerId != null &&
      regionId != null &&
      route != '/role-selection' &&
      (centerId > 0 || isGlobal || isInstitute)) {
    try {
      final centerService = CenterService();
      final result = await centerService.setCenter(
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success'] == true && context.mounted) {
        final cid = result['center_id'] as int? ?? centerId;
        final rid = result['region_id'] as int? ?? regionId;
        Provider.of<CenterProvider>(context, listen: false).setCenter(
          centerId: cid,
          regionId: rid,
          token: result['token'],
        );
        try {
          await Provider.of<SidebarMenuProvider>(context, listen: false)
              .loadMenus(
            centerId: cid,
            regionId: rid,
            customerScope: false,
            force: true,
          );
        } catch (_) {}
      }
    } catch (_) {}
  }

  if (!context.mounted) return;
  context.go(route);
}

/// After successful staff OTP / fallback / MFA — load roles then land.
Future<void> completeStaffLoginNavigation(BuildContext context) async {
  final auth = Provider.of<AuthProvider>(context, listen: false);
  if ((auth.userType == 'customer') && !auth.isStaff) {
    await navigateStaffLanding(
      context,
      StaffLandingDecision.blocked(kCustomerOnlyAdminBlockedMessage),
    );
    return;
  }
  // اپ ادمین مسیر مشتری (smart-home) ندارد — هرگز customerLanding نرو.
  if (!auth.isStaff && !auth.isBoth) {
    await navigateStaffLanding(
      context,
      StaffLandingDecision.blocked(kCustomerOnlyAdminBlockedMessage),
    );
    return;
  }
  if (auth.isBoth) {
    final ok = await auth.selectAccount('staff');
    if (!context.mounted) return;
    if (!ok) {
      if (auth.authPolicyPending) return;
      await navigateStaffLanding(
        context,
        StaffLandingDecision.blocked(
          (auth.errorMessage?.trim().isNotEmpty ?? false)
              ? auth.errorMessage!
              : 'خطا در انتخاب حساب مدیریت',
        ),
      );
      return;
    }
  }
  await auth.loadUserRoles();
  if (!context.mounted) return;
  final decision = decideStaffLanding(auth);
  await navigateStaffLanding(context, decision);
}

/// هدایت پس از ورود موفق با توجه به سکو و گونهٔ اپ:
/// - اپ نصبی جانا → فقط متقاضی
/// - اپ نصبی ادمین → فقط کارمند
/// - وب → هر دو؛ اگر both بود انتخاب حساب لازم است
Future<PostLoginAction> completePostLoginNavigation(
  BuildContext context, {
  required LoginShellVariant variant,
}) async {
  final auth = Provider.of<AuthProvider>(context, listen: false);
  final native = isNativeApp;
  final customerApp = variant == LoginShellVariant.hatef;
  final staffApp = variant == LoginShellVariant.admin;

  if (native && customerApp) {
    if (auth.isBoth) {
      final ok = await auth.selectAccount('customer');
      if (!context.mounted) return PostLoginAction.blocked;
      if (!ok) {
        if (auth.authPolicyPending) return PostLoginAction.navigated;
        ToastService().showErrorGlobal(
          (auth.errorMessage?.trim().isNotEmpty ?? false)
              ? auth.errorMessage!
              : 'خطا در انتخاب حساب متقاضی',
        );
        return PostLoginAction.blocked;
      }
      context.go(customerLanding);
      return PostLoginAction.navigated;
    }
    if (auth.isStaff) {
      ToastService().showErrorGlobal(kStaffOnlyOnCustomerAppMessage);
      await auth.logout(wipeBiometric: false);
      return PostLoginAction.blocked;
    }
    if (auth.userType == 'customer' && context.mounted) {
      context.go(customerLanding);
      return PostLoginAction.navigated;
    }
    return PostLoginAction.blocked;
  }

  if (native && staffApp) {
    if (auth.isBoth) {
      final ok = await auth.selectAccount('staff');
      if (!context.mounted) return PostLoginAction.blocked;
      if (!ok) {
        if (auth.authPolicyPending) return PostLoginAction.navigated;
        ToastService().showErrorGlobal(
          (auth.errorMessage?.trim().isNotEmpty ?? false)
              ? auth.errorMessage!
              : 'خطا در انتخاب حساب مدیریت',
        );
        return PostLoginAction.blocked;
      }
      await completeStaffLoginNavigation(context);
      return PostLoginAction.navigated;
    }
    if ((auth.userType == 'customer') && !auth.isStaff) {
      await navigateStaffLanding(
        context,
        StaffLandingDecision.blocked(kCustomerOnlyAdminBlockedMessage),
      );
      return PostLoginAction.blocked;
    }
    await completeStaffLoginNavigation(context);
    return PostLoginAction.navigated;
  }

  // وب ادمین: حساب both هم مستقیم به‌عنوان کارمند وارد می‌شود
  // (انتخاب «پنل متقاضی» اینجا مسیر معتبر ندارد و به ۴۰۴ می‌انجامید).
  if (staffApp && (auth.isBoth || auth.isStaff)) {
    await completeStaffLoginNavigation(context);
    return PostLoginAction.navigated;
  }

  if (auth.isBoth) {
    return PostLoginAction.needsAccountPicker;
  }
  if (auth.isStaff) {
    await completeStaffLoginNavigation(context);
    return PostLoginAction.navigated;
  }
  if (auth.userType == 'customer' && context.mounted) {
    // فقط در جانا؛ در ادمین مسیر مشتری ثبت نشده.
    if (staffApp) {
      await navigateStaffLanding(
        context,
        StaffLandingDecision.blocked(kCustomerOnlyAdminBlockedMessage),
      );
      return PostLoginAction.blocked;
    }
    context.go(customerLanding);
    return PostLoginAction.navigated;
  }
  return PostLoginAction.blocked;
}
