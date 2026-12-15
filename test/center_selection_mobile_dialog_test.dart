// test/center_selection_mobile_dialog_test.dart
//
// باگ موبایل: دکمهٔ «تغییر مرکز» (swap) فقط هالهٔ barrier را نشان می‌داد
// و خودِ شیت دیده نمی‌شد — چون بدنه ListView بدون shrinkWrap داخل
// SingleChildScrollView شلِ ادمین ارتفاع نامحدود می‌گرفت.
// این تست تضمین می‌کند روی گوشی عنوان، گزینه‌ها و دکمه‌های فوتر
// (اعمال / انصراف) همگی hit-testable بمانند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/topbar/_topbar.dart';
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

SelectionOption _opt({
  required int id,
  required String title,
  required String type,
  int regionId = 0,
  int centerId = 0,
}) {
  return SelectionOption(
    id: id,
    regionId: regionId,
    centerId: centerId,
    title: title,
    type: type,
  );
}

Future<void> _openOnPhone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final options = [
    _opt(id: 0, title: 'سراسری', type: 'global'),
    _opt(id: 3, title: 'مرکز آزمایش', type: 'center', centerId: 3, regionId: 1),
  ];

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showCenterSelectionDialog(
                context,
                options: options,
                current: options.first,
                onSelected: (_) {},
              ),
              child: const Text('open-center'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open-center'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets(
    'موبایل: دیالوگ انتخاب مرکز دیده می‌شود و دکمه‌ها قابل لمس‌اند',
    (tester) async {
      final errors = <Object>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.exception);

      await _openOnPhone(tester);

      FlutterError.onError = previous;

      expect(errors, isEmpty, reason: errors.join('\n'));
      expect(tester.takeException(), isNull);

      // عنوان شیت — نه فقط barrier
      expect(find.text('انتخاب مرکز / موسسه'), findsOneWidget);
      // «سراسری» هم در زیرتیتر (current) و هم روی کارت گزینه می‌آید.
      expect(find.text('سراسری'), findsWidgets);
      expect(find.text('مرکز آزمایش'), findsOneWidget);

      // فوتر چسبان: هر دو دکمه در viewport و hit-testable
      expect(find.text('اعمال و ورود').hitTestable(), findsWidgets);
      expect(find.text('انصراف').hitTestable(), findsWidgets);

      final applyBottom =
          tester.getBottomRight(find.text('اعمال و ورود')).dy;
      expect(applyBottom, lessThanOrEqualTo(844.5));
      expect(applyBottom, greaterThan(400));
    },
  );

  testWidgets(
    'موبایل: ListView بدون shrinkWrap دیگر شیت را خالی نمی‌کند',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final errors = <Object>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.exception);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAdminDialog<void>(
                    context,
                    title: 'فهرست تست',
                    icon: Icons.list_alt_rounded,
                    body: ListView(
                      children: [
                        for (var i = 1; i <= 8; i++)
                          ListTile(title: Text('آیتم $i')),
                      ],
                    ),
                    actions: [
                      KitSecondaryButton(label: 'بستن', onPressed: () {}),
                      KitPrimaryButton(label: 'تأیید', onPressed: () {}),
                    ],
                  ),
                  child: const Text('open-raw-list'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open-raw-list'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      FlutterError.onError = previous;
      expect(errors, isEmpty, reason: errors.join('\n'));
      expect(tester.takeException(), isNull);
      expect(find.text('فهرست تست'), findsOneWidget);
      expect(find.text('آیتم 1'), findsOneWidget);
      expect(find.text('تأیید').hitTestable(), findsWidgets);
      expect(find.text('بستن').hitTestable(), findsWidgets);
    },
  );

  testWidgets(
    'موبایل کوتاه: با گزینه‌های زیاد دکمه‌ها زیر لبه نمی‌روند',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final options = [
        for (var i = 1; i <= 12; i++)
          _opt(
            id: i,
            title: 'مرکز شماره $i',
            type: 'center',
            centerId: i,
            regionId: 1,
          ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCenterSelectionDialog(
                    context,
                    options: options,
                    onSelected: (_) {},
                  ),
                  child: const Text('open-many'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open-many'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('انتخاب مرکز / موسسه'), findsOneWidget);
      expect(find.text('اعمال و ورود').hitTestable(), findsWidgets);
      expect(find.text('انصراف').hitTestable(), findsWidgets);
      expect(
        tester.getBottomRight(find.text('اعمال و ورود')).dy,
        lessThanOrEqualTo(568.5),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
