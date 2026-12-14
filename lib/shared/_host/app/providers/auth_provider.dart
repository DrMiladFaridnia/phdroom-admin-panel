// lib/app/providers/auth_provider.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/services/biometric_auth_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/local_push_sync_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/push_notification_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/auth_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/matchmaking/services/matchmaking_form_store.dart';
import 'package:smart_admin_app/shared/_host/app/routes/auth_session_route_pulse.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _active = this;
  }

  /// برای همگام‌سازی پاک شدن توکن از interceptor (انقضای خودکار).
  static AuthProvider? _active;
  static AuthProvider? get active => _active;

  void _notifyAuthRoute() {
    notifyListeners();
    AuthSessionRoutePulse.instance.ping();
  }

  final AuthService _authService = AuthService();
  final StorageService _storage = StorageService();

  bool _isLoading = false;
  String? _errorMessage;

  String? _userType;
  UserModel? _user;
  Map<String, dynamic>? _availableAccounts;
  String? _phoneNumber;
  bool _isAuthenticated = false;
  /// قفل اثرانگشت مشتری قبل از ورود به اپ (نشست توکن حفظ می‌شود).
  bool _sessionUnlocked = true;
  List<RoleModel> _roles = [];
  bool _needsRoleSelection = false;
  /// 403 auth_policy: فرم ورود نباید toast بزند (مسیر /auth-policy فعال است).
  bool _authPolicyPending = false;
  /// بعد از تعویض نقش شل منو و دامنه را از نو می‌چیند.
  int _sessionEpoch = 0;
  bool _forceScopeResolve = false;

  // ✅ centerId و regionId فعلی (نشست پنل). پیش‌فرض -1/-1 است تا اشتباهاً
  // روی سنبلهٔ «مدیریت کل / بهار نکو» (region=0) ننشیند.
  int _currentCenterId = -1;
  int _currentRegionId = -1;

  // ✅ مرکز/منطقه‌ی ذخیره‌شده‌ی متقاضی (customer) — باید region جانا باشد، نه 0
  int _customerCenterId = -1;
  int _customerRegionId = -1;

  // جنسیت متقاضی روی استور می‌نشیند. تم اپ برای همه آبی برند است.
  String? _customerGender;
  String? get customerGender => _customerGender;

  // ============================================================
  // 📌 Getters
  // ============================================================
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get userType => _userType;
  UserModel? get user => _user;
  Map<String, dynamic>? get availableAccounts => _availableAccounts;
  String? get phoneNumber => _phoneNumber;
  bool get isAuthenticated => _isAuthenticated;
  /// اگر false باشد مشتری باید اول اثرانگشت بزند (توکن هنوز معتبر است).
  bool get sessionUnlocked => _sessionUnlocked;
  List<RoleModel> get roles => _roles;
  bool get needsRoleSelection => _needsRoleSelection;
  bool get authPolicyPending => _authPolicyPending;
  int get sessionEpoch => _sessionEpoch;

  void markNeedsRoleSelection(bool value) {
    _needsRoleSelection = value;
  }

  void clearAuthPolicyPending() {
    _authPolicyPending = false;
  }

  /// یک‌بار مصرف: شل بعد از تعویض به حساب همکار، دامنهٔ قبلی متقاضی را دور می‌ریزد.
  bool consumeForceScopeResolve() {
    final pending = _forceScopeResolve;
    _forceScopeResolve = false;
    return pending;
  }
  int get currentCenterId => _currentCenterId;
  int get currentRegionId => _currentRegionId;
  int get customerCenterId => _customerCenterId;
  int get customerRegionId => _customerRegionId;

  // 📌 دیالوگ «انتخاب مرکز / از کجایی؟» برای متقاضی حذف شده است: اسکوپ او
  //    همیشه از پروفایل خودش می‌آید (ناحیه‌ای مثل جانا/۲۹ یا مجموعهٔ گستر 0/0)
  //    و پس از تلفیق مراکز هیچ گزینه‌ای برای انتخاب باقی نمانده. پس هیچ
  //    getter‌ای برای «نیاز به انتخاب» وجود ندارد و نباید دوباره اضافه شود.

  // ============================================================
  // ✅ 📌 استخراج center_id / region_id متقاضی از پاسخ لاگین
  // ============================================================
  void _applyCustomerContext(Map<String, dynamic>? user) {
    if (user == null) return;

    final centerId = user['center_id'];
    final regionId = user['region_id'];

    if (centerId != null) {
      _customerCenterId = int.tryParse(centerId.toString()) ?? -1;
      // روی استور می‌نشیند تا رفرشِ صفحه (وب) دامنه را از دست ندهد؛ وگرنه
      // شل کاربر را در (-1, 0) یعنی «مدیریت کل / بهار نکو» می‌نشاند.
      _storage.write('customer_center_id', '$_customerCenterId');
    }
    if (regionId != null) {
      _customerRegionId = int.tryParse(regionId.toString()) ?? -1;
      _storage.write('customer_region_id', '$_customerRegionId');
    }
    // نشست پنل هم همان دامنهٔ پروفایل متقاضی را بگیرد تا main.dart با
    // currentRegionId=0 اشتباهاً بهار نکو را بار نکند.
    if (_customerRegionId > 0 || _customerCenterId > 0) {
      _currentCenterId = _customerCenterId;
      _currentRegionId = _customerRegionId;
    }
    final gender = user['gender'];
    if (gender != null && gender.toString().isNotEmpty) {
      _customerGender = gender.toString();
      // fire-and-forget — بازیابی تم پس از باز کردن دوبارهٔ اپ
      _storage.write('customer_gender', _customerGender!);
    }
  }

  // ============================================================
  // ✅ 📌 به‌روزرسانی مرکز/مجموعه‌ی انتخاب‌شده‌ی متقاضی
  // ============================================================
  void updateCustomerCenter({required int centerId, required int regionId}) {
    _customerCenterId = centerId;
    _customerRegionId = regionId;
    notifyListeners();
    debugPrint(
      '🔵 AuthProvider customer center updated: centerId=$centerId, regionId=$regionId',
    );
  }

  bool get isPreAuth => _userType == 'pre_auth';
  // Stage2: (_userType == 'customer') removed — use userType == 'customer' or isStaff.
  bool get isStaff => _userType == 'staff';
  bool get isBoth => _userType == 'both';

  /// توکن را بنویس، نشست را باز کن، روتر را بیدار کن — نقش‌ها را بلاک نکن.
  /// قبلاً `await loadUserRoles()` بعد از OTP صفحه را تا پاسخ سرور نگه می‌داشت.
  Future<void> _commitSession({
    required String userType,
    required String access,
    String? refresh,
    bool fetchRoles = false,
  }) async {
    _userType = userType;
    _isAuthenticated = true;
    _sessionUnlocked = true;
    await _storage.saveTokens(
      access: access,
      refresh: refresh,
      userType: userType,
    );
    await _storage.saveUserType(userType);
    _notifyAuthRoute();
    if (fetchRoles) {
      unawaited(loadUserRoles());
    }
    // بعد از OTP/لاگین باید توکن FCM + domestic ثبت شود؛ قبلاً فقط بوت
    // اگر از قبل لاگین بود صدا زده می‌شد → DeviceToken خالی می‌ماند.
    unawaited(syncPushRegistration());
  }

  /// W0-06: پس از تکمیل MFA / تعیین رمز — توکن SimpleJWT کارمند.
  /// نقش‌ها را await می‌کند تا مسیریابی نقش/مرکز کور به /dashboard نرود.
  Future<void> applyExternalStaffTokens({
    required String access,
    required String refresh,
  }) async {
    _authPolicyPending = false;
    await _commitSession(
      userType: 'staff',
      access: access,
      refresh: refresh,
      fetchRoles: false,
    );
    await loadUserRoles();
  }

  // ============================================================
  // ✅ 📌 به‌روزرسانی centerId و regionId
  // ============================================================
  void updateContext({required int centerId, required int regionId}) {
    if (_currentCenterId != centerId || _currentRegionId != regionId) {
      _currentCenterId = centerId;
      _currentRegionId = regionId;
      // Persist staff active center so browser refresh keeps «مرکز فعال: تابان»
      // (and Hatef / دل‌آرام) instead of falling back to unset / مدیریت کل.
      if (!(_userType == 'customer')) {
        unawaited(_storage.write('staff_center_id', '$centerId'));
        unawaited(_storage.write('staff_region_id', '$regionId'));
      }
      // Permissions را شل / PermissionCacheProvider درخت ویجت بار می‌کند —
      // اینجا PermissionCacheProvider جدا نساز (قبلاً نتیجه دور ریخته می‌شد).
      notifyListeners();
      debugPrint(
        '🔄 AuthProvider context updated: centerId=$centerId, regionId=$regionId',
      );
    }
  }

  // ============================================================
  // 📌 بازیابی سریع نشست از استور — بدون شبکه (برای بوت قبل از runApp)
  // ============================================================
  Future<void> restoreSessionFromStorage() async {
    final accessToken = await _storage.getAccessToken();
    final bio = BiometricAuthService.instance;
    final bioOn = await bio.isEnabled();
    final bioType = bioOn ? await bio.storedAccountType() : null;

    if (accessToken != null && accessToken.isNotEmpty) {
      _userType = await _storage.getUserType();

      // ادمین + اثرانگشت فعال → نشست را خاموش نگه دار تا حتماً لاگین
      // (با اثرانگشت روی صفحه ورود) انجام شود. توکن‌ها روی دیسک می‌مانند
      // تا fallbackLogin جایگزین‌شان کند؛ اثرانگشت پاک نمی‌شود.
      if (_userType == 'staff' && bioOn && bioType == 'staff') {
        _isAuthenticated = false;
        _sessionUnlocked = true;
        _user = null;
        _roles = [];
        _notifyAuthRoute();
        return;
      }

      _isAuthenticated = true;
      unawaited(syncPushRegistration());

      final storedUser = await _storage.getUser();
      if (storedUser != null) {
        _user = UserModel.fromJson(storedUser);
      }

      if (_userType == 'customer') {
        _customerGender = await _storage.read('customer_gender');
        _customerCenterId =
            int.tryParse(await _storage.read('customer_center_id') ?? '') ?? -1;
        _customerRegionId =
            int.tryParse(await _storage.read('customer_region_id') ?? '') ?? -1;
        // اگر کلیدهای دامنه در استور نبود، از خود user_data بردار
        // (جلوگیری از نشستن روی region=0 / بهار نکو بعد از رفرش وب).
        if ((_customerRegionId <= 0) && storedUser != null) {
          _applyCustomerContext(storedUser);
        }
        if (_customerRegionId > 0 || _customerCenterId > 0) {
          _currentCenterId = _customerCenterId;
          _currentRegionId = _customerRegionId;
        }

        // مشتری + اثرانگشت: توکن حفظ، ولی قبل از ورود باید اثرانگشت بزند
        _sessionUnlocked = !(bioOn && bioType == 'customer');
      } else {
        _sessionUnlocked = true;
        final storedCenter =
            int.tryParse(await _storage.read('staff_center_id') ?? '');
        final storedRegion =
            int.tryParse(await _storage.read('staff_region_id') ?? '');
        if (storedCenter != null &&
            storedRegion != null &&
            (storedCenter > 0 ||
                (storedCenter == -1 && storedRegion >= 0))) {
          _currentCenterId = storedCenter;
          _currentRegionId = storedRegion;
        }
      }
    } else {
      _isAuthenticated = false;
      _sessionUnlocked = true;
      _userType = null;
      _user = null;
      _roles = [];
    }

    _notifyAuthRoute();
  }

  /// پس از تأیید اثرانگشت مشتری — ورود به اپ بدون OTP دوباره.
  void unlockSession() {
    if (_sessionUnlocked) return;
    _sessionUnlocked = true;
    _notifyAuthRoute();
  }

  /// قفل دوبارهٔ نشست مشتری (مثلاً بعد از برگشت از پس‌زمینه).
  void lockSessionForBiometric() {
    if (!(_userType == 'customer') || _sessionUnlocked == false) return;
    _sessionUnlocked = false;
    _notifyAuthRoute();
  }

  /// انقضای خودکار توکن (مثلاً refresh شکست) — اثرانگشت را پاک نکن.
  Future<void> markSessionExpired() async {
    _isAuthenticated = false;
    _sessionUnlocked = true;
    _user = null;
    _userType = null;
    _roles = [];
    _needsRoleSelection = false;
    _availableAccounts = null;
    _phoneNumber = null;
    _errorMessage = null;
    _notifyAuthRoute();
  }

  /// پروفایل/نقش از شبکه — بعد از اولین فریم؛ UI را بلاک نمی‌کند.
  Future<void> hydrateSessionFromNetwork() async {
    if (!_isAuthenticated) return;
    try {
      if (_userType == 'staff') {
        // همیشه از شبکه تازه کن تا phone/national_id برای بیومتریک و ویرایش کامل باشد
        final profile = await _authService.getCurrentUser();
        if (profile != null) {
          _user = profile;
          await _storage.saveUser(profile.toJson());
          notifyListeners();
        }
        await loadUserRoles();
      }
    } catch (e) {
      debugPrint('⚠️ hydrateSessionFromNetwork: $e');
    }
  }

  // ============================================================
  // 📌 بررسی وضعیت لاگین — سازگاری با فراخوانی‌های قدیمی
  // ============================================================
  Future<void> checkAuthStatus() async {
    await restoreSessionFromStorage();
    // شبکه را بلاک نکن؛ caller می‌تواند hydrate را جدا صدا بزند.
    // برای مسیرهایی که هنوز await checkAuthStatus می‌کنند، hydrate در پس‌زمینه.
    unawaited(hydrateSessionFromNetwork());
  }

  // ============================================================
  // 📌 ارسال OTP
  // ============================================================
  Future<bool> sendOTP(String phone) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _authService.sendOTP(phone);

    _setLoading(false);

    if (result['success']) {
      _userType = result['user_type'];
      _phoneNumber = phone;
      _needsRoleSelection = false;

      if (result['user_type'] == 'both') {
        _availableAccounts = result['accounts'];
      }

      notifyListeners();
      return true;
    } else {
      _errorMessage = _extractErrorMessage(result);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 تأیید OTP
  // ============================================================
  Future<bool> verifyOTP(String phone, String otp) async {
    _setLoading(true);
    _errorMessage = null;
    _authPolicyPending = false;

    final result = await _authService.verifyOTP(phone, otp);

    _setLoading(false);

    if (result['success']) {
      _userType = result['user_type'];
      _needsRoleSelection = false;

      if (_userType == 'both') {
        _availableAccounts = result['accounts'];
        notifyListeners();
        return true;
      }

      if (_userType == 'pre_auth') {
        // اگر API شماره برنگرداند، همان شمارهٔ تأییدشدهٔ OTP را نگه دار
        // تا فرم تکمیل پروفایل دوباره OTP نخواهد.
        final apiPhone = (result['phone'] as String?)?.trim();
        _phoneNumber = (apiPhone != null && apiPhone.isNotEmpty)
            ? apiPhone
            : phone;
        _isAuthenticated = true;
        _sessionUnlocked = true;
        await _storage.saveTokens(
          access: result['access'],
          userType: 'pre_auth',
        );
        await _storage.saveUserType('pre_auth');
        notifyListeners();
        return true;
      }

      if (result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        unawaited(_storage.saveUser(_user!.toJson()));
      }
      _applyCustomerContext(result['user']);

      final type = _userType ?? 'customer';
      await _commitSession(
        userType: type,
        access: result['access'] as String,
        refresh: result['refresh'] as String?,
        // مسیرهای OTP قدیمی unawaited؛ staff_login_routing دوباره await می‌کند.
        fetchRoles: type == 'staff',
      );
      return true;
    } else {
      if (result['auth_policy'] == true) {
        _authPolicyPending = true;
        _errorMessage = null;
        notifyListeners();
        return false;
      }
      _errorMessage = _extractErrorMessage(result);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 انتخاب حساب (حالت both)
  // ============================================================
  Future<bool> selectAccount(String accountType) async {
    if (_phoneNumber == null) return false;

    _setLoading(true);
    _errorMessage = null;
    _authPolicyPending = false;

    final result = await _authService.selectAccount(_phoneNumber!, accountType);

    _setLoading(false);

    if (result['success']) {
      _availableAccounts = null;
      _needsRoleSelection = false;

      if (result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        unawaited(_storage.saveUser(_user!.toJson()));
      }
      _applyCustomerContext(result['user']);

      final type = (result['user_type'] as String?) ?? 'customer';
      await _commitSession(
        userType: type,
        access: result['access'] as String,
        refresh: result['refresh'] as String?,
        fetchRoles: type == 'staff',
      );
      return true;
    } else {
      if (result['auth_policy'] == true) {
        _authPolicyPending = true;
        _errorMessage = null;
        notifyListeners();
        return false;
      }
      _errorMessage = _extractErrorMessage(result);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 تعویض نقش (متقاضی ↔ همکار) بدون ورود دوباره
  // ============================================================
  /// برای نشان‌دادن دکمهٔ تعویض نقش فقط وقتی حساب دوم واقعاً وجود دارد.
  Future<({bool canSwitch, String label})> peekAccountLink() async {
    final result = await _authService.accountLink();
    if (result['success'] != true || result['can_switch'] != true) {
      return (canSwitch: false, label: '');
    }
    final label = (result['target_label'] as String?)?.trim() ?? '';
    return (canSwitch: true, label: label);
  }

  Future<bool> switchAccount() async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _authService.switchAccount();
    _setLoading(false);

    if (result['success'] == true && result['access'] is String) {
      final type = (result['user_type'] as String?) ?? 'customer';
      final rawUser = result['user'];
      final userMap = rawUser is Map
          ? Map<String, dynamic>.from(rawUser)
          : null;

      _roles = [];
      _needsRoleSelection = false;
      _availableAccounts = null;

      if (type == 'customer') {
        _applyCustomerContext(userMap);
        _forceScopeResolve = false;
      } else {
        _currentCenterId = -1;
        _currentRegionId = -1;
        _forceScopeResolve = true;
      }

      if (userMap != null) {
        if (type == 'customer' && userMap['phone_number'] == null) {
          userMap['phone_number'] = userMap['phone'];
        }
        _user = UserModel.fromJson(userMap);
        unawaited(_storage.saveUser(_user!.toJson()));
      }

      _sessionEpoch++;
      await _commitSession(
        userType: type,
        access: result['access'] as String,
        refresh: result['refresh'] as String?,
        fetchRoles: type == 'staff',
      );
      if (type == 'staff') {
        unawaited(hydrateSessionFromNetwork());
      }
      return true;
    }

    _errorMessage = _extractErrorMessage(result);
    notifyListeners();
    return false;
  }

  // ============================================================
  // 📌 ثبت‌نام بدون تأیید پیامکی (pre-signup)
  // ============================================================
  /// وقتی کاربر کد را دریافت نمی‌کند، همان حساب pre_auth بدون مُهر OTP ساخته
  /// می‌شود و جریان به «تکمیل پروفایل» می‌رود.
  Future<bool> preSignup(String phone) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _authService.preSignup(phone);

    _setLoading(false);

    if (result['success']) {
      _userType = 'pre_auth';
      _phoneNumber = (result['phone'] as String?) ?? phone;
      _availableAccounts = null;
      _needsRoleSelection = false;
      _isAuthenticated = true;
      _sessionUnlocked = true;
      await _storage.saveTokens(access: result['access'], userType: 'pre_auth');
      await _storage.saveUserType('pre_auth');
      notifyListeners();
      return true;
    }

    _errorMessage = _extractErrorMessage(result);
    notifyListeners();
    return false;
  }

  // ============================================================
  // 📌 تکمیل اطلاعات (pre_auth)
  // ============================================================
  Future<bool> completeProfile({
    required String firstName,
    required String lastName,
    required String nationalId,
    required String gender,
    required String birthDate,
  }) async {
    if (_phoneNumber == null) {
      _errorMessage = 'شماره تلفن یافت نشد';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    final result = await _authService.completeProfile(
      phone: _phoneNumber!,
      firstName: firstName,
      lastName: lastName,
      nationalId: nationalId,
      gender: gender,
      birthDate: birthDate,
    );

    _setLoading(false);

    if (result['success']) {
      _needsRoleSelection = false;
      if (result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        unawaited(_storage.saveUser(_user!.toJson()));
      }
      _applyCustomerContext(result['user']);
      await _commitSession(
        userType: 'customer',
        access: result['access'] as String,
      );
      return true;
    } else {
      _errorMessage = _extractErrorMessage(result);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 Fallback Login
  // ============================================================
  Future<bool> fallbackLogin(
    String nationalId,
    String phone, {
    String? accountType,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _authPolicyPending = false;

    final result = await _authService.fallbackLogin(
      nationalId,
      phone,
      accountType: accountType,
    );

    _setLoading(false);

    if (result['success']) {
      _needsRoleSelection = false;

      if (result['user'] != null) {
        _user = UserModel.fromJson(result['user']);
        unawaited(_storage.saveUser(_user!.toJson()));
      }
      _applyCustomerContext(result['user']);

      final type = (result['user_type'] as String?) ?? 'customer';
      await _commitSession(
        userType: type,
        access: result['access'] as String,
        refresh: result['refresh'] as String?,
        fetchRoles: type == 'staff',
      );
      return true;
    } else {
      if (result['auth_policy'] == true) {
        _authPolicyPending = true;
        _errorMessage = null;
        notifyListeners();
        return false;
      }
      _errorMessage = _extractErrorMessage(result);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 بارگذاری نقش‌های کاربر
  // ============================================================
  Future<void> loadUserRoles() async {
    try {
      _roles = await _authService.getUserRoles();
      // شل دامنه/منو را بعد از رسیدن نقش‌ها می‌چیند.
      _notifyAuthRoute();
    } catch (e) {
      // ignore
    }
  }

  // ============================================================
  // 📌 انتخاب نقش
  // ============================================================
  void selectRole(RoleModel role) {
    _needsRoleSelection = false;
    notifyListeners();
  }

  /// ذخیره ویرایش پروفایل خود کاربر (مشتری یا کارمند).
  Future<Map<String, dynamic>?> updateMyProfile(
    Map<String, dynamic> fields,
  ) async {
    _setLoading(true);
    _errorMessage = null;
    final result = (_userType == 'customer')
        ? await _authService.updateCustomerMe(fields)
        : await _authService.updateStaffMe(fields);
    _setLoading(false);

    if (result['success'] == true) {
      final data = result['data'];
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        if (isStaff) {
          _user = UserModel.fromJson(map);
          await _storage.saveUser(_user!.toJson());
        } else {
          _applyCustomerContext(map);
        }
      }
      notifyListeners();
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    }
    _errorMessage = _extractErrorMessage(result);
    notifyListeners();
    return null;
  }

  // ============================================================
  // 📌 خروج
  // ============================================================
  /// [wipeBiometric]: خروج دستی → اثرانگشت هم خاموش شود و باید دوباره فعال شود.
  /// انقضای خودکار نباید این را صدا بزند؛ از [markSessionExpired] استفاده کنید.
  /// ثبت توکن FCM + شروع پشتیبان domestic (نت ملی) پس از ورود موفق.
  Future<void> syncPushRegistration() async {
    if (!_isAuthenticated) return;
    final role = (_userType == 'customer') ? 'customer' : 'staff';
    final centerId = (_userType == 'customer') ? _customerCenterId : _currentCenterId;
    final regionId = (_userType == 'customer') ? _customerRegionId : _currentRegionId;
    try {
      await PushNotificationService.instance.refreshAndRegisterToken(
        appRole: role,
        centerId: centerId,
        regionId: regionId,
      );
    } catch (_) {}
    try {
      await LocalPushSyncService.instance.start(
        appRole: role,
        centerId: centerId,
        regionId: regionId,
      );
    } catch (_) {}
  }

  Future<void> logout({bool wipeBiometric = true}) async {
    if (wipeBiometric) {
      await BiometricAuthService.instance.wipeLocal();
    }

    try {
      await PushNotificationService.instance.deactivateCurrentToken();
    } catch (_) {}
    try {
      await LocalPushSyncService.instance.deactivate();
    } catch (_) {}

    await _authService.logout();
    await _storage.clearTokens();
    await _storage.clearUserType();
    // نام/پروفایل نباید در مرورگر مشترک برای کاربر بعدی بماند.
    await _storage.clearUser();

    // Cache پرمیشن درخت ویجت با خروج/تعویض دامنه در شل پاک می‌شود —
    // اینجا نمونهٔ یتیم نساز.

    _userType = null;
    _user = null;
    _availableAccounts = null;
    _phoneNumber = null;
    _errorMessage = null;
    _authPolicyPending = false;
    _isAuthenticated = false;
    _sessionUnlocked = true;
    _roles = [];
    _needsRoleSelection = false;
    _currentCenterId = -1;
    _currentRegionId = -1;
    _customerCenterId = -1;
    _customerRegionId = -1;
    _customerGender = null;
    await _storage.delete('customer_gender');
    // دامنهٔ متقاضی نباید به کاربر بعدیِ همین مرورگر بچسبد.
    await _storage.delete('customer_center_id');
    await _storage.delete('customer_region_id');
    await _storage.delete('staff_center_id');
    await _storage.delete('staff_region_id');
    // پیش‌نویس قدیمیِ فرم همسان‌گزینی صاحب نداشت و به کاربر بعدی می‌چسبید.
    await MatchmakingFormStore.discardUnscoped();
    // سبد هم دستگاه‌محور است و بدون اسکپ کاربر به نشست بعدی می‌چسبید.
    await CartProvider.discardUnscoped();

    _notifyAuthRoute();
  }

  // ============================================================
  // 📌 Helpers
  // ============================================================
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _extractErrorMessage(Map<String, dynamic> result) {
    // 1️⃣ پیام اصلی (message) - رایج‌ترین حالت در این پروژه
    final message = result['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }

    // 2️⃣ خطاهای فیلدی (errors) - فقط وقتی واقعاً مقداری داشته باشند
    final errors = result['errors'];
    if (errors != null) {
      final first = _firstFieldError(errors);
      if (first != null) return first;
    }

    // 3️⃣ خطای عمومی (error) - می‌تواند رشته یا Map باشد
    final error = result['error'];
    if (error is String && error.trim().isNotEmpty) {
      return error.trim();
    }
    if (error is Map<String, dynamic>) {
      final nestedMessage = error['message'];
      if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
        return nestedMessage.trim();
      }
      final first = _firstFieldError(error['errors']);
      if (first != null) return first;
      final nested = _firstFieldError(error);
      if (nested != null) return nested;
    }

    // 4️⃣ جزئیات (detail)
    final detail = result['detail'];
    if (detail is String && detail.trim().isNotEmpty) {
      return detail.trim();
    }

    return 'خطا در انجام عملیات';
  }

  /// اولین پیام خطای معنی‌دار را از ساختارهای مختلف errors استخراج می‌کند
  String? _firstFieldError(dynamic errors) {
    if (errors == null) return null;

    if (errors is Map) {
      // non_field_errors اولویت دارد
      for (final key in const ['non_field_errors', 'message', 'detail']) {
        if (errors.containsKey(key)) {
          final first = _firstFieldError(errors[key]);
          if (first != null) return first;
        }
      }
      for (final entry in errors.entries) {
        final value = entry.value;
        final first = _firstFieldError(value);
        if (first != null) return first;
      }
      return null;
    }

    if (errors is List) {
      for (final item in errors) {
        final first = _firstFieldError(item);
        if (first != null) return first;
      }
      return null;
    }

    final text = errors.toString().trim();
    if (text.isEmpty) return null;
    if (text.toLowerCase() == 'null') return null;
    return text;
  }
}
