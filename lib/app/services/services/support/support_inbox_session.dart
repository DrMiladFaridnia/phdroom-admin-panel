// حفظ آخرین گفتگو و موقعیت اسکرول صندوق بین ورود/خروج.
import 'package:shared_preferences/shared_preferences.dart';

class SupportInboxSession {
  SupportInboxSession._();

  static const _lastTicketKey = 'support_inbox_last_ticket_id';
  static const _listOffsetKey = 'support_inbox_list_offset';

  static Future<void> saveLastTicket(int? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id <= 0) {
      await prefs.remove(_lastTicketKey);
      return;
    }
    await prefs.setInt(_lastTicketKey, id);
  }

  static Future<int?> peekLastTicket() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_lastTicketKey);
    if (id == null || id <= 0) return null;
    return id;
  }

  static Future<void> saveListOffset(double offset) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_listOffsetKey, offset);
  }

  static Future<double?> peekListOffset() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_listOffsetKey);
  }
}
