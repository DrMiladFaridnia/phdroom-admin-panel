// تست سیم‌کشی صفحه راهنما (onboarding) به محتوای ثابت «راهنما».
// قانون #۸۷: اسلاید ۱ با ردیف کارت CMS (عنوان|توضیح) بازنویسی می‌شود و
// در نبود محتوا همان متن‌های fallback کد نمایش داده می‌شود.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/onboarding/pages/onboarding_screen.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';

class _CmsBlogService extends BlogService {
  _CmsBlogService(this._cms);

  final Map<String, String> _cms;

  @override
  Future<Map<String, dynamic>> getStaticContents(
    List<String> keys, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    final data = <String, BlogPost?>{};
    for (final k in keys) {
      final body = _cms[k];
      data[k] = body == null
          ? null
          : BlogPost(
              id: keys.indexOf(k) + 1,
              title: 't',
              summary: '',
              body: body,
              key: k,
              sortOrder: 0,
              isActive: true,
            );
    }
    return {'success': true, 'data': data};
  }
}

Widget _harness(BlogService service) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(
          create: (_) => StaticContentProvider(service: service),
        ),
      ],
      child: const MaterialApp(home: OnboardingScreen()),
    );

void main() {
  testWidgets('اسلاید ۱ از CMS خوانده می‌شود', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness(_CmsBlogService({
      StaticContentKeys.onboardingSlide1:
          '<p>عنوان سی‌ام اسلاید|توضیح سی‌ام اسلاید</p>',
    })));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('عنوان سی‌ام اسلاید'), findsOneWidget);
    expect(find.text('توضیح سی‌ام اسلاید'), findsOneWidget);
    expect(find.textContaining('انتخابی آگاهانه'), findsNothing);
  });

  testWidgets('بدون محتوا fallback کد باقی می‌ماند', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness(_CmsBlogService(const {})));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.textContaining('انتخابی آگاهانه'), findsOneWidget);
    expect(find.textContaining('ورود به حساب کاربری'), findsOneWidget);
  });
}
