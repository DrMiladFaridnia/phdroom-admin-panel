// lib/app/providers/center_provider.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/build_safe_notify.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/center_scope.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';

export 'package:smart_admin_app/shared/_host/app/core/utils/center_scope.dart' show resolveAndSyncCenterScope;

class CenterProvider extends ChangeNotifier {
  int _centerId = -1;
  int _regionId = -1;
  String? _token;

  // ✅ اضافه شده: ذخیره مدل‌های کامل
  CenterModel? _currentCenter;
  RegionModel? _currentRegion;

  int get centerId => _centerId;
  int get regionId => _regionId;
  String? get token => _token;

  /// «مدیریت کل» — همان قاعدهٔ سرور: دامنهٔ کل center=-1 با region=0 است.
  bool get isGlobalScope => _centerId == -1 && _regionId == 0;

  CenterModel? get currentCenter => _currentCenter;
  RegionModel? get currentRegion => _currentRegion;

  /// تنظیم مرکز و منطقه (بعد از انتخاب نقش)
  void setCenter({
    required int centerId,
    required int regionId,
    String? token,
    CenterModel? center,
    RegionModel? region,
  }) {
    _centerId = centerId;
    _regionId = regionId;
    _token = token;
    _currentCenter = center;
    _currentRegion = region;

    // Keep AuthInterceptor X-Center-Id / session context in lockstep with the
    // top-right active-center badge (CenterProvider is the UI source of truth).
    AuthProvider.active?.updateContext(
      centerId: centerId,
      regionId: regionId,
    );

    debugPrint(
      '🔵 CenterProvider.setCenter: centerId=$centerId, regionId=$regionId',
    );

    notifyListeners();
  }

  /// تنظیم از روی توکن دریافتی از سرور
  void setFromToken(String token) {
    _token = token;
    debugPrint('🔵 CenterProvider.setFromToken: token set');
    notifyListeners();
  }

  void reset() {
    debugPrint('🔵 CenterProvider.reset: resetting all values');
    _centerId = -1;
    _regionId = -1;
    _token = null;
    _currentCenter = null;
    _currentRegion = null;
    AuthProvider.active?.updateContext(centerId: -1, regionId: -1);
    notifyListeners();
  }

  Map<String, String> get queryParams {
    return {
      'center_id': _centerId.toString(),
      'region_id': _regionId.toString(),
    };
  }

  /// `setCenter` از فاز build (پاک‌شِل) صدا زده می‌شود؛ بی تأخیر، اطلاع پرت
  /// می‌کند و وابسته‌ها rebuild نمی‌شوند → صفحهٔ منتظر دامنه درجا می‌زند.
  @override
  void notifyListeners() {
    notifySafely(() => super.notifyListeners());
  }
}

/// باگ ۲۱/۳۱ — تا دامنهٔ واقعی hydrate شود API با center_id=-1 زده نشود.
Future<bool> waitForConcreteCenterScope(BuildContext context) async {
  bool ready() {
    if (!context.mounted) return false;
    final synced = resolveAndSyncCenterScope(context);
    if (synced.$1 > 0) return true;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final center = Provider.of<CenterProvider>(context, listen: false);
    if (center.centerId == -1 && center.regionId > 0) return true;
    if (center.centerId == -1 && center.regionId == 0) {
      if ((auth.userType == 'customer') || auth.user?.isSuperuser == true) return true;
      if (auth.roles.isEmpty) return false;
      final hasConcrete = auth.roles.any(
        (r) =>
            r.centerId > 0 || r.regionId > 0 || r.accessibleCenters.isNotEmpty,
      );
      return !hasConcrete;
    }
    return false;
  }

  if (ready()) return true;
  final auth = Provider.of<AuthProvider>(context, listen: false);
  final center = Provider.of<CenterProvider>(context, listen: false);
  final done = Completer<void>();
  void tick() {
    if (done.isCompleted) return;
    if (!context.mounted || ready()) done.complete();
  }

  auth.addListener(tick);
  center.addListener(tick);
  final timer = Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
  try {
    await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  } finally {
    timer.cancel();
    auth.removeListener(tick);
    center.removeListener(tick);
  }
  return context.mounted && ready();
}
