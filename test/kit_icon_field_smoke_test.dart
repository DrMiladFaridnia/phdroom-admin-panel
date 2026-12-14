// Smoke test برای اینپوت استانداردِ دارای آیکون در دو کیت:
//   • KitTextField      (دسکتاپ — dialog_kit.dart)
//   • MDialogTextField  (موبایل/اندروید — mobile_dialog_kit.dart)
// هر دو باید لیبل و یک باکس آیکنِ رنگ‌خوردهٔ هم‌شکل نمایش دهند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

void main() {
  testWidgets('KitTextField renders label + icon box (desktop kit)',
      (tester) async {
    final ctrl = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: KitTextField(
              controller: ctrl,
              label: 'عنوان بخش',
              icon: Icons.card_giftcard_rounded,
              required: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('عنوان بخش'), findsOneWidget);
    expect(find.byIcon(Icons.card_giftcard_rounded), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    ctrl.dispose();
  });

  testWidgets('MDialogTextField renders label + icon box (mobile kit)',
      (tester) async {
    final ctrl = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MDialogTextField(
              controller: ctrl,
              hint: 'مثال: تخفیف ویژه',
              label: 'عنوان بخش',
              icon: Icons.card_giftcard_rounded,
              required: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('عنوان بخش'), findsOneWidget);
    expect(find.byIcon(Icons.card_giftcard_rounded), findsOneWidget);
    expect(find.byType(MDialogIconSquare), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    ctrl.dispose();
  });

  testWidgets('MobileDialogSheet + MDialogOptionChips render under 1100px',
      (tester) async {
    tester.view.physicalSize = const Size(700, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    String value = 'A';
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MobileDialogSheet(
              headerIcon: Icons.pie_chart_outline_rounded,
              title: 'انتخاب نوع',
              subtitle: 'یک گزینه را بردار',
              onClose: () {},
              children: [
                StatefulBuilder(
                  builder: (context, setState) => MDialogOptionChips(
                    options: const [('A', 'یک'), ('B', 'دو')],
                    value: value,
                    onChanged: (v) => setState(() => value = v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MobileDialogSheet), findsOneWidget);
    expect(find.byType(MDialogOptionChips), findsOneWidget);
    expect(find.text('انتخاب نوع'), findsOneWidget);
    expect(find.text('یک'), findsOneWidget);
    expect(find.text('دو'), findsOneWidget);

    await tester.tap(find.text('دو'));
    await tester.pumpAndSettle();
    expect(value, 'B');
    expect(tester.takeException(), isNull);
  });
}
