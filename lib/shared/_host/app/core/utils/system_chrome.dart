// lib/app/core/utils/system_chrome.dart
//
// تنظیم یکپارچهٔ نوارهای سیستمی در اپ نصب‌شده.
//
// خواستهٔ نهایی کاربر (بازبینی دوم):
//  ۱) نوار وضعیت بالای صفحه (زیر دوربین) نباید سیاه باشد — رنگش باید از
//     خودِ اپ ارث برده شود؛ پس نوارها «پنهان» نمی‌شوند، «شفاف» می‌شوند و
//     محتوای اپ (نوار رنگی هدر / پس‌زمینهٔ صفحه) از زیرشان پیدا است.
//  ۲) دکمه‌های سه‌تاییِ پایین (برگردید/خانه/چندوظیفگی) باید نمایش داده
//     شوند — حذفشان خواستهٔ قبلی بود که کاربر پس گرفت.
//
// راه‌حل: SystemUiMode.edgeToEdge — هر دو نوار سیستمی دیده می‌شوند اما
// کاملاً شفاف‌اند و windowContentOverlay هم برداشته می‌شود؛ insetها
// (SafeArea/MediaQuery) سر جایشان می‌مانند پس محتوا زیر نوارها نمی‌رود.
// پوشاندنِ بریدگیِ دوربین (notch) با `windowLayoutInDisplayCutoutMode =
// shortEdges` در android styles انجام می‌شود — بدون آن، اندروید آن نوار
// را مال خودش می‌داند و سیاه می‌کشد. وب/دسکتاپ no-op.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Colors, Brightness;
import 'package:flutter/services.dart';

/// کروم تمام‌افق ولی نوار-نمایشان اپ را اعمال می‌کند.
Future<void> applyAppChrome() async {
  final target = defaultTargetPlatform;
  if (target != TargetPlatform.android && target != TargetPlatform.iOS) {
    return;
  }
  // اپ نصبی فقط عمودی — بدون چرخش به افقی (وب/دسکتاپ بی‌اثر).
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // حالت شفاف به‌تنهایی رنگِ نوار را صفر نمی‌کند؛ ثابت‌های
  // SystemUiOverlayStyle.dark/.light که ویجت‌ها (AppBar/AnnotatedRegion)
  // اعمال می‌کنند statusBarColor مشکی دارند. این پایه، قبل از اولین
  // هدر، هر دو نوار را شفاف می‌گذارد تا کمربند زیر دوربین رنگ اپ را
  // بگیرد (هدر خودش بعداً همان شفاف + آیکون‌های تم را ست می‌کند).
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      // سفید مات: کمربند زیر دوربین سیاه/خاکستری نماند (خواست کاربر).
      // contrast خاموش تا اندروید اسکریم تیره روی نوار نکشد.
      statusBarColor: Colors.white,
      statusBarBrightness: Brightness.light,
      statusBarIconBrightness: Brightness.dark,
      systemStatusBarContrastEnforced: false,
      // شفاف، نه سفید: سفید بودنش یک نوار سفیدِ مزاحم زیر فوترِ شناور
      // ایجاد می‌کرد (خواست کاربر: آن فضا در اپ نباید باشد).
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
}

/// کروم Story Viewer — سازگار با Edge-to-Edge اندروید ۱۵/۱۶.
///
/// نوارها پنهان اجباری نمی‌شوند (روی نسخه‌های جدید immersive ناپایدار است)؛
/// شفاف می‌مانند تا تصویر تا لبه برود و آیکن‌ها روشن باشند. میزبان با
/// `MediaQuery.padding` هدر/فوتر را از بریدگی دور می‌کند. خروج = `applyAppChrome`.
Future<void> applyStoryChrome() async {
  final target = defaultTargetPlatform;
  if (target != TargetPlatform.android && target != TargetPlatform.iOS) {
    return;
  }
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
}
