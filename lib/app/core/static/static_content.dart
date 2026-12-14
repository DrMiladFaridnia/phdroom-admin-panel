// lib/app/core/static/static_content.dart
//
// رجیستری کلیدها و دسته‌بندی‌های محتوای ثابت — آینه‌ی blog/static_content.py
// (backend registry). کلیدها constant هستند تا در UI رشته‌ی پراکنده نسازیم.
// خودِ محتوا در DB و از همان API بلاگ (/api/blog/public/...) می‌آید.
//
// توجه: رندر کامل Rich Text همان BlogHtmlContent موجود بلاگ است؛
// این helperها فقط برای جای‌گذاری متن در Text های تکی صفحات (بدون Redesign)
// و از همان BlogHtmlDocument.plainText پروژه برای حذف تگ استفاده می‌کنند.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';

class StaticContentKeys {
  StaticContentKeys._();

  // About
  static const aboutUsMain = 'about_us_main';
  static const aboutUsFeatures = 'about_us_features';
  static const aboutUsMission = 'about_us_mission';
  static const aboutUsVision = 'about_us_vision';
  static const aboutUsValues = 'about_us_values';
  static const aboutUsTeamIntro = 'about_us_team_intro';

  /// کارت‌های اعضای تیم — ردیف‌های «عکس|نام|سمت»
  static const aboutUsTeam = 'about_us_team';

  /// پوستر بالای صفحهٔ درباره ما
  static const aboutUsPoster = 'about_us_poster';

  // Legal
  static const privacyPolicy = 'privacy_policy';
  static const termsConditions = 'terms_conditions';

  // Security / privacy page
  static const securityIntro = 'security_intro';
  static const profileIntro = 'profile_intro';

  // Contact / Support
  static const contactInfo = 'contact_info';
  static const supportIntro = 'support_intro';
  static const supportPoster = 'support_poster';

  // Home sections
  static const homeHero = 'home_hero';

  /// اسلایدر بالای صفحه اصلی — ردیف‌های «تصویر|عنوان|توضیح|متن دکمه|لینک»
  static const homeTopImages = 'home_top_images';

  /// نوار مزایا — ردیف‌های «عنوان|زیرعنوان»
  static const homeBenefits = 'home_benefits';

  /// تیتر بخش دوره‌های صفحه اصلی
  static const homeCoursesIntro = 'home_courses_intro';
  static const homeServices = 'home_services';
  static const homeNewsIntro = 'home_news_intro';
  static const homePromo = 'home_promo';

  /// بنر تخفیف صفحهٔ اصلی (عنوان + توضیح + دکمه) — صفحهٔ smart_home
  static const homeDiscountBanner = 'home_discount_banner';
  static const homeAssistant = 'home_assistant';
  static const homeStories = 'home_stories';

  // Courses page
  static const coursesTopImages = 'courses_top_images';
  static const coursesIntro = 'courses_intro';

  // Subscription
  static const subscriptionIntro = 'subscription_intro';
  static const subscriptionGuarantee = 'subscription_guarantee';
  static const subscriptionPoster = 'subscription_poster';

  /// بنر «اشتراک رایگان» صفحه پلن‌ها (نوع بنر: تصویر + عنوان + دکمه)
  static const subscriptionFreeBanner = 'subscription_free_banner';

  /// امکانات مشترک همه پلن‌ها — ردیف‌های «عنوان|توضیح»
  static const subscriptionSharedFeatures = 'subscription_shared_features';

  // Footer
  static const footerCopyright = 'footer_copyright';
  static const footerAbout = 'footer_about';

  // Banners
  static const bannerHomePromo = 'banner_home_promo';
  static const bannerCoursesBundle = 'banner_courses_bundle';

  // Guide / Onboarding
  static const onboardingSlide1 = 'onboarding_slide_1';
  static const onboardingSlide2 = 'onboarding_slide_2';
  static const onboardingSlide3 = 'onboarding_slide_3';

  // قوانین قبل از شروع آزمون‌ها / فرم همسان‌گزینی
  static const neoTestRules = 'neo_test_rules';
  static const cattellTestRules = 'cattell_test_rules';
  static const epiTestRules = 'epi_test_rules'; // پرسشنامه شاکله
  static const pmcTestRules = 'pmc_test_rules';
  static const matchmakingFormRules = 'matchmaking_form_rules';
}

/// الگوی کلید محتوا — همسان blog.static_content.KEY_PATTERN (بک‌اند)
final RegExp staticKeyPattern = RegExp(r'^[a-z][a-z0-9_]{1,98}[a-z0-9]$');

bool isValidStaticKey(String key) => staticKeyPattern.hasMatch(key);

/// عنوان دسته‌بندی‌ها (همان Category های موجود بلاگ؛ seed در migration 007)
class StaticContentCategories {
  StaticContentCategories._();

