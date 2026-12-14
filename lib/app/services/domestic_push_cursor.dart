// lib/app/services/domestic_push_cursor.dart
// نقطهٔ مشترک last_seen برای جلوگیری از import دایره‌ای بین FCM و sync.

import 'package:shared_preferences/shared_preferences.dart';

const String kDomesticPushLastSeenIdPref = 'domestic_push_last_seen_id';

/// آخرین اعلانی که Pushfa (از طریق Kotlin) نمایش داده؛ پشتیبان نت ملی آن را دوباره نشان نمی‌دهد.
const String kPushfaLastNotificationIdPref = 'pushfa_last_notification_id';

Future<int> domesticPushLastSeenId() async {
  final prefs = await SharedPreferences.getInstance();
  final domestic = prefs.getInt(kDomesticPushLastSeenIdPref) ?? 0;
  final pushfa = prefs.getInt(kPushfaLastNotificationIdPref) ?? 0;
  return domestic > pushfa ? domestic : pushfa;
}

Future<void> advanceDomesticPushCursor(int id) async {
  if (id <= 0) return;
  final prefs = await SharedPreferences.getInstance();
  final lastSeen = prefs.getInt(kDomesticPushLastSeenIdPref) ?? 0;
  if (id > lastSeen) {
    await prefs.setInt(kDomesticPushLastSeenIdPref, id);
  }
}
