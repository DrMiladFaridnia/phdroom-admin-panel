// Smoke test برای انتخاب ویو Responsive صفحه اشتراک‌ها
// (بدون پامپ کامل اسکافلد — فقط منطق سوییچ اپ/دسکتاپ)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';

void main() {
  testWidgets('appChromeMode is true under dashboard threshold', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late bool appMode;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DynamicThemeProvider(),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              appMode = appChromeModeOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(appMode, isTrue);
    expect(390 < kDashboardMinWidth, isTrue);
  });

  testWidgets('appChromeMode is false on wide desktop', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late bool appMode;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DynamicThemeProvider(),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              appMode = appChromeModeOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(appMode, isFalse);
    expect(1400 >= kDashboardMinWidth, isTrue);
  });
}
