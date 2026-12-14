// lib/app/core/utils/customer_workflow_nav.dart
//
// مرحلهٔ جاری گردش‌کار همسان‌گزینی از درخت منوی سایدبار
// (`style_group=matchmaking_workflow`). بک‌اند فقط یک مرحله را باز می‌گذارد:
// فرم → تناقض‌یابی (اگر در ورک‌فلو مرکز باشد) → پرونده من.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';

const String kMatchmakingFormRoute = '/customer-dashboard/path-wizard';
const String kMatchmakingFormMobileRoute =
    '/customer-dashboard/path-wizard-mobile';
const String kMatchmakingContradictionRoute = '/customer-dashboard/ai-chat';
const String kMatchmakingMyCaseRoute = '/customer-dashboard/my-case';

const Set<String> kMatchmakingWorkflowRoutes = {
  kMatchmakingFormRoute,
  kMatchmakingFormMobileRoute,
  kMatchmakingContradictionRoute,
  kMatchmakingMyCaseRoute,
};

String cleanCustomerPath(String raw) {
  final q = raw.indexOf('?');
  var path = q == -1 ? raw : raw.substring(0, q);
  if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return path;
}

bool isMatchmakingWorkflowRoute(String route) =>
    kMatchmakingWorkflowRoutes.contains(cleanCustomerPath(route));

String? matchmakingWorkflowStageLabel(String route) {
  switch (cleanCustomerPath(route)) {
    case kMatchmakingFormRoute:
    case kMatchmakingFormMobileRoute:
      return 'تکمیل فرم';
    case kMatchmakingContradictionRoute:
      return 'تناقض‌یابی';
    case kMatchmakingMyCaseRoute:
      return 'پرونده';
  }
  return null;
}

/// مسیر مرحلهٔ جاری از منوی گیت‌شده؛ اگر منو نباشد `null`.
String? currentMatchmakingWorkflowRoute(BuildContext context) {
  SidebarMenuProvider? sidebar;
  try {
    sidebar = Provider.of<SidebarMenuProvider>(context, listen: false);
  } catch (_) {
    return null;
  }

  String? walk(SidebarNode node) {
    if (!node.allowed || !node.isActive) return null;
    if (node.styleGroup == 'matchmaking_workflow') {
      final path = cleanCustomerPath(node.url);
      if (kMatchmakingWorkflowRoutes.contains(path)) {
        // لینک موبایل قدیمی را به مسیر یکپارچهٔ فرم می‌بریم.
        if (path == kMatchmakingFormMobileRoute) {
          return kMatchmakingFormRoute;
        }
        return path;
      }
    }
    for (final child in node.children) {
      final hit = walk(child);
      if (hit != null) return hit;
    }
    return null;
  }

  for (final group in sidebar.menus) {
    for (final node in <SidebarNode>[
      ...?group.menu,
      ...?group.adminMenu,
    ]) {
      final hit = walk(node);
      if (hit != null) return hit;
    }
  }
  return null;
}

/// مقصد واقعی برای هر میان‌بر گردش‌کار — اگر منو مرحلهٔ تازه‌تری بگوید همان.
String resolveMatchmakingWorkflowDestination(
  BuildContext context, {
  String fallback = kMatchmakingFormRoute,
}) {
  return currentMatchmakingWorkflowRoute(context) ?? fallback;
}
