// lib/app/core/utils/platform_mode.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show BuildContext, MediaQuery, WidgetsBinding, WidgetsBindingObserver;

/// آستانهٔ «جا دارد»: زیر این عرض، داشبورد اصلی روی صفحهٔ مشتری نمی‌گنجد و
/// همان جریان موبایل می‌ماند.
const double kDashboardMinWidth = 900;

/// آیا اجرا در اپلیکیشن نصب‌شدهٔ نیتیو (اندروید/iOS) است؟
/// در مرورگر (هر اندازه‌ای از صفحه) false برمی‌گرداند.
bool get isNativeApp {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

/// پهنای منطقی نمایشگر اصلی. redirect خودِ GoRouter بیرون از MaterialApp اجرا
/// می‌شود و به MediaQuery دسترسی ندارد، پس عرض از نمایشگر خوانده می‌شود.
double primaryScreenWidth() {
  final view = PlatformDispatcher.instance.views.first;
  final ratio = view.devicePixelRatio;
  if (ratio <= 0) return 0;
  return view.physicalSize.width / ratio;
}

/// آیا مشتری اجازهٔ نشستن روی داشبورد اصلی `/dashboard` را دارد؟
/// تنها ملاک عرض است: هر بستر (اپ نصب‌شده یا مرورگر) با عرض ≥ ۹۰۰ روی
/// داشبورد می‌نشیند و باریک‌تر از آن صفحهٔ خانهٔ اپ را می‌بیند.
/// (کارمند در هر بستر '/dashboard' می‌ماند.)
bool customerMayOpenDashboard({required double screenWidth}) =>
    screenWidth >= kDashboardMinWidth;

/// مقصد مشتری پس از ورود: صفحهٔ جادار → داشبورد اصلی `/dashboard`؛
/// صفحهٔ باریک → خانهٔ اپ (همان مقصد پس از لاگین).
/// (مقصد کارمند در هر سکوی '/dashboard' است و از این تابع نمی‌گذرد.)
String customerLandingRoute({required double screenWidth}) {
  return customerMayOpenDashboard(screenWidth: screenWidth)
      ? '/dashboard'
      : '/customer-dashboard/smart-home';
}

/// همان تصمیم، با نمایشگر جاری.
String get customerLanding =>
    customerLandingRoute(screenWidth: primaryScreenWidth());

/// آیا چیدمان «اپ» جاری باشد؟ هدر موبایل، فوتر شناور، فاصله‌گذاری صفحات اپ،
/// نسخهٔ موبایلیِ صفحاتِ دونه‌ای (مثل دوره‌ها و اخبار) و بک‌گراند سفید.
/// ملاک تنها عرض است: زیر آستانهٔ داشبورد یعنی همان اپ، چه اپ نصب‌شده باشد
/// چه مرورگرِ باریک؛ جادار یعنی تاپ‌بار، سایدبار و نسخهٔ دسکتاپ/ریسپانسیو.
///
/// فقط به **عرض** وابسته است (`widthOf`) — نه `sizeOf`. وگرنه با باز/بسته شدن
/// نوار آدرس مرورگر یا کیبورد (تغییر ارتفاع) کل تم و صفحات rebuild می‌شدند
/// و اسکرول می‌لرزید.
bool appChromeModeOf(BuildContext context) =>
    MediaQuery.widthOf(context) < kDashboardMinWidth;

/// ضربانِ «الان جا دارد؟» — روتر با تغییر عرضِ ویوپورت دوباره ارزیابی می‌شود
/// تا `/dashboard` و صفحهٔ خانهٔ اپ در مرورگرِ کشوبکش‌شده زنده جابه‌جا شوند
/// (بدون این، redirect فقط روی ناوبری اجرا می‌شد و سایزِ تازه بی‌اثر می‌ماند).
/// فقط وقتی صدا می‌کند که نتیجهٔ آستانه واقعاً عوض شده باشد، پس کشیدنِ پنجره
/// هر پیکسل یک refresh نمی‌سازد.
class DashboardSizePulse extends ChangeNotifier with WidgetsBindingObserver {
  DashboardSizePulse._() {
    _wide = _isWide();
    WidgetsBinding.instance.addObserver(this);
  }

  static final DashboardSizePulse instance = DashboardSizePulse._();

  bool _wide = false;

  static bool _isWide() =>
      customerMayOpenDashboard(screenWidth: primaryScreenWidth());

  @override
  void didChangeMetrics() {
    final wide = _isWide();
    if (wide == _wide) return;
    _wide = wide;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
