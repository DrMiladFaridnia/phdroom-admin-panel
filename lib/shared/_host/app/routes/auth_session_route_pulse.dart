// نبض روتر برای تغییر نشست — فایل برگ بدون وابستگی به providers/pages.

import 'package:flutter/foundation.dart';

class AuthSessionRoutePulse extends ChangeNotifier {
  AuthSessionRoutePulse._();
  static final AuthSessionRoutePulse instance = AuthSessionRoutePulse._();
  void ping() => notifyListeners();
}
