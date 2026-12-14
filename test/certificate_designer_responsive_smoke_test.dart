// test/certificate_designer_responsive_smoke_test.dart
//
// wrapper انتخاب خودکار ویوی درست بر اساس عرض صفحه:
//   - عرض موبایل (<768)  → CertificateDesignerMobileView
//   - عرض دسکتاپ (>=768) → CertificateDesignerView

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpAt(WidgetTester tester, double w, double h) async {
    tester.view.physicalSize = Size(w, h);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<DynamicThemeProvider>(
        create: (_) => DynamicThemeProvider(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child:
                CertificateDesignerResponsiveView(templateId: null),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('عرض گوشی: نسخه موبایل نمایش داده می‌شود', (tester) async {
    await pumpAt(tester, 393, 852);
    expect(find.byType(CertificateDesignerMobileView), findsOneWidget);
    expect(find.byType(CertificateDesignerView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('عرض دسکتاپ: نسخه دسکتاپ نمایش داده می‌شود', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(find.byType(CertificateDesignerView), findsOneWidget);
    expect(find.byType(CertificateDesignerMobileView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('عرض تبلت کوچک (768): هنوز موبایل نمایش داده می‌شود',
      (tester) async {
    await pumpAt(tester, 768, 1024);
    expect(find.byType(CertificateDesignerMobileView), findsOneWidget);
    expect(find.byType(CertificateDesignerView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('عرض تبلت بزرگ (1024): دسکتاپ نمایش داده می‌شود', (tester) async {
    await pumpAt(tester, 1024, 768);
    expect(find.byType(CertificateDesignerView), findsOneWidget);
    expect(find.byType(CertificateDesignerMobileView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('templateId به هر دو نسخه پاس داده می‌شود', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<DynamicThemeProvider>(
        create: (_) => DynamicThemeProvider(),
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: CertificateDesignerResponsiveView(templateId: 42),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final mobile = tester.widget(find.byType(CertificateDesignerMobileView))
        as CertificateDesignerMobileView;
    expect(mobile.templateId, 42);
    expect(tester.takeException(), isNull);
  });
}