  static const root = 'محتوای ثابت';
  static const about = 'درباره ما';
  static const faq = 'سوالات متداول';
  static const faqGeneral = 'عمومی';
  static const faqSubscription = 'اشتراک';
  static const legal = 'قوانین';
  static const contact = 'تماس و پشتیبانی';
  static const homeSections = 'بخش‌های صفحه اصلی';
  static const footer = 'فوتر';
  static const banner = 'بنرها';
  static const guide = 'راهنما';
}

class StaticContentScope {
  const StaticContentScope({this.centerId = -1, this.regionId = -1});

  final int centerId;
  final int regionId;

  static const global = StaticContentScope();

  @override
  bool operator ==(Object other) =>
      other is StaticContentScope &&
      other.centerId == centerId &&
      other.regionId == regionId;

  @override
  int get hashCode => Object.hash(centerId, regionId);
}

/// تبدیل HTML بلاگ به متن ساده — از همان BlogHtmlDocument.plainText پروژه.
String staticPlainText(String? html, {String fallback = ''}) {
  final text = BlogHtmlDocument.plainText(html);
  return text.isEmpty ? fallback : text;
}

/// استخراج آیتم‌های لیستی (مثل ارزش‌ها/FAQ ساده) از HTML — خط‌به‌خط؛
/// هر بلوک <p>/<li>/<br> یک آیتم (نرمال‌سازی تگ‌ها با plainText پروژه).
List<String> staticPlainLines(String? html) {
  if (html == null || html.trim().isEmpty) return const [];
  final blocks = html
      .split(RegExp(r'</(p|li|div|h[1-6])>|<br\s*/?>', caseSensitive: false))
      .map(BlogHtmlDocument.plainText)
      .map((l) => l.replaceFirst(RegExp(r'^[•\-\*•\s]+'), '').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (blocks.isNotEmpty) return blocks;
  final single = BlogHtmlDocument.plainText(html);
  return single.isEmpty ? const [] : [single];
}

/// ردیف‌های «ستون1|ستون2|...» از HTML (برای ساختارهای جدولی ساده مثل
/// کارت‌های تماس: «تلگرام|@handle|توضیح» در هر خط).
List<List<String>> staticPipeRows(String? html) {
  return staticPlainLines(html)
      .map((l) => l.split('|').map((c) => c.trim()).toList())
      .where((r) => r.any((c) => c.isNotEmpty))
      .toList();
}

// ============================================================
// 🧾 ستون تصویر یک ردیف کارت
// ============================================================
//
// قرارداد یکی بین فرم مدیریت و صفحات: ستون تصویر در دیالوگ با
// «انتخاب فایل + آپلود» پر می‌شود (رجیستری بک‌اند با kind=image اعلامش
// می‌کند) و خروجی‌اش مسیر رسانه است، نه لینکی که مدیر تایپ کند.
// صفحات هم ستون را «تشخیص» می‌دهند تا ردیف‌های قدیمی با ترتیب دیگر
// (مثلاً «عکس|نام|سمت») هم درست نمایش داده شوند.

final RegExp _kImageFileExt = RegExp(
  r'\.(jpe?g|png|gif|webp|avif|bmp|svg)$',
  caseSensitive: false,
);

/// آیا این ستون یک منبع تصویر است؟ (asset محلی، مسیر رسانه، یا فایل تصویری)
bool staticLooksLikeImageSource(String? cell) {
  final s = (cell ?? '').trim();
  if (s.isEmpty) return false;
  if (s.startsWith('assets/') || s.startsWith('packages/')) return true;
  if (s.startsWith('/media/') || s.startsWith('media/')) return true;
  return _kImageFileExt.hasMatch(s);
}

/// تفکیک یک ردیف pipe به «ستون‌های متنی» + «ستون تصویر».
///
/// [imageIndex] شمارهٔ ستون تصویری از رجیستری است (−1 = اعلام‌نشده). اگر
/// آن خانه واقعاً تصویر باشد همان ستون می‌رود؛ وگرنه اولین ستونی که شبیه
/// تصویر است انتخاب می‌شود — پس ترتیب قدیمی ردیف‌ها هم می‌شکند.
({List<String> texts, String? image}) staticRowParts(
  List<String> row, {
  int imageIndex = -1,
}) {
  var idx = -1;
  if (imageIndex >= 0 &&
      imageIndex < row.length &&
      staticLooksLikeImageSource(row[imageIndex])) {
    idx = imageIndex;
  } else {
    for (var i = 0; i < row.length; i++) {
      if (staticLooksLikeImageSource(row[i])) {
        idx = i;
        break;
      }
    }
  }
  final texts = <String>[];
  String? image;
  for (var i = 0; i < row.length; i++) {
    if (i == idx) {
      image = row[i].trim();
      continue;
    }
    texts.add(row[i].trim());
  }
  // ستون‌های خالی انتهایی (مثلاً تصویر انتخاب‌نشده) متن حساب نمی‌شوند
  while (texts.isNotEmpty && texts.last.isEmpty) {
    texts.removeLast();
  }
  return (
    texts: texts,
    image: (image == null || image.isEmpty) ? null : image,
  );
}

/// تصویر یک ردیف → پیش‌نمایش شبکه‌ای یا asset محلی (هر دو null = تصویر نیست).
({String? url, String? asset}) staticRowImageParts(List<String> row, {
  int imageIndex = -1,
}) {
  final image = staticRowParts(row, imageIndex: imageIndex).image;
  return (url: staticImageUrl(image), asset: staticImageAsset(image));
}

// ============================================================
// 📥 خواندن یک کلید — بدون crash وقتی Provider در درخت نیست
// ============================================================

/// محتوای مدیریت‌شده‌ی یک کلید، یا null (کلید خالی / provider نبود / محتوا نبود).
///
/// این helper عمداً throw نمی‌کند: صفحات مصرف‌کننده باید همیشه با fallback
/// خودشان رسم شوند، حتی وقتی API پایین است.
BlogPost? staticPost(BuildContext context, String key, {bool listen = true}) {
  if (key.isEmpty) return null;
  try {
    return Provider.of<StaticContentProvider>(context, listen: listen).content(
      key,
    );
  } catch (_) {
    return null;
  }
}

/// عنوان یک بخش از محتوا با fallback کد (تیتر خالی ⇒ fallback).
String staticTitle(BuildContext context, String key, {String fallback = ''}) {
  final t = (staticPost(context, key)?.title ?? '').trim();
  return t.isEmpty ? fallback : t;
}

/// متن ساده‌ی بدنه‌ی یک کلید با fallback کد.
String staticBodyText(
  BuildContext context,
  String key, {
  String fallback = '',
}) => staticPlainText(staticPost(context, key)?.body, fallback: fallback);

/// توضیح یک بنر مدیریت‌شده — فرم «بنر» متن کوتاه را در `summary` می‌نویسد
/// (بدنه‌ی بنرها `<p></p>` می‌ماند)، پس همین‌جا summary اولویت دارد و
/// در نبود آن بدنه خوانده می‌شود.
String staticBannerText(BlogPost? post, {String fallback = ''}) {
  final lead = staticPlainText(post?.summary);
  if (lead.isNotEmpty) return lead;
  return staticPlainText(post?.body, fallback: fallback);
}

// ============================================================
// 🖼️ منبع تصویر — asset محلی یا فایل آپلودشده‌ی سرور
// ============================================================

/// پوستر پیش‌فرض پروژه — fallback مشترک تصاویر مدیریت‌نشده (قانون #۴۸).
const String kStaticDefaultPoster = 'assets/images/poster/main/1.jpg';

/// آیا src یک asset محلی است؟ (پس از آن مسیر asset برگردانده می‌شود)
String? staticImageAsset(String? src) {
  final s = (src ?? '').trim();
  if (s.isEmpty) return null;
  if (s.startsWith('assets/') || s.startsWith('packages/')) return s;
  return null;
}

/// مسیر تصویر (asset یا مسیر نسبی رسانه) → URL کامل برای بارگذاری شبکه‌ای.
/// asset های محلی null برمی‌گردانند تا در همان `Image.asset` بمانند.
String? staticImageUrl(String? src) {
  if (staticImageAsset(src) != null) return null;
  return MediaUrl.resolve(src);
}

/// تصویر جلد یک محتوا → URL کامل (یا null اگر تصویر مدیریت‌شده‌ای نیست).
String? staticCoverUrl(BlogPost? post) => staticImageUrl(post?.coverImage);

// ============================================================
// 🔘 مقصد دکمه‌ها (cta_target) — یک مسیر مشترک برای همه صفحات
// ============================================================

/// برچسب دکمه‌ی محتوا؛ در نبود آن fallback کد.
String staticCtaLabel(BlogPost? post, String fallback) {
  final t = (post?.ctaLabel ?? '').trim();
  return t.isEmpty ? fallback : t;
}

/// باز کردن مقصد دکمه‌ی یک محتوای ثابت (BlogPost.ctaTarget).
///
/// - null/خالی → no-op (دکمه فقط نمایشی است)
/// - «/...» → مسیریاب داخلی پروژه (GoRouter.push)
/// - «http(s)://...» → باز شدن در مرورگر/برنامه بیرونی (url_launcher)
/// - هر چیز دیگر → فقط debugPrint؛ این تابع هرگز throw نمی‌کند.
Future<void> openStaticTarget(BuildContext context, String? target) async {
  final t = (target ?? '').trim();
  if (t.isEmpty) return;

  if (t.startsWith('http://') || t.startsWith('https://')) {
    try {
      await launchUrl(Uri.parse(t), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('openStaticTarget: باز کردن لینک بیرونی ناموفق بود ($t): $e');
    }
    return;
  }

  if (t.startsWith('/')) {
    if (!context.mounted) return;
    try {
      context.push(t);
    } catch (e) {
      debugPrint('openStaticTarget: مسیر داخلی نامعتبر است ($t): $e');
    }
    return;
  }

  debugPrint('openStaticTarget: مقصد پشتیبانی‌نشده "$t"');
}
