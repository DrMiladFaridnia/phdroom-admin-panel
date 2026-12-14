export 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/_get_image.dart';

// lib/app/core/helpers/fuctions/helper_functions.dart

String convertToPersianNumber(String input) {
  const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  String output = input;
  for (int i = 0; i < english.length; i++) {
    output = output.replaceAll(english[i], persian[i]);
  }
  return output;
}
