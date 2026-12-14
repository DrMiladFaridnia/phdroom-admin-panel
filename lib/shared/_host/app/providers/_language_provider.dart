import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class AppLanguageProvider extends ChangeNotifier {
  final locales = const <String, Locale>{"العربية": Locale('ar', 'SA')};

  Locale _currentLocale = const Locale("ar", "SA");
  Locale get currentLocale => _currentLocale;

  bool isRTL = true;

  void changeLocale(Locale? value) {
    if (value == null) return;
    _currentLocale = value;
    isRTL = true;
    AcnooAppTheme.setFontFamily('ar');
    notifyListeners();
  }
}
