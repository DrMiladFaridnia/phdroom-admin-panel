import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('advanced settings expand does not throw bool/double PageStorage clash',
      (tester) async {
    final pageStorageTypeErrors = <Object>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      // Overflowهای از قبل موجود را نادیده بگیر؛ فقط تداخل PageStorage مهم است.
      if (msg.contains("type 'bool' is not a subtype of type 'double?'") ||
          msg.contains('_elements.contains(element)')) {
        pageStorageTypeErrors.add(details.exception);
      }
    };
    addTearDown(() {
      FlutterError.onError = oldOnError;
    });

    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CertificateDesignerView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    final advanced = find.text('تنظیمات پیشرفته');
    expect(advanced, findsOneWidget);
    await tester.ensureVisible(advanced);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(advanced);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('موقعیت افقی'), findsOneWidget);
    expect(find.text('موقعیت عمودی'), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(pageStorageTypeErrors, isEmpty, reason: pageStorageTypeErrors.join('\n'));
  });
}
