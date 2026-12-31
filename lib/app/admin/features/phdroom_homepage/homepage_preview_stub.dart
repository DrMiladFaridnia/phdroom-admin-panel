import 'package:flutter/material.dart';

class HomepagePreview extends StatelessWidget {
  const HomepagePreview({
    required this.fields,
    required this.onSelect,
    super.key,
  });

  final Map<String, String> fields;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => const Center(
    child: Text('پیش‌نمایش تعاملی صفحهٔ اصلی در نسخهٔ وب پنل در دسترس است.'),
  );
}
