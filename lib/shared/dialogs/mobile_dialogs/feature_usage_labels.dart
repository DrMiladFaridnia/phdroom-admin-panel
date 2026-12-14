// برچسب‌های فارسی قابلیت/واحد برای دیالوگ‌های مصرف اشتراک مشتری.
// واحد فنی سرور (`count`/`boolean`) هرگز خام به کاربر نشان داده نمی‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';

/// نگاشت کلید Feature → عنوان/آیکن فارسی (fallback: عنوان کاتالوگ سرور).
const Map<String, (String, IconData)> kFeatureUsageMeta = {
  'matchmaking.smart_search': ('جستجوی هوشمند', Icons.search_rounded),
  'matchmaking.match_request': ('درخواست معرفی', Icons.groups_2_rounded),
  'matchmaking.ai_compare': ('مقایسه AI', Icons.balance_rounded),
  'matchmaking.full_profile_view': (
    'مشاهده پروفایل کامل نتیجه',
    Icons.visibility_rounded,
  ),
};

/// واحد اختصاصی بعضی قابلیت‌ها — طبیعی‌تر از «مورد/تعداد» خام سرور.
const Map<String, String> kFeatureUnitByKey = {
  'matchmaking.smart_search': 'جستجو',
  'matchmaking.match_request': 'درخواست',
  'matchmaking.ai_compare': 'مقایسه',
};

/// عنوان فارسی یک قابلیت — دیکشنری محلی، بعد کاتالوگ/usage سرور.
String featureUsageTitle(
  String featureKey, {
  FeatureCatalogItem? catalog,
  UsageModel? usage,
}) {
  final meta = kFeatureUsageMeta[featureKey]?.$1;
  if (meta != null && meta.isNotEmpty) return meta;
  final server = catalog?.title.trim();
  if (server != null && server.isNotEmpty) return server;
  final u = usage?.featureTitle.trim();
  if (u != null && u.isNotEmpty) return u;
  return featureKey;
}

/// واحد فنی سرور (`count` / `boolean` / …) → برچسب فارسی مشتری.
String featureUnitFa(String unit, {String? featureKey}) {
  final byKey = featureKey == null ? null : kFeatureUnitByKey[featureKey];
  if (byKey != null && byKey.isNotEmpty) return byKey;
  final raw = unit.trim();
  if (raw.isEmpty) return 'مورد';
  return switch (raw.toLowerCase()) {
    'count' => 'مورد',
    'boolean' => 'دسترسی',
    'request' => 'درخواست',
    'user' => 'کاربر',
    'case' => 'پرونده',
    'gb' => 'گیگابایت',
    'percent' => 'درصد',
    'toman' => 'تومان',
    _ => raw, // از قبل فارسی از سرور
  };
}

/// آیا این قابلیت سوییچ دسترسی است (نه سهمیهٔ شمارشی)؟
bool featureIsAccessSwitch({
  String unit = '',
  FeatureCatalogItem? catalog,
}) {
  if (catalog?.featureType.toUpperCase() == 'ACCESS') return true;
  return unit.trim().toLowerCase() == 'boolean';
}

String rawFeatureUnit(UsageModel u, FeatureCatalogItem? catalog) {
  if (catalog != null && catalog.unit.isNotEmpty) return catalog.unit;
  if (u.featureUnit.isNotEmpty) return u.featureUnit;
  return '';
}

/// متن مقدار ردیف لیست: «۱۸ از ۳۰ جستجو» یا برای ACCESS فقط «فعال».
String featureUsageAmountText(
  UsageModel u, {
  FeatureCatalogItem? catalog,
}) {
  if (u.isUnlimited) return 'نامحدود';
  final rawUnit = rawFeatureUnit(u, catalog);
  if (featureIsAccessSwitch(unit: rawUnit, catalog: catalog)) {
    // حضور در usage اشتراک فعال یعنی در پلن هست (value_boolean)، نه شمارنده.
    return 'فعال';
  }
  final rem =
      u.remaining == null ? '—' : u.remaining!.toInt().toPersianWithComma;
  final unit = featureUnitFa(rawUnit, featureKey: u.featureKey);
  return '$rem از ${u.totalGranted.toInt().toPersianWithComma} $unit';
}
