import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/brand_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';

/// Resolve a concrete center for center-scoped pages (calendar/workshops).
///
/// Sidebar brand can say «مرکز فعال: تابان» while [CenterProvider] is still on
/// مدیریت کل (-1,0) after a failed menu reload / Superuser repair. Prefer any
/// known concrete id and heal [CenterProvider] + Auth session so API headers
/// and calendar `_load` agree.
(int centerId, int regionId) resolveAndSyncCenterScope(BuildContext context) {
  final center = Provider.of<CenterProvider>(context, listen: false);
  if (center.centerId > 0) {
    return (center.centerId, center.regionId);
  }

  var cid = -1;
  var rid = -1;

  final auth = Provider.of<AuthProvider>(context, listen: false);
  if (auth.currentCenterId > 0) {
    cid = auth.currentCenterId;
    rid = auth.currentRegionId;
  }

  if (cid <= 0) {
    try {
      final sidebar = Provider.of<SidebarMenuProvider>(context, listen: false);
      if (sidebar.currentCenterId > 0) {
        cid = sidebar.currentCenterId;
        rid = sidebar.currentRegionId;
      } else {
        for (final g in sidebar.menus) {
          final gCid = g.centerId ?? (g.center?['id'] as num?)?.toInt() ?? -1;
          if (g.isCenter && gCid > 0) {
            cid = gCid;
            rid = g.regionId ?? sidebar.currentRegionId;
            break;
          }
        }
      }
    } catch (_) {}
  }

  if (cid <= 0) {
    try {
      final brand = Provider.of<BrandProvider>(context, listen: false);
      if (brand.centerId > 0) {
        cid = brand.centerId;
        rid = brand.regionId;
      }
    } catch (_) {}
  }

  if (cid > 0) {
    final region = rid > 0 ? rid : -1;
    if (center.centerId != cid || center.regionId != region) {
      center.setCenter(centerId: cid, regionId: region);
    }
    return (cid, region);
  }

  return (center.centerId, center.regionId);
}
