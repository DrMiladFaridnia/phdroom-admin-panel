// lib/app/services/biometric_auth_service.dart
//
// ورود سریع با اثرانگشت / Face ID — فقط اپ نصبی.
// اعتبارنامه در Keystore/Keychain ایزوله ذخیره می‌شود؛ ورود همچنان از
// fallback-login سرور می‌گذرد (ضد brute-force سمت سرور حفظ می‌شود).

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';

/// ارقام فارسی/عربی → انگلیسی و حذف غیررقم.
String biometricDigitsOnly(String raw) =>
    raw.trim().toEnglishDigit().replaceAll(RegExp(r'\D'), '');

/// نرمال‌سازی موبایل ایران به فرم `09xxxxxxxxx`.
String biometricNormalizePhone(String raw) {
  var p = biometricDigitsOnly(raw);
  if (p.startsWith('98') && p.length == 12) {
    p = '0${p.substring(2)}';
  }
  if (p.length == 10 && p.startsWith('9')) {
    p = '0$p';
  }
  return p;
}

String biometricNormalizeNationalId(String raw) => biometricDigitsOnly(raw);

class BiometricCredentials {
  const BiometricCredentials({
    required this.phone,
    required this.nationalId,
    required this.accountType,
    this.userId,
  });

  final String phone;
  final String nationalId;
  final String accountType; // customer | staff
  final String? userId;
}

enum BiometricUnlockResult {
  success,
  cancelled,
  failed,
  lockedOut,
  notEnabled,
  enrollmentChanged,
  unavailable,
}

class BiometricStatus {
  const BiometricStatus({
    required this.supported,
    required this.enabled,
    required this.lockedOut,
    required this.label,
    this.enabledAtIso,
    this.failedAttempts = 0,
    this.lockRemainingSec = 0,
  });

  final bool supported;
  final bool enabled;
  final bool lockedOut;
  final String label;
  final String? enabledAtIso;
  final int failedAttempts;
  final int lockRemainingSec;
}

class BiometricAuthService {
  BiometricAuthService._();
  static final BiometricAuthService instance = BiometricAuthService._();

  final LocalAuthentication _auth = LocalAuthentication();

