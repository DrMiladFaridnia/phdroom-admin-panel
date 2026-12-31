import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/phdroom_homepage/widgets/phdroom_preset_notice.dart';

void main() {
  testWidgets('PhDRoom preset remains a single explicit action at phone and desktop widths', (tester) async {
    var calls = 0;
    for (final width in [320.0, 960.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(MaterialApp(home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: PhdRoomPresetNotice(
          actionKey: const ValueKey('preset'),
          title: 'پلن آموزشی PhD Room',
          description: 'مخاطب مؤسسه و امکانات آموزشی؛ مبلغ، مدت و سقف‌ها با شماست.',
          actionLabel: 'پیش‌فرض PhDRoom', onPressed: () => calls++,
        )),
      )));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('preset')));
      expect(tester.takeException(), isNull);
    }
    expect(calls, 2);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Loading disables the preset action without changing its key', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PhdRoomPresetNotice(
      actionKey: const ValueKey('preset'), title: 'پلن آموزشی',
      description: 'در حال خواندن پیش‌فرض', actionLabel: 'پیش‌فرض PhDRoom',
      loading: true, onPressed: () => calls++,
    ))));
    final button = tester.widget<OutlinedButton>(find.byKey(const ValueKey('preset')));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(calls, 0);
  });
}
