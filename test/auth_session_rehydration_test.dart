// test/auth_session_rehydration_test.dart
//
// بازیابی نام کاربر پس از رفرشِ صفحه (ایزولیت تازه): توکن معتبر به‌تنهایی نام
// را برنمی‌گرداند؛ `_user` باید از همان پروفایلی که در لاگین ذخیره شده بخوانده
// شود، وگرنه هدر تا لاگین بعدی «کاربر» نمایش می‌دهد.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage = StorageService();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'saveUser/getUser پروفایل را به‌صورت JSON قابل‌خواندن round-trip می‌کند',
    () async {
      await storage.saveUser({
        'id': 7,
        'username': 'reza',
        'email': '',
        'full_name': 'رضا مخاطب',
      });

      final restored = await storage.getUser();
      expect(restored?['full_name'], 'رضا مخاطب');
      expect(restored?['id'], 7);
    },
  );

  test('مقدار قدیمیِ غیرJSON باعث خطا نمی‌شود و null برمی‌گرداند', () async {
    await storage.write('user_data', '{id: 7, full_name: رضا}');
    expect(await storage.getUser(), isNull);
  });

  // نوع حساب customer نگه داشته می‌شود تا مسیر roles/permissions (شبکه) در
  // تست اجرا نشود و فقط بازیابی پروفایل سنجیده شود.
  test(
    'checkAuthStatus پس از رفرش، نام کاربر را از استور برمی‌گرداند',
    () async {
      await storage.saveTokens(access: 'CUSTOMER-ACCESS', userType: 'customer');
      await storage.saveUserType('customer');
      await storage.saveUser({
        'id': 7,
        'username': '09120000000',
        'email': '',
        'full_name': 'رضا مخاطب',
      });

      final freshSession = AuthProvider();
      await freshSession.checkAuthStatus();

      expect(freshSession.isAuthenticated, isTrue);
      expect(freshSession.user?.fullName, 'رضا مخاطب');
    },
  );

  test('خروج، پروفایل ذخیره‌شده را هم پاک می‌کند', () async {
    await storage.saveUser({'id': 7, 'username': 'reza', 'full_name': 'رضا'});
    expect(await storage.getUser(), isNotNull);

    await storage.clearUser();
    expect(await storage.getUser(), isNull);
  });
}
