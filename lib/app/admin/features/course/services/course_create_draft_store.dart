// ذخیره موقت فرم ایجاد دوره — فقط محلی؛ بعد از ثبت موفق پاک می‌شود.
// اگر نشست وسط کار قطع شود، پس از ورود دوباره فیلدهای متنی برمی‌گردند.

import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CourseCreateDraftStore {
  static const _prefix = 'course_create_draft__';

  static String _key(String ownerId) => '$_prefix$ownerId';

  static Future<void> save(String ownerId, Map<String, dynamic> draft) async {
    if (ownerId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        ...draft,
        'saved_at': DateTime.now().toIso8601String(),
      };
      await prefs.setString(_key(ownerId), jsonEncode(payload));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> load(String ownerId) async {
    if (ownerId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(ownerId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear(String ownerId) async {
    if (ownerId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(ownerId));
    } catch (_) {}
  }
}

/// debounce ساده برای autosave فرم دوره
class CourseDraftAutosave {
  CourseDraftAutosave(this._save);
  final Future<void> Function() _save;
  Timer? _timer;

  void schedule({Duration delay = const Duration(seconds: 2)}) {
    _timer?.cancel();
    _timer = Timer(delay, () {
      unawaited(_save());
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    await _save();
  }
}
