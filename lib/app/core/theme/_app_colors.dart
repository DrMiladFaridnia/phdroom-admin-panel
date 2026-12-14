// lib/app/core/theme/_app_colors.dart

// 🎯 Dart imports:
import 'dart:ui';

/// ============================================================
/// 📌 رنگ‌های ثابت سیستم (Static Colors)
/// ============================================================

abstract class AcnooAppColors {
  // ---------- Base Colors ----------
  static const kBlackColor = Color(0xff000000);
  static const kWhiteColor = Color(0xffffffff);

  // ---------- Neutral Palette ----------
  static const kNeutral50 = Color(0xffF6F6F6);
  static const kNeutral100 = Color(0xffF5F5F5);
  static const kNeutral200 = Color(0xffE5E5E5);
  static const kNeutral300 = Color(0xffD4D4D4);
  static const kNeutral400 = Color(0xffA3A3A3);
  static const kNeutral500 = Color(0xff737373);
  static const kNeutral600 = Color(0xff525252);
  static const kNeutral700 = Color(0xff404040);
  static const kNeutral800 = Color(0xff262626);
  static const kNeutral900 = Color(0xff171717);

  // ---------- Status Colors ----------
  static const kSuccess = Color(0xff00B243);
  static final kSuccess20Op = kSuccess.withValues(alpha: 0.20);
  static const kInfo = Color(0xff1D4ED8);
  static final kInfo20Op = kInfo.withValues(alpha: 0.20);
  static const kWarning = Color(0xffFD7F0B);
  static final kWarning20Op = kWarning.withValues(alpha: 0.20);
  static const kError = Color(0xffE40F0F);
  static final kError20Op = kError.withValues(alpha: 0.20);

  // ---------- Dark Palette ----------
  static const kDark1 = Color(0xff0F172A);
  static const kDark2 = Color(0xff1E293B);
  static const kDark3 = Color(0xff334155);

  // ---------- Other ----------
  static const kProcessingColor = Color(0xff1DA5D2);
  static const kSecondaryBtnColor = Color(0xff1DA5D2);
  static const kPartialColor = Color(0xff1DA5D2);

  // ---------- Fallback Colors (برای مواقع ضروری) ----------
  static const kViewColorFallback = Color(0xffAA198F);
  static const kAppsColorFallback = Color.fromARGB(255, 24, 161, 49);

  // ---------- Primary Default ----------
  // پیش‌فرض داینامیک آبی برند است (kPrimary500)؛ پالت کامل از همین رنگ
  // در `AppColorPalette.fromPrimary` مشتق می‌شود. مرکز/منطقه می‌توانند
  // بازنویسی کنند. (مرجع برند جانا: فيروزه‌ای/تیل در kHatefTeal.)
  static const Color kPrimaryDefault = Color(0xff1DA5D2);

  // ---------- Gender Theme (دیگر رنگ تم را عوض نمی‌کند) ----------
  // ادمین و متقاضی، زن و مرد، آبی برند (`kPrimaryDefault`) می‌مانند.
  // ثابت پسر قبلاً سبز بود؛ به همان آبی برند برگردانده شد.
  static const Color kCustomerFemalePink = Color(0xffE94B7C);
  static const Color kCustomerMaleGreen = kPrimaryDefault;

  // ---------- Hatef Brand Palette (مرجع قالب Hatef-main) ----------
  // این‌ها ثابت‌های برند جانا‌اند؛ تم داینامیک از کپی‌های مشتقشان
  // (`context.brandSecondary` و ...) را می‌گیرد تا با رنگ انتخابی کاربر هم
  // خانواده بماند. این مقادیر فقط مرجع/فالبک‌اند.
  static const kHatefTeal = Color(0xff2C7480);
  static const kHatefTealDeep = Color(0xff12505F);
  static const kHatefTealBright = Color(0xff7FC7D7);
  static const kHatefPeach = Color(0xffF9A37C);
  static const kHatefInk = Color(0xff04283B);
  static const kHatefWarmWhite = Color(0xffFEFDFB);
  static const kHatefSlate = Color(0xff666D75);
  static const kHatefMintTile = Color(0xffEDF5F3);
  static const kHatefMintTileStrong = Color(0xffE0EFED);

  // ---------- Studio / Ledger Accents (مرجع ثابت؛ پالت داینامیک مشتق می‌سازد) ----------
  // استودیوی خبر/فرم‌های ادمین: بوم مه‌آلود، سطح نرم ورودی، و کیت لجر.
  static const kStudioMist = Color(0xFFF3F7FB);
  static const kStudioSoft = Color(0xFFF8FBFE);
  static const kStudioUploadTint = Color(0xFFF7FBFA);
  static const kLedgerMint = Color(0xFF0D9488);
  static const kLedgerSky = Color(0xFF0EA5E9);
  static const kLedgerCoral = Color(0xFFE11D48);
  static const kLedgerIndigo = Color(0xFF4338CA);

  // ---------- Atelier Catalog (مدیریت پلن‌های اشتراک) ----------
  // بوم روشن هم‌خانوادهٔ studioMist؛ پالت داینامیک تینت Primary می‌زند.
  static const kAtelierCanvas = Color(0xFFF4F7FA);

  // ============================================================
  //  ✅ Primary Palette - Backward Compatibility
  // ============================================================

  static const Color kPrimary50 = Color(0xffE8F6FA);
  static const Color kPrimary100 = Color(0xffC5E8F2);
  static const Color kPrimary200 = Color(0xff9ED8EA);
  static const Color kPrimary300 = Color(0xff76C8E1);
  static const Color kPrimary400 = Color(0xff58BCDA);
  static const Color kPrimary500 = Color(0xff1DA5D2);
  static const Color kPrimary600 = Color(0xff1A95BD);
  static const Color kPrimary700 = Color(0xff1682A5);
  static const Color kPrimary800 = Color(0xff126F8C);
  static const Color kPrimary900 = Color(0xff0C4F64);

  static void updateAppColors(dynamic colors) {
    // برای سازگاری نگهداری می‌شود
  }
}