  /// خزانهٔ جدا از توکن‌های عمومی — بدون لاگ و بدون iCloud sync.
  static const FlutterSecureStorage _vault = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: 'hatef_biometric_vault',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false,
      accountName: 'hatef_biometric_login',
    ),
  );

  static const _kBlob = 'bio_cred_v1';
  static const _kEnabled = 'bio_enabled_v1';
  static const _kEnroll = 'bio_enroll_sig_v1';
  static const _kFails = 'bio_fail_count_v1';
  static const _kLockUntil = 'bio_lock_until_v1';
  static const _kEnabledAt = 'bio_enabled_at_v1';

  /// کلیدهای قدیمی روی StorageService عمومی (مهاجرت یک‌باره).
  static const _legacyEnabled = 'biometric_login_enabled';
  static const _legacyPhone = 'biometric_phone';
  static const _legacyNid = 'biometric_national_id';
  static const _legacyType = 'biometric_account_type';

  static const maxFailedAttempts = 5;
  static const lockoutMinutes = 15;

  bool get isSupportedPlatform => isNativeApp && !kIsWeb;

  Future<bool> canCheckBiometrics() async {
    if (!isSupportedPlatform) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<String> biometricLabel() async {
    if (!isSupportedPlatform) return 'بیومتریک';
    try {
      final types = await _auth.getAvailableBiometrics();
      final hasFace = types.contains(BiometricType.face);
      final hasFinger = types.contains(BiometricType.fingerprint);
      if (hasFace && hasFinger) return 'اثرانگشت / تشخیص چهره';
      if (hasFace) return 'تشخیص چهره';
      if (hasFinger) return 'اثرانگشت';
      if (types.contains(BiometricType.iris)) return 'عنبیه';
      if (types.isNotEmpty) return 'بیومتریک دستگاه';
    } catch (_) {}
    return 'اثرانگشت';
  }

  Future<String> _enrollmentSignature() async {
    try {
      final types = await _auth.getAvailableBiometrics();
      final names = types.map((e) => e.name).toList()..sort();
      return names.join('|');
    } catch (_) {
      return '';
    }
  }

  Future<bool> isEnabled() async {
    if (!isSupportedPlatform) return false;
    await _migrateLegacyIfNeeded();
    final v = await _vault.read(key: _kEnabled);
    return v == '1';
  }

  /// نوع حساب ذخیره‌شده برای ورود سریع (حتی اگر قفل موقت باشد).
  Future<String?> storedAccountType() async {
    if (!await isEnabled()) return null;
    final raw = await _vault.read(key: _kBlob);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final type = (map['account_type']?.toString() ?? '').trim();
      if (type == 'staff' || type == 'customer') return type;
    } catch (_) {}
    return null;
  }

  Future<bool> isLockedOut() async {
    final until = await _lockUntilMs();
    if (until <= 0) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now >= until) {
      await _vault.delete(key: _kLockUntil);
      await _vault.write(key: _kFails, value: '0');
      return false;
    }
    return true;
  }

  Future<int> _lockUntilMs() async {
    final raw = await _vault.read(key: _kLockUntil);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<int> failedAttempts() async {
    return int.tryParse(await _vault.read(key: _kFails) ?? '0') ?? 0;
  }

  Future<BiometricStatus> status() async {
    final hardwareOk = await canCheckBiometrics();
    final vaultOn = await isEnabled();
    // منبع حقیقت برای «فعال بودن» خزانه است؛ سخت‌افزار فقط برای UI کمکی است.
    final locked = vaultOn && await isLockedOut();
    final label = await biometricLabel();
    final fails = await failedAttempts();
    final until = await _lockUntilMs();
    final now = DateTime.now().millisecondsSinceEpoch;
    final remain = locked && until > now ? ((until - now) / 1000).ceil() : 0;
    return BiometricStatus(
      supported: hardwareOk || vaultOn,
      enabled: vaultOn,
      lockedOut: locked,
      label: label,
      enabledAtIso: await _vault.read(key: _kEnabledAt),
      failedAttempts: fails,
      lockRemainingSec: remain,
    );
  }

  Future<BiometricCredentials?> credentials() async {
    if (!await isEnabled()) return null;
    if (await isLockedOut()) return null;
    if (!await _enrollmentStillValid()) {
      await disable(requireAuth: false);
      return null;
    }
    final raw = await _vault.read(key: _kBlob);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final phone = (map['phone']?.toString() ?? '').trim();
      final nid = (map['national_id']?.toString() ?? '').trim();
      final type = (map['account_type']?.toString() ?? 'customer').trim();
      final userId = map['user_id']?.toString();
      if (phone.isEmpty || nid.isEmpty) return null;
      return BiometricCredentials(
        phone: phone,
        nationalId: nid,
        accountType: type == 'staff' ? 'staff' : 'customer',
        userId: (userId != null && userId.isNotEmpty) ? userId : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> _enrollmentStillValid() async {
    final stored = (await _vault.read(key: _kEnroll) ?? '').trim();
    if (stored.isEmpty) return true; // نسخه‌های بدون امضا — یک‌بار قبول
    final current = await _enrollmentSignature();
    // اگر سنسور موقتاً لیست خالی داد، اعتبارنامه را پاک نکن
    if (current.isEmpty) return true;
    return current == stored;
  }

  Future<bool> authenticate({
    String reason = 'برای ورود به حساب، هویت خود را تأیید کنید',
  }) async {
    final result = await authenticateDetailed(reason: reason);
    return result == BiometricUnlockResult.success;
  }

  /// نتیجهٔ دقیق پرامپت سیستم (لغو / شکست / موفقیت).
  Future<BiometricUnlockResult> authenticateDetailed({
    String reason = 'برای ورود به حساب، هویت خود را تأیید کنید',
  }) async {
    if (!isSupportedPlatform) return BiometricUnlockResult.unavailable;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return ok
          ? BiometricUnlockResult.success
          : BiometricUnlockResult.failed;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return BiometricUnlockResult.cancelled;
      }
      // بعضی دستگاه‌ها biometricOnly را پشتیبانی نمی‌کنند — یک‌بار با PIN/اثرانگشت
      try {
        final ok = await _auth.authenticate(
          localizedReason: reason,
          biometricOnly: false,
          persistAcrossBackgrounding: true,
        );
        return ok
            ? BiometricUnlockResult.success
            : BiometricUnlockResult.failed;
      } on LocalAuthException catch (e2) {
        if (e2.code == LocalAuthExceptionCode.userCanceled ||
            e2.code == LocalAuthExceptionCode.systemCanceled) {
          return BiometricUnlockResult.cancelled;
        }
        return BiometricUnlockResult.failed;
      } catch (_) {
        return BiometricUnlockResult.failed;
      }
    } catch (_) {
      return BiometricUnlockResult.failed;
    }
  }

  /// ورود: بیومتریک → در صورت موفقیت اعتبارنامه؛ در شکست شمارنده و قفل.
  Future<(BiometricUnlockResult, BiometricCredentials?)> unlockForLogin({
    String reason = 'ورود به حساب با تأیید هویت دستگاه',
  }) async {
    if (!isSupportedPlatform) {
      return (BiometricUnlockResult.unavailable, null);
    }
    if (!await isEnabled()) {
      return (BiometricUnlockResult.notEnabled, null);
    }
    if (await isLockedOut()) {
      return (BiometricUnlockResult.lockedOut, null);
    }
    if (!await _enrollmentStillValid()) {
      await disable(requireAuth: false);
      return (BiometricUnlockResult.enrollmentChanged, null);
    }

    final authResult = await authenticateDetailed(reason: reason);
    if (authResult == BiometricUnlockResult.cancelled) {
      return (BiometricUnlockResult.cancelled, null);
    }
    if (authResult != BiometricUnlockResult.success) {
      final locked = await _registerFailure();
      return (
        locked ? BiometricUnlockResult.lockedOut : BiometricUnlockResult.failed,
        null,
      );
    }

    await _clearFailures();
    // بعد از تأیید موفق، مستقیم از خزانه بخوان (بدون تکرار چک قفل)
    final raw = await _vault.read(key: _kBlob);
    if (raw == null || raw.isEmpty) {
      return (BiometricUnlockResult.notEnabled, null);
    }
    try {
      final map = jsonDecode(raw);
      if (map is! Map) {
        return (BiometricUnlockResult.notEnabled, null);
      }
      final phone = biometricNormalizePhone(
        (map['phone']?.toString() ?? ''),
      );
      final nid = biometricNormalizeNationalId(
        (map['national_id']?.toString() ?? ''),
      );
      final type = (map['account_type']?.toString() ?? 'customer').trim();
      final userId = map['user_id']?.toString();
      if (phone.length != 11 || !phone.startsWith('09') || nid.length != 10) {
        return (BiometricUnlockResult.notEnabled, null);
      }
      return (
        BiometricUnlockResult.success,
        BiometricCredentials(
          phone: phone,
          nationalId: nid,
          accountType: type == 'staff' ? 'staff' : 'customer',
          userId: (userId != null && userId.isNotEmpty) ? userId : null,
        ),
      );
    } catch (_) {
      return (BiometricUnlockResult.notEnabled, null);
    }
  }

  Future<bool> _registerFailure() async {
    final next = (await failedAttempts()) + 1;
    await _vault.write(key: _kFails, value: '$next');
    if (next >= maxFailedAttempts) {
      final until = DateTime.now()
          .add(const Duration(minutes: lockoutMinutes))
          .millisecondsSinceEpoch;
      await _vault.write(key: _kLockUntil, value: '$until');
      // قفل موقت — اعتبارنامه پاک نمی‌شود تا بعد از OTP بتوان دوباره فعال کرد
      return true;
    }
    return false;
  }

  Future<void> _clearFailures() async {
    await _vault.write(key: _kFails, value: '0');
    await _vault.delete(key: _kLockUntil);
  }

  Future<bool> enable({
    required String phone,
    required String nationalId,
    required String accountType,
    String? userId,
  }) async {
    if (!isSupportedPlatform) return false;
    if (!await canCheckBiometrics()) return false;
    if (await isLockedOut()) return false;

    final phoneClean = biometricNormalizePhone(phone);
    final nidClean = biometricNormalizeNationalId(nationalId);
    if (phoneClean.length != 11 || !phoneClean.startsWith('09')) return false;
    if (nidClean.length != 10) return false;

    final ok = await authenticate(
      reason: 'فعال‌سازی ورود سریع با ${await biometricLabel()}',
    );
    if (!ok) return false;

    await _persistCredentials(
      phone: phoneClean,
      nationalId: nidClean,
      accountType: accountType,
      userId: userId,
    );
    await _vault.write(key: _kEnabled, value: '1');
    await _vault.write(
      key: _kEnroll,
      value: await _enrollmentSignature(),
    );
    await _vault.write(
      key: _kEnabledAt,
      value: DateTime.now().toUtc().toIso8601String(),
    );
    await _clearFailures();
    await _purgeLegacyKeys();
    return true;
  }

  /// به‌روزرسانی خاموش پس از ویرایش پروفایل (بدون پرامپت).
  Future<void> updateStoredCredentials({
    required String phone,
    required String nationalId,
    required String accountType,
    String? userId,
  }) async {
    if (!await isEnabled()) return;
    final phoneClean = biometricNormalizePhone(phone);
    final nidClean = biometricNormalizeNationalId(nationalId);
    if (phoneClean.length != 11 || !phoneClean.startsWith('09')) return;
    if (nidClean.length != 10) return;
    await _persistCredentials(
      phone: phoneClean,
      nationalId: nidClean,
      accountType: accountType,
      userId: userId,
    );
  }

  Future<void> _persistCredentials({
    required String phone,
    required String nationalId,
    required String accountType,
    String? userId,
  }) async {
    final blob = jsonEncode({
      'phone': phone,
      'national_id': nationalId,
      'account_type': accountType == 'staff' ? 'staff' : 'customer',
      if (userId != null && userId.trim().isNotEmpty) 'user_id': userId.trim(),
      'v': 1,
    });
    await _vault.write(key: _kBlob, value: blob);
  }

  /// غیرفعال‌سازی؛ پیش‌فرض نیاز به تأیید بیومتریک دارد.
  Future<bool> disable({bool requireAuth = true}) async {
    if (requireAuth && await isEnabled()) {
      final ok = await authenticate(
        reason: 'برای غیرفعال‌سازی ورود سریع، هویت خود را تأیید کنید',
      );
      if (!ok) return false;
    }
    await _vault.delete(key: _kBlob);
    await _vault.delete(key: _kEnabled);
    await _vault.delete(key: _kEnroll);
    await _vault.delete(key: _kFails);
    await _vault.delete(key: _kLockUntil);
    await _vault.delete(key: _kEnabledAt);
    await _purgeLegacyKeys();
    return true;
  }

  /// پاک‌سازی بدون پرامپت — برای خروج امن از این دستگاه.
  Future<void> wipeLocal() async {
    await disable(requireAuth: false);
  }

  Future<void> _migrateLegacyIfNeeded() async {
    final already = await _vault.read(key: _kEnabled);
    if (already == '1') {
      await _purgeLegacyKeys();
      return;
    }
    try {
      final legacy = StorageService();
      final on = await legacy.read(_legacyEnabled);
      if (on != '1' && on != 'true') return;
      final phone = (await legacy.read(_legacyPhone) ?? '').trim();
      final nid = (await legacy.read(_legacyNid) ?? '').trim();
      final type = (await legacy.read(_legacyType) ?? 'customer').trim();
      if (phone.isEmpty || nid.isEmpty) {
        await _purgeLegacyKeys();
        return;
      }
      await _persistCredentials(
        phone: phone,
        nationalId: nid,
        accountType: type,
      );
      await _vault.write(key: _kEnabled, value: '1');
      await _vault.write(
        key: _kEnroll,
        value: await _enrollmentSignature(),
      );
      await _vault.write(
        key: _kEnabledAt,
        value: DateTime.now().toUtc().toIso8601String(),
      );
      await _purgeLegacyKeys();
    } catch (_) {
      // مهاجرت اختیاری است
    }
  }

  Future<void> _purgeLegacyKeys() async {
    try {
      final legacy = StorageService();
      await legacy.delete(_legacyEnabled);
      await legacy.delete(_legacyPhone);
      await legacy.delete(_legacyNid);
      await legacy.delete(_legacyType);
    } catch (_) {}
  }
}
