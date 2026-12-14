// lib/app/services/storage_service.dart

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;

  late final FlutterSecureStorage _secureStorage;
  SharedPreferences? _prefs;
  bool _isWeb = false;

  /// ⚠️ روی وب مقداردهی SharedPreferences ناسینکرون است؛ تا پایان این Future
  /// هیچ read/write نباید به `_prefs` دست بزند، وگرنه به اشتباه به
  /// `FlutterSecureStorage` (استورِ کاملاً متفاوت) می‌افتد و توکن گم می‌شود.
  late final Future<void> _initFuture;

  StorageService._internal() {
    _secureStorage = const FlutterSecureStorage();
    _isWeb = kIsWeb;
    _initFuture = _initPrefs();
  }

  Future<void> _initPrefs() async {
    if (_isWeb) {
      _prefs = await SharedPreferences.getInstance();
    }
  }

  /// آماده‌سازی کامل استور. قبل از اولین استفاده (مثلاً در `main`) صدا زده
  /// می‌شود تا بازیابی نشست روی وب هرگز با `_prefs == null` اجرا نشود.
  Future<void> ensureInitialized() => _initFuture;

  // ============================================================
  // 📌 متدهای پایه
  // ============================================================

  Future<void> write(String key, String value) async {
    if (_isWeb) {
      await _initFuture;
      await _prefs!.setString(key, value);
      print('✅ [Storage] Web: wrote $key');
    } else {
      await _secureStorage.write(key: key, value: value);
      print('✅ [Storage] Native: wrote $key');
    }
  }

  Future<String?> read(String key) async {
    if (_isWeb) {
      await _initFuture;
      final value = _prefs!.getString(key);
      return value;
    }
    return await _secureStorage.read(key: key);
  }

  Future<void> delete(String key) async {
    if (_isWeb) {
      await _initFuture;
      await _prefs!.remove(key);
    } else {
      await _secureStorage.delete(key: key);
    }
  }

  Future<void> clearAll() async {
    if (_isWeb) {
      await _initFuture;
      await _prefs!.clear();
    } else {
      await _secureStorage.deleteAll();
    }
  }

  // ============================================================
  // 📌 متدهای توکن (جدید)
  // ============================================================

  Future<void> saveTokens({
    required String access,
    String? refresh,
    String? userType,
  }) async {
    if (userType == 'staff') {
      await write('access_token', access);
      if (refresh != null) {
        await write('refresh_token', refresh);
      }
    } else {
      // customer یا pre_auth
      await write('customer_access_token', access);
      if (refresh != null) {
        await write('customer_refresh_token', refresh);
      }
    }
  }

  Future<void> clearTokens() async {
    await delete('access_token');
    await delete('refresh_token');
    await delete('customer_access_token');
    await delete('customer_refresh_token');
    await delete('user_type');
  }

  /// توکن همان نوع حسابِ ذخیره‌شده — بدون fallback بین‌نوعی.
  ///
  /// اگر توکن نوع دیگر جای خالی را پر کند، نشست مشتری بی‌صدا به نشست ادمین
  /// تبدیل می‌شود و خرید self-service (اشتراک/سهمیه) با `CUSTOMER_REQUIRED`
  /// می‌شکند.
  Future<String?> getAccessToken() async {
    final userType = await read('user_type');
    return userType == 'staff'
        ? await read('access_token')
        : await read('customer_access_token');
  }

  /// refresh بر اساس نوع حساب — همان قاعدهٔ getAccessToken.
  Future<String?> getRefreshToken() async {
    final userType = await read('user_type');
    return userType == 'staff'
        ? await read('refresh_token')
        : await read('customer_refresh_token');
  }

  Future<void> saveUserType(String type) async {
    await write('user_type', type);
  }

  Future<void> clearUserType() async {
    await delete('user_type');
  }

  Future<String?> getUserType() async {
    return await read('user_type');
  }

  Future<void> saveUser(Map<String, dynamic> user) async {
    await write('user_data', jsonEncode(user));
  }

  /// پروفایل ذخیره‌شده در آخرین لاگین. روی وب هر رفرش یک ایزولیت تازه است و
  /// `_user` در حافظه می‌میرد؛ بدون این بازیابی هدر به «کاربر» برمی‌گردد.
  Future<Map<String, dynamic>?> getUser() async {
    final raw = await read('user_data');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      // نسخه‌های قبلی به‌جای JSON، خروجی toString() ذخیره می‌کردند.
      return null;
    }
  }

  Future<void> clearUser() async {
    await delete('user_data');
  }

  // ============================================================
  // 📌 متدهای کمکی
  // ============================================================

  Future<bool> hasValidToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    await clearTokens();
    await clearUserType();
  }
}
