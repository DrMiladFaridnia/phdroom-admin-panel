// lib/app/core/static/static_scope.dart
//
// دامنهٔ خواندن محتوای ثابت برای نشست جاری — یک منبع، همهٔ صفحات.
//
// چرا لازم است (باگی که این فایل می‌بندد):
//   `app_routes._initializeCenter` برای مشتری CenterProvider را عمداً روی
//   سنبلهٔ «مدیریت کل» یعنی (center=-1, region=0) قفل می‌کند تا اپ وارد
//   داده‌های ادمین نشود. صفحات مشتری که دامنه را از CenterProvider می‌خواندند،
//   همان (-1,0) را به StaticContentProvider می‌دادند؛ نتیجه‌اش درخواستی بود
//   بدون center_id (و region_id=0 که سمت سرور هم -1 می‌شود) → محتوای
//   سراسری به‌جای محتوای همان مرکز.
//
// قاعده (همان trust دامنهٔ قیمت‌ها):
//   مشتری  → مرکز/منطقهٔ پروفایل خودش از AuthProvider
//            (از لاگین یا انتخاب مرکز؛ نبودش یعنی سراسری)
//   کارمند → همان انتخاب نشست پنل (CenterProvider)
//   هر دو نبودند → سراسری (-1,-1)
//
// هیچ مقداری جز مرکز/منطقهٔ واقعی ارسال نمی‌شود: صفر و منفی همان -1
// (سراسری) است تا کلید کش و query تمیز بمانند.

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';

/// دامنهٔ خواندن محتوا. هرگز throw نمی‌کند: اگر Providerها درخت نباشند
/// (تست ویجت/اسکرین بدون MultiProvider) سراسری برمی‌گرداند.
({int centerId, int regionId}) resolveStaticScope(BuildContext context) {
  AuthProvider? auth;
  CenterProvider? center;
  try {
    auth = Provider.of<AuthProvider>(context, listen: false);
  } catch (_) {
    auth = null;
  }
  try {
    center = Provider.of<CenterProvider>(context, listen: false);
  } catch (_) {
    center = null;
  }

  return pickStaticScope(
    customerScope: (auth?.userType == 'customer') ?? false,
    customerCenterId: auth?.customerCenterId ?? -1,
    customerRegionId: auth?.customerRegionId ?? -1,
    sessionCenterId: center?.centerId ?? -1,
    sessionRegionId: center?.regionId ?? -1,
  );
}

/// قاعدهٔ دامنه، جدا از خواندن Provider (تا بدون لاگین قابل تست باشد).
///
/// مشتری  → پروفایل خودش؛ کارمند → انتخاب نشست پنل؛ هیچ‌کدام → سراسری.
({int centerId, int regionId}) pickStaticScope({
  required bool customerScope,
  required int customerCenterId,
  required int customerRegionId,
  required int sessionCenterId,
  required int sessionRegionId,
}) {
  if (customerScope) {
    return (
      centerId: _scopeId(customerCenterId),
      regionId: _scopeId(customerRegionId),
    );
  }
  if (sessionCenterId > 0 || sessionRegionId > 0) {
    return (
      centerId: _scopeId(sessionCenterId),
      regionId: _scopeId(sessionRegionId),
    );
  }
  return (centerId: -1, regionId: -1);
}

/// هر مقدار غیرمثبت/صفر = سراسری (-1). «مجموعه جانا گستر» (0) هم سراسری است.
int _scopeId(int value) => value > 0 ? value : -1;
